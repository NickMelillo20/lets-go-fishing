# Lets Go Fishing: Claude working notes

Roblox aquarium simulator. It was called "Splice Zoo" until 2026-12-19; the project folder still has that name.

**Core loop:**
1. AFK-fish at the pond to raise Reach.
2. Cast from the dock: a timing meter sets the depth, and depth decides which of the 8 ocean regions you fish.
3. Dive: the hook sinks (hold S to sink faster); steer it into a real ocean animal. The one you hook is the one you get.
4. The egg lands in front of you and ranks up once per quality tier, one big animation each (never after the hatch). Only then it bursts and shows the animal.
5. You teleport home carrying the animal and place it in your tank yourself.
6. Animals in the tank earn coins.

**Spending:** coins buy rods, reel, pond training and income (Upgrades stall) and tank slots (yellow Expand stand in front of your tank, start 3, at most 14, prices in `Economy.upgrades.pens`). Robux charms give permanent luck.

**Progression and collection:**
- Index: every animal in 3 variants (Normal, Shiny, Prismatic). New entries give no luck by themselves.
- Milestones: every 5 unique discoveries, forever (`Economy.milestones`). Each gives +1% luck, claimed by hand in Rewards; some add coins, titles or decorations.
- Economy (v3.0): every shown number is built from 5s and 10s (`Formulas.niceRound`: 15K, 20K, 250K); only % increases may break that. Region 5 at about 10 min, last region about 52 min, last rod about 2.4 h (simulated); players start at 0 m, first milestone 50 m; pond Reach 1 m/s at start, then multiples of 5, 250 m/s with the last rod, +20% per Pond Training level; region depths 0 / 250 / 500 / 1,000 / 2,500 / 10,000 / 25,000 / 50,000 m (the user's list, do not change); income = rarity (Common 5 .. Mythic 100, Secret 200) x region (1 / 2 / 5 / 15 / 50 / 150 / 500 / 2000); variant x1 / x3 / x10; 17 rods, 4 new ones in the first 10 min; 14 tank slots at most; the next upgrade is never much more than 10 min away before the last region.
- 8 ocean regions (Coral Cove to The Forgotten Deep), 8 animals each (64).
- Animals are tied to rarity: 2 Common, then one each of Uncommon through Mythic, and 1 Secret (tiny chance, huge income).

Design: `docs/GAME_DESIGN.md`. What is next: `TASKS.md`. User goal: a playable demo they test in Studio.

## Layout
- `src/shared` -> ReplicatedStorage.Shared:
  - `Config/`: all tunables, pure tables;
  - `Util/`: pure logic (Genetics, Formulas);
  - `Game/`: AnimalStats and Progress, shared server/client derived numbers;
  - `Visual/AnimalBuilder`;
  - `Remotes.luau`.
- `src/server` -> ServerScriptService.Server:
  - `init.server.luau` (boot order);
  - `Services/`;
  - `Data/` (Template, Migrations);
  - `Net.luau`;
  - `Vendor/ProfileStore.luau`.
- `src/client` -> StarterPlayerScripts.Client. Key modules:
  - CastGame (cast), DiveScene (steer), HatchStage (one egg, in the world), Reveal (batch hatch), RevealFx (shared effects);
  - HoldFish (carry and place), AquariumLife (swimming), Hud;
  - panels, Sfx.
- `assets/`: Blender sources. `tools/blender/`: generators. `tests/`: Lune specs. `tools/simulate_economy.luau`.

## Rules
- Server-authoritative: the client sends intents only; the server rolls, prices, owns inventory and checks position (dock, plot).
- New content is a config entry, not code. Prices come from `Util/Formulas.luau` and `Config/Economy.luau`.
- `Config/` and `Util/` stay pure (no Roblox APIs, no requires) so Lune can run them.
- A save shape change appends a step in `src/server/Data/Migrations.luau`, bumps `CURRENT`, adds the Template key and a test.
- Never write defaults over a save that failed to load.
- Every valuable item has a uid (HttpService:GenerateGUID on the server).
- Do not edit `src/server/Vendor/` (ProfileStore, Apache-2.0).
- No paid random items. The game never opens a purchase prompt on its own. The shop is open from the start (user call 2026-12-16).
- Daily streak resets if you miss a day (user call 2026-12-16).
- No fake near-miss animations.
- Commit only when the user asks.

## Commands
- `rokit install` (once), `rojo serve`, `rojo build -o LetsGoFishing.rbxlx`
- `lune run tests/run.luau`, `lune run tools/simulate_economy.luau`
- `stylua src tests tools`, `selene src`
- Blender: `"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python tools/blender/<script>.py`

## Studio MCP playtest
1. Rebuild with rojo.
2. `list_roblox_studios`. The id changes after each close.
3. If a place is open: save, close, then **rebuild again**, because saving overwrites the .rbxlx.
4. `open_place` with the file.
5. `start_stop_play`.

Notes:
- `execute_luau` returns only its first value, so return one string.
- A plugin `require` gets a fresh copy of the module, so live service state can't be read that way.
- Drive the game with Client `PivotTo`, `user_keyboard_input` and `user_mouse_input`.

## Rabbit crew (agents in `.claude/agents/`)
Run the lead as the main agent: `claude --agent bigwabbit`. Subagents can't start subagents, so bigwabbit must be the main thread to dispatch the rabbits.

| Agent | Role | Owns |
|---|---|---|
| bigwabbit | Lead: splits work, sets contracts (remote names, data shapes), dispatches, merges, records lessons | the plan, CLAUDE.md lessons |
| function-rabbit | Gameplay code | server services, remotes, saves and migrations, Util/Game, tests |
| art-rabbit | 3D look | WorldService builds, Visual/ (AnimalBuilder, Decorations), Species `look`, AquariumLife, Blender |
| ui-rabbit | Screens and game feel | client UI, HUD, panels, dive and reveal animation, Sfx |
| flow-rabbit | Player loop and playtests | Objective, WorldHints, CastGame flow, HoldFish, Studio MCP runs |
| design-rabbit | Balance, content, docs | Config/ (except art parts), economy sim, README, TASKS, docs/ |
| qa-rabbit | Review and gate (read-mostly) | finds bugs and exploits; runs stylua, selene, tests, build |
| mobile-rabbit | Phone and accessibility pass | touch targets, safe areas, scaling, thumb reach, input glyphs (client UI files bigwabbit assigns) |
| baby-rabbit (many) | Junior helpers for direct development: one small scoped task each (a function, config entry, doc section, test). Dispatched by bigwabbit or any rabbit's plan | only the files their task names |

Rules: one owner per file at a time. Contracts are decided before parallel work. qa-rabbit gates before "done".

## Lessons (append one line per real lesson; delete wrong ones)
- Studio terrain: `FillBlock` center y −6 with size 8 gives a surface at about y = 0. Center −4 covered the plot floors.
- Two UIScale on one GuiObject conflict. `Ui.pop()` already adds one to every button and tile.
- `action_swim.mp3` sounds like water. The user hated it on panel open.
- The context-mode hook cuts tool output over ~5 KB. Read files in ~70-line chunks.
- A Luau interpolation of a multi-return like `{s:gsub(...)}` needs parentheses: `{(s:gsub(...))}`.

- If the 3D world and ViewportFrames go white in Studio captures but the UI still draws, Studio is covered by another window. Bring it to the front; it is not a game bug.
- `Progress.revealSeconds` drives the hatch length on server and client. Change `Economy.reveal` and both follow.

- A save version bump also changes `schemaVersion` in `Data/Template.luau`, or new players run through old migrations.

## Docs to keep in sync
README.md, TASKS.md, docs/{GAME_DESIGN,ARCHITECTURE,ECONOMY,RETENTION,MONETIZATION,ROADMAP,TESTING,CHANGELOG}.md
