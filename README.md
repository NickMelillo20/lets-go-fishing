# Lets Go Fishing

Original Roblox ocean aquarium simulator (working title). Fish animals from 16 ocean regions (sea animals, farm animals with fins, wild beasts, then myths at the bottom), carry each catch home, place it in your own aquarium and earn coins while you are away.

## Play the demo
1. Install [Rokit](https://github.com/rojo-rbx/rokit), then in this folder run `rokit install` (Rojo, Lune, StyLua, Selene).
2. Build the place: `rojo build -o LetsGoFishing.rbxlx`, then open `LetsGoFishing.rbxlx` in Roblox Studio and press Play.
   - Or live-sync: install the Rojo Studio plugin, run `rojo serve`, connect from an empty Baseplate.
3. Saving: Studio uses a mock store unless you publish the place and enable
   Game Settings > Security > **Studio Access to API Services**.

### Demo loop
- Follow the **yellow arrows** north to the dock. White arrows lead to the fishing pond, the shop, the upgrades stall and your aquarium (just south of spawn); a big yellow arrow floats over your current goal.
- Stand by the **AFK fishing pond**: your character fishes on its own and **Reach** rises 1 m/s (faster with each pond level, bought at the sign by the pond; rods give luck, not Reach). Reach unlocks deeper regions.
- On the **fishing dock** press **CAST** (or **E**): a timing meter bounces. Press again near the top (PERFECT = x2 luck and shiny chance). The hook sinks to your deepest zone. Fish swim in from the left and right: click or tap one and the hook catches it, with no timer. **W** / **S** (D-pad on phones) moves between zones. Every animal you can see is a real catch, and the one you pick is the one you get.
- A **free item** lies on the floor of the fishing lake, back left corner: swim down and walk over it. It is back every hour.
- A rarity-specific catch reveal plays, then you teleport to your aquarium **holding the animal**. Walk in, aim the floor ring (green = valid) and press **PLACE** (E). It starts earning coins at once.
- Full aquarium: swap out your weakest animal, keep the catch in your inventory, or buy a slot. A catch is never deleted unless you sell it.
- **Selling**: an extra catch shows **KEEP / SELL** on the hatch. **My Fish** has SELL on every bag fish and **SELL n EXTRA**; the **sell stand** right of spawn sells all extras too. A fish sells for 1.5 s of its income, so keeping always pays more. Tank fish are never sold in bulk.
- Fish in the tank show their size: Tiny ones dart, Gigantic ones are huge and break the surface.
- 16 ocean regions, 8 animals each (128): Coral Cove, Kelpwood Forest, Sapphire Reef, Sunken Shipwreck, Twilight Waters, Midnight Trench, Abyssal Kingdom, The Forgotten Deep (0 to 100,000 m), then Magma Rift, Glacier Depths, Lost Atlantis, Boneyard Abyss, Dragon Trench, Thunder Fjord, Starfall Rift and The Dreaming Void (250,000 m to 50,000,000 m). Shallow regions mix sea animals with farm animals that have fins (Piggyfin, Moofish, Cluckfish); the deep ones are fire, ice, Greek, skeleton, dragon, Norse, star and eldritch myths.
- Every catch can be **Shiny** (1 in 100, x3 income) or **Prismatic** (1 in 1000, x10 income). The **Index** tracks every animal in three variants (Normal, Shiny, Prismatic); every 5 new entries is a milestone worth +1% permanent luck and flat Reach. Quests, achievements, playtime gifts and finishing a region also give Reach, not only the pond.
- **Rewards**: collection milestones, achievements, titles, aquarium decorations and hook skins. **QUESTS**: daily and weekly quests and a 7-day login streak (miss a day = back to Day 1).
- **Rod Shop**: 29 rods (100 to 10Qa coins), luck shown as x1 to x500 (real odds unchanged); equip any rod you own.
- **Leaderboard**: a board by the lobby lists the top 10 players by lifetime gold; #1 stands on a podium with their best animal.
- **SHOP**: permanent luck charms (game passes), Robux potions, boosts and bundles, each with its own picture (`assets/robux`). All open from the first second. Free test grants in Studio until pass/product ids are set.
- **UPGRADES** stall (fishing hook, pond training, income) and the yellow **Expand** stand in front of your tank (+1 slot, start 3). **Settings**: audio, reduced motion, screen shake, fast reveal.

## Checks
- `lune run tests/run.luau` pure-module tests
- `lune run tools/simulate_economy.luau` economy simulation, writes `out/economy.csv`
- `stylua --check src tests tools` and `selene src`

See `CLAUDE.md` for layout and rules, `docs/` for design. ProfileStore license: `third_party/`.
