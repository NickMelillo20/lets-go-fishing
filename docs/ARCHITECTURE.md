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
| WorldService | code-built map (lake, dock, AFK pond, shop + upgrades stalls, guide arrows), 6 aquarium plots, Expand stand, sell stand (model tagged `SellStand`, ProximityPrompt `SellPrompt`), owner badges |
| ZooService | PlaceFish (at a floor spot, in-plot check; full tank: swap or keep in inventory), StoreFish, PlaceBest, timestamp income, offline income, tank visuals; selling: `SellFish(uid)` (one bag fish, never a tank fish), `SellExcess()` (`Progress.excessUids` = `Formulas.sellAll`, 1 s cooldown, also run by every `SellPrompt` after a distance check), then `SoldFish { count, coins }` to the client |
| FishingService | fishing sessions (FishStart starts the timing meter, FishCast stops it, clamped to the server clock, and opens one, FishDive tells the region, FishSwim sends each rolled fish, FishZone changes region, FishPick takes a fish by id or 0 to stop, FishResult answers), luck, AFK pond reach, the hourly free item (ClaimPickup, PickupEgg), cooldown |
| HatchService | rolls and saves animals: rarity, species, mutation, size, variant, pity, "1 in X" odds, uids, index entry, announcements, flat Reach for a completed region (`Aquarium.regionBonus.completeReach`) and its Secret (`secretReach`). |
| EconomyService | rods (`BuyRod`, `EquipRod`, save `rodEquipped`, schema 5), reel, income, pond levels (`BuyUpgrade 'train'`, `Economy.pond`) and tank-slot upgrades |
| LeaderboardService | top 10 by lifetime gold: OrderedDataStore `TopGold_v1`, refreshed every 60 s, published as JSON in `ReplicatedStorage.LeaderboardTop` (StringValue; rank, userId, name, gold, species, variant, income); the client draws the board and the #1 podium; pure logic in `Util/Board.luau` |
| ShopService | coin potions, Robux boosts via ProcessReceipt (once per PurchaseId), luck game passes (checked each join, player attributes), Studio test grants |
| QuestService | daily and weekly quests, login streak, achievements, collection milestones, titles and hook skin (Equip); every reward table may carry flat `reach = <m>`, granted through `Progress.addReach` |

## Networking
`Shared/Remotes.luau` lists names. `server/Net.luau` creates RemoteEvents, and `Net.on(name, maxPerSecond, validate, handler)` drops calls over the rate or failing validation.
Server -> client: `DataSync` sends the full player snapshot (minus receipts), batched every 0.25 s for dirty players.
Selling: `SellFish(uid)` and `SellExcess()` go client -> server; the result comes back as `DataSync` plus a `Notify` toast (one fish) or `SoldFish { count, coins }` (sell all). The hatch `FishResult` and the free item `PickupEgg` carry `result.uid` so the hatch can sell the fish just caught.

## Data
- Save schema 1 (`Data/Template.luau`). Key shapes: `animals[uid]`, `pens` (placed uids), `spots[uid] = {x, z}`, `discovered["<species>:<variant>"]`, `milestones`, `achievements`, `titles`, `decorations`, `hooks`, `equipped`, `quests`, `weekly`, `settings`, `stats`.
- ProfileStore (vendored, `src/server/Vendor`): session lock, 300 s autosave, BindToClose, retries. DataService also saves every 60 s.
- Load failure: kick, never defaults. Newer schema than server: kick, nothing written.
- `Data/Migrations.luau` runs on a deep copy before `Reconcile`, so a failed migration is never saved.
- `DataService.onRelease` lets services write session state (e.g. accrued income) before the save is released.
- shortcut: full snapshot per sync, fine for hundreds of animals; switch to per-key diffs if payloads pass ~50 KB.

## Animal models
Each species in `Config/Species.luau` has a `look` (body plan, colors, flags). `Shared/Visual/AnimalBuilder.luau` builds the animal from Roblox primitives. Parts weld to an anchored Root, so one CFrame write moves an animal. `Visual/Decorations` builds the aquarium decorations. A mesh pass can swap primitives later.

## Client
- `CastGame`: dock cast and timing meter, then `DiveScene` (one still page per region, fish cross it, tap to catch), then `HatchStage` (on the dock). `Cover` hides every change of scene. `SeaItem`: the hourly free item on the lake floor. `FishingFx` (rod, bobber, splash) is shared with `PondFishing` (local AFK loop, visual only).
- `HatchStage`: the egg reveal in the world; `RevealFx`: its screen effects.
- `HatchStage` shows KEEP / SELL on an excess catch (`Progress.isExcess`, price `Progress.sellPrice`); SELL waits up to 3 s for the server, then the player stays on the dock.
- `HoldFish`: after a catch, teleport home holding the animal (skipped after a hatch SELL; a carried fish sold elsewhere vanishes); placement ring (green = valid); PLACE sends `PlaceFish(uid, x, z, replaceUid?)`; swap, store or buy a slot when full.
- `AquariumLife` swims placed animals and sways seaweed locally. It scales each fish by its size tag (`Config/Sizes` `tank`, `swim`, `breach`: a Gigantic fish is about 4x a Normal one and breaks the surface) and hides the nameplate when the camera is inside the tank.
- Panels: `ZooPanel` (inventory), `IndexPanel`, `RewardsPanel`, `QuestPanel`, `ShopPanel`, `UpgradePanel`, `SettingsPanel`, `EggPanel` (regions and odds), `FishPanel` (My Fish: tank fish, bag fish with SELL each, SELL n EXTRA). `SoldPopup` shows the "SOLD n FISH +coins" card on `SoldFish`. `TitleTags` shows equipped titles. `Hud` has the badges (they bob until claimed), the gold "extra fish" pill on My Fish, the milestone bar and luck stat. On phones the menu goes 2x2 under 300 px of safe height and the stats sit beside it, clear of the thumbstick.
- `Sfx` plays built-in Roblox sounds, per rarity for the catch.
