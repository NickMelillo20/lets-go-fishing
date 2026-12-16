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
| WorldService | code-built map (lake, dock, AFK pond, shop + upgrades stalls, guide arrows), 6 aquarium plots, Expand stand, owner badges |
| ZooService | PlaceFish (at a floor spot, in-plot check; full tank: swap or keep in inventory), StoreFish, PlaceBest, timestamp income, offline income, tank visuals |
| FishingService | timing meter (FishStart/FishCast, clamped to the server clock), region, luck, dive swimmers (FishDive), pick validation (FishPick: index + time window), AFK pond reach, cooldown |
| HatchService | rolls and saves animals: rarity, species, mutation, size, variant, pity, "1 in X" odds, uids, index entry, announcements. Also opens eggs left in old saves |
| EconomyService | rods, reel, income and tank-slot upgrades, selling spares |
| ShopService | coin potions, Robux boosts via ProcessReceipt (once per PurchaseId), luck game passes (checked each join, player attributes), Studio test grants |
| QuestService | daily and weekly quests, login streak, achievements, collection milestones, titles and hook skin (Equip) |

## Networking
`Shared/Remotes.luau` lists names. `server/Net.luau` creates RemoteEvents, and `Net.on(name, maxPerSecond, validate, handler)` drops calls over the rate or failing validation.
Server -> client: `DataSync` sends the full player snapshot (minus receipts), batched every 0.25 s for dirty players.

## Data
- Save schema 6 (`Data/Template.luau`). Key shapes: `animals[uid]`, `pens` (placed uids), `spots[uid] = {x, z}`, `discovered["<species>:<variant>"]`, `milestones`, `achievements`, `titles`, `decorations`, `hooks`, `equipped`, `quests`, `weekly`, `settings`, `stats`.
- ProfileStore (vendored, `src/server/Vendor`): session lock, 300 s autosave, BindToClose, retries. DataService also saves every 60 s.
- Load failure: kick, never defaults. Newer schema than server: kick, nothing written.
- `Data/Migrations.luau` runs on a deep copy before `Reconcile`, so a failed migration is never saved. Step 5 -> 6 maps old hybrids to the ocean animal of the same region and rarity slot and rebuilds the Index.
- `DataService.onRelease` lets services write session state (e.g. accrued income) before the save is released.
- shortcut: full snapshot per sync, fine for hundreds of animals; switch to per-key diffs if payloads pass ~50 KB.

## Animal models
Each species in `Config/Species.luau` has a `look` (body plan, colors, flags). `Shared/Visual/AnimalBuilder.luau` builds the animal from Roblox primitives. Parts weld to an anchored Root, so one CFrame write moves an animal. `Visual/Decorations` builds the aquarium decorations. A mesh pass can swap primitives later.

## Client
- `CastGame`: dock cast and meter, then `DiveScene` (full-screen dive over `FishDive.targets`; hold S, Down or the button to sink faster; `FishPick(i)` back to the server). `FishingFx` (rod, bobber, splash) is shared with `PondFishing` (local AFK loop, visual only).
- `Reveal`: rarity-specific catch reveal.
- `HoldFish`: after a catch, teleport home holding the animal; placement ring (green = valid); PLACE sends `PlaceFish(uid, x, z, replaceUid?)`; swap, store or buy a slot when full.
- `AquariumLife` swims placed animals and sways seaweed locally.
- Panels: `ZooPanel` (inventory), `IndexPanel`, `RewardsPanel`, `QuestPanel`, `ShopPanel`, `UpgradePanel`, `SettingsPanel`, `EggPanel` (old-save eggs). `TitleTags` shows equipped titles. `Hud` has the badges, milestone bar and luck stat.
- `Sfx` plays built-in Roblox sounds, per rarity for the catch.
