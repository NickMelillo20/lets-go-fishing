# UI research: HUD and menus in top Roblox pet/steal/garden hits

Scope: what is on screen, button style, currency, shop/inventory layout, popup discipline, buy/reward juice.
Sources are guides and Roblox docs; items marked (obs) come from the games' public screenshots and play, not a written source.

## What hits do
- **Few always-on buttons.** Steal a Brainrot's HUD is one left stack of 4 square buttons: Shop, Rebirth, Index, Codes ([allthings.how](https://allthings.how/how-the-money-loop-works-in-steal-a-brainrot-belt-base-and-tool-shop/), [beebom](https://beebom.com/steal-a-brainrot-rebirth-guide-levels-and-rewards/amp/)). Grow a Garden keeps a similarly short list (obs). Everything else lives in the world.
- **World stalls carry the coin shops.** Brainrot's coin gear is sold at a striped stall by the belt, and the HUD Shop button is only the Robux store ([allthings.how](https://allthings.how/how-the-money-loop-works-in-steal-a-brainrot-belt-base-and-tool-shop/)). Grow a Garden's Seed and Gear shops are NPC stalls facing each other ([deltiasgaming](https://deltiasgaming.com/?p=207402)).
- **Shop = vertical list of big cards.** Each card has an image, a name, a stock count and one fat green price button. A visible restock timer (about 5 min) gives a reason to come back ([gag.gg](https://gag.gg/guides/seed-restock-and-values), [nerdschalk](https://nerdschalk.com/grow-a-garden-2-shop-restock-times/)).
- **Currency is one pill.** It shows a coin icon and a short number (1.2M), sits in a fixed corner, and has a "+" that opens the shop (PS99 and Adopt Me, obs). Income/s sits in the world, on the plot or the animal, not in the HUD (Brainrot floating $/s over each brainrot, obs).
- **Chunky, icon-first buttons.** Custom image icons with a thick dark outline and a short caption below; the same palette across the whole game (obs; style kits: [BuiltByBit](https://builtbybit.com/resources/modern-cartoon-simulator-ui.109159/)). Buttons sit in colored containers so they read as tappable ([Roblox UI/UX](https://create.roblox.com/docs/production/game-design/ui-ux-design)).
- **Mobile first.** Design for phones first and plan around the Roblox top bar and core UI ([DevForum tips](https://devforum.roblox.com/t/3074034)). Test on several emulated devices and aspect ratios ([Roblox UI/UX](https://create.roblox.com/docs/production/game-design/ui-ux-design)).
- **Popup discipline.** Big banners only for rare events: server-wide rare hatch, rebirth, a level-up. Routine success (bought, placed, collected) gets no text, only juice. Failures show as a red shake on the button or a short red line (obs).
- **Juice on buys and rewards.** Coin icons fly into the currency pill, the pill punches and counts up, sparkles burst, and a sound plays per tier. A claimed reward bursts from the card into the pill (PS99, obs).
- **Red dot = do something now.** A notification badge appears only when there is a claimable reward or something new (obs).

## Where we fall short (files read only; ui-rabbit owns Hud/UpgradePanel/RodPanel)
- `src/client/Hud.luau` lines 110-170 build 8 always-on tiles (Shop, Quests, Index, Inventory, Rewards, Upgrade, Aquarium, Settings). That is twice Brainrot's count. On a 640x360 phone, the touch layout stacks them top-left in the thumb's dead zone.
- The tiles use emoji icons (`🛒 📜 📖 ⭐ ⚙️`). Emoji render differently per platform, look thin at small sizes and clash with each other. Hits use one custom icon set.
- The stats block (`Hud.luau` lines 51-55) is 5 stacked text lines: luck, eggs, reach, income, coins. There is no coin icon, no pill, no "+" to the shop. Luck and reach are reference numbers that belong in their panels, not on screen at all times.
- Per-animal income is shown only in a toast and in the Aquarium panel. There is no floating $/s over animals in the tank (art/AquariumLife).
- Every routine action is a toast. Examples: `ZooService.luau:239` "Placed X! +N/s", `ShopService.luau:57` "... active!", `EconomyService.luau:60` upgrade bought. `src/client/Toasts.luau` shows all of them top-center at y=70 for 3-6 s, so they stack over the objective label and milestone bar.
- Failures are toasts too ("Need N coins.", `EconomyService.luau:27`, `ShopService.luau:86`). Hits grey or shake the price button and skip the text.
- The buy juice is the coin counter punch plus a floating +/- (`Hud.luau` lines 289-301). It is good, but there is no fly-to-pill coins effect and no burst on a reward claim.
- `src/client/ShopPanel.luau` lines 35-170 put passes, Robux packs and coin items in one 3-column grid in one panel. Hits split the Robux store (HUD button) from coin goods (world stall). Each card should have one big price button.
- No restock or come-back timer is visible anywhere in the HUD or the shops.

## Top 5 fixes (ranked)
1. Cut the HUD to 4 tiles (Shop, Index, Rewards, Inventory); move Quests, Upgrade, Aquarium and Settings to world stalls or into those panels. Red dot only when claimable. **M**
2. Replace the 5-line stats stack with one coin pill: icon, short number and "+" to the shop. Move luck and reach into the Index and Rewards panels. **S**
3. Toast diet: drop success toasts for place, buy and upgrade, and use juice instead. Make failures a red shake on the button. Keep banners for rare catches, milestones and region unlocks only. **S**
4. Fly-to-pill coin burst plus a sound on every buy, sell and claim. Reuse the existing float in `Hud.luau` lines 289-301 and skip it when reduced motion is on. **S**
5. Swap emoji for one custom outlined icon set (ImageLabels, 9 icons) on all tiles and cards. **M** (art-rabbit makes the icons)
