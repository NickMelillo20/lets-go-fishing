# Game Design

Pivot 2026-12-15: splicing dropped (user call). Core is now egg fishing.

## Pitch
Cast from the dock, reel up eggs from the deep, hatch ridiculous animals, fill your zoo with earners.
The deeper your line reaches, the better and luckier the eggs.

## Genre reference (2026-12-15)
User asked to model the loop on the "range" collector genre (e.g. Snipe For Animals: snipe from as far as you
can, train range on dummies, buy better guns for luck, areas open by range, pen income). We take the loop
conventions only. Names, zones, numbers, art and UI are our own. Not copied: area/trail names, thresholds,
animal roster, timed golden events, Robux egg odds.

## Core loop
1. **Train Reach** AFK at the fishing pond (your character auto-fishes): every second adds `rod.train x 0.5` metres. Reach = max cast depth.
2. **Cast** from the dock: E walks you to the dock end and swings the camera over the lake; a timing meter bounces
   (1.2 s period). Stop it: depth = reach x (0.7..1 by meter value) and the grade multiplies luck and shine chance
   (PERFECT x2, GREAT x1.5, GOOD x1.2, OK x1). Rod swing, bobber flight, splash, then an underwater dive: the player steers the lure into one of 8 swimmers from the egg's pool, each
   tagged with a rarity tier whose luck mult (Common x1 to Mythic x4.5) applies to this egg; no catch = x1
   and the egg **hatches at once**: the reveal climbs rarity tiers until it lands on the rolled rarity.
   Shine is rolled on every hatch: Shiny 1/40 (x3 income), Prismatic 1/1000 (x10), both x grade.
3. The deepest egg zone reached is the egg you get. Deeper inside a zone = up to 2x luck; the rod multiplies luck.
4. **Hatch** eggs (1 or batch of 10). Reveal shows the real odds of that exact roll ("1 in X").
5. Best animals fill pens automatically and earn coins/s, also offline (50%, 8 h cap). **Sell** the rest (60 s of income).
6. Spend coins on **rods** (luck + training speed), Fast Reel, Extra Pen, Zoo Marketing, and potions (10 min 2x luck
   or 2x coins, priced from income). Robux boosts/bundles: see MONETIZATION.md.
8. **Quests**: 3 daily quests (cast 25, hatch 3 Rare+, train 3 min) and a 7-day login streak that resets on a missed day.
7. Collect every species of a zone: +10% coins per completed zone.

## Egg zones (demo)
| Egg (id) | Reach | Secret chance | Species base income |
|---|---|---|---|
| Tide Pool (GrassEgg) | 0 m | 0.05% | 1-20 |
| Lagoon (MurkyEgg) | 50 m | 0.05% | 4-70 |
| Coral Reef (ReefEgg) | 600 m | 0.1% | 25-450 |
| Kelp Forest (KelpEgg) | 6K m | 0.15% | 150-2.5K |
| Midnight Zone (AbyssEgg) | 60K m | 0.25% | 1K-16K |
| Abyssal Trench (TrenchEgg) | 600K m | 0.4% | 6K-100K |

8 species per zone, 48 total: 2 Common, one each Uncommon..Mythic, 1 Secret. The hatch rolls a rarity, then
a species of that rarity (Config/Species `rarity`). Heads/bodies mix Cow/Chicken/Pig parts with one of 6 fish types.
After a catch you carry the fish home and place it in your tank (PLACE / E inside the tank).
Shinies/Prismatics: no income bonus; first of each species = Index entry + 3% / 15% luck forever.
Milestones: every 5 fish to 20, then every 10: coins + 2% luck forever.
New zones = entry in `Config/Eggs.luau` + species in `Config/Species.luau`.

## Collectible dimensions
- Rarity: 7 tiers, weights per egg, shown as % and 1-in-X at the egg's luck.
- Mutation: one per animal, 5 + None. Size: one per animal, 5.
- Stacking: rarity x mutation x size. No progression gate needs a mutation or size.
- Pity (visible): Epic+ by hatch 60, Legendary+ by hatch 500. First hatch is Uncommon+.

## First minutes
| Time | Beat |
|---|---|
| 0:00 | Spawn at hub; objective: go to the fishing dock |
| 0:15 | First cast (Grass Egg) |
| 0:30 | Hatch it: guaranteed Uncommon+, goes in a pen, coins tick |
| 0:45 | Train to 50 m: Murky Eggs |
| ~5:00 | Bamboo/Fiberglass rod, Reef Eggs |
| ~20:00 | Kelp Eggs |
| ~1:00:00 | Abyss Eggs; Trench ~3 h |

## Out of demo
Trading, rebirth, traits, weather, bosses, deeper zones, quests, settings panel.

## Theme (2026-12-16)
Every species is a farm-animal x fish hybrid (`Config/FishTypes`: tail + fins replace legs, name "<species> <fish>").
Plots are walk-in aquarium tanks; fish swim loops client-side (AquariumLife). Ground is smooth terrain grass.
