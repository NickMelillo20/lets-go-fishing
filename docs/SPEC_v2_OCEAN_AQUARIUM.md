# Roblox Fishing Game — Major Gameplay and Progression Update

> User-supplied spec, pasted 2026-12-16. Saved verbatim as the source of truth for the v2 "ocean aquarium" update.

Implement the following updates to the existing game. Before making changes, inspect the current codebase, architecture, assets, and existing systems. Reuse existing functionality wherever possible rather than unnecessarily rebuilding working systems.

All features should be fully functional, interconnected, multiplayer-compatible, optimized, and polished.

## 1. Underwater Gameplay Improvements

- Remove all decorative background fish that players cannot catch. Every visible fish underwater should be a legitimate catchable animal.
- Improve underwater visibility and ensure players can distinguish between different fish.
- Make the sinking hook movement significantly smoother.
- Remove jittery movement, abrupt transitions, and inconsistent acceleration.
- Add smooth acceleration, deceleration, and directional movement.
- Allow players to hold S, the down arrow, or the corresponding mobile control to accelerate downward.
- Maintain natural sinking when no input is provided.
- Make catching fish feel responsive, satisfying, and rewarding.
- Add rarity-specific catch effects, sounds, particles, and animations.

## 2. Catching and Aquarium Gameplay Loop

Change the core gameplay loop to the following:

1. Player enters a fishing area.
2. Player lowers their hook into the ocean.
3. Player catches an animal.
4. Play a rarity-specific catch reveal animation.
5. Automatically teleport the player back to their personal aquarium.
6. Give the player the newly caught animal to hold.
7. Require the player to manually place the animal inside their aquarium.
8. The animal begins generating passive income.
9. The player can return to fishing.

Add a placement preview, valid placement indicators, and intuitive placement controls for PC and mobile.

If the aquarium is full, allow the player to store the animal in their inventory, replace an existing animal, or purchase additional capacity.

Never permanently delete a caught animal because the aquarium is full or the player disconnects.

## 3. Aquarium Capacity Upgrades

Add a physical aquarium upgrade station in front of every player's aquarium.

The upgrade station should display:

- Current aquarium capacity.
- Number of occupied slots.
- Next capacity upgrade.
- Upgrade price.
- Purchase button.
- Visual feedback when an upgrade is purchased.

Start players with five aquarium slots. Each upgrade grants one additional slot.

Use exponential price scaling:

`UpgradeCost = round(250 * 1.65 ^ UpgradesPurchased)`

Keep the starting capacity, base price, and multiplier configurable.

Aquarium capacity should create a meaningful long-term coin sink and encourage players to continuously improve their collection.

## 4. Fish Collection Index

Completely improve the collection index.

Every animal should have three collectible variants:

- Normal
- Shiny
- Prismatic

Each variant must have its own discovery status and collection entry.

The index should display:

- Animal name.
- Animal model or viewport preview.
- Rarity.
- Discovery status.
- Ocean region.
- Variant.
- Passive income.
- Collection completion percentage.

Undiscovered animals should appear as silhouettes with question marks.

Secret animals should remain mysterious until discovered.

Replace existing collection index coin boosts with permanent luck boosts.

Suggested collection bonuses:

- Normal discovery: +0.25% luck.
- Shiny discovery: +0.75% luck.
- Prismatic discovery: +2% luck.

Only award these bonuses once per unique discovery. Catching duplicate animals must not repeatedly award permanent collection luck.

Display the player's total collection luck clearly.

## 5. Collection Milestone Rewards

Create a collection milestone system based on unique animal and variant discoveries.

| Discoveries | Reward |
|---|---|
| 5 | 500 coins |
| 10 | Permanent +2% luck |
| 15 | 1,500 coins |
| 20 | Permanent +5% luck and exclusive title |
| 30 | 5,000 coins |
| 40 | Permanent +5% luck |
| 50 | Exclusive aquarium decoration |
| 60 | 15,000 coins |
| 70 | Permanent +5% luck |
| 80 | Exclusive cosmetic |
| 90 | 30,000 coins |
| 100 | Exclusive title and permanent +10% luck |

Milestones should occur every five discoveries until 20, then every ten discoveries afterward.

Continue generating meaningful milestones beyond 100 discoveries.

Add:

- Milestone progress bars.
- Claimable rewards.
- Animated reward notifications.
- Unclaimed reward indicators.
- Celebration effects.
- Persistent milestone tracking.

Prevent rewards from being claimed multiple times.

## 6. Ocean Regions

Rename all existing areas to better fit an ocean exploration theme.

Suggested progression:

1. Coral Cove
2. Kelpwood Forest
3. Sapphire Reef
4. Sunken Shipwreck
5. Twilight Waters
6. Midnight Trench
7. Abyssal Kingdom
8. The Forgotten Deep

Each region should have its own identity, lighting, underwater environment, animal collection, progression requirements, and income potential.

Deeper regions should contain increasingly unusual, valuable, and visually impressive creatures.

Avoid creating empty or unfinished regions. Every accessible region should have functional content.

## 7. Expand the Animal Collection

Add at least eight unique catchable animals to the starting region, Coral Cove.

Use the following initial balancing as a starting point:

| Animal | Rarity | Base chance | Coins/sec |
|---|---|---:|---:|
| Clownfish | Common | 40% | 1 |
| Blue Tang | Common | 28% | 2 |
| Pufferfish | Uncommon | 17% | 4 |
| Seahorse | Rare | 9% | 8 |
| Lionfish | Epic | 4% | 18 |
| Reef Shark | Legendary | 1.7% | 45 |
| Golden Manta Ray | Mythic | 0.29% | 120 |
| Celestial Leviathan | Secret | 0.01% | 1,000 |

The secret animal should have a base probability of approximately 1 in 10,000 and be extremely powerful compared to other animals in the same region.

Every animal should have:

- A recognizable and distinct model.
- Unique colors.
- Appropriate swimming animations.
- Rarity-specific visual effects.
- Normal, Shiny, and Prismatic variants.
- Aquarium placement support.
- Collection index support.
- Configurable passive income.
- Configurable catch probability.

Use a centralized animal configuration system so additional animals and regions can be added easily.

## 8. Shiny and Prismatic Variants

Create visually distinct variants that feel genuinely exciting to discover.

Suggested base variant probabilities:

- Normal: 98.9%
- Shiny: 1%
- Prismatic: 0.1%

Shiny animals should feature alternate color palettes, sparkles, and subtle glowing effects.

Prismatic animals should feature animated iridescent colors, rainbow particles, and premium visual effects.

Suggested income multipliers:

- Normal: 1x
- Shiny: 3x
- Prismatic: 10x

Ensure variant rolls work independently from animal rarity rolls.

Implement a centralized luck system that increases the probability of desirable outcomes while keeping probabilities properly normalized.

All actual rolls must be performed and validated by the server.

## 9. Left-Side UI Overhaul

Make the left-side navigation significantly more visually appealing and noticeable.

Improve buttons for:

- Shop
- Quests
- Collection Index
- Inventory
- Rewards
- Settings

Use a polished, colorful Roblox-style interface featuring:

- Rounded buttons.
- Bold outlines.
- Subtle gradients.
- Drop shadows.
- Large recognizable icons.
- Hover animations.
- Button press animations.
- Notification indicators.
- Responsive layouts.
- Mobile compatibility.

The quest exclamation point should continuously bounce when there are available quests or unclaimed rewards.

Add animated notification badges to the collection index when a new animal is discovered.

Use satisfying pop animations when players receive rewards, complete quests, or unlock milestones.

Avoid excessive visual clutter or constant distracting animations.

## 10. Audio Bug Fixes

Currently, opening the shop causes underwater water sound effects to play incorrectly.

Investigate and fix this issue at its source.

Separate audio into appropriate categories:

- Underwater ambience.
- Surface ambience.
- Aquarium ambience.
- UI sounds.
- Catch sounds.
- Music.
- Reward sounds.

Underwater audio should only play while the player is actually underwater.

Opening or closing a menu must never incorrectly trigger underwater audio.

Prevent duplicate sound instances, overlapping ambience, and lingering sounds after teleportation.

Use smooth audio transitions between environments.

## 11. Persistent Player Progress

Implement a reliable server-side Roblox DataStore saving system.

Save and restore:

- Coins.
- Owned animals.
- Unique animal IDs.
- Animal variants.
- Aquarium placements.
- Aquarium capacity.
- Capacity upgrade count.
- Collection index discoveries.
- Permanent luck bonuses.
- Unlocked ocean regions.
- Quest progress.
- Claimed milestone rewards.
- Inventory.
- Cosmetics.
- Titles.
- Equipped items.
- Player statistics.
- Relevant settings.

Implement:

- Automatic saving approximately every 60 seconds.
- Saving when a player leaves.
- Saving during server shutdown.
- Retry logic with exponential backoff.
- Session locking.
- Data versioning and migrations.
- Server-side validation.
- Protection against item duplication.
- Protection against repeated reward claims.
- Protection against failed data loads overwriting existing saves.

Use UpdateAsync where appropriate and respect Roblox DataStore request budgets.

If player data fails to load, do not allow the player to unknowingly start a session that could overwrite their existing progress.

Ensure players can leave and return later without losing their aquarium, animals, money, or progression.

## 12. Additional Progression and Retention Features

Expand the existing systems with meaningful progression features:

- Daily quests.
- Weekly quests.
- Lifetime achievements.
- Collection completion rewards.
- Region completion rewards.
- Total fish caught milestones.
- Aquarium income milestones.
- Rare animal discovery announcements.
- Personal best statistics.
- Unlockable aquarium decorations.
- Cosmetic titles.
- Clear indicators of the player's next progression goal.

Example quests:

- Catch 10 animals.
- Discover three unique animals.
- Catch a Rare or better animal.
- Discover a Shiny animal.
- Upgrade your aquarium.
- Earn 5,000 coins.
- Discover every normal animal in Coral Cove.

Make the game enjoyable through meaningful progression, collection, exploration, and satisfying rewards rather than relying on frustrating artificial restrictions.

## 13. Gameplay Polish

Add appropriate game feel throughout the experience:

- Catch reveal animations.
- Rarity-colored text.
- Particle effects.
- Camera transitions.
- Smooth teleportation transitions.
- Animated coin counters.
- Aquarium swimming animations.
- Upgrade purchase effects.
- Milestone celebrations.
- Secret discovery announcements.
- Optional screen shake.
- Reduced-motion settings.

Higher rarity catches should feel progressively more exciting.

Ensure all effects are optimized and do not create unnecessary performance issues on mobile devices.

## 14. Technical Requirements

- Maintain a modular, scalable architecture.
- Use centralized configuration modules.
- Keep the server authoritative over currency, luck, catches, inventory, upgrades, and rewards.
- Validate all RemoteEvents and RemoteFunctions.
- Add rate limiting where appropriate.
- Prevent common Roblox exploits.
- Avoid duplicated code.
- Preserve existing working functionality.
- Support PC, mobile, and controller input.
- Clean up unused connections, sounds, animations, and instances.
- Optimize aquarium animals and underwater spawning.
- Avoid unnecessary per-frame server calculations.
- Make future content additions straightforward.

## 15. Implementation and Testing

Do not simply provide a plan or describe how these features could be implemented. Actually implement them in the existing project.

Work through the updates in logical phases:

1. Inspect the existing project.
2. Implement persistent player data.
3. Improve underwater controls and audio.
4. Implement the new catching and aquarium placement loop.
5. Implement aquarium capacity upgrades.
6. Expand animals, rarities, variants, and regions.
7. Implement the collection index and luck system.
8. Implement milestones and quests.
9. Improve the UI and visual polish.
10. Test and fix integration issues.

Verify the following scenarios:

- Catching an animal teleports the player correctly.
- Animals can be manually placed.
- Full aquariums do not cause lost animals.
- Aquarium upgrades charge the correct amount.
- Duplicate discoveries do not grant repeated luck.
- Shiny and Prismatic discoveries save correctly.
- Milestones cannot be claimed twice.
- Opening the shop does not trigger underwater audio.
- Hook movement is smooth and downward acceleration works.
- Player progress survives leaving and rejoining.
- Multiple players cannot interfere with each other's aquariums.
- Disconnecting during a catch or placement does not cause item loss or duplication.

Make reasonable design decisions independently when necessary. Do not leave placeholder functionality, unfinished buttons, or disconnected systems.

After implementation, provide a concise summary of completed features, modified files, testing results, remaining issues, and any Roblox Studio configuration steps I need to perform manually.
