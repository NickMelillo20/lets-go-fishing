# ui: phone player reading every word

Ran: `cover.luau`, `cov2.luau` (config coverage), `w.py` (widths with Roblox's own FredokaOne font file, TextSize taken as line height), `q.luau` (polish text), `x.luau` (200,000 Christmas rolls per region), bot (optimal, casual, new_player, speedrunner; seed 1; 14 h), `tests/run.luau` (153 passed, 0 failed). Nothing was rendered: no Studio. Layout findings are arithmetic.

| Check | Result |
|---|---|
| Regions with depth, water, deep, color, depth achievement, region achievement, 8 species | 20 / 20 |
| Species with config, egg look, block model | 160 / 160 |
| Rods with look, effects, lures | 29 / 29 (no new rods: same 29 as live, new prices) |
| Price lists: Ads 60 + 60 totals, Hook 20 + 21 colors, pond 20, polish 20, slots 17 | complete |
| Hard-coded 16 / 128 / 384 in client logic | none, only comments. Exception: 15 pond gems (finding 5) |
| Own backdrop | 16 / 20 |
| Region decoration | 8 / 20 (regions 9-16 also have none on live) |

## Findings

1. **HURTS, confirmed (code + bot): the TOP MONEY board stops at 9Qi.** `LeaderboardService.luau:67` clamps to `MAX = 9e18` (int64), but the last rod costs 1Sx = 1e21. Lifetime coins pass 9e18 at 4:34 h (speedrunner), 4:49 (optimal), 5:26 (new_player), 10:24 (casual). Everyone after that shows "9Qi", and ties sort by lowest userId (`Board.luau`), so the board ranks account age. Expected: more coins = higher rank. Smallest fix: store `floor(log10(coins) * 1e15)` in a new store name and convert back on read. Live: same code, but the last rod costs 10Qa = 1e16, so far less reachable.

2. **HURTS, confirmed: regions 17-20 share The Dreaming Void's backdrop.** `Config/Eggs.luau:477, 505, 533, 561` use the same image id as line 449, and all four have `deep = #000000`. Regions 16 to 20 look identical apart from the name, and the painting replaces the drawn weed and colors (`DiveScene.luau:99-119`), so W / S or the D-pad seems to do nothing and NEW ZONE has no new picture. BALANCE_MIDDLE.md already lists it. Fix: 4 paintings, or drop the four `bg` lines: the drawn page then uses each region's own colors. New in this version.

3. **HURTS while the event runs, confirmed: no Christmas fish in regions 17-20, and the panel says otherwise.** `Config/Christmas.luau` has fish for 16 regions. 200,000 rolls: DreamingVoid 4,967 fish; CrystalNebula 0; WorldsEnd 0 (trees still come). The roll is lost silently (`Util/Christmas.luau`, empty pool). `ChristmasPanel.luau:104` says "Two swim in every region". Fix: write "in regions 1-16", or let 17-20 use the region 16 pair. Irrelevant if 1.2 ships after Dec 26 12:00 UTC.

4. **MINOR, confirmed text: Shiny Polish shows "x1.7000000000000002".** `UpgradePanel.luau:33-34` prints the raw float. Levels 13, 14, 18 and 19 are wrong (x1.7000000000000002, x1.9500000000000002). On a phone the line needs 5.6-7.5 px and the floor is 10, so it is cut. Even the clean text needs about 8.9 px on a 360 px tall phone (card about 112 px after the top bar). Fix: `string.format("%.2f", ...)` and "Shiny" instead of "Shiny chance" on small screens (12.8 px, fits). New in this version.

5. **MINOR, confirmed: pond levels 16-19 add no gem.** `PondUpgrade.luau:22` `DECOR = 15`, "one more per level", but the pond now has 19 levels. Fix: `DECOR = MAX_LEVEL`. New.

6. **MINOR, arithmetic: the NEXT bar at the pond is too long on landscape phones.** `Hud.luau:221, 624`: bar 0.4 of the width, text floor 12 px. "NEXT: Edge of the World • 8 fish   999,999,999m / 1,000,000,000m" fits only at 10.7 px at 740 wide (9.3 at 640), so it wraps in a 20 px box and the end is cut. At 740 wide it fails from The Dreaming Void (11.2); at 640 already from The Forgotten Deep (10.8). Live has it too; four more regions make it worse. Fix: drop "• 8 fish" on touch.

7. **MINOR, arithmetic: the 4th upgrade card never fits.** `UpgradeCard.luau:56` was widened to 1240 for it, but four cards need about 1,251 px and the row has 1,212 at 1080p and 1440p; at 1366x768 it is 1,172 against 956. Shiny Polish starts cut off and the row scrolls. Fix: MaxSize 1300 (1080p and up); smaller screens scroll anyway. New.

8. **MINOR, confirmed: the last region pays least.** `Config/Quests.luau`: "Cast down to Edge of the World" has no Reach and no title; "Complete all 20 regions" has no title, while 16 regions gives Deep Explorer and region 16 gives Void Diver. Fix: one title for region 20 or for all 20. New.

Stale comments only (no player effect): "16 zones" `DiveScene.luau:765, 834`, "128" and "16 regions" `IndexPanel.luau:573, 762`, "up to 16" `PondUpgrade.luau:3`, `Economy.luau:88`.

## What felt good
- Lists follow the config: region picker, Index, Rod Shop, side Index and quest text all reach 20 regions / 160 fish.
- "1,000,000,000m" fits the dive depth label (24 px portrait, 43 px landscape) and the HUD corner (246 px at size 40).
- Prices stay short ("300Qi", "1Sx"). Maxed upgrades show MAX, do nothing when tapped, and hide the price.
- Achievement rows fit in portrait (15-16 px). Most buttons I listed are 44 px or taller by design.

## Not tested
- Real rendering, emoji widths, notches, the 3D size of the pond sign's buy button on a phone.
- ShopPanel, LuckRoll, HatchStage, SoldPopup and FishPanel only by search, not line by line; WorldService boards only their text strings.
- Whether the uploaded image and sound ids load.
