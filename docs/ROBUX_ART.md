# Robux item art

Art for every Robux item in `src/shared/Config/Shop.luau` (3 game passes, 10 developer products), made with ForgeGUI (https://forgegui.com/create), an AI asset generator for game creators.

## The items

| id | Name | Kind | Gives | Robux | Item color |
|---|---|---|---|---|---|
| luckCharm | Lucky Charm | game pass | x1.5 luck forever | 199 | #2F9BFF |
| goldenCharm | Golden Charm | game pass | x2 luck forever | 449 | #FFB020 |
| fastReveal | Fast Reveal | game pass | skip the catch reveal | 99 | #B36BFF |
| luckPotion | Luck Potion | product | luck boost, 10 min | 15 | #3ED34A |
| coinPotion | Coin Potion | product | coin boost, 10 min | 15 | #FFD23F |
| superCast1 | Super Lucky Cast | product | next cast: every fish x5 luck, x3 Shiny/Prismatic chance | 25 | #FFC233 |
| superCast5 | 5 Super Lucky Casts | product | 5 x the above | 99 | #FFA51F |
| luck1 | Lucky Clover | product | luck boost, 1 h | 49 | #3ED34A |
| luck3 | Clover Pile | product | luck boost, 3 h | 129 | #2BB33A |
| coins1 | Coin Bag | product | coin boost, 1 h | 49 | #FFB020 |
| coins3 | Coin Chest | product | coin boost, 3 h | 129 | #FF9F1C |
| bundle1 | Starter Bundle | product | luck + coin boost, 1 h | 79 | #2F9BFF |
| bundle6 | Mega Bundle | product | luck + coin boost, 6 h | 349 | #A35CFF |
| luckPack5 | 5 Lucky Boosts | product | 5 luck boosts | see Shop.luau | #3ED34A |
| reach2x | 2x Reach | pass | doubles Reach | see Shop.luau | #FF7A1F |
| prismaticEggs10 | 10 Prismatic Eggs | product | 10 eggs (art shows 11) | see Shop.luau | rainbow |

The last three are ChatGPT images on magenta, keyed to transparent (art fills 90%). Uploaded as Decals in Creator Hub 2026-12-20; the ids below are the Decal image ids (a Decal asset id does not draw in an ImageLabel): luckPack5 131664343370286, reach2x 133547426914565, prismaticEggs10 88698274774607; ids are in Shop.luau. `reach2xSale` reuses reach2x; `fastRevealSale` reuses the fastReveal id.

## How top simulators present pass and product icons

What Roblox does with the image:
- Upload a square PNG. 512x512 is the common size; 1024x1024 also works. Non-square images are not meant for passes or products.
- Roblox shows game pass icons in a circle. Keep everything important inside a centered circle; the corners get cut.
- Every icon goes through moderation before players see it.
- In the purchase prompt and on the store page the icon is small (about 100-150 px). On a phone it is smaller still, so the item must read at 64 px.

The common pattern in high-CCU simulators (Pet Simulator 99, Grow a Garden, Bee Swarm, Fisch and similar):
- One big object in the middle, filling about 70-80% of the circle. No scenes, no characters.
- A glossy, chunky 3D cartoon render with a thick dark outline (stroke) around the object, so it separates from any background.
- A bright background in the item's category color: a radial gradient (light center, darker edge) with soft light rays. One color per category (green = luck, gold = coins, purple = premium).
- A few sparkles or a soft glow behind the object. More glow for the more expensive item.
- Quantity shown by more objects (a pile, a stack, a chest), not by words. A big "x2" is sometimes added on luck/coin passes; it is put on afterwards, not generated.
- Sets look like a set: the same light, outline and background style on every icon. Generic icons that could belong to any game get criticized; a theme element (here: water drops, bubbles, a fishing hook or bobber) fixes that.

## Our style

- The look of the game thumbnails (`assets/thumbnails/`): bright, saturated, glossy cartoon with dark outlines and an ocean feel. Icons use the same finish but show one object only.
- Every icon has: one centered object, thick dark navy outline, soft top-left light with a white rim highlight, radial gradient background in the item color from the table above, 3-6 small white sparkles, a few bubbles or water droplets (our ocean signature).
- No text, letters or numbers in the generated image. AI text comes out wrong, and our numbers live in the shop card.
- Tier signal: the bigger pack has more objects and a stronger glow than the small one. The shape family stays the same, so the pair reads as small and large of one thing.
- Fish-themed details where they fit: coins stamped with a fish, charms shaped like a fishing bobber, a hook on the Super Cast.

## Making them in ForgeGUI

### Before you start
- In ForgeGUI, open My Account and turn off "Publish free generations". Generations made with free credits can otherwise go into ForgeGUI's public Asset Catalog, which would show our shop art before launch.
- ForgeGUI says generated assets are yours with full commercial use rights.
- Use the icon / image asset type at aspect ratio 1:1. Download the largest size offered.

### Shared style text
Add this to the end of every prompt below (ForgeGUI takes plain descriptive prompts):

> Roblox simulator shop icon, one glossy 3D cartoon object centered, chunky rounded shapes, thick dark navy outline around the object, bright saturated colors, soft light from the top left with a white rim highlight, smooth radial gradient background with soft light rays, a few small white sparkles and bubbles, the object fills the middle 75% of the square and stays inside a centered circle, square 1:1, no text, no letters, no numbers, no logo, no people.

If the result still has text, frames, borders, a person, a busy scene, a realistic photo look, thin spikes or a dull color, say "no ..." for that thing at the end of the prompt and generate again.

### Style reference plan (so the set matches)
1. Generate `luckPotion` first, text only. Generate until one looks right; this is the master icon.
   - If the first tries miss our look, add `assets/thumbnails/icon_20_rainbow_egg.png` as the style reference once (for outline and color), then drop it. It has a person in it, so do not keep it as the reference.
2. Upload the approved `luckPotion` as the style reference for every other icon.
3. Make the pairs in order, small one first. Then use the small one as a second reference for the large one:

| Family | Make first | Then |
|---|---|---|
| Potions | luckPotion | coinPotion |
| Charms (passes) | luckCharm | goldenCharm |
| Super Casts | superCast1 | superCast5 |
| Clovers | luck1 | luck3 |
| Coins | coins1 | coins3 |
| Bundles | bundle1 | bundle6 |
| alone | fastReveal | |

4. Save each download as `assets/robux/raw/<id>.png` (the id from the table, for example `raw/luckCharm.png`).

### Prompts, one per item
Each line is the item part; add the shared style text after it.

- **luckPotion**: A round glass potion bottle with a cork, filled with glowing bright green liquid, a small four-leaf clover floating inside, tiny bubbles rising. Bright green background (#3ED34A).
- **coinPotion**: The same round glass potion bottle with a cork, filled with glowing golden liquid, one shiny gold coin stamped with a fish floating inside, tiny bubbles rising. Warm yellow background (#FFD23F).
- **luckCharm**: A glossy blue glass charm pendant shaped like a round fishing bobber, a bright green four-leaf clover inside it, hanging from a small gold ring. Sky blue background (#2F9BFF).
- **goldenCharm**: The same fishing bobber charm pendant, now made of shiny polished gold with a small gold crown on top and a green clover gem in the middle, strong warm glow behind it, more sparkles. Rich gold-orange background (#FFB020).
- **fastReveal**: A white egg with purple spots cracking open with a burst of light, two bold rounded fast-forward arrow shapes in bright purple across the front of the egg. Purple background (#B36BFF).
- **superCast1**: One big shiny golden fishing hook with a large glowing yellow star hanging on it, a short sparkle trail. Golden yellow background (#FFC233).
- **superCast5**: The same golden fishing hook with five glowing yellow stars fanned out behind it in an arc, stronger glow and more sparkles. Orange-gold background (#FFA51F).
- **luck1**: One big glossy four-leaf clover with fat round leaves, a few water drops on the leaves. Bright green background (#3ED34A).
- **luck3**: A bunch of three glossy four-leaf clovers with fat round leaves, tied together with a gold ribbon, water drops on the leaves, stronger glow. Deep green background (#2BB33A).
- **coins1**: A small tan cloth sack tied with a rope, overflowing with shiny gold coins stamped with a fish, two coins falling out. Gold-orange background (#FFB020).
- **coins3**: A wooden treasure chest with gold trim, lid open, overflowing with shiny gold coins stamped with a fish and a few white pearls, strong warm glow. Orange background (#FF9F1C).
- **bundle1**: A blue gift box with a gold ribbon and bow, a green four-leaf clover and one gold coin stamped with a fish resting on the lid. Sky blue background (#2F9BFF).
- **bundle6**: A large glowing purple gift box with a gold ribbon, the lid lifted, green four-leaf clovers and a pile of gold fish coins spilling out, a big cut diamond on top, strong glow and many sparkles. Purple background (#A35CFF).

## Post-processing

1. Put the downloads in `assets/robux/raw/<id>.png`.
2. Run:
   ```
   "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python assets/robux/process.py
   ```
   It writes `assets/robux/<id>.png` (512x512, the file to upload) and `assets/robux/check/<id>_64.png`. It skips any image that is not square.
3. Look at the 64 px copies side by side. If two icons are hard to tell apart, or an item is not clear, regenerate it (change the object, not only the color).
4. No outline step: the outline comes from the prompt. If one icon lacks it, regenerate rather than paint it on.

## Upload and wire-up

1. Creator Dashboard, the experience, Monetization:
   - Passes: open each pass and upload `assets/robux/<id>.png` as its icon.
   - Developer Products: open each product and upload its icon.
   These are the images players see in the purchase prompt and on the store page.
2. For the in-game shop, also upload each PNG once as an image asset (Studio Asset Manager, Bulk Import, or Creator Hub, Development Items). Copy each asset id.
3. In `src/shared/Config/Shop.luau`, add to each item: `image = "rbxassetid://<asset id>",` and add `image: string?,` to the `Item` type.
4. `ShopPanel` then shows an ImageLabel with `item.image` when it is set, and the emoji `item.icon` when it is not (that change belongs to the shop panel's owner).
5. Game passes can also be shown without a second upload with `rbxthumb://type=GamePass&id=<gamePassId>&w=150&h=150`. Developer products have no such shortcut, so the image asset route above is used for all 13 to keep one rule.

## Sources

- https://forgegui.com/create
- https://create.roblox.com/docs/production/publishing/experience-icons
- https://devforum.roblox.com/t/what-is-the-gamepass-reccomended-size/281259
- https://devforum.roblox.com/t/what-size-should-dev-product-images-be/598338
- https://devforum.roblox.com/t/gamepass-icons-being-resized-incorrectly-not-square/2402237/3
- https://devforum.roblox.com/t/thoughts-on-these-gamepass-icons/2513425
- https://devforum.roblox.com/t/first-timegamepass-icons/1005248
- https://pet-simulator.fandom.com/wiki/Gamepasses_(Pet_Simulator_99)
