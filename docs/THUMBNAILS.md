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

`icon_20_rainbow_egg.png` is picture 20 cropped to a square, with the man cut out and moved in front of the egg (no credits).

15 to 24 were made on 2026-12-20 with vidIQ image generation (AI art, 12 credits each) from the user's three favorite pictures. The creatures are drawn freely and do not match the models in the game exactly.

If the economy changes, check 07, 08, 10, 12 and 22 again.

## Using them
- Keep 2 to 5 very different ones active on Home and leave them alone for at least 7 days. Roblox finds the winner itself.
- Keep text and faces out of the bottom: the player count can cover it. 02 and 10 still have their text there.
- Look at each new one at 150 px wide before you upload it. If the idea is gone at that size, it does not work.
- Add no "2x launch luck" text until the game has that boost.

Font: Luckiest Guy (Apache License 2.0), in `tools/blender/fonts/`.
