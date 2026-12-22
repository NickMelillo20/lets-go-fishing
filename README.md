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
- The egg lands on the dock with its odds over it: its tag climbs (Good to Godly), extras pop (Shiny, mutation, size), the number counts up to the real odds, then it bursts and the fish jumps out. You teleport to your aquarium **holding the animal in your hands**. Walk in, aim the floor ring (green = valid) and press **PLACE** (E). It starts earning coins at once.
- Full aquarium: swap out your weakest animal, keep the catch in your inventory, or buy a slot. A catch is never deleted unless you sell it.
- **Selling**: an extra catch shows **KEEP / SELL** on the hatch. **My Fish** has SELL on every bag fish and **SELL n EXTRA**; the **sell stand** right of spawn (walk in, no button) sells all extras too. A fish sells for one minute of its income, so keeping always pays more. Tank fish are never sold in bulk.
- Fish in the tank show their size: Tiny ones dart, Gigantic ones are huge and break the surface.
- 16 ocean regions, 8 animals each (128): Coral Cove, Kelpwood Forest, Sapphire Reef, Sunken Shipwreck, Twilight Waters, Midnight Trench, Abyssal Kingdom, The Forgotten Deep (0 to 100,000 m), then Magma Rift, Glacier Depths, Lost Atlantis, Boneyard Abyss, Dragon Trench, Thunder Fjord, Starfall Rift and The Dreaming Void (250,000 m to 50,000,000 m). Shallow regions mix sea animals with farm animals that have fins (Piggyfin, Moofish, Cluckfish); the deep ones are fire, ice, Greek, skeleton, dragon, Norse, star and eldritch myths.
- Every catch can be **Shiny** (1 in 64, x3 income; Radiant 1 in 256, x5) or **Prismatic** (1 in 1,000, x10 income; Celestial x25 and Cosmic x100 are rarer still). The **Index** tracks every animal in three variants (Normal, Shiny, Prismatic); every 5 new entries is a milestone worth +1% permanent luck and flat Reach. Quests, achievements, playtime gifts and finishing a region also give Reach, not only the pond.
- **Rewards**: collection milestones, achievements, titles, aquarium decorations and hook skins. **QUESTS**: daily and weekly quests and a 7-day login streak (miss a day = back to Day 1).
- **Rod Shop**: 29 rods (100 to 10Qa coins), each with 1 to 8 lures that roll luck on every catch; equip any rod you own.
- **Leaderboards**: 2 low boards by the pond, Top Money (lifetime gold) and Luckiest Animal; #1 stands on a podium with their best animal.
- Rarity per region follows the chart in `docs/ECONOMY.md`: no Mythic before region 5, no Secret before region 8, region 16 is 4 Mythic + 4 Secret (a Secret species is about 10% of its region's catches). Offline income is 25%. A full bag keeps a catch only if it earns more than the bag's worst fish.
- **SHOP**: permanent luck charms (game passes), Robux potions, boosts and bundles, each with its own picture (`assets/robux`). **10 Prismatic Eggs** (the one paid random item): hatched one after another on the dock, each a Prismatic animal of your deepest region with x5 income; the card shows the real tier odds and the item is hidden where Roblox restricts paid random items. The x2 Reach card shows only while AFK fishing; the pass is 99 Robux, 49 in the first-hour sale. All open from the first second. Pass and product ids are set in `Config/Shop.luau` (an id of 0 grants for free in Studio only).
- **UPGRADES** stall (fishing hook: more fish and a new hook look per level, pond training, income) and the yellow **Expand** stand in front of your tank (+1 slot, start 3). **Settings**: audio, reduced motion, screen shake, fast reveal.

## Checks
- `lune run tests/run.luau` pure-module tests
- `lune run tools/simulate_economy.luau` economy simulation, writes `out/economy.csv`
- Coin prices as a spreadsheet: edit the yellow Price column of `docs/GOLD_PRICES.xlsx`, then `python tools/gold_sheet.py import`. Rebuild the sheet with `lune run tools/gold_sheet.luau` and `python tools/gold_sheet.py export`
- `stylua --check src tests tools` and `selene src`

See `CLAUDE.md` for layout and rules, `docs/` for design. ProfileStore license: `third_party/`.
