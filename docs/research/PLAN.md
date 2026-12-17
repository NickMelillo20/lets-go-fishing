# Genre research: merged plan (2026-12-16)

Sources: art.md, flow.md, systems.md and ui.md in this folder. They draw on fan wikis, DevForum posts and guide writeups for Steal a Brainrot, Grow a Garden, Pet Simulator 99, Adopt Me and Fisch. We copy patterns only.

## Tier 1: quick wins (about 1 day each, no save change)
1. **Lighting pass.** Brighter ambient, soft lighting, gentle bloom. 0 parts. (art)
2. **Clean HUD.** One coin pill instead of the 5-line stats stack. Coins fly into the pill on every buy or claim. Popups only for rare catches, milestones and new regions; a failed buy shakes the button. (ui)
3. **Readable tanks.** Fish tags readable from the road (MaxDistance 120, bigger $/s). A hero stand at the tank front for your best fish. (art)
4. **Server luck event.** "Lucky Waters" every 10 min: 2 min of x2 luck with a countdown and a banner, in sync across servers via `os.time()`. (flow + systems)
5. **Catch banner and Visit.** A server-wide banner on Epic+ catches with a Visit button to that player's tank. (flow)
6. **Leaderboards.** Best income and discoveries, shown in the lobby. (systems)

## Tier 2: medium
7. **Fewer menu tiles.** 4 tiles (Shop, Index, Rewards, Inventory). Upgrades and Rods live at world stalls. (ui)
8. **Hub plaza.** A landmark lighthouse, the shops together, and a show tank parading each region's animals. (art)
9. **Timed rare.** A guaranteed rare swimmer in the dive every 5 min, posted on the dock board. (flow)
10. **Rotating Bait Merchant.** Stock changes every 5 min. Save change. (systems)
11. **Rebirth ("Renovate").** Resets coins, rod, slots and reach for a permanent income bonus; the Index and luck stay. Save change. (systems)
12. **Custom icon set.** Replaces the emoji. (ui + art)

## Tier 3: rejected by the user (2026-12-17): no stealing of any kind
13. **Steal ("Poach").**
    - Take one fish from another player's tank and carry it home, reusing HoldFish.
    - Fairness: a 45-60 s tank lock after a theft, the thief is slow and drops the fish on a hit, a 30-min shield for new players, a pinned best fish that can't be taken, and Index and luck are never lost.
    - Large: 3-4 days plus a qa-rabbit dupe review.
    - Alternative: "Borrow", which is opt-in and has no permanent loss.
