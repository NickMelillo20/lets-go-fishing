# Game Design

v2 "ocean aquarium" (2026-12-16). Brief: `docs/SPEC_v2_OCEAN_AQUARIUM.md`. Splicing was dropped on 2026-12-15, and eggs and hybrids went with v2.

## Pitch
Fish real ocean animals from the dock, carry each catch home, place it in your own aquarium, and earn coins from it.
The deeper your hook can reach, the rarer the region and the animals.

## Genre reference (2026-12-15)
User asked to model the loop on the "range" collector genre (e.g. Snipe For Animals: train range, buy better gear for luck, areas open by range, pen income). We take the loop conventions only. Names, regions, numbers, art and UI are our own.

## Core loop
1. **Train Reach** AFK at the fishing pond: every second adds `rod.train x 0.03` metres. Reach = max cast depth and unlocks regions.
2. **Cast** from the dock: a timing meter bounces (1.2 s period). Stop it: depth = reach x (0.7..1 by meter value); the grade multiplies luck and shine chance (PERFECT x2, GREAT x1.5, GOOD x1.2, OK x1).
3. **Dive**: the hook sinks on its own (hold S / Down / on-screen button to sink faster). Steer it into one of 8 swimmers. Each is a full server roll of the region at your luck; the one you hook is the one you get. No catch = nothing.
4. **Catch reveal**: rarity-specific animation, sound and particles. Odds show as "1 in X".
5. **Carry and place**: you teleport to your aquarium holding the animal and place it at a floor spot (ring: green = valid). Full tank: swap out your weakest animal, store the catch, or buy a slot. Nothing is deleted.
6. Placed animals earn coins per second, also offline (50%, 8 h cap). Extra animals can be sold (60 s of income).
7. Spend coins on **rods** (luck + training speed), reel, income, **tank slots** (Expand stand, start 3), **water colors** (more coins) and **plants** (more luck), and potions. Robux: see MONETIZATION.md.
8. **Collect**: the Index, milestones, achievements, quests (4 daily and 4 weekly picked from larger pools, 7-day login streak that resets on a missed day). Completing a region (every Normal non-Secret animal) gives +2% coins forever, +3% more once its Secret is found.

## Regions
| Region | Reach | Secret chance |
|---|---|---|
| Coral Cove | 0 m | 0.01% |
| Kelpwood Forest | 50 m | 0.01% |
| Sapphire Reef | 300 m | 0.01% |
| Sunken Shipwreck | 2K m | 0.01% |
| Twilight Waters | 12K m | 0.01% |
| Midnight Trench | 80K m | 0.01% |
| Abyssal Kingdom | 500K m | 0.01% |
| The Forgotten Deep | 3M m | 0.01% |

8 animals per region, 64 total: 2 Common, then one each Uncommon, Rare, Epic, Legendary, Mythic, and 1 Secret. A catch rolls a rarity (weights per region, luck boosts Rare and up), then a species of that rarity. Base income runs from 1 to 15.6M coins/s: inside a region Common 1 / 1.5 up to Secret 200, and each region pays x5. Even a region's Secret is out-earned 3-4 regions deeper, so old catches get replaced.
New regions or animals are entries in `Config/Eggs.luau` and `Config/Species.luau`. Animals are built from Roblox primitives by `Visual/AnimalBuilder` (a `look` per species).

## Collection
- Every animal has 3 variants: Normal, Shiny (1 in 100, x3 income), Prismatic (1 in 1000, x10 income). Chances are multiplied by the cast grade.
- Index = every species x variant (192 entries). Each new entry gives permanent luck: Normal +0.25%, Shiny +0.75%, Prismatic +2%.
- Milestones count unique discoveries: 5, 10, 15, 20, then every 10. You claim each one by hand in the Rewards panel for coins, luck, a title, a decoration or a hook skin.
- Achievements are lifetime goals (catches, shinies, secrets, income, upgrades, every animal in a region, all 64). Rewards: coins, luck, titles, decorations.
- Region decorations unlock by finishing a region and show in your aquarium.
- Mutation (5 + None) and size (5) stay as extra income multipliers. No progression gate needs them.
- Pity (visible): Epic+ by catch 60, Legendary+ by catch 500. First catch is Uncommon+.

## First minutes
| Time | Beat |
|---|---|
| 0:00 | Spawn at hub; objective: go to the dock |
| 0:15 | First cast and dive |
| 0:30 | Catch (Uncommon+), carry it home, place it, coins tick |
| ~5 min | Kelpwood Forest (50 m), better rod |
| ~1 h | Twilight Waters |
| ~10 h | The Forgotten Deep (sim, see ECONOMY.md) |

## Out of scope
Trading, rebirth, traits, weather, bosses.
