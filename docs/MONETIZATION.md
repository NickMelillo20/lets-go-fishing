# Monetization

Guaranteed value only. Paid random items: the Prismatic Egg (user call 2026-12-21) and the three shop lures (2026-12-22). Their odds are shown before the purchase and a PolicyService check hides them where restricted (both done, see below).

## Game Passes
| Pass | What the player gets | Robux |
|---|---|---|
| Lucky Charm | x1.5 luck forever | 199 |
| Golden Charm | x2 luck forever (stacks with Lucky Charm: x3) | 449 |
| Fast Reveal | skip the catch reveal, owners only: nobody else can tap to skip | 149 |
| 2x Reach | doubles pond Reach per second | 99 (49 in the first hour, see offers) |

Created 2026-12-19; ids in `Config/Shop.luau` (a new pass with `gamePassId = 0` is free in Studio only). Ownership is checked with Roblox on every join
(no save field); a pass is granted only after `UserOwnsGamePassAsync` confirms (3 tries). Later ideas: extra tank slots, VIP aquarium theme.

## Developer Products (live in the demo: `Config/Shop.luau`)
| Item | Grants | Robux |
|---|---|---|
| Rainbow / Void / Glitch Lure (`rainbowLure`, `voidLure`, `glitchLure`; created 2026-12-22) | one more lure in every hatch, permanent; about +10% / +20% / +30% coins per fish, x2 together. Paid random: ODDS button shows exact chances, hidden where `PaidRandomRestricted` | 69 / 299 / 499 |
| Christmas Egg (`christmasEggs1`, `3`, `10`, `50`; created 2026-12-22; until Dec 26 12:00 UTC) | one of six egg-only animals at 40 / 27 / 18 / 10 / 4 / 1%, earning 100 / 150 / 200 / 300 / 500 / 1,000% of your best fish. Paid random: odds on the banner, hidden where `PaidRandomRestricted` | 99 / 249 / 799 / 3,499 |
| Reach packs (`reachPack1..3`; created 2026-12-22) | 12% / 40% / 90% of the current Reach, at least 100 / 300 / 750 m; the card shows the exact metres | 39 / 99 / 179 |
| Luck Potion / Coin Potion | 2x luck 10 min / 2x coins 10 min | 15 / 15 |
| Lucky Clover / Clover Pile | 2x luck 1 h / 3 h | 49 / 99 |
| Coin Bag / Coin Chest | 2x coins 1 h / 3 h | 49 / 99 |
| Starter Bundle | 2x luck + 2x coins 1 h | 79 |
| Big Bundle (`bundle3`, `productId = 3749770891`) | 2x luck + 2x coins 3 h | 149 |
| Mega Bundle | 2x luck + 2x coins 6 h | 249 |
| Lucky Boost (`luckyBoost`) | x2 luck 5 min | 5 |
| Super Lucky Cast / 5 Super Lucky Casts (`superCast1`, `superCast5`) | next cast(s) x5 luck | 25 / 99 |
| 5 Super Lucky Casts (limited, `superCast5Sale`, the HUD top-right card; was `luckPack5`, same product) | 5 Super Lucky Casts (normal pack 99) | 10 |

**Limited offers** (`Shop.offers`, all end 1 hour into play: `stats.playSeconds`, all sessions): 5 Super Lucky Casts (10 R$, normal 99 R$, once), Fast Reveal sale (100 R$, normal pass 149 R$), 2x Reach sale (49 R$, normal pass 99 R$, doubles pond Reach per second). A discounted pass is impossible, so the sale is a developer product (`fastRevealSale`, `reach2xSale`, `limited`, `was`, `perk`) whose receipt grants the same permanent perk: `receipts["perk:<perk>"]` + player attribute `FastReveal` / `Reach2x`, re-applied on every join (no save-shape change). Hidden and never prompted while `productId = 0`. DataSync `offers = { [itemId] = secondsLeft }`: only offers with a product, not bought, perk not already owned through the pass, window left. One-time flags: `receipts["offer:luckPack5"]`, `receipts["perk:<perk>"]`. ProcessReceipt always grants if Robux was spent, even just after the window.

**10 Prismatic Eggs** (`prismaticEggs10`, 999 R$, permanent product, save key `prismaticEggs`): its own egg, tuned in `Economy.prismaticEgg = { bonus = 5, luck = 10, topTiers = 3, minTiers = 2, gap = 1 }`. Each egg is one real server roll (`HatchService.prismaticCandidate`, `Genetics.premiumEntries` / `luckyEntries`) for a Prismatic animal of the player's deepest region:
- income x5 on top of Prismatic (`animal.bonus`; eggs hatched before the buff keep x2);
- species: the player's luck x10, only among the region's top 3 tiers and never its most common tier (where that would leave one tier, the top two stay). At base luck: region 1 Rare 61% / Epic 37% / Legendary 2.4%; region 8 Legendary 20% / Mythic 10% / Secret 70%; regions 12-16 Mythic 43% / Secret 57%;
- size: no Tiny or Small, the bigger sizes x10 (Normal 12% / Big 54% / Huge 28% / Gigantic 5.7%); tag: Good 6% / Great 39% / Super 25% / Amazing 16% / Unreal 8.6% / Insane 4.7% / Godly 0.8%. Mutations roll as usual. The "1 in X" on the reveal uses these tables;
- a full bag never sells it (the worst bag fish goes instead), and it does not touch the pity counters of normal casts.

Flow: on the grant the server fires `PrismaticEggs { count }`. As soon as no cast, dive or hatch is playing, the client (`CastGame`) closes the open panel, puts the player on the dock and hatches the eggs in a row: each one is its own `HatchPrismaticEgg()` (server checks: an egg in the save, on the dock, no dive open, at most one per `gap` s) answered with `FishResult { prismaticEgg = true, left }`, or with `FishResult { refused = true, reason = "session" | "busy" | "noEggs" | "notOnDock", left }`: every call gets an answer, so the client never reads a refusal out of a timeout. It asks again once, and only after a `notOnDock` or `busy` refusal; after silence it keeps waiting for the answer instead (see "A reveal is never skipped" below). The egg is taken from the save right after the animal is saved, in the same block. Every egg of a row starts behind the Cover. Between two eggs: **OPEN NEXT EGG (n left)** (E / gamepad X / tap) or **LATER**. After the last one "ALL HATCHED!", then home carrying the best one; the others are in the bag to place. Unopened eggs stay in the save: the HATCH EGG xN button on the dock starts the same row. This is a paid random item (the species), against the "no paid random items" rule: the user's explicit call 2026-12-21.

Paid random item rules (done 2026-12-21):
- **Odds before the purchase.** The egg's shop tile has a **SEE THE ODDS** button (in place of the description). It opens a card over the shop, readable on a 667x375 phone (fixed 14 px text and up, scrolls if needed): the animal is always Prismatic with x5 income, then every rarity tier of the player's deepest region with its % at their luck right now, then the size, tag and mutation chances. Client and server read one table: `Progress.prismaticEggEntries(data, luckBonus)`; `Genetics.percent` / `oddsLine` print it (a chance under 1% keeps two digits, never "0%"). Worked out when the card opens; a hatch rolls at the luck of its own moment (a boost that ends in between changes the rarity odds, and the card says so).
- **PolicyService.** `ShopService` asks `PolicyService:GetPolicyInfoForPlayerAsync` once per join (3 tries) and sets the player attribute `PaidRandomRestricted`: `false` = may be offered, `true` = restricted or no answer. `ShopPanel` lists and prompts an item with `paidRandom = true` (`Config/Shop`) only while the attribute is `false`; the server's Studio test grant has the same check. A paid receipt is always granted (`ProcessReceipt` does not look at the attribute), and eggs already owned can always be hatched.
- Still open: the odds are per rarity tier; the chance of each single animal inside a tier (the region's species weights) is not listed.
- **A reveal is never skipped** (user call 2026-12-21). The egg row waits for each `HatchPrismaticEgg` answer ("Hatching..." after 1 s, up to 30 s) and sends no second request meanwhile. Every `FishResult` with an animal, from an egg or a normal catch, stays in `CastGame`'s `unshown` list until its HatchStage has played: an answer that comes after the row or the dive gave up is played as soon as no cast, dive or hatch is running (the player is put on the dock for it). Only leaving the game drops a reveal; the animal is in the save either way.

Boosts are timed multipliers, not random items. Time stacks. Shop order = `Shop.robux` order: limited offers, then the bundles (Starter Bundle `featured`).
Created 2026-12-19; ids in `Config/Shop.luau` (a new item with `productId = 0` is free in Studio only). Later: cosmetic hook skins and aquarium decorations (milestones and achievements already unlock a few for free).

## Paid luck and Reach (1.2 test branch, not live)
- **Luck always works.** Charms, potions and Super Lucky Casts raise the chance of the best fish in every region, because luck has no cap. With both charms (x3), region 20 opens only about 10% sooner in the sim: paid luck gives better fish, not a big skip.
- **2x Reach** also doubles the Reach of every catch, not only the pond.
- **Reach Chests stack without limit.** 23 of them (4,117 R$) open region 20 in the first minute, also in the live game. The user accepts this (2026-12-22).
- **Prismatic Egg odds changed.** Without other luck: region 1 Rare 2% / Epic 14% / Legendary 84%; region 8 Legendary 9% / Mythic 13% / Secret 78%; region 12 Mythic 25% / Secret 75%; regions 16-20 Mythic 14% / Secret 86%. SEE THE ODDS reads the same table the server rolls.

## Item art
Every Robux item has its own picture (4 passes and the products; `bundle3` and `luckyBoost` still need their own art). Sources: `assets/robux/<id>.png` (512x512, made with ForgeGUI, then `assets/robux/process.py` in Blender; raw downloads in `assets/robux/raw/`, 64 px check copies in `assets/robux/check/`). The uploaded asset id goes in the item's `image` field in `Config/Shop.luau`; `ShopPanel` draws it (80 px, on a dark disc) instead of the emoji `icon`. The same files are the pass and product icons on the Creator Dashboard. Style, prompts and steps: `docs/ROBUX_ART.md`.

## Other
Cheap private servers.

## Rules
- Robux price and exact contents always visible. No fake discounts, timers or scarcity.
- Everything in the shop is buyable from the first second (user call, 2026-12-16). The game never opens a
  purchase prompt on its own: only the player's click does.
- ProcessReceipt is idempotent: PurchaseId stored in `data.receipts` in the same save as the grant.
- Paid random items (the Prismatic Egg): odds shown before purchase and updated with luck (done: SEE THE ODDS); gated per player with
  `PolicyService:GetPolicyInfoForPlayerAsync` (`ArePaidRandomItemsRestricted`, done in `ShopService.checkPolicy`); gate paid-item trading with
  `IsPaidItemTradingAllowed` (open, only if trading is ever added). Re-check current Roblox policy first.

## Metrics
Conversion, ARPDAU, ARPPU, reviewed alongside retention. Never optimized alone.
