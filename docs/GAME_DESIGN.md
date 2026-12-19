# Game Design

v2 "ocean aquarium" (2026-12-16). Brief: `docs/SPEC_v2_OCEAN_AQUARIUM.md`. Splicing was dropped on 2026-12-15, and eggs and hybrids went with v2.

## Pitch
Fish real ocean animals from the dock, carry each catch home, place it in your own aquarium, and earn coins from it.
The deeper your hook can reach, the rarer the region and the animals.

## Genre reference (2026-12-15)
User asked to model the loop on the "range" collector genre (e.g. Snipe For Animals: train range, buy better gear for luck, areas open by range, pen income). We take the loop conventions only. Names, regions, numbers, art and UI are our own.

## Core loop
1. **Train Reach** AFK at the fishing pond: every second adds `rod.train` metres (1 m/s with the starting rod, 60 m/s with the last). Reach = max cast depth and unlocks regions.
2. **Cast** from the dock: a timing meter bounces (1.2 s period). Stop it: depth = reach x (0.7..1 by meter value); the grade multiplies luck and shine chance (PERFECT x2, GREAT x1.5, GOOD x1.2, OK x1).
3. **Dive**: the hook sinks on its own (hold S / Down / on-screen button to sink faster). Steer it into one of 8 swimmers. Each is a full server roll of the region at your luck; the one you hook is the one you get. No catch = nothing.
4. **Catch reveal**: the egg slams down in the world, cracks and climbs one step per quality tier, so rarer animals take longer. Silhouettes flip past, then the animal gains its color and its name fills in. Odds show as "1 in X".
5. **Carry and place**: you teleport to your aquarium holding the animal and place it at a floor spot (ring: green = valid). Full tank: swap out your weakest animal, store the catch, or buy a slot. Nothing is deleted.
6. Placed animals earn coins per second, also offline (25%, 8 h cap). Extra animals can be sold (60 s of income).
7. Spend coins on **rods** (luck + training speed), reel, income, **tank slots** (Expand stand, start 3), **water colors** (more coins) and **plants** (more luck), and potions. Robux: see MONETIZATION.md.
8. **Collect**: the Index, milestones, achievements, quests (4 daily and 4 weekly picked from larger pools, a 7-day daily reward week that resets on a missed day). Completing a region (every Normal non-Secret animal) gives +2% coins forever, +3% more once its Secret is found.

## Regions
| Region | Reach | Secret chance |
|---|---|---|
| Coral Cove | 0 m | 0.01% |
| Kelpwood Forest | 250 m | 0.01% |
| Sapphire Reef | 500 m | 0.01% |
| Sunken Shipwreck | 1,000 m | 0.01% |
| Twilight Waters | 2,500 m | 0.01% |
| Midnight Trench | 10,000 m | 0.01% |
| Abyssal Kingdom | 25,000 m | 0.01% |
| The Forgotten Deep | 50,000 m | 0.01% |

8 animals per region, 64 total: 2 Common, then one each Uncommon, Rare, Epic, Legendary, Mythic, and 1 Secret. A catch rolls a rarity (weights per region, luck boosts Rare and up), then a species of that rarity. Base income = rarity base x region multiplier, always whole coins/s (`Economy.income`). Rarity base: Common 1 (the second Common 3), Uncommon 7, Rare 12, Epic 20, Legendary 30, Mythic 50, Secret 100, so a Prismatic (x10) Mythic earns 500/s in Coral Cove and a Shiny (x3) Common 3/s. Region multipliers 1 / 3 / 10 / 35 / 120 / 400 / 1400 / 5000. Even a region's Secret is out-earned 3-4 regions deeper, so old catches get replaced.
New regions or animals are entries in `Config/Eggs.luau` and `Config/Species.luau`. Animals are built from Roblox primitives by `Visual/AnimalBuilder` (a `look` per species).

## Collection
- Income per region climbs by rarity: Coral Cove Common 5 and 10, Uncommon 15, Rare 25, Epic 40, Legendary 60, Mythic 100, Secret 200 coins/s; deeper regions multiply it (x2, x5, x15 ... x2000).
- Every animal has 3 variants: Normal, Shiny (1 in 100, x3 income), Prismatic (1 in 1000, x10 income; a Coral Cove Prismatic Mythic earns 500/s). Chances are multiplied by the cast grade.
- Index = every species x variant (192 entries). New entries give no luck by themselves; every 5 of them is a milestone.
- Milestones: one every 5 unique discoveries, forever. Each gives +1% permanent luck, claimed by hand in the Rewards panel; some also give coins, a title, a decoration or a hook skin.
- Achievements are lifetime goals (catches, shinies, secrets, income, upgrades, every animal in a region, all 64). Rewards: coins, luck, titles, decorations.
- Region decorations unlock by finishing a region and show in your aquarium.
- Mutation (5 + None) and size (5) stay as extra income multipliers. No progression gate needs them.
- Pity (visible): Epic+ by catch 60, Legendary+ by catch 500. First catch is Uncommon+.

## Pacing
Target: the first half of the game (region 5) takes about 1 hour, and the main loop is done by about hour 3. Times after the first minute are medians from the economy sim (see ECONOMY.md).

| Time | Beat |
|---|---|
| 0:00 | Spawn at hub; objective: go to the dock |
| 0:15 | First cast and dive |
| 0:30 | Catch (Uncommon+), carry it home, place it, coins tick |
| 0:25 | First buy (reel 25, then Bamboo Rod 100); a buy every few minutes or less for the first hour |
| ~1 min | 50 m of Reach, the first milestone (players start at 0 m, 1 m/s) |
| ~2-5 min | Kelpwood Forest (250 m), Sapphire Reef (500 m), Sunken Shipwreck (1,000 m) |
| ~5-9 min | First plants and first water color; 4th tank slot |
| ~10 min | Twilight Waters (2,500 m); 4 new rods bought |
| ~22 min | Midnight Trench (10,000 m); 5 tank slots |
| ~37 min | Abyssal Kingdom (25,000 m) |
| ~52 min | The Forgotten Deep (50,000 m) |
| ~1.7 h | Last water color |
| ~2.4 h | Trident Rod (6.5B), the last rod |
| ~2.6 h | 14th and last tank slot |
| After that | Finish the Index and raise income |

## Out of scope
Trading, rebirth, traits, weather, bosses.
