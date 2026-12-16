# Splice Zoo: Claude working notes

Roblox aquarium simulator. The working title "Splice Zoo" stuck from the old splicing concept.

**Core loop:**
1. AFK-fish at the pond to raise Reach.
2. Cast from the dock: a timing meter sets the depth, and depth decides which egg zone you hit.
3. Dive: steer the lure into a glowing hybrid fish. Its tier gives a luck multiplier.
4. The egg reveal climbs through the rarities.
5. You teleport home carrying the fish and place it in your tank yourself.
6. Fish in the tank earn coins.

**Spending:** coins buy rods, reel and ads (Upgrades stall) and tank slots (yellow Expand stand in front of your tank, exponential price). Robux charms give permanent luck.

**Progression and collection:**
- Fish milestones: every 5 fish up to 20, then every 10. Each pays coins and +2% luck forever.
- Shiny/Prismatic catches go in the Index and give permanent luck, not coins.
- 6 ocean zones (Tide Pool to Abyssal Trench), 8 species each.
- Species are tied to rarity: 2 Common, then one each of Uncommon through Mythic, and 1 Secret (tiny chance, huge income).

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
  - CastGame (cast), DiveScene (steer), Reveal (hatch);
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
- `rokit install` (once), `rojo serve`, `rojo build -o SpliceZoo.rbxlx`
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
| art-rabbit | 3D look | WorldService builds, Visual/, SpeciesParts, FishTypes, AquariumLife, Blender |
| ui-rabbit | Screens and game feel | client UI, HUD, panels, dive and reveal animation, Sfx |
| flow-rabbit | Player loop and playtests | Objective, WorldHints, CastGame flow, HoldFish, Studio MCP runs |
| design-rabbit | Balance, content, docs | Config/ (except art parts), economy sim, README, TASKS, docs/ |
| qa-rabbit | Review and gate (read-mostly) | finds bugs and exploits; runs stylua, selene, tests, build |

Rules: one owner per file at a time. Contracts are decided before parallel work. qa-rabbit gates before "done".

## Lessons (append one line per real lesson; delete wrong ones)
- Studio terrain: `FillBlock` center y −6 with size 8 gives a surface at about y = 0. Center −4 covered the plot floors.
- Two UIScale on one GuiObject conflict. `Ui.pop()` already adds one to every button and tile.
- `action_swim.mp3` sounds like water. The user hated it on panel open.
- The context-mode hook cuts tool output over ~5 KB. Read files in ~70-line chunks.
- A Luau interpolation of a multi-return like `{s:gsub(...)}` needs parentheses: `{(s:gsub(...))}`.

## Docs to keep in sync
README.md, TASKS.md, docs/{GAME_DESIGN,ARCHITECTURE,ECONOMY,RETENTION,MONETIZATION,ROADMAP,TESTING,CHANGELOG}.md
