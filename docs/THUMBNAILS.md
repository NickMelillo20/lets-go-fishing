# Thumbnails and ads

Owner: thumbnail-rabbit. His notes on rules, color, light, effects and marketing: `THUMBNAIL_STUDY.md`.

Pictures: `assets/thumbnails/` (24 at 1920 x 1080, 3 game icons at 512 x 512, the sizes Roblox recommends). Source: `tools/blender/thumbnails.py`,
with the animals from
`tools/blender/hero_fish.py`: high-detail versions made only for pictures (the models in the game are lighter). Add `--square` for an icon.

```
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python tools/blender/thumbnails.py -- --only 01,04 --draft
```

## What good thumbnails share
Studied 2026-12-19: 15 MrBeast thumbnails and the Roblox charts (Top Trending, Up-and-Coming).

| Pattern | MrBeast | Roblox charts | Our rule |
|---|---|---|---|
| One idea, read in half a second | A man on an ice floe | An egg with a "?" | One sentence must describe the picture |
| A face with a big emotion | Almost every one, often a third of the frame | Grin, tears, anger | Huge eyes, open mouth or clenched teeth |
| A question left open | Knife at the face, 100 police cars | "?" on the egg, 17 hours left | Show the moment before the result |
| Size contrast | One man against a wall of cars | Small player, giant siren monster | Tiny fisher, giant animal |
| Contrast pairs | BEFORE / AFTER, 57 C / -71 C | Car and the profit it made | Split picture, cold side and warm side |
| Little or no text | 0 to 2 words, fat white with black edge, top corner | Most have none | 3 words at most, never a sentence |
| Few objects | 2 or 3 | 1 or 2 | Fisher + animal + one prop |
| Strong color split | Red or orange on blue | Same, very saturated | Orange vest and yellow hat on blue or purple |
| Subject cut out by light | Bright edge light, soft background | Glow behind the item | Rim lights and a halo behind the hero |
| A number as the stake | DAY 148, $250,000 | +$8,500 | Only numbers that are true in the game |

Not copied: real people, other games' characters, or prizes the game does not give.

## The pictures
| File | Idea | Why it is true in the game |
|---|---|---|
| 01_monster_below | "!!": he hooked something far too big, and it is angry | Midnight Sovereign, Secret, region 6 |
| 02_mythic_catch | MYTHIC! | Crystal Kraken is a Mythic (region 7), shown as a Prismatic |
| 03_mystery_egg | The egg cracks on the dock, monsters wait below | Every catch hatches from an egg |
| 04_common_vs_secret | COMMON / SECRET | Clownfish is Common, Kelp Kraken is Secret |
| 05_deepest | 100,000 M | Depth of the last region; The Forgotten One lives there |
| 06_tug_of_war | The catch is winning | Megalodon, region 8 |
| 07_rich_tank | +400B/S, rave tank | Planned: a fish that earns 400B/s comes later (user call 2026-12-19). Today a region 8 Secret earns 400K/s base |
| 08_free_vs_10b | FREE / 10 BILLION | Coin price of the Twig Rod and the Trident Rod |
| 09_kraken | Small boat, very large problem | Crystal Kraken, Mythic, region 7 |
| 10_prismatic | 1 IN 10,000,000 | User call 2026-12-19. Not the odds of this fish: a Prismatic is 1 in 1,000 base |
| 11_pond_cast | A calm cast off the dock, fish waiting below | Clownfish, Blue Tang, Pufferfish |
| 12_tiny_vs_giant_tank | 5/S / 400K/S: one clownfish in a box, then a gold tank of monsters | Base income of a Clownfish and of The Forgotten One (Secret, region 8) |
| 13_normal_shiny_prismatic | NORMAL / SHINY / PRISMATIC: one Pufferfish, three tanks | The three Index variants. **Style model for all thumbnails** (user call 2026-12-19). The user's own picture, not from `thumbnails.py`; the PRISMATIC letters were recolored, the second row of words at the bottom was removed and the parts under it were painted in |
| 14_puffer_hooked | He hooked a giant rainbow pufferfish | A Prismatic Pufferfish. The user's own picture; only the part of the line in front of the fish was removed |
| 15_rainbow_kraken | A rainbow kraken bursts out at his boat | Crystal Kraken, Mythic, region 7, as a Prismatic |
| 16_secret_leviathan | SECRET?! and a black shape with a "?" | Celestial Leviathan, Secret, region 1 |
| 17_gold_megalodon | A gold shark pulls him off his feet | Megalodon, Epic, region 8, as a Shiny |
| 18_forgotten_one | 100,000 M, night, a sea serpent over his boat | The Forgotten One, Secret, region 8, the depth of that region |
| 19_gold_manta | A gold manta rains coins into his boat | Golden Manta Ray, Mythic, region 1. Animals earn coins in the tank, not in the boat |
| 20_rainbow_egg | A giant egg cracks open, eyes inside | Every catch hatches from an egg |
| 21_noob_pro | NOOB with one clownfish, PRO with a giant golden tank | Remake of the user's own NOOB / PRO picture |
| 22_puffer_odds | 1 IN 10,000,000, a rainbow pufferfish, the man in shock | Remake of picture 10 |
| 23_mythic_kraken | MYTHIC! and a rainbow crystal kraken | Remake of picture 04 |
| 24_egg_dock | The egg cracks on the dock, monsters under his feet | Remake of picture 03 |

### Set of 2026-12-21 (ChatGPT, GPT-6.3 Astra)
Folder `assets/thumbnails/2026-12-21/`, contact sheet `contact_sheet.png` (color, then a 256 px row in color and in gray). Made in ChatGPT with the model **GPT-6.3 Astra** (effort "Light"), our pictures 13 and 14 attached as style references. Raw outputs (1672 x 941, icons 1254 x 1254) are in `assets/source/chatgpt/thumbs_2026-12-21/`; the finals are center-cropped and scaled to 1920 x 1080 and 512 x 512. Built from the chart study in `THUMBNAIL_STUDY.md` section 13. AI art: the creatures are drawn freely and do not match the models in the game exactly.

| File | One sentence | Reason to click | Pattern used | True in the game? |
|---|---|---|---|---|
| 01_gigantic | A fish four times too big bursts out of his tank and he grabs his hat | I want that | Tiny player, huge thing; one word | Yes: size Gigantic (1 in 50 sizes, about 4x Normal in the tank, breaks the surface). Fish shape is invented |
| 02_deepest_50m | His line drops past every region to a giant eye in the void | What is it? | Big number at the top; arc from rod to hook | Yes: The Dreaming Void starts at 50,000,000 m. Region layers are loose drawings of our regions |
| 03_secret_egg | A glowing egg trembles on the dock, about to pop, and the SECRET tag shoots up out of it; he kneels beside it, fists clenched, holding his breath | What is it? | SECRET word; egg as hero | Yes: the caught fish hatches from an egg on the dock, its tag climbs to the real rarity and the egg pops. No odds printed (rarity odds are being rebalanced). v2 2026-12-21: no eye peeking out, no "shh"; v1 kept in `assets/source/chatgpt/thumbs_2026-12-21/03_secret_egg_v1.png` |
| 04_cosmic_odds | He proudly holds a galaxy fish: 1 IN 25,000 | I want that | Odds as the hook | Yes: Cosmic is 1 in 25,000 base (`Config/Shines`) |
| 05_leviathan_pull | His hook hangs in the water and a giant glowing sea serpent swims up to it; he points at it, thrilled | I want that | Tiny player, huge thing; no text | Yes: the hook hangs, fish swim to it, you tap the one you want. Plain blue shirt. The file name is kept; there is no pull any more. v2 2026-12-21: no tug of war, no plaid; v1 kept in `assets/source/chatgpt/thumbs_2026-12-21/05_leviathan_pull_v1.png` |
| 06_twig_to_void | Bored with a twig, thrilled with the Void Rod | I can do that too | Before / after with a big arrow | Yes: Twig Rod is free, Void Rod is the last rod (10Qa coins) |
| 07_coin_tank | Coins pour out of his tank of monsters: 3B/S | I want that | Income per second as the hook | Yes today: The Dreamer Below (Secret, region 16) earns 3B/s base. Check again after the fish rebalance of 2026-12-21 |
| 08_pick_one | Your hands, your rod, a rainbow fish right by your hook | I can do that too | First-person hands | Yes: you choose the fish you catch |
| icon_a_golden_face | His amazed face next to a huge golden fish | | Icon = close crop | Shiny gold is a real variant |
| icon_b_rainbow_leap | He grins with his rod, a rainbow fish leaps behind him | | Icon = close crop | Prismatic is a real variant |

**Test first:** `05_leviathan_pull`, `04_cosmic_odds`, `01_gigantic`, `02_deepest_50m`, `08_pick_one`. They cover all four reasons to click and look very different from each other, which is what thumbnail personalization needs [R4]. 05 keeps the big-creature-from-water look of the top fishing games, but shows our real hook-and-pick moment instead of their reel fight; 04 and 02 carry a big number, the most common hook on the charts; 08 is the only first-person picture.

**A/B order** (one 7-day round each, leave each alone; fill in `THUMBNAIL_STUDY.md` section 12 after every round):
1. Home set: 05, 04, 01, 02, 08.
2. Replace the weakest two by qPTR with 03 and 07.
3. Ads Manager, a fair even split: 07 (3B/S) against 04 (1 IN 25,000): number type, money against odds.
4. Ads: 06 against the winner of round 1: before/after against a single hero.
5. Icon: icon_b against the current icon, then icon_a against the winner. Change the icon only between thumbnail rounds.

**Text ideas** (title stays "Lets Go Fishing"; no event tags until there is a real update):
| Picture | Title idea | Description first line | Promo / ad text |
|---|---|---|---|
| 01_gigantic | Lets Go Fishing: GIGANTIC fish | Catch fish so big they break out of your tank. | Your tank is too small. |
| 02_deepest_50m | Lets Go Fishing: 50,000,000 M deep | Cast deeper through 16 ocean regions, down to The Dreaming Void. | How deep can you cast? |
| 03_secret_egg | Lets Go Fishing: SECRET fish | Every catch hatches on the dock. Some are Secret. | Will yours be Secret? |
| 04_cosmic_odds | Lets Go Fishing: 1 in 25,000 | Hunt Shiny, Prismatic and Cosmic fish. | Can you find a Cosmic? |
| 05_leviathan_pull | Lets Go Fishing: Leviathan | From clownfish to leviathans: 128 fish, 16 regions. | Something big is coming. |
| 06_twig_to_void | Lets Go Fishing: Twig to Void Rod | Start with a twig. End with the Void Rod. | 29 rods. One Void. |
| 07_coin_tank | Lets Go Fishing: 3B/S tank | Fill your aquarium and earn coins every second. | Your fish pay you. |
| 08_pick_one | Lets Go Fishing: pick your fish | Fish swim up to your hook: you pick the one you catch. | Which one would you pick? |

`icon_20_rainbow_egg.png` is picture 20 cropped to a square, with the man cut out and moved in front of the egg (no credits).

15 to 24 were made on 2026-12-20 with vidIQ image generation (AI art, 12 credits each) from the user's three favorite pictures. The creatures are drawn freely and do not match the models in the game exactly.

If the economy changes, check 07, 08, 10, 12 and 22 again.

## Using them
- Keep 2 to 5 very different ones active on Home and leave them alone for at least 7 days. Roblox finds the winner itself.
- Keep text and faces out of the bottom: the player count can cover it. 02 and 10 still have their text there.
- Look at each new one at 150 px wide before you upload it. If the idea is gone at that size, it does not work.
- Add no "2x launch luck" text until the game has that boost.

Font: Luckiest Guy (Apache License 2.0), in `tools/blender/fonts/`.

## Christmas event pictures (2026-12-22)
All five are in `assets/thumbnails/2026-12-22-christmas/`, with `contact_sheet.png`.
The three thumbnails were remade the same day in `assets/thumbnails/2026-12-22-christmas-v2/` because the first ones got few clicks: ChatGPT, GPT-6.3 Astra, with `06_twig_to_void`, `02_deepest_50m` and `05_leviathan_pull` as style references (painted look, same fisherman, night scene). Same names and texts. Two new icons (512 x 512) in the same folder: `xmas_icon_01_fisherman_santa_fish`, `xmas_icon_02_holly_dragon`. Raw files: `assets/source/chatgpt/thumbs_2026-12-22-christmas/`. AI art: the creatures are drawn freely, not the block models.
Take them down when the event ends: December 26, 12:00 UTC. The Christmas Egg costs Robux, so never write FREE on it.

| File | Idea | Why it is true in the game |
|---|---|---|
| xmas_01_christmas_egg | CHRISTMAS EGG!: a dragon bursts out of the egg he just opened | Holly Dragon, one of the 6 egg animals (`Config/Christmas`) |
| xmas_02_santa_clownfish | ENDS DEC 26!: he fights a giant fish with a Santa hat | Santa Clownfish, region 1 event fish; `endsAt` |
| xmas_03_32_fish | 32 CHRISTMAS FISH: a golden tank full of them | 32 event fish, 8 of them shown |
| xmas_icon_01_holly_dragon | Icon: scream and dragon | Same as picture 1 |
| xmas_icon_02_santa_clownfish | Icon: one big funny fish | Same as picture 2 |

Made from the game's own block models. Only for the picture: open mouths, spread wings, the broken egg, the golden tank frame and the size of the animals.

```
lune run tools/blender/xmas_dump.luau out/xmas_thumbs/models.json
python tools/blender/xmas_finish.py art
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -b --python tools/blender/xmas_thumbs.py -- egg lake tank icon_dragon icon_clown
python tools/blender/xmas_finish.py egg lake tank icon_dragon icon_clown sheet
```
Blender renders each scene in layers (`--draft` is fast, `--layer man` does one layer). The Python script adds the sky, glow, black outlines, lights, snow and words.
The last step, `sheet`, writes the finals to `assets/thumbnails/` over the old ones.
