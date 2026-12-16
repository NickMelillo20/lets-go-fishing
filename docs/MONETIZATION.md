# Monetization

Guaranteed value only. No paid random items in the MVP.

## Game Passes
| Pass | What the player gets | Robux |
|---|---|---|
| Lucky Charm | x1.5 luck forever | 199 |
| Golden Charm | x2 luck forever (stacks with Lucky Charm: x3) | 449 |

`gamePassId = 0` until created; Studio grants them for the session. Ownership is checked with Roblox on every join
(no save field). Later ideas: extra tank slots, VIP aquarium theme.

## Developer Products (live in the demo: `Config/Shop.luau`)
| Item | Grants | Robux |
|---|---|---|
| Lucky Clover / Clover Pile | 2x luck 1 h / 3 h | 49 / 129 |
| Coin Bag / Coin Chest | 2x coins 1 h / 3 h | 49 / 129 |
| Starter Bundle | 2x luck + 2x coins 1 h | 79 |
| Mega Bundle | 2x luck + 2x coins 6 h | 349 |

Boosts are timed multipliers, not random items. Time stacks.
`productId = 0` until the products are created on the Creator Dashboard; until then the shop grants them free in
Studio only. Later: cosmetic hook skins and aquarium decorations (milestones and achievements already unlock a few for free).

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
