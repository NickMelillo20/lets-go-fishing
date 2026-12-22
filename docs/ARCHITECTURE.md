# Architecture

## Principles
- Server-authoritative. Clients send intents ("pick swimmer 3", "place uid at x, z"); the server validates, rolls, mutates data.
- Pure shared modules (`Config/`, `Util/`): no Roblox APIs, no requires. Lune tests and the economy sim use the same code the server runs.
- No framework. `init.server.luau` requires services in a fixed order and calls `start()`.
- No per-animal loops. Income is computed from timestamps (`Formulas.accrued`) when collected, saved or spent.

## Server services
| Service | Owns |
|---|---|
| DataService | ProfileStore sessions, migrations, client sync, a save every 60 s, `SetSetting` |
| WorldService | code-built map (lake, dock, AFK pond, shop + upgrades stalls, guide arrows), 6 aquarium plots, Expand stand, sell stand (model tagged `SellStand`, walk-in zone opens the sell UI), owner badges |
| AquariumService | PlaceFish (at a floor spot, in-plot check; full tank: swap or keep in inventory), StoreFish, PlaceBest, timestamp income, offline income, tank visuals; selling: `SellFish(uid)` (one bag fish, never a tank fish), `SellExcess()` (`Progress.excessUids` = `Formulas.sellAll`, 1 s cooldown, also run by every `SellPrompt` after a distance check), then `SoldFish { count, coins }` to the client |
| FishingService | fishing sessions (FishStart starts the timing meter, FishCast stops it, clamped to the server clock, and opens one, FishDive tells the region, FishSwim sends each rolled fish, FishZone changes region, FishPick takes a fish by id or 0 to stop, FishResult answers), luck, AFK pond reach, the hourly free item (ClaimPickup, PickupEgg), cooldown |
| HatchService | rolls and saves animals: rarity, species, mutation, size, variant, pity, "1 in X" odds, uids, index entry, announcements, flat Reach for a completed region (`Aquarium.regionBonus.completeReach`) and its Secret (`secretReach`). |
| EconomyService | rods (`BuyRod`, `EquipRod`, save `rodEquipped`, schema 5), reel, income, pond levels (`BuyUpgrade 'train'`, `Economy.pond`) and tank-slot upgrades |
| FeedbackService | feedback stand (`SendFeedback`, `FeedbackList`), DataStore `Feedback_v1`: one list per UTC day, text filtered by Roblox; first message pays a Super Lucky Cast; reading only for the game's owner |
| ChristmasWorld | Christmas decorations, only while `Config/Christmas` is active |
| LeaderboardService | top 10 by lifetime gold: OrderedDataStore `TopGold_v2`, refreshed every 60 s, published as JSON in `ReplicatedStorage.LeaderboardTop` (StringValue; rank, userId, name, gold, species, variant, income); the client draws the board and the #1 podium; pure logic in `Util/Board.luau` |
| ShopService | coin potions, Robux boosts via ProcessReceipt (once per PurchaseId), luck game passes (checked each join, player attributes), Studio test grants |
| QuestService | daily and weekly quests, login streak, achievements, collection milestones, titles and hook skin (Equip); every reward table may carry flat `reach = <m>`, granted through `Progress.addReach` |

## Networking
`Shared/Remotes.luau` lists names. `server/Net.luau` creates RemoteEvents, and `Net.on(name, maxPerSecond, validate, handler)` drops calls over the rate or failing validation.
Server -> client: `DataSync` is a full player snapshot (minus receipts and `lost`), batched every 0.25 s for dirty players, or a partial `{ partial = true, coins, reach, stats, playtime, offers }` for light changes (per-second income and pond ticks call `DataService.markLight`; anything structural calls `markDirty`).
Prismatic Eggs: a purchase fires `PrismaticEggs { count }`; `CastGame` hatches them on the dock one by one, each a `HatchPrismaticEgg()` that always answers `FishResult` (`{ refused, reason, left }` when refused).
Selling: `SellFish(uid)` and `SellExcess()` go client -> server; the result comes back as `DataSync` plus a `Notify` toast (one fish) or `SoldFish { count, coins }` (sell all). The hatch `FishResult` and the free item `PickupEgg` carry `result.uid` so the hatch can sell the fish just caught.

## Data
- Save schema 11 (`Data/Template.luau`; 10 -> 11 adds `christmasEggs`). Migration 9 -> 10 maps an old Aquarium Ads level (100 levels) to the first of the 47 new levels with at least the same bonus. `lost = { [uid] = animal }`: animals of a species the server does not know are parked, not deleted, and restored when the species exists again (never sent to the client). Key shapes: `animals[uid]`, `pens` (placed uids), `spots[uid] = {x, z}`, `discovered["<species>:<variant>"]`, `milestones`, `achievements`, `titles`, `decorations`, `hooks`, `equipped`, `quests`, `weekly`, `settings`, `stats`.
- ProfileStore (vendored, `src/server/Vendor`): session lock, 300 s autosave, BindToClose, retries. DataService also saves every 60 s.
- Load failure: kick, never defaults. A load that cannot start in 60 s kicks with a rejoin message. A player with no free plot is kicked ("server is full"): the place's Max Players must be 4 (`PLOT_COUNT` in `WorldService`).
- Newer schema than server: kick, nothing written.
- `Data/Migrations.luau` runs on a deep copy before `Reconcile`, so a failed migration is never saved.
- `DataService.onRelease` lets services write session state (e.g. accrued income) before the save is released.
- shortcut: full snapshot per sync, fine for hundreds of animals; switch to per-key diffs if payloads pass ~50 KB.

## Animal models
Each species in `Config/Species.luau` has a `look` (body plan, colors, flags). `Shared/Visual/AnimalBuilder.luau` builds the animal from Roblox primitives. Parts weld to an anchored Root, so one CFrame write moves an animal. `Visual/Decorations` builds the aquarium decorations. A mesh pass can swap primitives later.

Each animal also has a cube egg: colors and words in `Shared/Config/EggLooks.luau`, drawn as boxes by `Shared/Visual/Blocks/EggKit.luau` (pure, so Lune runs it), shown by `client/EggModel`. `tests/eggs.spec.luau` checks every egg; `tools/export_eggs.luau` writes them as JSON for `tools/blender/block_sheet.py`.

## Client
- `CastGame`: dock cast and timing meter, then `DiveScene` (one still page per region, fish cross it, tap to catch), then `HatchStage` (on the dock). `Cover` hides every change of scene. `SeaItem`: the hourly free item on the lake floor. `CatchFx` (catch whip, flash, hit-stop, burst, "HOOKED!"; the 2D hook art lives in `Icons`: hook, hookGold, hookGlow, catchBurst, sparkle; gold hook on a Super Lucky Cast) plays on the hook; `FishingFx` (rod, bobber, splash) is shared with `PondFishing` (local AFK loop, visual only).
- `HatchStage`: the egg reveal in the world; `RevealFx`: its screen effects.
- `HatchStage` shows KEEP / SELL on an excess catch (`Progress.isExcess`, price `Progress.sellPrice`); SELL waits up to 3 s for the server, then the player stays on the dock.
- `HoldFish`: after a catch, teleport home holding the animal in both hands at the chest, rod hidden (client only; skipped after a hatch SELL; a carried fish sold elsewhere vanishes); placement ring (green = valid); PLACE sends `PlaceFish(uid, x, z, replaceUid?)`; swap, store or buy a slot when full.
- `AquariumLife` swims placed animals and sways seaweed locally. It scales each fish by its size tag (`Config/Sizes` `tank`, `swim`, `breach`: a Gigantic fish is about 4x a Normal one and breaks the surface) and hides the nameplate when the camera is inside the tank.
- Panels: `InventoryPanel` (inventory), `IndexPanel`, `RewardsPanel`, `QuestPanel`, `ShopPanel`, `UpgradePanel` and `AquariumPanel` (tall upgrade cards in a row from `UpgradeCard`, the Rod Shop layout; My Aquarium also opens with E / gamepad Y in your own tank when there is nothing to place), `SettingsPanel`, `FishPanel` (My Fish: tank fish, bag fish with SELL each, SELL n EXTRA). `SoldPopup` shows the "SOLD n FISH +coins" card on `SoldFish`. `TitleTags` shows equipped titles. `Hud` has the badges (they bob until claimed), the gold "extra fish" pill on My Fish, the milestone bar and luck stat. On phones the dock buttons scale with `Ui.scaleFactor()`, the rod banner waits while you are on the dock on small screens, toasts sit below the banner (`Toasts.below`), and the menu goes 2x2 under 300 px of safe height and the stats sit beside it, clear of the thumbstick.
- `Sfx` plays the sounds of `Config/Sounds` (volume, group, uploaded asset `ids`; an id of 0 or a failed load plays a built-in stand-in). The files come from `tools/sfx/make_sounds.py` (`assets/sounds/`).
- `Music`: background music from `Sounds.music` with a 4 s crossfade, ducked during a dive and a hatch, scaled by the Music setting. The `christmas` playlist plays only while the event is on; `normal` is empty.
- `WorldHints`: a bouncing yellow ball over a stand while something it sells is affordable. The Rod Shop has this ball and no guide arrow.

## Map
- Christmas: while the event is on at server start, the ground is snow and `ChristmasWorld.road` builds a road in place of the dirt meshes. Servers started after the event build the old map by themselves.
- The feedback stand (built by `FeedbackService`) is at the west end of the lawn, front to the spawn.
