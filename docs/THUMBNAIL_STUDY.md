# Thumbnail study notes

thumbnail-rabbit's notebook. The pictures themselves are listed in `THUMBNAILS.md`.

Every claim has a mark:
- **[R]** Roblox says so in its docs or a staff post. Follow it.
- **[D]** Data from outside Roblox. Useful, but it shows what goes together, not what causes clicks.
- **[C]** Craft advice from artists and tutorials.
- **[O]** Our own judgment. Replace it when our own numbers disagree.

Our own click numbers beat everything here. We have none yet.

## 1. Roblox rules and facts (read 2026-12-19)

**Format**
- Thumbnail: 16:9, 1920 x 1080. Roblox stretches anything else. Up to 10 on the game page. [R1]
- Icon: square, 512 x 512. Roblox also shows it at 150 x 150. [R2]
- **Nothing important at the bottom of a thumbnail.** The player count can cover it. [R1]

**What we may show**
- Icon, thumbnails, title and description must show the real gameplay. [R1]
- Ads must not make "deceptive or unrealistic claims", and must not contain things that look like buttons but are not. [R3]
- Suitable for everyone. Not allowed: heavy blood, violent contact, guns pointed at someone, horrifying characters (open wounds, organs, bleeding eyes), gambling scenes. [R2] Our monsters stay toy-like: big teeth and angry brows are fine, wounds are not. [O]
- Videos only show real footage, without voice-over, songs with words, or claims such as "50% off". [R1]

**How Roblox tests pictures (thumbnail personalization)**
- Starts with 2 or more active pictures on the Home Page tab. It tries all, then shows each group of players its winner. [R1]
- Keep up to 5 active, and make them really different: another scene, another feeling. Similar ones teach it nothing. [R4]
- Leave a test alone for at least 7 days, or until the next content update. [R4]
- The number to watch is **qualified play through rate (qPTR)**: real play sessions divided by times shown on Home. A click that leaves at once does not count. [R1]
- Average gain in Roblox's own tests: +8.5%. [R1] A later staff post says +12%. [R4]
- qPTR often dips when Roblox suddenly shows the game to many new people. Do not panic and swap pictures. [R4]

**Ads (Ads Manager)**
- An ad is a thumbnail in a sponsored tile. Up to 25 per campaign, shown evenly, so it is also a fair test. [R5]
- Goal "All plays" is the one for testing thumbnails. The goal and the audience cannot change after publishing. [R5]
- Changing Robux into ad credits **cannot be undone**. Only the user does that. [R5]
- What ad players do does not count for the game's place in Recommended For You. [R5]

**Why honest pictures also win**
- The first signal in Roblox's ranking list is the bounce rate: players who leave within about a minute. It counts against the game. [R6] A picture that promises something the first minute does not show buys clicks and loses ranking. [O]

## 2. What the data says
- vidIQ, 500 breakout YouTube videos: a face in 69% of them, 80% in the top 50. High contrast did not rise with success. Most used three words or fewer. [D1]
- The same study: only about 5% used an exaggerated expression. **This goes against our style**: nearly all our faces scream or grin. Test one calm or sly face against a screaming one. [D1]
- CollabPals votes: a big face beat no face 63 times in 100. These are votes, not clicks. [D2]
- YouTube viewers are not Roblox players, so treat these as ideas to test. [O]

## 3. Composition
- One sentence must describe the picture. If it needs "and", cut something. [O]
- One hero, 35 to 60% of the frame. A second subject only as contrast: tiny next to giant, poor next to rich. [O]
- Build in three layers: something near (hat, dock edge), the hero, a simple background. [C]
- Point everything at the hero: arms, the rod, light rays, the fisher's eyes. [C]
- Show the moment before the result: the egg cracks, the line is tight. [O]
- Text: 3 words at most, in the top 20%, letters at least 12% of the height. [O]

## 4. Color theory
- **Value (light and dark) comes first.** The picture must work in gray. Give the hero the strongest light-dark edge and keep the background in the middle. [C1]
- **Opposite colors** (blue and orange, purple and yellow) shout loudest. One must lead: about 70% background, 20% hero, 10% accent. At half and half they fight. [C2, split is O]
- **Saturation is a budget.** If everything is bright, nothing is. Full saturation goes to the hero and the effect; the background stays calmer. [C2]
- **One strange color is a target.** The eye goes to the only red thing in a blue picture. [C1]
- **Temperature:** warm comes forward, cold goes back. Warm fisher, cold sea. [C]
- What our colors mean, the same in every picture: gray = common, gold = secret, green = coins, rainbow = Prismatic, red = danger. [O]
- Never let color carry the message alone. About 1 man in 12 is red-green color-blind. Add size, shape or a word. [C]

## 5. Light
- **Key:** one main light, high and to one side. It models the face.
- **Fill:** at most half the key, down to an eighth for drama. [C3] Our `studio()` is about 1:3.5. For monsters try 1:6. [O]
- **Rim:** strong lights behind the hero that draw a bright edge. This is what cuts the hero out of a dark background. Give it the opposite temperature of the key: warm face, cyan edge. [C3, color is O]
- **Ambient shadow:** the dark crease where things touch. Without it, things float and look like plastic. Let the fisher cast a shadow on the dock and the boat. [C]
- **Light with a reason:** lightning, a glowing egg and neon must also color the fisher and the water. Add a real light in the same color next to each effect. [C]
- **The plastic look** comes from one roughness for everything and big even lights. Change the roughness (wet fish 0.1 to 0.25, cloth 0.8, skin 0.5), add clearcoat to fish and let some light through fins. [O]

**Volumetric light (god rays) in Blender**
- Put a box with a Principled Volume around the scene, low density (start 0.02 to 0.08). Beams need something to cut them: a gap, clouds, the water's surface. [C4]
- A small, strong light gives sharp beams; a big one gives soft fog. [C4]
- Anisotropy 0.3 to 0.7 throws the light forward, so the beams flare when the light is behind the hero. [C5, range is O]
- It is slow and grainy. `beam()` fakes one ray with a see-through shape and is enough for most pictures. Use the real one when fog must wrap around the hero. [O]
- Underwater: rays from the top, blue-green fog, and less contrast the further away something is. [C]

## 6. Effects (VFX)
- An effect has a job: point at the hero or show power. If it does neither, remove it. [C6]
- **Main and side effects.** The main one is bright, sharp and has a clear shape. Side ones (sparks, mist) are dim, soft and few. [C6]
- **Size equals importance.** A Secret gets a bigger effect than a Common. [C6]
- Save pure white for one spot: the core of the bolt, the point of impact. [C6]
- **Shapes talk:** spikes are danger, circles are safe or magical, lines are speed. [C]
- Recipe for energy: thin white core, colored edge, wide soft glow, and light on the things around it. That is `lightning()`. [O]
- Glow planes must not cross each other, or you see hard edges. Give each its own depth (learned 2026-12-19 on the kraken). [O]
- Splash, bubbles and coins: three sizes, flying away from the point of action, never evenly spread. [C]

## 7. Faces and characters
- Big eyes with a light spot, brows that show the mood, one clear mouth shape. Check teeth, lips and gums up close. [O]
- The fisher is the brand: yellow hat with a red band, orange vest. **Keep both.** Change the pose, the feeling, the tool and one extra (goggles, gold rod, net, sunglasses). [O]
- Do not use the same expression in two active pictures. [O]
- Line and hook: the line must touch the rod tip and the hook; the part of the hook in the fish is hidden (user call 2026-12-19). [O]

- **Next: the fisher must look like a real Roblox character** (user call 2026-12-19): smaller rounded head, brown layered hair, simple face with a cheeky grin, slim blocky limbs, poses with motion. Change `fisher()` and `face()`, then render every picture again. [O]
- **Style model: `13_normal_shiny_prismatic.png`** (user call 2026-12-19). [O]
  - Man: yellow bucket hat with a brown band, brown hair, orange vest with dark straps, blue shirt, dark trousers. Wide shoulders, big blocky arms, simple flat face: small black oval eyes when sad, wide eyes and a huge grin when happy.
  - Look: a drawn 3D cartoon with a black outline around every main thing, soft shading, and a light edge.
  - Layout: hard vertical panels that go from dull blue-gray to gold to orange rays. The fish and its tank grow from panel to panel.
  - Words: fat letters with a thick black edge. White = normal, yellow = shiny, rainbow = prismatic.

- **The user's favorites** (2026-12-20): the rainbow shark, the black "SECRET?!" squid, and picture 14. Make more like these. [O]
  - Same layout in all three: the man on the left, leaning back with one foot up, rod bent hard. The creature on the right is 2 to 4 times his size and bursts out of the water.
  - Bright blue sky and turquoise sea. The creature is the only rainbow thing, with a warm glow behind it.
  - One extra that sells it: gold coins flying, a giant "?", or sparkles. At most one or two words, top left.
  - The line goes to the mouth and never across the face.
  - How pictures 15 to 20 were made: vidIQ `image_generate` with the three favorites as `referenceImages`, one prompt per picture that names the side, pose, creature, light, exact words and what must not be there. 12 credits each; ask the user before spending. Check hands, reels, teeth and the line after every picture: it likes to draw a second line or reel.

## 8. Marketing around the picture
- **The path:** seen on Home, click, game page, play, first minute, comes back. The picture only wins the first step. If clicks are good and plays are bad, look at the game page. If plays are good and people leave, look at the first minute. [O]
- **Icon and thumbnails are a team.** The icon is the same face for months. Thumbnails change with updates. [O]
- **Reasons to click:** "what is it?" (egg, Secret), "I want that" (rich tank), "can he win?" (kraken, shark), "I can do that too" (calm pond cast). Keep one of each active, so Roblox can find who likes what. [O]
- **Change one thing at a time** when you compare two versions: the face or the text, not both. Active pictures on Home must differ a lot; test versions in an ad must differ a little. [O]
- **Updates:** new region or event = new thumbnail the same day, and keep the old winner running. [R4]
- **Word choice:** numbers beat adjectives. "1 IN 25,000" says more than "VERY RARE". [O]
- **Looking at other games:** note the pattern (layout, color split, promise), never copy characters, names or logos. [O]

## 9. Numbers we may print
Checked in `src/shared/Config` on 2026-12-19. Check again before use. The game pays coins, so write "COINS" or "/S", not "$".

| Idea | True today | Not true today |
|---|---|---|
| Income | 5/s (Common, region 1) to 400K/s (Secret, region 8), x10 as a Prismatic, x100 as a Cosmic: 40M/s | 1B/s, 400B/s (planned, user call) |
| Odds | Good 1 in 6, Shiny 1 in 64, Prismatic 1 in 1,000, Cosmic 1 in 25,000 | 1 in 10,000,000 for the rainbow Pufferfish |
| Variants | Normal x1, Shiny x3, Prismatic x10 | |
| Depth | 0 to 100,000 m, 8 regions | |
| Rods | Twig Rod free, Trident Rod 10 billion coins | |
| Levels | Players have no level | LEVEL 1 vs LEVEL 999 |

"1 IN 10,000,000" and "+400B/S" stay in the pictures because the user chose them. Tell the user again before either one is uploaded: Roblox wants claims to be true.

## 10. Review of our pictures at 160 x 90 (2026-12-19)
Made with `tools/blender/thumb_check.py`.

| Picture | Reads? | Problem |
|---|---|---|
| 01 monster below | Yes | The fisher is small, the fish carries it |
| 02 mythic catch | Yes | "MYTHIC!" is at the bottom, where the player count goes. In gray the octopus fades into the rays |
| 03 mystery egg | Partly | Four subjects. The monsters below are too dark |
| 04 common vs secret | Yes, best idea | Two small fish; the Secret side could be much bigger |
| 05 deepest | Yes | None |
| 06 tug of war | Yes | None |
| 07 rich tank | Partly | Very busy; the gray version is noise around a face. The tank itself does not read |
| 08 free vs 10 billion | Yes | The rods are thin |
| 09 kraken | Yes | The fisher is small, the bolts help |
| 10 prismatic | Yes | The text is at the bottom, where the player count goes |
| 11 pond cast | Partly | Everything is small; a calm scene without one hero |
| 12 tiny vs. giant tank | Yes | The kraken and the manta are only shapes at this size |

## 11. Ideas to make next
From the user's review, 2026-12-19. Printed numbers changed to true ones.

1. **Tiny tank vs. giant tank.** Made 2026-12-19 as picture 12.
2. **Normal vs. Shiny vs. Prismatic.** Done 2026-12-19 as picture 13 (the user's picture).
3. **How deep can you go?** The fisher hangs on a line; the sea gets darker in bands, with a huge eye at the bottom.
4. **The rarest fish?!** A black shape with a "?" and a gold edge light. The fisher covers his mouth.
5. **1 IN 6 vs. 1 IN 25,000.** Same layout as common vs. secret.
6. **Noob vs. pro.** Twig rod and a boot against the trident rod and a glowing catch.

Fixes: text of 02 and 10 to the top; stronger edge light and ambient shadow in all; new poses and tools for the fisher.

Order the user's review suggests: icon 01, then 04, 10, 09, 03, 07. Roblox runs up to 5 at once, and these 5 are different enough to learn from.

## 12. Our own results
Fill this in from the Creator Dashboard after each 7-day test. It is the most valuable table here.

| Dates | Picture | Times shown | qPTR | Average playtime | Best group | What we learned |
|---|---|---|---|---|---|---|

## Sources
- [R1] [Roblox: Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails)
- [R2] [Roblox: Icons](https://create.roblox.com/docs/production/publishing/experience-icons)
- [R3] [Roblox: Advertising Standards](https://en.help.roblox.com/hc/en-us/articles/13722260778260-Advertising-Standards). Only seen through a search result: the page blocks automated reading. Read it in full in a browser before the first ad.
- [R4] [Roblox staff: 5 tips for thumbnail personalization](https://devforum.roblox.com/t/5-tips-from-roblox-staff-to-get-the-most-out-of-thumbnail-personalization/3471689) (2025)
- [R5] [Roblox: Ads Manager](https://create.roblox.com/docs/production/promotion/ads-manager)
- [R6] [Roblox: Discovery](https://create.roblox.com/docs/discovery)
- [D1] [vidIQ: 500 breakout thumbnails](https://vidiq.com/research/youtube-thumbnail-study/) (2026). Sells thumbnail tools.
- [D2] [CollabPals: thumbnail votes](https://www.collabpals.com/research/youtube-thumbnail-tests) (search summary only)
- [C1] [Game Developer: reduce visual confusion](https://gamedeveloper.com/design/how-to-reduce-visual-confusion-in-your-game) (search summary only)
- [C2] [Pixune: color theory in game art](https://pixune.com/blog/color-theory-in-game-art-basics-and-complementary/) (search summary only)
- [C3] [3dRender: three-point lighting](https://3drender.com/light/3point.html) (search summary only)
- [C4] [Blender Artists: god rays](https://blenderartists.org/t/god-rays-the-ultimate-discussion/1409820) (search summary only)
- [C5] [Blender manual: volume](https://docs.blender.org/manual/en/4.5/render/materials/components/volume.html) (search summary only)
- [C6] [VFX Apprentice: 10 tips from the League of Legends VFX guide](https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips)
