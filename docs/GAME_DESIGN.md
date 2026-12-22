# Game Design

## Pitch
Fish real ocean animals from the dock, carry each catch home, place it in your own aquarium, and earn coins from it.
The deeper your hook can reach, the rarer the region and the animals.

## Genre reference
User asked to model the loop on the "range" collector genre (e.g. Snipe For Animals: train range, buy better gear for luck, areas open by range, pen income). We take the loop conventions only. Names, regions, numbers, art and UI are our own.

## Core loop
1. **Train Reach** AFK at the fishing pond: every second adds the pond's Reach (1 m/s at the start, 15,000 m/s at pond level 15). Rods give no Reach. A sign by the pond (next to the path to the dock) buys the next pond level (`BuyUpgrade 'train'`, 16 levels, `Economy.pond`). Reach = max cast depth and unlocks regions.
2. **Cast** from the dock: a timing meter bounces (1.2 s period). The grade multiplies luck and shine chance of every fish of that cast (PERFECT x2, GREAT x1.5, GOOD x1.2, OK x1). The rod swings, the bobber splashes and the hook sinks past the older regions down to yours. The first cast in a new region plays a longer dive with a "NEW ZONE!" banner.
3. **Pick a fish**: the hook hangs in a still view of one region and glides after your pointer. Fish swim in from the left and right and out the other side, with no timer. Tap or click one: the hook shoots to it and the line pulls it up. Each is a full server roll at your luck and the one you tap is the one you get. Starter boost: until a new player has caught an Epic or better, after their first dive about 35% of the swimmers are a real Epic+ roll (`Util/Starter`); the player still chooses, and after that first Mythic+ catch the odds are normal. W / S (D-pad on touch and gamepad, never the mouse) moves up and down between regions; hold to keep going; S at the bottom shows the next locked region. STOP leaves. A free item lies on the floor of the fishing lake, back left corner: swim down and walk over it, back every hour: 2x luck, coins or Reach for 10 min, Reach, coins, or an egg from your best region that is at least Shiny.
4. **Catch reveal**: the egg bursts out of the ground with its odds over it, starting higher for a rarer fish. Its tag climbs first (GOOD, GREAT, SUPER, AMAZING, UNREAL, INSANE, GODLY; every fish has one) and stops on the one it really has. Each tag has its own color and no color shows twice. Shiny or better, a mutation and a size that is not Normal pop as extras, then it hatches: the egg trembles and swells, pops, gets larger, the word slams in and the number counts up, ending on the real odds. So rarer animals take longer. For a Legendary or rarer the lights go down for two heartbeats. Then it shakes itself open and the caught fish jumps out in full color while its name types itself. The rarity is not announced, because the player picked the fish. If the catch is excess (a weaker copy of a species and variant you already have, or worse than every fish in a full tank), a KEEP / SELL row replaces "tap to continue" and the stage waits for the choice: SELL pays the fish's sell price and leaves you on the dock, ready to cast again.
5. **Carry and place**: you teleport to your aquarium holding the animal and place it at a floor spot (ring: green = valid). Full tank: swap out your weakest animal, store the catch, or buy a slot. Nothing is deleted unless you sell it. In the tank a fish shows its size tag: Tiny ones are small and darty, a Gigantic one is about 4x a Normal one, glides slowly and its back rises out of the water (`Config/Sizes` `tank`, `swim`, `breach`; looks only).
6. Placed animals earn coins per second, also offline (25%, 8 h cap).
7. Spend coins on **rods** (better lures and rarer fish; equip any rod you own at the Rod Shop), the **pond** (Reach per second), fishing hook (more fish + a new hook color), income, **tank slots** (Expand stand, start 3), **water colors** (more coins) and **plants** (more luck). Potions cost Robux. Robux: see MONETIZATION.md. The **Prismatic Egg** (Robux, 10 per purchase, a paid random item, like the shop lures) is hatched on the dock outside a cast, one after another: each gives a Prismatic animal of your deepest region with x5 income on top, and its real tier odds are on the shop card (`Economy.prismaticEgg`; balance in ECONOMY.md).
   **Sell** fish you do not need: a fish sells for one minute of its own income (`Economy.sell`), so keeping always beats selling; it is pocket change for a fish with no room. Tank fish are never sold in bulk. Sell one fish from the hatch (SELL) or from My Fish (SELL on each bag fish; a fish that is not extra asks "SURE?" first). Sell all extras with SELL n EXTRA in My Fish or at the sell stand on the plaza right of spawn; a "SOLD n FISH" card counts the coins up. Extra (`Formulas.sellAll`) = a bag fish when the tank has at least one fish, it earns less than the weakest tank fish, and the tank is full or a better copy of the same species and variant exists. A gold pill on the My Fish button shows how many there are.
8. **Collect**: the Index, milestones, achievements, quests (4 daily and 4 weekly picked from larger pools, a 7-day daily reward week that resets on a missed day). Completing a region (every Normal non-Secret animal) gives +2% coins forever, +3% more once its Secret is found, plus flat Reach: 500 m for the region and 1,000 m for its Secret.
9. **Flat Reach from play**: quests, achievements, milestones, playtime gifts and region completion add metres of Reach at once (`reach = <m>` on any reward), so playing, not only AFK, moves you deeper. About a third of the Reach to region 8 comes from rewards. Amounts: ECONOMY.md.

### Changes (1.2 test branch, not live)
- **Rods belong to regions.** The rod for your region gives full luck and Reach. Each rod you are behind costs 25%, down to 20% at worst. Nothing is locked.
- **Every catch adds Reach**, more for a rarer fish and a better Hook. Playing at the dock now moves you deeper too, not only the pond.
- **Plants** give Reach as well as much more luck.
- **Luck has no cap.** More luck always means more of a region's best fish, and a rare fish stays rarer than a common one.
- **5 daily and 5 weekly quests.** Reach quests grow with your region. Regions 9-20 have goals for 2, 4 and 6 different animals.

Numbers: `docs/BALANCE_MIDDLE.md`.

## Regions
| Region | Reach | Top tier (share of catches at luck x1) |
|---|---|---|
| Coral Cove | 0 m | Legendary 3% |
| Kelpwood Forest | 250 m | Legendary 4% |
| Sapphire Reef | 1,000 m | Legendary 5% |
| Sunken Shipwreck | 2,500 m | Legendary 7% |
| Twilight Waters | 10,000 m | Mythic 4% |
| Midnight Trench | 25,000 m | Mythic 5% |
| Abyssal Kingdom | 50,000 m | Mythic 6% |
| The Forgotten Deep | 100,000 m | Secret 12% |
| Magma Rift (fire) | 250,000 m | Secret 12% |
| Glacier Depths (ice) | 500,000 m | Secret 12% |
| Lost Atlantis (Greek myth) | 1,000,000 m | Secret 24% |
| Boneyard Abyss (skeletons) | 2,500,000 m | Secret 24% |
| Dragon Trench (dragons) | 5,000,000 m | Secret 24% |
| Thunder Fjord (Norse myth) | 10,000,000 m | Secret 36% |
| Starfall Rift (stars) | 25,000,000 m | Secret 36% |
| The Dreaming Void (eldritch) | 50,000,000 m | Secret 48% |

Regions 1-8 are the user's depths. Regions 9-16 go x2 to x2.5 deeper each, built from 5s and 10s (roster v5, 2026-12-20).
Theme arc (from the top Roblox catch and pet sims: familiar animals first, exotic next, myths last): sea animals plus farm animals with fins (Piggyfin, Moofish, Cluckfish, Moo Shark), pets, pirates, night and exotic animals, fossils at 100,000 m, then one myth per region below. Each deep region has a cute callback Common (Cinder Hog, Bone Piggy, Void Piglet). The full list with body plans and colors is the roster (side-session notes `roster.md`); `Config/Species.luau` notes each animal's body plan next to its placeholder look.

8 animals per region, 128 total. The rarity mix follows the user's chart (2026-12-21, table in ECONOMY.md): Coral Cove 3 Common, 2 Uncommon, 1 Rare, 1 Epic, 1 Legendary; the first Mythic in Twilight Waters (region 5); the first Secret in The Forgotten Deep (region 8); The Dreaming Void is 4 Mythic and 4 Secret. Deep Secrets are common on purpose: about their share of the 8, tuned down (1 Secret = 10% of catches, 4 = 40%). Inside a region the rarer animal always earns more. A catch rolls a rarity (weights per region; luck boosts the tiers that are rare in that region, and the top tier at most x2), then a species of that rarity. Base income is set per animal (`baseIncome` in `Config/Species.luau`, table in ECONOMY.md): Coral Cove 2 to 100 coins/s, The Forgotten Deep 15,000 to 300,000, The Dreaming Void 150M to 3B. A region's best animal is out-earned 3 to 4 regions deeper, so old catches get replaced.
New regions or animals are entries in `Config/Eggs.luau` and `Config/Species.luau`. All 128 animals have a sculpted, boned model (`assets/fish/AnimalModels.rbxm`, built by `Visual/AnimalBuilder`, bent by `Visual/Swim`); the `look` per species is the fallback for an animal without one.

## Collection
- Income climbs by rarity inside a region: Coral Cove Common 2, 3 and 5, Uncommon 15 and 20, Rare 30, Epic 45, Legendary 100 coins/s (no Mythic before region 5, no Secret before region 8).
- Every animal has 3 variants: Normal, Shiny (1 in 64, x3 income; Radiant, 1 in 256, x5, counts as Shiny in the Index), Prismatic (1 in 1,000, x10 income; Celestial, 1 in 5,000, x25 and Cosmic, 1 in 25,000, x100 count as Prismatic; a Coral Cove Prismatic Legendary earns 1,000/s). Chances are multiplied by the cast grade.
- Index = every species x variant (384 entries). New entries give no luck by themselves; every 5 of them is a milestone.
- Milestones: one every 5 unique discoveries, forever. Each gives +1% permanent luck, claimed by hand in the Rewards panel; some also give coins, a title, a decoration or a hook skin.
- Achievements are lifetime goals (catches, shinies, secrets, income, upgrades, every animal in a region, all 128). Rewards: coins, luck, titles, decorations.
- Region decorations unlock by finishing a region and show in your aquarium.
- Mutation (5 + None) and size (6: Tiny to Gigantic) stay as extra income multipliers. No progression gate needs them.
- Pity (visible): Epic+ by catch 60, Legendary+ by catch 500. First catch is Uncommon+.

## Pacing
Current: pacing v9 (2026-12-21, user price sheet), one sim run: region 5 at 10 min, region 8 at 1 h 00, region 12 at 3 h 10, region 16 at 7 h 11; longest wait between two buys 118 s in minutes 1-30 and 18.1 min after (old prices: 91 s and 30.3 min). The v5 and v6 notes below are history.
Target (user, 2026-12-20): nothing to wait for before minute 30 (something to buy every 30-90 s), then upgrades take a little longer each time. Region 16 at about 8 h. Pacing v5: region 8 is now at about 50 min (the user's cheap pond opens regions sooner; v4 had 1 h 44), region 12 at about 3 h 40. Times after the first minute are medians of the economy sim, seeds 1-3 (see ECONOMY.md).
Pacing v6 (2026-12-21): waits between affordable buys, sim worst of seeds 1-3: min 1-10 about 1.5 min, 10-30 about 1-2 min, 30-60 about 3-4 min, 60-120 about 7-8 min; region 8 at about 55 min, region 12 at 3.5 h, region 16 at 7.8 h.

| Time | Beat |
|---|---|
| 0:00 | Spawn at hub; objective: go to the dock |
| 0:15 | First cast and dive |
| 0:30 | Catch (Uncommon+), carry it home, place it, coins tick |
| 0:25 | First buys: Fishing Hook 1K, income levels from 500 (the user's list), Bamboo Rod 100 (paid by the first quest), first pond level 500, first plants 1K |
| ~1-3 min | Pond levels 1-4 (500, 1K, 10K, 50K); Kelpwood Forest (250 m), Sapphire Reef (1,000 m); first water color and tank slot (1K) |
| ~4-10 min | Sunken Shipwreck (2,500 m), Twilight Waters (10,000 m) |
| ~22 min | Midnight Trench (25,000 m) |
| ~34 min | Abyssal Kingdom (50,000 m) |
| ~1 h | The Forgotten Deep (100,000 m) |
| ~1 h 40 | Magma Rift (250,000 m) |
| ~2 h 05 | Glacier Depths (500,000 m) |
| ~2 h 22 | Lost Atlantis (1M m) |
| ~3 h 10 | Boneyard Abyss (2.5M m) |
| ~3 h 38 | Dragon Trench (5M m) |
| ~4 h | Thunder Fjord (10M m) |
| ~5 h 15 | Starfall Rift (25M m) |
| ~7 h 10 | The Dreaming Void (50M m) |
| After that | Finish the Index and raise income |

Region times: one sim run (seed 1) with the user's price sheet of 2026-12-21. Prices: ECONOMY.md.

## Out of scope
Trading, rebirth, traits, weather, bosses. The one timed event is Lucky Waters: x2 cast luck for 2 min every 10 min, server-wide (`Economy.events.lucky`).
