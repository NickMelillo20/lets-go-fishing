# Architecture

## Principles
- Server-authoritative. Clients send intents ("catch uid", "splice A+B"); server validates, rolls, mutates data.
- Pure shared modules (`Config/`, `Util/`): no Roblox APIs, no requires. Lune tests and the economy sim use the same code the server runs, and the client shows odds from the same `Genetics` functions the server rolls with.
- No framework. `init.server.luau` requires services in a fixed order and calls `start()`.
- No per-animal loops. Income is computed from timestamps (`Formulas.accrued`) when collected, saved or spent.

## Server services
| Service | Phase | Owns |
|---|---|---|
| DataService | 1 | ProfileStore sessions, migrations, client sync |
| WorldService | demo | code-built map (lake, dock fishing zone, AFK pond, shop + upgrades stalls, guide chevrons), plots (6), owner badges |
| ZooService | demo | PlaceFish (in-plot check, full tank swaps weakest), PlaceBest, timestamp income, offline income, tank visuals, Expand label |
| FishingService | demo | dive targets (FishDive) + pick validation (FishPick: index + time window), AFK pond reach (1 s tick, x PassLuck attribute on casts), timing meter (FishStart/FishCast elapsed, clamped to server clock), depth/egg/luck, cooldown |
| HatchService | demo | Genetics.rollHatch, batch up to 10 (highest luck first), pity, 1-in-X odds, uids, index, announcements |
| EconomyService | demo | upgrades, rods, sell spares |
| ShopService | demo | coin potions, Robux boosts via ProcessReceipt (once per PurchaseId), luck game passes (checked each join, player attributes), Studio test grants |
| QuestService | demo | daily quests (stat growth since UTC day start), login streak |
| InventoryService | 2 | lock, favorite, manual pen swap |
| (later) | 4 | index milestones, weekly quests |
| AnalyticsService wrapper | 4 | funnels and economy events |

## Networking
`Shared/Remotes.luau` lists names. `server/Net.luau` creates RemoteEvents, and `Net.on(name, maxPerSecond, validate, handler)` drops calls over the rate or failing validation.
Server -> client: `DataSync` sends the full player snapshot (minus receipts), batched every 0.25 s for dirty players.

## Data
- ProfileStore (vendored, `src/server/Vendor`): session lock, 300 s autosave, BindToClose, retries.
- Load failure: kick, never defaults. Newer schema than server: kick, nothing written.
- `Data/Migrations.luau` runs on a deep copy before `Reconcile`, so a failed migration is never saved.
- `DataService.onRelease` lets services write session state (e.g. accrued income) before the save is released.
- shortcut: full snapshot per sync, fine for hundreds of animals; switch to per-key diffs if payloads pass ~50 KB.

## Hybrid models
Each species in `Config/Species.luau` names a head, body and legs model. Demo: `Shared/Visual/AnimalBuilder.luau`
builds animals from Roblox primitives listed in the generated `Config/SpeciesParts.luau` (same geometry as the Blender parts; cones become ellipsoids). Parts weld to an anchored
Root at ground level, so one CFrame write moves an animal. Mesh pass later swaps primitives for the FBX parts.

Each species exports 3 meshes (`Head`, `Body`, `Legs`) built on a shared skeleton contract (see `assets/README.md`):
body origin at its center with sockets `Neck` and `Hip`; head origin at its neck joint; legs origin at the hip joint.
Client assembles a hybrid by placing head at body.Neck and legs at body.Hip, then scales by Size.

## Client fishing visuals
`FishingFx` (rod, bobber, flight, splash) is shared by `CastGame` (dock cast + meter, then `DiveScene`: full-screen
steerable dive over `FishDive.targets`, `FishPick(i)` back to the server, 0.9 s catch) and `PondFishing` (local AFK loop at the pond, visual only).
`AquariumLife` swims plot animals and sways seaweed locally. `Sfx` plays built-in Roblox sounds (tick, splash, pop, boom).
