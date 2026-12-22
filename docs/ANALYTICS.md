# Analytics (Roblox Creator Hub)

Code: `src/server/Services/AnalyticsService.luau` (server only), pure helpers in `src/shared/Util/Funnel.luau`.
Every call is pcall'd and spawned; a failure only prints a warning. Studio may warn: events only count in live servers.
The client reports only two things (remote `Track`: a panel opened, the odds of a shop item opened). The server checks
the name against a fixed list and the rate, and treats it as untrusted: an exploiter can fake those two events.

## Set up by hand in Creator Hub (once data has arrived, up to 24 h after the first publish)
1. Analytics > Funnels: add one tab for each of `FishingLoop`, `PondVisit`, `Shop`, `Rods`, `Upgrades`, `Regions`,
   `Actions`, `Menus` and, if it is not there yet, `RobuxPurchase`. That is 10 funnels with Onboarding, the maximum.
   `Actions`: every player action, step 1 / 2 / 3 / 4 = the 1st / 2nd / 5th / 20th action of that area in a play session.
   Break down by custom field 1 (area) or 2 (action). `Menus`: break down by custom field 1 (menu).
2. `Upgrades`: always break down or filter by custom field 1 (the track). Without it all six tracks are mixed.
3. Analytics > Explore: pick the event, then the aggregation. **Use Sum, not Count**, for every event marked "batched".
4. To see events within minutes: the View Events button on the Funnels, Economy and Explore pages.

## Limits (Roblox docs, read 2026-12-22)
From https://create.roblox.com/docs/production/analytics/event-types :

| Limit | Roblox | We use |
| --- | --- | --- |
| Calls per minute | 120 + 20 x players | at most 20 x players, plus a burst of 60 |
| Custom event names | 100 | 41 |
| Funnels | 10 | 10 |
| Steps per funnel | 100 | 47 at most (Upgrades) |
| Custom fields per event | 3 | 3 |
| Field combinations in the whole game | 8,000, then "Other" | about 5,000 (estimate, in `Funnel.EVENTS`) |
| Economy item skus | 100, then "Other" | 11 |
| Funnel sessions kept per player and funnel | 10 latest | 10 for Actions (one per area), 6 for Upgrades, 1 for Rods and Regions |

No page gives a maximum name length; we cut at 50 characters. The API reference forbids commas, quotes and newlines in
some names, so `Funnel.clean` removes them everywhere. The docs do not say if "players" means one server or the whole
game. The refill of 20 per player fits both; the bursts only surely fit the per-server reading.
`tests/funnel.spec.luau` checks names, counts, steps for every rod, region and upgrade, and that every name the
services use is listed.

**Batching.** Frequent things are added up per player and sent every 180 s and when the player leaves, as one call per
name + fields with the total as value. A server crash loses at most the last 180 s of them.
**Over the budget** calls wait in a queue and go out later. Onboarding, purchases and leaving go out at once.
Anything not sent is counted: `analytics_dropped`, custom field 1 = `queue_full`, `error`, `client_rate`, `buy_rate`,
`unknown_event`. (More than 5 `Track` calls in one second are cut by `Net.on` before that and not counted.)

## Onboarding funnel (Analytics > Funnels > Onboarding)
Step number = position in `Funnel.STEPS`. Roblox marks every earlier step done when a later one is logged, so the
list is in the order players really reach the steps (pacing v8). Once live data exists, append at the end only.

1 joined, 2 first_cast_meter, 3 first_cast_done, 4 first_fish_picked, 5 first_hatch_revealed,
6 first_fish_placed_in_tank, 7 first_coins_earned, 8 first_playtime_gift_claimed (30 s), 9 first_quest_claimed
(daily, weekly or achievement: the pinned `first1` is an achievement), 10 first_upgrade_bought, 11 first_rod_bought,
12 first_pond_upgrade, 13 reached_region_2, 14 reached_region_3, 15 ten_minutes_played, 16 reached_region_5,
17 thirty_minutes_played, 18 reached_region_8, 19 one_hour_played.
A player who skips an optional step (gift, quest) still counts for it once a later step is logged.

Steps 2-5 are logged where they happen (FishingService). The rest come from saved state, checked every 2 s.
Each step is logged once per player per session. A returning player's already-passed steps are marked silently at load,
so a step counts a player once. `joined` only logs for players with 0 casts and 0 catches. Minute marks use the saved
total play seconds (`stats.playSeconds`, counted while the player has a tank), not session time.
Read the funnel top to bottom: the biggest drop between two steps is where players quit. The step event carries
CustomField01 = time since joining this session as a band, so time-to-step is visible.

Field values are kept few (Roblox groups a breakdown by value). Time band (`Funnel.timeBand`): `0-1m`, `1-5m`,
`5-15m`, `15-60m`, `1h+`. Reach is sent as the region index (1-16).

## Recurring funnels (Analytics > Funnels)
Roblox marks skipped steps as done, so a step of the first four is only logged right after the one before it.

| Funnel | Steps | Funnel session | Fields |
| --- | --- | --- | --- |
| `FishingLoop` | 1 dock_arrived, 2 meter_started, 3 cast_done, 4 fish_picked, 5 hatch_revealed, 6 cast_again | one per cast | region, session time |
| `PondVisit` | 1 entered_pond, 2 stayed_30s (or got an offer), 3 boost_offered, 4 boost_claimed | one per visit | region, session time |
| `Shop` | 1 shop_opened, 2 buy_pressed (within 3 min), 3 purchased | one per opening | region, session time |
| `RobuxPurchase` | 1 buy_pressed, 2 purchased | one per press | item |
| `Rods` | 1 Bamboo Rod ... 28 Void Rod (bought) | one per player | total play time |
| `Upgrades` | level_1, level_2 ... | one per track: hook, aquarium_ads, pond, tank_slots, water, plants | track, total play time |
| `Regions` | 1 Coral Cove ... 16 The Dreaming Void (unlocked) | one per player | total play time |

- `FishingLoop` logs the first 3 loops of a session, then every 5th (6 calls each). `loop_started` counts all of them.
- Placing the fish is not a loop step: a kept or sold fish would then break or fake the step. See `catch_outcome`.
- Players from before this version: their first new buy or region marks all earlier steps as done.
- `RobuxPurchase` also covers BUY buttons outside the shop. Step 1 is the server getting `BuyItem` (at most 6/min per
  player), step 2 the grant (`processReceipt` or a confirmed game pass). A receipt retried at the next join logs no
  funnel step, only `robux_purchase`. `ShopPanel.buy` fires `BuyItem` before the prompt; the server grants nothing for it.

## Custom events (Analytics > Explore)
"Batched": value = how many, so read the Sum. Time bands: `0-1m`, `1-5m`, `5-15m`, `15-60m`, `1h+`.

| Event | When | Fields (01 / 02 / 03) |
| --- | --- | --- |
| `cast` | batched: the meter was stopped | grade / region / super or normal |
| `cast_gap` | batched: from the second cast on | seconds since the last cast, as a band |
| `loop_started` | batched: came to the dock or cast again there | logged or sampled_out (FishingLoop funnel) |
| `region_pick` | batched: W / S to another region | region |
| `fish_picked` | batched: tapped a fish and got it | region / rarity |
| `fish_got_away` | batched: tapped too late | region |
| `dive_closed` | batched: a dive without a catch | stopped or left_dock / region |
| `hatch` | batched: got an animal | cast, prismatic_egg or free_item / rarity / shine |
| `new_index_entry` | batched | region / rarity |
| `catch_outcome` | batched: the last catch, seen at the next cast, catch or leaving | placed, kept, sold or auto_sold |
| `super_cast` | batched | armed, disarmed or used |
| `free_item_claimed` | batched: the hourly item on the lake floor | kind |
| `pond_visit` | left the pond (6 s outside), value = seconds training | time band / region / 2x claimed (0 to 3+) |
| `pond_reach` | same moment, value = Reach gained in the visit, claimed rewards included | region |
| `pond_boost` | batched: the 2x Reach button | offered, claimed or missed |
| `reach_hint_shown` | batched: the "level up your Reach" toast | |
| `tank_change` | batched | placed, swapped, stored or fill_best / rarity |
| `fish_sold` | batched, value = fish | one, all_extra or bag_full |
| `rod_equipped` | batched: changed to an owned rod (a buy equips by itself and is not counted) | rod |
| `upgrade_refused` | batched: pressed buy without enough coins | upgrade id |
| `quest_claimed` | batched | daily, weekly or achievement / id |
| `daily_claimed` | batched | streak day, 7+ at most |
| `playtime_claimed` | batched | gift number |
| `milestone_claimed` | batched | milestone number |
| `cosmetic_equipped` | batched | title or hook / id |
| `region_completed` | batched: every fish of a region found, or its Secret | region / status |
| `boost_started` | batched: a timed boost began or got longer | boost |
| `panel_opened` | batched, from the client | panel |
| `shop_item_viewed` | batched, from the client: SEE THE ODDS | item |
| `buy_cancelled` | batched: the Roblox prompt was closed | item |
| `robux_purchase` | per grant, value = Robux. Not passes found at join | item |
| `setting_changed` | batched | setting / on, off, true or false |
| `plot_visit` | batched: Visit to another aquarium | |
| `zone_seconds` | batched, value = seconds | dock, pond, own_aquarium or elsewhere |
| `session_start` | save loaded | new or returning / region |
| `session_last_action` | leaving, value = session seconds | last thing the player did / total play time |
| `session_end` | leaving, value = session seconds | last onboarding step / region / total play time |
| `progress_tick` | every 30 s, value 30 | region / rod level / pond level |
| `progress_wealth` | every 120 s, value = coins earned ever | tank count / region / session time |
| `analytics_dropped` | every 180 s if needed, value = calls | reason |

Every upgrade and rod buy: the Economy page (sink with its level) and the `Upgrades` and `Rods` funnels, no custom event.

New event: add its name to `Funnel.EVENTS`, call `AnalyticsService.count(player, name, fields, n?)`, add it here.

Calls per player per minute, simulated with one cast every 30 s: about 40 in each of the first 2 minutes (many buys),
then 8 to 26, about 15 on average. Four new players at once: 137 in the first minute, then held at 80 until the queue is
empty (about 8 minutes). Roblox allows 200 for four players.

## Economy (Analytics > Economy)
Currency "Coins". Upgrade and rod buys = Sink, one event per buy (sku = upgrade id, e.g. `rod`, `income`;
CustomField01 = new level). Sources are summed and sent every 180 s: `sell_fish`, `rewards` (quests, achievements,
milestones, daily, playtime gifts), `free_item`, `tank_income` (all other coins, offline income too when it is paid
after the save loaded). So Sources now add up to the coins players really get.

## Progression
Path "Regions": a Complete event per region unlocked (level = region index, name `region_N`). Logged; not shown in
a standard chart.

## Caveats
Data shows up in Creator Hub after several hours and only from published, live servers.
