# Game Design

## Pitch
Fish real ocean animals from the dock, carry each catch home, place it in your own aquarium, and earn coins from it.
The deeper your hook can reach, the rarer the region and the animals.

## Genre reference
User asked to model the loop on the "range" collector genre (e.g. Snipe For Animals: train range, buy better gear for luck, areas open by range, pen income). We take the loop conventions only. Names, regions, numbers, art and UI are our own.

## Core loop
1. **Train Reach** AFK at the fishing pond: every second adds the pond's Reach (1 m/s at the start, 15,000 m/s at pond level 15). Rods give no Reach. A sign by the pond (next to the path to the dock) buys the next pond level (`BuyUpgrade 'train'`, 16 levels, `Economy.pond`). Reach = max cast depth and unlocks regions.
2. **Cast** from the dock: a timing meter bounces (1.2 s period). The grade multiplies luck and shine chance of every fish of that cast (PERFECT x2, GREAT x1.5, GOOD x1.2, OK x1). The rod swings, the bobber splashes and the hook sinks past the older regions down to yours. The first cast in a new region plays a longer dive with a "NEW ZONE!" banner.
3. **Pick a fish**: the hook hangs in a still view of one region and glides after your pointer. Fish swim in from the left and right and out the other side, with no timer. Tap or click one: the hook shoots to it and the line pulls it up. Each is a full server roll at your luck and the one you tap is the one you get. Starter boost: until a new player has caught a Mythic or Secret, after their first dive about 35% of the swimmers are a real Mythic+ roll (`Util/Starter`); the player still chooses, and after that first Mythic+ catch the odds are normal. W / S (D-pad on touch and gamepad, never the mouse) moves up and down between regions; hold to keep going; S at the bottom shows the next locked region. STOP leaves. A free item lies on the floor of the fishing lake, back left corner: swim down and walk over it, back every hour: 2x luck, coins or Reach for 10 min, Reach, coins, or an egg from your best region that is at least Shiny.
4. **Catch reveal**: the egg bursts out of the ground with its odds over it, starting higher for a rarer fish. Its tag climbs first (GOOD, GREAT, SUPER, AMAZING, UNREAL, INSANE, GODLY; every fish has one) and stops on the one it really has. Each tag has its own color and no color shows twice. Shiny or better, a mutation and a size that is not Normal pop as extras, then it hatches: the egg trembles and swells, pops, gets larger, the word slams in and the number counts up, ending on the real odds. So rarer animals take longer. For a Legendary or rarer the lights go down for two heartbeats. Then it shakes itself open and the caught fish jumps out in full color while its name types itself. The rarity is not announced, because the player picked the fish. If the catch is excess (a weaker copy of a species and variant you already have, or worse than every fish in a full tank), a KEEP / SELL row replaces "tap to continue" and the stage waits for the choice: SELL pays the fish's sell price and leaves you on the dock, ready to cast again.
5. **Carry and place**: you teleport to your aquarium holding the animal and place it at a floor spot (ring: green = valid). Full tank: swap out your weakest animal, store the catch, or buy a slot. Nothing is deleted unless you sell it. In the tank a fish shows its size tag: Tiny ones are small and darty, a Gigantic one is about 4x a Normal one, glides slowly and its back rises out of the water (`Config/Sizes` `tank`, `swim`, `breach`; looks only).
6. Placed animals earn coins per second, also offline (25%, 8 h cap).
7. Spend coins on **rods** (luck; equip any rod you own at the Rod Shop; shown luck x1 to x500, real odds unchanged), the **pond** (Reach per second), fishing hook (more fish + a new hook color), income, **tank slots** (Expand stand, start 3), **water colors** (more coins) and **plants** (more luck). Potions cost Robux. Robux: see MONETIZATION.md.
   **Sell** fish you do not need: a fish sells for 1.5 s of its own income (`Economy.sell`), so keeping always beats selling; it is pocket change for a fish with no room. Tank fish are never sold in bulk. Sell one fish from the hatch (SELL) or from My Fish (SELL on each bag fish; a fish that is not extra asks "SURE?" first). Sell all extras with SELL n EXTRA in My Fish or at the sell stand on the plaza right of spawn; a "SOLD n FISH" card counts the coins up. Extra (`Formulas.sellAll`) = a bag fish when the tank has at least one fish, it earns less than the weakest tank fish, and the tank is full or a better copy of the same species and variant exists. A gold pill on the My Fish button shows how many there are.
8. **Collect**: the Index, milestones, achievements, quests (4 daily and 4 weekly picked from larger pools, a 7-day daily reward week that resets on a missed day). Completing a region (every Normal non-Secret animal) gives +2% coins forever, +3% more once its Secret is found, plus flat Reach: 500 m for the region and 1,000 m for its Secret.
9. **Flat Reach from play**: quests, achievements, milestones, playtime gifts and region completion add metres of Reach at once (`reach = <m>` on any reward), so playing, not only AFK, moves you deeper. About a third of the Reach to region 8 comes from rewards. Amounts: ECONOMY.md.

## Regions
| Region | Reach | Secret chance |
|---|---|---|
| Coral Cove | 0 m | 0.1% |
| Kelpwood Forest | 250 m | 0.1% |
| Sapphire Reef | 1,000 m | 0.1% |
| Sunken Shipwreck | 2,500 m | 0.1% |
| Twilight Waters | 10,000 m | 0.1% |
| Midnight Trench | 25,000 m | 0.1% |
| Abyssal Kingdom | 50,000 m | 0.1% |
| The Forgotten Deep | 100,000 m | 0.1% |
| Magma Rift (fire) | 250,000 m | 0.1% |
| Glacier Depths (ice) | 500,000 m | 0.1% |
| Lost Atlantis (Greek myth) | 1,000,000 m | 0.1% |
| Boneyard Abyss (skeletons) | 2,500,000 m | 0.1% |
| Dragon Trench (dragons) | 5,000,000 m | 0.1% |
| Thunder Fjord (Norse myth) | 10,000,000 m | 0.1% |
| Starfall Rift (stars) | 25,000,000 m | 0.1% |
| The Dreaming Void (eldritch) | 50,000,000 m | 0.1% |

Regions 1-8 are the user's depths. Regions 9-16 go x2 to x2.5 deeper each, built from 5s and 10s (roster v5, 2026-12-20).
Theme arc (from the top Roblox catch and pet sims: familiar animals first, exotic next, myths last): sea animals plus farm animals with fins (Piggyfin, Moofish, Cluckfish, Moo Shark), pets, pirates, night and exotic animals, fossils at 100,000 m, then one myth per region below. Each deep region has a cute callback Common (Cinder Hog, Bone Piggy, Void Piglet). The full list with body plans and colors is the roster (side-session notes `roster.md`); `Config/Species.luau` notes each animal's body plan next to its placeholder look.

8 animals per region, 128 total: 2 Common, then one each Uncommon, Rare, Epic, Legendary, Mythic, and 1 Secret. A catch rolls a rarity (weights per region, luck boosts Rare and up), then a species of that rarity. Base income is set per animal (`baseIncome` in `Config/Species.luau`, table in ECONOMY.md): Coral Cove 2 to 100 coins/s, The Forgotten Deep 15,000 to 300,000, The Dreaming Void 150M to 3B. A region's Secret is out-earned 3 to 4 regions deeper, so old catches get replaced.
New regions or animals are entries in `Config/Eggs.luau` and `Config/Species.luau`. Animals are built from Roblox primitives by `Visual/AnimalBuilder` (a `look` per species).

## Collection
- Income climbs by rarity inside a region: Coral Cove Common 2 and 3, Uncommon 5, Rare 15, Epic 20, Legendary 30, Mythic 45, Secret 100 coins/s.
- Every animal has 3 variants: Normal, Shiny (1 in 100, x3 income), Prismatic (1 in 1000, x10 income; a Coral Cove Prismatic Mythic earns 450/s). Chances are multiplied by the cast grade.
- Index = every species x variant (384 entries). New entries give no luck by themselves; every 5 of them is a milestone.
- Milestones: one every 5 unique discoveries, forever. Each gives +1% permanent luck, claimed by hand in the Rewards panel; some also give coins, a title, a decoration or a hook skin.
- Achievements are lifetime goals (catches, shinies, secrets, income, upgrades, every animal in a region, all 128). Rewards: coins, luck, titles, decorations.
- Region decorations unlock by finishing a region and show in your aquarium.
- Mutation (5 + None) and size (5) stay as extra income multipliers. No progression gate needs them.
- Pity (visible): Epic+ by catch 60, Legendary+ by catch 500. First catch is Uncommon+.

## Pacing
Target (user, 2026-12-20): nothing to wait for before minute 30 (something to buy every 30-90 s), then upgrades take a little longer each time. Region 16 at about 8 h. Pacing v5: region 8 is now at about 50 min (the user's cheap pond opens regions sooner; v4 had 1 h 44), region 12 at about 3 h 40. Times after the first minute are medians of the economy sim, seeds 1-3 (see ECONOMY.md).
Pacing v6 (2026-12-21): waits between affordable buys, sim worst of seeds 1-3: min 1-10 about 1.5 min, 10-30 about 1-2 min, 30-60 about 3-4 min, 60-120 about 7-8 min; region 8 at about 55 min, region 12 at 3.5 h, region 16 at 7.8 h.

| Time | Beat |
|---|---|
| 0:00 | Spawn at hub; objective: go to the dock |
| 0:15 | First cast and dive |
| 0:30 | Catch (Uncommon+), carry it home, place it, coins tick |
| 0:25 | First buys: Fishing Hook 25, income levels from 500 (the user's list), Bamboo Rod 100 (paid by the first quest), first pond level 500, first plants 1K |
| ~1-3 min | Pond levels 1-4 (500, 1K, 10K, 50K); Kelpwood Forest (250 m), Sapphire Reef (1,000 m); first water color and tank slot (1K) |
| ~4-8 min | Sunken Shipwreck (2,500 m), Twilight Waters (10,000 m) |
| ~18 min | Midnight Trench (25,000 m) |
| ~26 min | Abyssal Kingdom (50,000 m); the cheap ladder runs out around minute 22, waits grow to 2-4 min |
| ~50 min | The Forgotten Deep (100,000 m) |
| ~1 h 40 | Magma Rift (250,000 m) |
| ~2 h 10 | Glacier Depths (500,000 m) |
| ~2 h 45 | Lost Atlantis (1M m) |
| ~3 h 40 | Boneyard Abyss (2.5M m) |
| ~4 h 20 | Dragon Trench (5M m) |
| ~5 h | Thunder Fjord (10M m) |
| ~6 h 20 | Starfall Rift (25M m) |
| ~8 h 15 | The Dreaming Void (50M m) |
| After that | Finish the Index and raise income |

Region times: sim median of seeds 1-3, pacing v5 (2026-12-20).

## Out of scope
Trading, rebirth, traits, weather, bosses.
