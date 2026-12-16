# Roadmap

Solo estimates, ~12-14 weeks to soft launch.

| Phase | Weeks | Scope |
|---|---|---|
| 0 Planning | 1 | Design docs, economy sim |
| 1 Foundation | 1 | Rojo, data, networking |
| 2 Core gameplay | 3 | Spawn, capture, splice, inventory, 3 test species. Art go/no-go |
| 3 Progression | 2 | Plots, income, upgrades, 3 biomes, index |
| 4 Retention | 2 | FTUE, quests, offline income, analytics, balance |
| 5 Polish | 2-3 | UI, VFX, audio, mobile + controller, accessibility |
| 6 Launch | 1-2 | Shop, security + data + perf tests, publish, soft launch |

## Phase 1: Foundation
- Objective: a place that boots, loads/saves player data safely, syncs it to the client.
- Files: `default.project.json`, `src/server/{init.server,Net}.luau`, `src/server/Services/DataService.luau`, `src/server/Data/*`, `src/shared/**`, `src/client/*`, `tests/*`.
- Dependencies: Rokit toolchain, ProfileStore (vendored).
- Acceptance: tests pass; Studio Play prints `[Client] data synced`; coins persist across rejoin (set via command bar).
- Risks: DataStore access disabled in Studio; Rojo version mismatch with plugin.
- Done: acceptance met, committed, docs updated.

## Phase 2: Core gameplay
- Objective: catch 3 species, splice them, see a hybrid with correct parts and rarity reveal.
- Acceptance: 100 splices in Studio match the displayed odds within noise; exploit remotes rejected (see TESTING.md).
- Risks: modular part art looks broken (go/no-go at week 1 of phase).

## Post-launch (90 days)
| Week | Content |
|---|---|
| 1-2 | Bug fixes, economy rebalance from analytics |
| 3 | +5 species |
| 5 | Biome 4: Candy World + pod |
| 7 | Weather (mutation storms) |
| 9 | Trading: double confirm, item locks, transaction log, policy gates |
| 11 | Rebirth + pod tier 2 |
| 13 | First seasonal event (2-week window, rerun planned) |
