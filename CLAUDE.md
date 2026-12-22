# Lets Go Fishing: Claude working notes

Roblox aquarium simulator. It was called "Splice Zoo" until 2026-12-19; the project folder still has that name.

**Core loop:**
1. AFK-fish at the pond to raise Reach.
2. Cast from the dock: a timing meter sets a luck grade (x1 to x2), then the hook sinks past the older regions to your deepest one (longer, with a banner, the first time).
3. The hook hangs in the water; fish swim in from the left and right, no timer: tap one to catch it. W / S (D-pad on touch) changes region, never the mouse. A free item lies on the floor of the fishing lake, back left corner: swim down and walk over it, back every hour. The one you tap is the one you get.
4. The egg lands on the dock with its odds over it. The tag climbs first, to the one the fish really has (`Config/Grades`: Good to Godly, every fish has one, income x1 to x2, separate from Shiny / Prismatic) with one new color per tag and no color twice, then Shiny, mutation and size as extras. Every word shown is real: it trembles, pops, gets larger, the word slams in and the number counts up (never after the hatch) to the odds of that exact fish at x1 luck (`Genetics.oddsClimb`, sent as `result.climb`; not the player's own chance, and never call it that). Last, the luck total flies into the number and multiplies it to a luck score (user 2026-12-22, `Progress.luckScore`): a score with a clover, never "1 in"; the card keeps the real odds. Before the egg, `LuckRoll` shows the player's real luck sources multiplying (`Progress.luckPieces`). The rarity is not announced: the player picked the fish. Only then it bursts and the caught fish jumps out (no silhouettes). An excess catch (`Progress.isExcess`) gets a KEEP / SELL row; SELL leaves the player on the dock.
5. You teleport home carrying the animal and place it in your tank yourself.
6. Animals in the tank earn coins. The tank shows size (`Config/Sizes` `tank`/`swim`/`breach`, looks only): Gigantic is about 3.5x Normal and breaks the surface.

**Spending:** coins buy rods, the fishing hook (`reel`: more fish, new hook color), pond training and income (Upgrades stall) and tank slots (yellow Expand stand in front of your tank, start 3, at most 20, prices in `Economy.upgrades.pens`). Robux charms give permanent luck. Robux item art: `assets/robux/<id>.png`, asset id in the Shop item's `image`.

**Progression and collection:**
- Index: every animal in 3 variants (Normal, Shiny, Prismatic). New entries give no luck by themselves.
- Milestones: every 5 unique discoveries, forever (`Economy.milestones`). Each gives +1% luck and flat Reach, claimed by hand in Rewards; some add coins, titles or decorations.
- Flat Reach: any reward may carry `reach = <m>` (`Progress.addReach`); a finished region gives `Aquarium.regionBonus.completeReach` (500 m), its Secret `secretReach` (1,000 m).
- Selling (remotes `SellFish(uid)`, `SellExcess()`, server -> client `SoldFish { count, coins }`): hatch SELL, SELL per bag fish in My Fish, SELL n EXTRA and the sell stand (`SellStand` model; no prompt: walking into its `WalkZone`, `Opens = "sell"`, opens the sell UI on the client). Bulk = `Formulas.sellAll`, never a tank fish. Price `Economy.sell`.
- Economy (v3.0): every shown number is built from 5s and 10s (`Formulas.niceRound`: 15K, 20K, 250K); only % increases may break that. Target (user, 2026-12-20): region 8 at about 2 h, then regions 9-16 stretch later play. Superseded by the v8 line below (v5 pacing, 2026-12-20; the user's exact price lists for tank slots (1K, 10K, 50K, 100K, 500K, 1M, 2M ... 100T, 500T, 1Qa; 20 slots), Aquarium Ads (500, 1K, 5K, 10K, 25K, 100K, 500K, 1M ...), pond (500, 1K, 10K, 50K, 100K, 1M, 5M, 10M, 50M, 100M, 1B ...), water and plants (1K, 5K, 15K, 35K, 65K, 100K, 500K): region 5 at 8 min, region 8 at about 50 min, region 12 at 3 h 40, region 16 at 8 h 15, Void Rod about 14 h; about 80 buys in the first 40 min; longest wait before minute 30: 2.5-3.8 min, then up to 8-12 min in hours 1-2; pond Reach per second lowered to 5 ... 8,000 to offset the cheap pond; income upgrade is a fixed `prices` list, ×1.3-1.45 per level after level 20; players start at 0 m, first milestone 50 m; pond Reach 1 m/s at start up to 15,000 m/s at pond level 15 (16 levels, `Economy.pond`, 100 to 400T coins, `BuyUpgrade 'train'`, sign by the pond; rods give no Reach); Fishing Hook 20 levels (-5% time between fish each); income 47 levels (+500% in total, `upgrades.income.totals`); region depths 0 / 250 / 1,000 / 2,500 / 10,000 / 25,000 / 50,000 / 100,000 m (the user's list, do not change); income = `baseIncome` per animal in `Config/Species.luau` (regions 1 and 2 set by the user, 3 to 8 copy the shape of region 2); variant x1 / x3 / x10; 29 rods priced 100 to 10Qa (user list 2026-12-20; `real` x1 to x10 = which fish show up; Rod Shop `EquipRod`, save `rodEquipped`, schema 5; 8 after Trident for regions 9-16), Bamboo paid by the first quest, Willow / Reed / Cork / Brass in the first 2 min (500 / 2.5K / 5K / 10K), then about one every 5-15 min to region 7, quickly after it, then one per deep region; flat Reach from quests, achievements, milestones, playtime gifts and region completion (about a third of Reach by region 8); selling a fish pays 60 s of its income (`Economy.sell`, user call 2026-12-22); 20 tank slots at most; the next upgrade is never much more than 10 min away before the last region. 
- Pacing v6 (2026-12-21): prices of income 9-100, rods 11-27, Hook 12-20, tank slots 8-14 re-spaced for shorter waits (sim worst of seeds 1-3: 75-98 s in min 1-10, 57-131 s in 10-30, 3-4 min in 30-60, region 8 at 55 min, region 12 at 3.5 h, region 16 at 7.8 h).
- Pacing v7 (2026-12-21, user: fewer buys in minutes 2-10, first 120 s unchanged): no coins from catch10, rare10, disc10, income1k, income10k, slots5, earn1m and depth1000/2500/10000 (Reach only); daily x2 coin boosts 600/900 s -> 300 s; Hook 9-13 2.5M/4M/5M/6.5M/7.5M; rods Fiberglass 250K, Seaglass 2.5M, Carbon 5M, Coral 7.5M, Tidecaller 10M. Bot (seeds 1-20, optimal / cheapest_first): buys in 0-2 min identical, 2-10 min 38 -> 26 (-32%), region 8 51:24 -> 53:40 / 55:41 -> 57:51, longest wait before min 30 under 2.5 min. Check: `python out/playtests/pacing_v7_check.py`. `Economy.bag.max = 500` (bag cap).
- Pacing v8 (design-rabbit sim 2026-12-21, median; supersedes the v5/v6/v7 times above): region 5 at 10 min, region 8 at 58 min, region 12 at 2 h 56, region 16 at 7 h 10, Void Rod about 9 h 20; bot buys in the first 120 s: 21 (v7 baseline 25.5 / 26.5); after hour 4 a few waits of 10-16 min and one of 30-45 min before region 16 (user: leave prices).
- Pacing v9 (2026-12-21, user price sheet; replaces the prices and times above for Aquarium Ads, Hook, tank slots, water and plants; rods and pond unchanged): region 5 at 10 min, region 8 at 1 h 00, region 12 at 3 h 10, region 16 at 7 h 11; longest wait between two buys 118 s in minutes 1-30 and 18.1 min after (old prices: 91 s and 30.3 min). All prices: `docs/GOLD_PRICES.xlsx`, edit the Price column, `python tools/gold_sheet.py import`.
- Pacing v10 (2026-12-21, user income curve; replaces the v9 times): regions 1-2 unchanged; region 3 x1.16 rising smoothly (x1.55 region 5, x2.4 region 8, x4.3 region 12) to x5 in regions 13-16. Sim median of 5 seeds: region 8 at 56 min, region 12 at 2 h 28, region 16 at 5 h 55, Void Rod about 5 h 45; longest wait 96-188 s in minutes 1-30, then 19-26 min, around hours 4.5-6. Edit incomes in `docs/FISH_INCOME.xlsx`, `python tools/income_sheet.py import`.
- Pacing v11 (2026-12-22, user yes after a playtest; replaces the v10 times): stronger Aquarium Ads gains in levels 7-46 (prices unchanged), pond Reach 25-60 at levels 4-10 and 3,000 / 10,000 at 14-15, luck lifts a rare tier at most to the weight of the tier below (`Genetics.rarityEntries`; paid luck too, not the Prismatic Egg). Sim median of 40 seeds: region 5 at 8 min, region 8 at 42 min, region 12 at 2 h 18, region 16 at 4 h 46.
- Pacing v12 (2026-12-22, user: nerf fish income on an exponential curve; replaces the v11 times): incomes x0.8 per region after region 1, Christmas fish too, with the new spawn curve. Sim median of 24 seeds: region 5 at 9 min, region 8 at 49 min, region 12 at 2 h 56, region 16 at 6 h 12.
- 16 ocean regions (Coral Cove to The Dreaming Void; 9-16 are 250,000 m to 50,000,000 m), 8 animals each (128). Farm animals with fins up top, myths at the bottom (roster v5). Region 12 at about 3 h 10, region 16 at about 7 h 11 (one sim run, v9).
- Animals are tied to rarity, mix per region = the user's chart (2026-12-21, table in docs/ECONOMY.md, checked by tests/config.spec.luau): region 1 3 C / 2 U / 1 R / 1 E / 1 L; no Mythic before region 5, no Secret before region 8, region 16 is 4 M / 4 S; regions 17-20 add Divine, above Secret (user 2026-12-22): M / S / D 3/4/1, 2/4/2, 1/5/2, 0/5/3 (`AnimalStats.isTop`, `bonusTier`). Rarer always earns more inside a region. One spawn curve everywhere (user 2026-12-22): each fish clearly rarer than the one before, best fish 2.5% in region 1 to 0.45% in region 16. Index boost: each fish of a region in the player's index (Normal variant) makes the ones still missing there 50% more common, so the last one weighs x4.5 (`Economy.fishing.indexBoost`, `Genetics.indexBoost`; not for the Prismatic Egg, whose shop odds stay exact). Luck lifts a tier at most x1.35 per tier above the most common (`Genetics.LUCK_STEP`), so a rarer fish stays rarer at any luck; announcements only for fish at most 5% by themselves. Prismatic Egg odds: `Config/PrismaticOdds`, apart from the sea. The first Secret of a region pays its award. Starter boost forces Epic+ until the first Epic.

Design: `docs/GAME_DESIGN.md`. What is next: `TASKS.md`. User goal: a playable demo they test in Studio.

## Layout
- `src/shared` -> ReplicatedStorage.Shared:
  - `Config/`: all tunables, pure tables;
  - `Util/`: pure logic (Genetics, Formulas);
  - `Game/`: AnimalStats and Progress, shared server/client derived numbers;
  - `Visual/AnimalBuilder`, `Visual/Blocks/*` (block models of every animal as code, kit in `Blocks/Kit`; the old sculpts in `assets/fish/AnimalModels.rbxm` are only a fallback), `Visual/Swim` (moves the boxes);
  - `Remotes.luau`.
- `src/server` -> ServerScriptService.Server:
  - `init.server.luau` (boot order);
  - `Services/`;
  - `Data/` (Template, Migrations);
  - `Net.luau`;
  - `Vendor/ProfileStore.luau`.
- `src/client` -> StarterPlayerScripts.Client. Key modules:
  - CastGame (cast), DiveScene (pick a fish), HatchStage (the egg, on the dock), Cover (hides scene changes), SeaItem (hourly free item on the lake floor), RevealFx (its screen effects);
  - Hotbar (bag fish, best first, keys 1-5), HoldFish (carry and place, held in both hands at the chest with the rod hidden, client only; E with empty hands places the best bag fish), CatchFx (catch whip, flash, hit-stop, burst, "HOOKED!"; gold hook on a Super Lucky Cast), AquariumLife (swimming), Hud (top bar, left menu, My Fish button), FishPanel (My Fish drawer, SELL), SoldPopup (sell-all card), ProfilePanel (stats, rarest fish);
  - GiftCard (next playtime gift: when one is ready, and while the Roblox menu is open),
  - panels, Sfx.
- `assets/`: Blender sources. `tools/blender/`: generators. `tests/`: Lune specs. `tools/simulate_economy.luau`.

## Christmas event (2026-12-22 00:00 to 2026-12-26 12:00 UTC, `Config/Christmas`)
- 32 event fish (2 per region, rarity `Christmas`, 2.5% of fish that swim by) and the Christmas Tree (0.4%, any region; x2 Prismatic chance while in the tank). Flat chances, outside region odds, pity, Index total and milestones.
- Christmas Egg (paid, user 2026-12-22; `Christmas.egg`, products `christmasEggs1/3/10/50` at 99 / 249 / 799 / 3,499 R$): six egg-only animals, 40 / 27 / 18 / 10 / 4 / 1%, earning 100 to 1,000% of your best fish without a `bonus` (never compounds; follows a better fish, only ever up: `AnimalStats.refreshEggs`). No luck, no lures, not needed for any Index reward, never auto-sold (`AnimalStats.keepsake`). On sale until `endsAt`; owned eggs hatch forever. Take the products off sale on the Creator Hub after the event.
- All 32 found = 2x luck and 2x gold forever (`data.christmas.rewarded`). Rolls: `HatchService.eventCandidate`. Map: `ChristmasWorld`; snow ground: `WorldService.buildGround`; client: `ChristmasFx`, `ChristmasPanel`.
- Keep the event species in the config after the event: players own them.
- Look at block models without Studio: `lune run tools/export_blocks.luau out.json [group]`, then `tools/blender/block_sheet.py`.
- Fishing hooks: each rod has its own block hook (`Visual/Blocks/Hooks`, shown by `client/HookModel`); its bend follows the cursor, finger or stick in `DiveScene`. Look without Studio: `lune run tools/export_blocks.luau out.json Hooks`, then `block_sheet.py -- out.json sheet.png 8 - 20`.
- Animal eggs: every animal has a cube egg that looks like it. `Config/EggLooks` gives colors and words per species, `Visual/Blocks/EggKit` (pure) turns them into boxes, `client/EggModel` shows it. Check: `tests/eggs.spec.luau` (every animal has one, at most 200 boxes, split at the seam). Look without Studio: `lune run tools/export_eggs.luau out.json`, then `tools/blender/block_sheet.py`.
- Music: `client/Music` plays `Sounds.music` with a crossfade, quieter during a dive and a hatch; the Music setting scales it. The `christmas` playlist plays only while the event is on; `normal` is empty, so no music the rest of the year.
- While the event is on, `ChristmasWorld.road` builds a Christmas road where the dirt paths were (the dirt meshes are left out on snow). Servers started after the event build the old map by themselves.
- The feedback stand (`FeedbackService`) is at the west end of the lawn, off the walking routes. The Rod Shop has no guide arrow: a yellow ball (`WorldHints`) bounces over it while a rod is affordable.

## Rules
- Server-authoritative: the client sends intents only; the server rolls, prices, owns inventory and checks position (dock, plot).
- New content is a config entry, not code. Prices come from `Util/Formulas.luau` and `Config/Economy.luau`.
- `Config/` and `Util/` stay pure (no Roblox APIs, no requires) so Lune can run them.
- A save shape change appends a step in `src/server/Data/Migrations.luau`, bumps `CURRENT`, adds the Template key and a test.
- Analytics: every new player action gets an area in `Funnel.AREAS` (funnel `Actions`; the test fails without it). All 10 Roblox funnels are used.
- Never write defaults over a save that failed to load.
- Save schema is 13 (12 -> 13 is update 1.2: Aquarium Ads levels never pay less, Shiny Polish, old awards kept; 11 -> 12 sets the LUCKIEST ANIMAL record again on the new "1 in X" scale, `AnimalStats.restoreRecord`; 10 -> 11 adds `christmasEggs`; 9 -> 10 maps old Aquarium Ads levels to the 47 new ones; `lost = { [uid] = animal }`: animals of an unknown species are parked, never deleted, restored when the species exists again, never sent to the client). `DataSync` is a full snapshot or a partial `{ partial = true, coins, reach, stats, playtime, offers }`: per-second income and pond ticks use `DataService.markLight`, anything structural `markDirty`. A load that cannot start in 60 s kicks with a rejoin message. No free plot = kicked ("server is full"): the place's Max Players must be 4 (`PLOT_COUNT`).
- Game passes are granted only after `UserOwnsGamePassAsync` confirms (retries), also at join.
- Luck (2026-12-22, user: "a big luck number should feel important"): one total = lures (`Config/Lures.sets`, 1 to 8 per rod, rolled by the server on every catch, `result.lures`) x every boost (`Progress.luckPieces`) = `Progress.luckTotal`. It drives tag, variant, mutation and size, never the species, the same on every rod: better odds (`Lures.quality`) and guarantees from x10 on (`Lures.sure`, shown in `LuckRoll`). Usual lure total x1 (Twig) to x30 (Void): keep rolls small so a big one stands out. Every rod lure has jackpot faces x25 / x100 / x1,000 (1.7% together). Paid permanent extras: Rainbow, Void, Glitch (69 / 299 / 499 R$, about +10 / 20 / 35% income, x1.6 to x1.9 together). Prismatic Eggs use the lures only, no guarantees: the shop card shows the exact average (`Progress.prismaticQualityOdds`). Check: `lune run tools/lure_income.luau`, then the economy sim (sure Shinies speed it up: index entries pay Reach).
- "1 in X" (`Genetics.oddsClimb`) = the chance of the species in its region at x1 luck, times the lucky parts, each as "this good or better": a plain common is about 1 in 3. The number over the egg must show on every catch, start at 1 and grow with every bounce (user 2026-12-22). Luck words (`LuckWords`) count the lucky parts only.
- Reach packs (39 / 99 / 179 R$) give a share of the current Reach (`Progress.reachPack`), never more than one new region each.
- Rod effects are data per rod in `Config/RodFx` (at most 40 particles each). Sounds: `Config/Sounds` (`ids` = uploaded asset numbers, 0 plays a built-in stand-in).
- Phones: dock buttons scale with `Ui.scaleFactor()`; the "you can upgrade" card is a slim pill on touch and waits while on the dock on small screens; toasts sit below the banner (`Toasts.below`).
- Every valuable item has a uid (HttpService:GenerateGUID on the server).
- Do not edit `src/server/Vendor/` (ProfileStore, Apache-2.0).
- No paid random items, except the ones the user asked for: the three shop lures and the Christmas Egg (2026-12-22, see their lines), and (2026-12-21) the Prismatic Egg (`HatchPrismaticEgg`, a Prismatic animal rolled from your deepest region). Shown odds are done (SEE THE ODDS on the shop card, `Progress.prismaticEggEntries`, the table the server rolls) and so is the PolicyService check (`ShopService.checkPolicy` sets player attribute `PaidRandomRestricted`; the item is hidden unless it is `false`). Product `prismaticEggs10` is 999 R$ for 10, `Economy.prismaticEgg = { bonus = 5, luck = 10, topTiers = 3, minTiers = 2, gap = 1 }`; buying fires `PrismaticEggs { count }` and `CastGame` hatches them on the dock one by one (galaxy egg, OPEN NEXT EGG / LATER); `HatchPrismaticEgg` always answers (`FishResult { refused, reason, left }`), a reveal is never skipped (late answers are queued and played). The game never opens a purchase prompt on its own. The shop is open from the start (user call 2026-12-16).
- Daily streak resets if you miss a day (user call 2026-12-16).
- No fake near-miss animations.
- A Roblox friend in the same server gives +25% tank income (`FriendService`, `Economy.friends`, attribute `WithFriend`): once, not per friend, not offline.
- Commit only when the user asks.

## Commands
- `rokit install` (once), `rojo serve`, `rojo build -o LetsGoFishing.rbxlx`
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
| art-rabbit | 3D look | WorldService builds, Visual/ (AnimalBuilder, Decorations), Species `look`, AquariumLife, Blender |
| thumbnail-rabbit | Icons, thumbnails, ads, store page | `tools/blender/{thumbnails,hero_fish,thumb_check}.py`, `assets/thumbnails/`, docs/THUMBNAILS.md, docs/THUMBNAIL_STUDY.md |
| ui-rabbit | Screens and game feel | client UI, HUD, panels, dive and reveal animation, Sfx |
| flow-rabbit | Player loop and playtests | Objective, WorldHints, CastGame flow, HoldFish, Studio MCP runs |
| design-rabbit | Balance, content, docs | Config/ (except art parts), economy sim, README, TASKS, docs/ |
| qa-rabbit | Review and gate (read-mostly) | finds bugs and exploits; runs stylua, selene, tests, build |
| mobile-rabbit | Phone and accessibility pass | touch targets, safe areas, scaling, thumb reach, input glyphs (client UI files bigwabbit assigns) |
| baby-rabbit (many) | Junior helpers for direct development: one small scoped task each (a function, config entry, doc section, test). Dispatched by bigwabbit or any rabbit's plan | only the files their task names |

Rules: one owner per file at a time. Contracts are decided before parallel work. qa-rabbit gates before "done".

## Lessons (append one line per real lesson; delete wrong ones)
- Studio terrain: `FillBlock` center y −6 with size 8 gives a surface at about y = 0. Center −4 covered the plot floors.
- Two UIScale on one GuiObject conflict. `Ui.pop()` already adds one to every button and tile.
- `action_swim.mp3` sounds like water. The user hated it on panel open.
- The context-mode hook cuts tool output over ~5 KB. Read files in ~70-line chunks.
- A Luau interpolation of a multi-return like `{s:gsub(...)}` needs parentheses: `{(s:gsub(...))}`.

- If the 3D world and ViewportFrames go white in Studio captures but the UI still draws, Studio is covered by another window. Bring it to the front; it is not a game bug.
- `Progress.revealSeconds` drives the hatch length on server and client. Change `Economy.reveal` and both follow.

- A save version bump also changes `schemaVersion` in `Data/Template.luau`, or new players run through old migrations.

- Studio's importer merges the skeletons of animals in one file and reads vertex colors as sRGB. `tools/pack_animals.luau` and `build_animals.py` handle both.
- A mesh with bones must be resized with `Model:ScaleTo`. Setting `Size` on the part leaves the bones behind and the fish comes apart.
- Studio captures have a white 3D world while its window is minimized, and again after Play starts until the window is refocused.
- With StreamingEnabled, parts and bones can reach the client after their Model. Use `ModelStreamingMode = Atomic` when a client script needs them at once.
- Game icons (luck roll, lures, Reach packs, Christmas Eggs) are drawn in ChatGPT and packed into two sheets: `python tools/cut_icons.py`, order and image ids in `Config/IconArt`; round product icons for the Creator Hub: `python tools/product_icons.py`. A Decal upload gives a decal id: the image id for UI is its `Texture` (`game:GetObjects` in Studio).
- Newer R15 avatars join limbs with AnimationConstraint, not Motor6D: check both before writing `.Transform` (the arm pose silently did nothing).
- A purchase prompt does nothing in a local .rbxlx (the place is not in the universe): to test a product flow in Studio, build a scratch copy with that item's `productId = 0`.
- Game pass and developer product icons: upload in the built-in browser on the item's Creator Hub configure page (`find` `type="file"`, `file_upload`, Save). Open Cloud file uploads need the folder shared in Studio's Local file access.

## Docs to keep in sync
README.md, TASKS.md, docs/{GAME_DESIGN,ARCHITECTURE,ECONOMY,RETENTION,MONETIZATION,ROADMAP,TESTING,CHANGELOG}.md
