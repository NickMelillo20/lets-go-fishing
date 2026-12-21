# Analytics (Roblox Creator Hub)

Code: `src/server/Services/AnalyticsService.luau` (server only), pure helpers in `src/shared/Util/Funnel.luau`.
Every call is pcall'd and spawned; a failure only prints a warning. Studio may warn: events only count in live servers.

## Onboarding funnel (Analytics > Funnels > Onboarding)
Step number = position in `Funnel.STEPS`. Append new steps at the end only.

1 joined, 2 first_cast_meter, 3 first_cast_done, 4 first_fish_picked, 5 first_hatch_revealed,
6 first_fish_placed_in_tank, 7 first_coins_earned, 8 first_upgrade_bought, 9 first_rod_bought, 10 first_pond_upgrade,
11 reached_region_2, 12 first_quest_claimed, 13 first_playtime_gift_claimed, 14 reached_region_3, 15 reached_region_5,
16 reached_region_8, 17 ten_minutes_played, 18 thirty_minutes_played, 19 one_hour_played.

Steps 2-5 are logged where they happen (FishingService). The rest come from saved state, checked every 2 s.
Each step is logged once per player per session. A returning player's already-passed steps are marked silently at load,
so a step counts a player once. `joined` only logs for players with 0 casts and 0 catches. Minute marks use the saved
total play seconds (`stats.playSeconds`, counted while the player has a tank), not session time.
Read the funnel top to bottom: the biggest drop between two steps is where players quit. The step event carries
CustomField01 = seconds since joining this session, so time-to-step is visible.

## Custom events (Analytics > Custom events)
- `progress_tick`: every 30 s per player. Value 30 (sum = seconds played). Breakdown: CustomField01 = region index,
  02 = rod level, 03 = pond training level. Chart "seconds played by region/rod/pond".
- `progress_wealth`: every 120 s. Value = total gold earned ever. Breakdown: 01 = tank count, 02 = Reach (m), 03 = session seconds.
  Roblox keeps only 3 breakdown fields per event, so coins/reach/tank are split across the two events.
- `session_end`: when the player leaves. Value = session seconds. 01 = last funnel step reached, 02 = region, 03 = total play minutes.
  Group by 01 to see which step players quit after.
- `robux_purchase`: `AnalyticsService.purchase(player, itemId, robux)`. Value = Robux, 01 = item id.
- Anything else: `AnalyticsService.event(player, name, fields)` (3 fields max, sorted by key; a numeric `value` field is the value).

Budget: about 2.5 events/min/player plus steps (19 once) and economy events (capped at 6/min, burst 10).

## Economy (Analytics > Economy)
Currency "Coins". Upgrade and rod buys = Sink (sku `<upgradeId>_<newLevel>`); fish sells = Source (`sell_fish`).
Offline and tank income are not logged (too many events).

## Progression (Analytics > Progression)
Path "Regions": a Complete event per region unlocked (level = region index, name `region_N`).

## Caveats
Data shows up in Creator Hub after several hours and only from published, live servers.
