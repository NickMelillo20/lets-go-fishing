# Analytics (Roblox Creator Hub)

Code: `src/server/Services/AnalyticsService.luau` (server only), pure helpers in `src/shared/Util/Funnel.luau`.
Every call is pcall'd and spawned; a failure only prints a warning. Studio may warn: events only count in live servers.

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

## Robux purchase funnel (Analytics > Funnels > RobuxPurchase, recurring)
One funnel session (a GUID) per attempt. Step 1 `buy_pressed`: the server got `BuyItem` for a shop item (at most
6/min per player). Step 2 `purchased`: the grant, in `processReceipt` or after a confirmed game pass. CustomField01 =
item id. A purchase with no `buy_pressed` for the same item in this session (a receipt retried at the next join) logs
no funnel step; it still logs `robux_purchase`.
`ShopPanel.buy` fires `BuyItem` before it opens a prompt (analytics only: the server grants nothing for a real id).

## Custom events (Analytics > Custom events)
- `progress_tick`: every 30 s per player. Value 30 (sum = seconds played). Breakdown: CustomField01 = region index,
  02 = rod level, 03 = pond training level. Chart "seconds played by region/rod/pond".
- `progress_wealth`: every 120 s. Value = total gold earned ever. Breakdown: 01 = tank count, 02 = region index, 03 = session time band.
  Roblox keeps only 3 breakdown fields per event, so coins/reach/tank are split across the two events.
- `session_end`: when the player leaves, once. Value = session seconds. 01 = last funnel step reached, 02 = region,
  03 = total play time band. Group by 01 to see which step players quit after.
- `robux_purchase`: `AnalyticsService.purchase(player, itemId, robux)`. Value = Robux, 01 = item id. Developer
  products (per granted receipt) and game passes bought in game (price from `Config/Shop`; not passes found at join).
- Anything else: `AnalyticsService.event(player, name, fields)` (3 fields max, sorted by key; a numeric `value` field is the value).

Budget: about 2.5 events/min/player plus steps (19 once) and economy events (capped at 6/min, burst 10).

## Economy (Analytics > Economy)
Currency "Coins". Upgrade and rod buys = Sink (sku = upgrade id, e.g. `rod`, `income`; CustomField01 = new level);
fish sells = Source (`sell_fish`).
Not logged: offline and tank income (too many events), quest, achievement and milestone coins, the sea-floor pickup.
So Sources are lower than the coins players really get.

## Progression
Path "Regions": a Complete event per region unlocked (level = region index, name `region_N`). Logged; not shown in
a standard chart.

## Caveats
Data shows up in Creator Hub after several hours and only from published, live servers.
