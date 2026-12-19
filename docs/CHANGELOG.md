# Changelog

## Unreleased
- Every shown number is built from 5s and 10s: pond Reach 1, then 5 to 250 m/s, fish income from 5 / 10 / 15 / 25 / 40 / 60 / 100 / 200, prices and rewards like 15K, 20K, 250K; region depths 250 / 500 / 1,000 / 2,500 / 10,000 / 25,000 / 50,000 m (save v13 keeps your region); region income x1 / 2 / 5 / 15 / 50 / 150 / 500 / 2000.
- New upgrade "Pond Training": +20% Reach per second, 5 levels.
- Daily rewards rework: a 7-day week that starts over, bigger cards, a different prize each day and a day 7 jackpot.
- HUD: luck next to Reach and coins; at the pond a bar shows Reach out of what the next zone needs.
- Fix: clicking a fish in the Index no longer flashes the panel. Fix: the Quests "!" no longer lights up for playtime gifts.
- Progression rework (save v12): new players start at 0 m of Reach, first milestone at 50 m; all 17 rods give much more Reach, whole numbers only (1 to 700 m/s); region depths 0 / 1,000 / 4,500 / 13,000 / 35,000 / 90,000 / 200,000 / 400,000 m; tank capped at 14 slots; first plants and water at 5-8 min, then a new look about every 10 min; reel and income prices spread out so some upgrade is always close. Flat Reach rewards scaled to the new depths.
- Fix: a new save no longer runs through old save conversions.
- Weekly quests "Upgrade your aquarium" and "Buy new water or plants" replaced: both run out on day 1.
- The simulator writes `out/timeline_<seed>.csv` (every purchase and region).
- Playtime gifts nerfed: every boost lasts 5 min. 2 min 2x Luck, 5 min 2x Reach, 10 min 2x Coins, 20 min 3x Reach (new, replaces a running 2x), 30 min 2x Luck + Coins, 1 h all three 2x. Save v12.
- 3-hour balance: region depths 0 / 500 / 1,750 / 4,000 / 7,500 / 15,000 / 28,000 / 50,000 m, rod pond speed 1 to 60 m/s, water growth 8.5, plants growth 11. In the sim, region 5 is reached at about 1 h, region 8 at about 2.5 h and the last rod at about 2.7 h. This replaces the numbers in the depth rework below.
- Reach and coins moved to the bottom left of the screen.
- Index rebuilt with region blocks, variant tabs, animal details and a region claim.
- The hatch now plays in the world: egg slam, cracks, one big rank-up of the egg per quality tier, then the burst, silhouettes, color and the name.
- Depth rework (save v11): region depths 0 / 500 / 2,500 / 6,000 / 12,000 / 22,000 / 35,000 / 50,000 m; rod pond speed 1 to 3 m/s (was 1 to 300). Old saves keep their region. Depths always show in whole metres.
- Flat Reach and 2x Reach boosts in daily and weekly quests, login streak, playtime gifts, milestones and cast-down goals. Cast-down goals now match the real region depths.
- AFK pond pop-up: a "2x REACH!" button appears every 8-18 s for 4 s; claiming it doubles Reach gain for 5 s (`Economy.training.boost`).
- Enclosed world: hills, fence and invisible walls around a T-shaped map; dock path with the three stalls and AFK pond beside it; lake 96 x 100, dock 20 studs farther out.
- Economy v2.6, reward gold nerf (2026-12-17):
  - Worst before: weekly 2x-coin boosts of 2 h (wcatch400, wearn) = 120 min of income; weeklies wcatch / wlegend / wplay and achievement mythic1 = 60 min; one-upgrade weeklies paid 30-45 min; dailies 5-15 min each (4 a day); legend1 / catch100 / slots10 / train1h = 30 min; login day 7 = 30 min of 2x coins.
  - Now (minutes of current income): daily 2-3, weekly 10-20, achievements 2-10, login day 1 = 1 .. day 7 = 10 (2x coins 10 min + 2x luck 30 min). Flat floors cut to 50-500 (were up to 5,000).
  - wupgrade and wdecor give 2x luck (30 min / 1 h) instead of gold.
  - Offline income 25% of rate for up to 8 h (max 2 h of income; was 50%, 4 h).
  - Milestone coins unchanged (250 .. 2.5M flat): seconds of income where they are reached.
  - New test caps coinSeconds, coin boosts and floors per kind. The economy sim does not model rewards, so pacing is unchanged: region 2 at 16 min, 1M earned at 39 min, region 3 at 1.17 h.
- Economy v2.5, spread income and steeper late prices (2026-12-16):
  - Income: Coral Cove Common 1 (2nd Common 3, `income.commonSecond`), Uncommon 7, Rare 12, Epic 20, Legendary 30, Mythic 50, Secret 100; Prismatic Mythic 500/s. Region multipliers 1 / 3 / 10 / 35 / 120 / 400 / 1400 / 5000.
  - 17 rods (new: Riptide, Nautilus, Maelstrom): 0, 100, 500, 2.5K, 10K, 35K, 100K, 250K, 1M, 2M, 5M, 10M, 25M, 50M, 100M, 500M, 1B; luck 1 to 5, train 1 to 300; rod maxLevel 16. Old saves keep their rod level index, so a save past Pearl lands on the rod now at that index.
  - Slots: `Formulas.slotCost`, 300 then x1.4 for 3 steps, then the step grows +0.15 per slot up to x4 (300, 420, 590, 820, 1.3K, 2.2K, 4K, 8K, 17K, 40K, 97K, 250K, 700K, 2M).
  - Reel 25 x 2.6^n; income 1.5K x 3.5^n; water 15K x 12^n; plants 10K x 15^n. Region depths 0 / 1K / 11K / 60K / 550K / 3M / 15M / 50M m.
  - Sim: one catch now takes 20 s plus sink (was 2 s). Region 2 at 14-17 min, 1M earned at 38-40 min, Pearl (1M) at 64 min, region 3 at 1.2 h, 5 at 6.2-6.4 h, 8 at 122-125 h.
- Economy v2.4, whole-number income (2026-12-16):
  - Income formula: `Species.baseIncome = Economy.income.rarity[r] x Economy.income.region[i]`. Rarity: Common 1, Uncommon 2, Rare 3, Epic 4, Legendary 5, Mythic 6, Secret 20. Region: 1 / 2 / 6 / 25 / 120 / 600 / 3000 / 15000. A test checks every species.
  - Animal income rounds to a whole number, at least 1 (`Formulas.animalIncome`), then x variant (Normal 1, Shiny 3, Prismatic 10).
  - `NumberFormat.short`: values under 10 keep decimals ("2.5", "0.25"); a positive value never shows "0".
  - Prices: rods Bamboo 100, Driftwood 600, Fiberglass 2.5K, Seaglass 10K, Carbon 35K, Coral 100K, Tidecaller 250K, Pearl 2M, Storm 50M, Abyssal 4B, Kraken 200B, Leviathan 10T, Trident 200T. Slots 300 x 2^n; reel 25 x 2.8^n; income 50 x 2.1^n; water 2K x 15^n; plants 5K x 15^n.
  - Sim: first buy 12 s, region 2 at 14-16 min, 1M earned at 45-55 min, region 3 1.23-1.3 h, 5 at 7-7.5 h, 8 at 191-200 h.
- Economy v2.3, first-hour loop (2026-12-16):
  - Reach: training 1 m/s per rod train (was 0.03); region depths 0 / 1K / 11K / 60K / 170K / 1.5M / 8M / 50M m.
  - Income: Coral Cove Common 0.2 / 0.3, Uncommon 0.5, Rare 1, Epic 2, Legendary 3.5, Mythic 5 (Prismatic Mythic 50/s), Secret 15. Region multipliers 1 / 2.5 / 7.5 / 30 / 120 / 600 / 3000 / 15000.
  - Prices: `niceRound` (2 significant figures). First slot 300 (`300 x 1.9^n`); reel 25 x 2.6^n; income 40 x 1.85^n; water 1K x 14^n; plants 2.5K x 14^n.
  - 14 rods: Twig 0, Bamboo 75, Driftwood 400, Fiberglass 1.5K, Seaglass 6K, Carbon 20K, Coral 60K, Tidecaller 150K, Pearl 1.5M, Storm 50M, Abyssal 2B, Kraken 100B, Leviathan 5T, Trident 100T.
  - Per-discovery luck removed (`Shines[*].discoverLuck`). Milestones move to `Economy.milestones`: every 5 discoveries forever, +1% luck each, coin rewards ending in 0 or 5. `Config/Milestones.luau` deleted.
  - Sim: first buy 18 s, a buy every ~30 s for 15 min, region 2 at ~16 min, 1M coins earned by ~50-60 min, region 3 ~1.25 h, 4 ~3.9 h, 5 ~7.1 h, 6 ~24 h, 7 ~61 h, 8 ~173 h.
- Pacing v2.2 (2026-12-16):
  - Training 0.03 m/s per rod train (was 0.07). Rod train 1 / 1.5 / 5 / 17 / 70 / 250 / 580; Carbon 50M, Storm 5B.
  - Water `40K x 13^n` and plants `150K x 13^n` (were 2M / 3M x 7^n): tier 1 lands at ~10 / ~15 min so the tank visibly changes early; the top tiers still cost about the same.
  - Coin quests scale: optional `goalSeconds` = seconds of current income, at least `goal` (`Progress.questTarget`). Daily earn 10 min / 30 min, weekly 5 h of income.
  - Sim models region choice (every 4th cast finishes the shallowest incomplete region) and runs to 200 h. Region 2 at ~27 min, 3 ~1.6 h, 4 ~4.3 h, 5 ~10 h, 6 ~23 h, 7 ~58 h, 8 ~158 h.
- Slower economy and aquarium upgrades (2026-12-16):
  - Income rescaled: per region Common 1 / 1.5, Uncommon 3, Rare 6, Epic 12, Legendary 25, Mythic 60, Secret 200, x5 per region (was about x6, Secret 1000). A region's Secret loses to an Epic 3 regions deeper and a Common 4 deeper.
  - Tank starts at 3 slots; slots cost `round(1500 * 2.4^n)`. Training 0.07 m/s per rod train (was 0.5). Rods 1.5K / 300K / 30M / 3B / 300B / 20T.
  - Water colors (+coins, 2M x 7^n) and plants (+luck, 3M x 7^n) at the tank. Region award: +2% coins per completed region, +3% with its Secret.
  - Quests: daily pool of 16 (4 a day), weekly pool of 13 (4 a week), 66 achievements, 7 new titles.
  - Sim: region 2 at ~10 min, 3 at ~40 min, 4 at ~2 h, 5 at ~5.3 h, 6 at ~15 h, 7 at ~32 h, 8 at ~66 h.
- v2 ocean aquarium (2026-12-16, save schema 6). Spec: `docs/SPEC_v2_OCEAN_AQUARIUM.md`:
  - 8 ocean regions (Coral Cove to The Forgotten Deep), 8 real ocean animals each (64). Hybrids, SpeciesParts and FishTypes removed; animals are built from primitives by `Visual/AnimalBuilder`.
  - Loop: cast, dive, hook an animal (the one you hook is the one you get), rarity-specific reveal, teleport home carrying it, place it at a floor spot. Full tank: swap, keep in inventory, or buy a slot. Nothing is deleted. Eggs and the hatch climb are gone from the main loop.
  - Dive: smoother sinking, hold S / Down / on-screen button to sink faster, no decorative fish, catch effects and sounds per rarity.
  - Tank capacity: start 5 slots, Expand stand `round(250 * 1.65^n)`, max 25 upgrades. Zone coin bonus removed.
  - Index: every animal in 3 variants (Normal, Shiny 1/100 x3 income, Prismatic 1/1000 x10 income). Each new discovery gives permanent luck (+0.25% / +0.75% / +2%).
  - Milestones by unique discoveries (5, 10, 15, 20, then every 10), hand-claimed in the new Rewards panel. Replaces "+2% luck every 5 fish".
  - Achievements, weekly quests, titles over heads, 8 region decorations, Golden Hook skin, Settings panel, saves every 60 s.
  - Save schema 5 -> 6: hybrids become the ocean animal of the same region and rarity slot; old index entries count as Normal discoveries.
- Place it yourself, ocean zones, collection luck (2026-12-16, save schema 5):
  - After the reveal you teleport to your tank carrying the catch; walk in and press PLACE / E (server checks you
    stand in your plot). Full tank swaps out the weakest fish. Aquarium panel: "Fill tank with my best fish".
  - Expand Tank stand (yellow, in front of each tank): +1 fish slot, 150 x 2.8^level, max 20 slots. Removed from
    Upgrades.
  - 6 ocean zones renamed (Tide Pool, Lagoon, Coral Reef, Kelp Forest, Midnight Zone, Abyssal Trench), 8 species
    each (48). Species tied to rarity: 2 Common, Uncommon, Rare, Epic, Legendary, Mythic, 1 Secret (OP income).
    Dive swimmers show a species of their tier.
  - Shiny/Prismatic give no income bonus; the first of each species goes in the Index (shinyIndex) for +3% /
    +15% luck forever.
  - Fish milestones: every 5 fish to 20, then every 10: coins 200 x 1.6^(k-1) + 2% luck forever (cap +100%).
  - HUD: jumping "!" badges (quests, affordable rod), bobbing tile icons, milestone bar, luck stat; toasts pop.
  - Dive background fish removed; panel open no longer plays the water sound.
  - Agents: bigwabbit + 6 rabbits in `.claude/agents/` (see CLAUDE.md).
- Aim, aquarium, juice (2026-12-16):
  - Dive: steer the lure into one of 8 rarity-tagged swimmers; the tier multiplies egg luck (server picks the
    targets, validates index + timing).
  - Fish hybrids: every species gets a fish type (tail + fins, "Moolini Goldfish"). Plots are glass aquariums
    with water, coral, seaweed, bubbles; fish swim around.
  - Smooth terrain grass replaces the studded ground and checkerboard.
  - Hatch climb: each tier step slams text, pops the egg, shockwave + sparks + shake + rising tick; the last tier
    stamps "LOCKED IN"; the egg cracks open. Buttons tilt/bounce/tick, panels pop and shrink, coins punch on change.
- Pond, dive, charms (2026-12-16):
  - AFK fishing pond replaces the training circle: the character auto-casts into the pond; reach 4x slower
    (`rod.train x 0.5`/s).
  - Cast: the depth bar is now a full-screen underwater dive (lure sinks past fish and the egg's own animals,
    zone bands, the egg lands on the hook).
  - Shop: luck charms (game passes, x1.5 / x2 forever), everything buyable from the start; rods and upgrades moved
    to their own stall next to spawn.
  - Login streak resets to Day 1 on a missed day. Zoo plots moved next to spawn.
- Shop, quests, shiny, AFK training, cinematic cast (2026-12-16, save schema 4):
  - Cast: E walks you to the dock end, the camera swings over the lake, a timing meter sets depth and a luck /
    shine multiplier (PERFECT x2). Rod swing, bobber with trail, splash, then the depth gauge and rarity climb.
  - Shiny (1/40, x3 income) and Prismatic (1/1000, x10) on every hatch: glow + sparkles in pens, banner on reveal.
  - AFK training circle replaces the training posts (+rod.train x 2 m per second inside).
  - Shop: coin potions (10 min 2x luck / 2x coins) and Robux boosts + bundles (unlock after 10 min of play;
    product ids still 0, Studio grants them free). Boost timers on the HUD.
  - Daily quests (cast, Rare+ hatches, training time) and a 7-day login calendar that never resets.
  - Wayfinding: blue-grey paths with running yellow (dock) / white (other) chevrons, a bouncing arrow over the
    current goal, signs moved off the paths. HUD tiles in a 2x3 grid with an animated Shop tile and a Quests badge.
- One-button loop (2026-12-16): standing on the dock shows a big CAST button (E / gamepad X). The server
  rolls the cast depth and hatches the egg at once; the client sinks the hook down a depth gauge, then the
  egg climbs rarity tiers (Common -> Uncommon -> ...) to the rolled rarity before the reveal. Removed the
  power meter, per-spot prompts, egg bag cap and FishStart remote. Old saved eggs still hatch from the
  Eggs panel. No save shape change.
- Bright simulator restyle: neon studded grass with checker tiles, yellow/white fences, bloom + saturated
  lighting, chunky outlined UI (left icon tiles, bottom-left currency, coloured panel headers, red X),
  letterboxed reveal with light rays, Index panel with silhouettes and zone %, owner avatar badges with
  income, rod shop stall (opens Upgrades), "+N m / hit" hints on training posts.
- First Studio playtest (2026-12-16): train, cast, hatch (single + batch), pens, income, upgrade, sell all
  ran with no script errors. Fixes from it: casts at 90%+ power count as full Reach ("PERFECT CAST!" was
  landing short of the next zone); odds panel hides tiers an egg can't roll; Secret rarity color readable;
  zone list moved from a billboard (covered the HUD on the dock) to a board at the dock end; training sign
  split in two so it no longer overlaps the dock sign; lake basin walled with sand terrain.
- Genre pass: Reach trained at training posts replaces the line upgrade; 7 rods (luck + training speed)
  replace Lucky Rod; 6 egg zones (0 m to 600K m) with rarity caps; 24 species; sell spares; +10% coins per
  completed zone; reveal shows "1 in X". Save schema 3 (line level -> reach, Rod Luck -> rod).
- Pivot: splicing removed. Egg fishing: cast from the dock, depth sets egg zone and luck, hatch eggs
  (single or batch of 10), animals fill pens. 12 species, 3 eggs (0/40/120 m), 5 upgrades.
  Save schema 2 with migration from splice saves.
- Playable demo: code-built map, wild animals + ring catch, splicing with hatch reveal, pens with
  passive + offline income, upgrades, HUD with objective tracker. Not yet playtested in Studio.
- Blender pipeline: swappable Head/Body/Legs parts, FBX export, generated in-game primitive config, preview render.
- Phase 0/1: design docs, Rojo project, config modules, Genetics/Formulas/NumberFormat, DataService (ProfileStore),
  Net, client State, Lune tests, economy sim.
