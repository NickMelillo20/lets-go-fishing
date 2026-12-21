# Monetization

Guaranteed value only. No paid random items in the MVP.

## Game Passes
| Pass | What the player gets | Robux |
|---|---|---|
| Lucky Charm | x1.5 luck forever | 199 |
| Golden Charm | x2 luck forever (stacks with Lucky Charm: x3) | 449 |

Created 2026-12-19; ids in `Config/Shop.luau` (a new pass with `gamePassId = 0` is free in Studio only). Ownership is checked with Roblox on every join
(no save field). Later ideas: extra tank slots, VIP aquarium theme.

## Developer Products (live in the demo: `Config/Shop.luau`)
| Item | Grants | Robux |
|---|---|---|
| Luck Potion / Coin Potion | 2x luck 10 min / 2x coins 10 min | 15 / 15 |
| Lucky Clover / Clover Pile | 2x luck 1 h / 3 h | 49 / 129 |
| Coin Bag / Coin Chest | 2x coins 1 h / 3 h | 49 / 129 |
| Starter Bundle | 2x luck + 2x coins 1 h | 79 |
| Mega Bundle | 2x luck + 2x coins 6 h | 349 |
| 5 Lucky Boosts (limited, `luckPack5`) | 5 Luck Potions = 2x luck 50 min | 10 |

**Limited offers** (`Shop.offers`, all end 1 hour into play: `stats.playSeconds`, all sessions): 5 Lucky Boosts (10 R$, once), Fast Reveal sale (100 R$, normal pass 149 R$), 2x Reach sale (99 R$, normal pass 199 R$, doubles pond Reach per second). A discounted pass is impossible, so the sale is a developer product (`fastRevealSale`, `reach2xSale`, `limited`, `was`, `perk`) whose receipt grants the same permanent perk: `receipts["perk:<perk>"]` + player attribute `FastReveal` / `Reach2x`, re-applied on every join (no save-shape change). Hidden and never prompted while `productId = 0`. DataSync `offers = { [itemId] = secondsLeft }`: only offers with a product, not bought, perk not already owned through the pass, window left. One-time flags: `receipts["offer:luckPack5"]`, `receipts["perk:<perk>"]`. ProcessReceipt always grants if Robux was spent, even just after the window.

**10 Prismatic Eggs** (`prismaticEggs10`, 999 R$, permanent product, save key `prismaticEggs`, migration 6): arm with `UsePrismaticEgg(true)`, the next cast's catch (the fish the player taps) gets the Prismatic variant and an extra x2 income (`animal.bonus`, stacks with variant x10). The species is still a normal fishing roll, odds shown for it are honest (the variant adds nothing to the "1 in X"). NOTE for the user: the project rule "no paid random items" - this is a paid guaranteed-variant item, but the species stays a random roll; decide before launch.

Boosts are timed multipliers, not random items. Time stacks.
Created 2026-12-19; ids in `Config/Shop.luau` (a new item with `productId = 0` is free in Studio only). Later: cosmetic hook skins and aquarium decorations (milestones and achievements already unlock a few for free).

## Item art
Every Robux item (3 passes, 10 products) has its own picture. Sources: `assets/robux/<id>.png` (512x512, made with ForgeGUI, then `assets/robux/process.py` in Blender; raw downloads in `assets/robux/raw/`, 64 px check copies in `assets/robux/check/`). The uploaded asset id goes in the item's `image` field in `Config/Shop.luau`; `ShopPanel` draws it (80 px, on a dark disc) instead of the emoji `icon`. The same files are the pass and product icons on the Creator Dashboard. Style, prompts and steps: `docs/ROBUX_ART.md`.

## Other
Cheap private servers.

## Rules
- Robux price and exact contents always visible. No fake discounts, timers or scarcity.
- Everything in the shop is buyable from the first second (user call, 2026-12-16). The game never opens a
  purchase prompt on its own: only the player's click does.
- ProcessReceipt is idempotent: PurchaseId stored in `data.receipts` in the same save as the grant.
- If paid random items are ever added: odds shown before purchase and updated with luck; gate per player with
  `PolicyService:GetPolicyInfoForPlayerAsync` (`ArePaidRandomItemsRestricted`); gate paid-item trading with
  `IsPaidItemTradingAllowed`. Re-check current Roblox policy first.

## Metrics
Conversion, ARPDAU, ARPPU, reviewed alongside retention. Never optimized alone.
