# Pocket Sanctuary — Design

Living Micro-Ecosystem & Sky-Island Restorer.

A single-player game that appeals broadly, avoids feeling repetitive over many days, and pairs ads with in-app purchases (IAP). The core mechanic is easy to grasp in seconds but creates emergent decisions over time.

You restore and cultivate a chain of floating sky-islands, starting with one small moss-covered rock and gradually unlocking islands with distinct climates: rainforest springs, crystal caverns, twilight orchards, ember ridges. Progress runs on active actions paired with offline growth, so players can play a 3-minute burst on a commute or spend hours optimizing layouts and unlocking new biomes. There are no rigid timers that lock players out.

## Why most people can enjoy it

- **Low friction at minute one:** drag, tap, or connect elements to clean up debris, plant flora, and attract wildlife. No complex controls or steep learning curve.
- **Layered depth over days:** casual players decorate, collect creatures, and uncover island secrets. Optimizers arrange habitats to trigger synergy combos (e.g., mist ferns beside crystal pools boost rare nectar output and attract elusive spirits).
- **Single-player comfort:** no pay-to-win PvP pressure, no energy walls that stop active play, no mandatory social grinding.

## Core loop

1. **Explore & gather:** clear a patch of terrain, harvest resources, or guide a wanderer/spirit to collect materials and sparks.
2. **Craft & place:** combine resources into habitats, bridges, shrines, or tools, and place them on the island grid to change how the environment behaves.
3. **Trigger synergies & discover:** nearby items interact, unlocking creature variants, weather shifts, or secret landmarks. These reward Sunstones (soft currency) and Discovery Shards (progression currency).
4. **Expand & prestige:** stabilize the current island to open a new biome, carrying over permanent Relic Perks that speed up future builds and alter starting conditions.

## Anti-boredom design

- **Biome rule twists:** each new island adds one environmental rule (e.g., wind that carries seeds across tiles, or day/night cycles where nocturnal creatures appear).
- **Creature & relic discovery log:** hundreds of visual variants and interactions give completionists clear milestones without forced grinding.
- **Blueprint challenges:** optional layout goals per island ("reach X harmony without using more than 6 tiles") give veterans a reason to experiment after the main island.

## Monetization: ads + IAP

- **Rewarded ads (opt-in only):** players choose to watch a video for a boost: doubling a big harvest, rerolling a shrine blueprint, or revealing hidden resource nodes. Forced ads are minimal, or reserved for natural between-island transitions after early onboarding.
- **Starter & biome packs (one-time IAP):** low-priced bundles with a themed structure, an exclusive companion creature, and starter materials.
- **Cosmetic themes & island skins:** weather filters (aurora night, golden hour, lantern festival), custom paths, creature outfits. No balance impact.
- **Permanent utility unlocks:** a Pocket Compass (highlights hidden secrets), an Auto-Collect Drone/Spirit, and an optional Ad-Free + Daily Bonus pass.

## Current build status

Vertical slice in `src/` covers: one 8×5 island, debris clearing, three flora types, one synergy, Sunstones and Shards, offline growth (capped at 8h), a rewarded-ad harvest boost (stubbed), and island stabilization that unlocks biome 2 as a flag only.

Not built yet: biomes 2–4 and their rules, creatures and the discovery log, blueprint challenges, Relic Perks and prestige, IAP packs, cosmetics, and real ad/store SDKs.
