# Harpoon Harbor — 3D Android Idle Arcade Plan

> Status: **paused** (owner paused 2026-12-05 to build later). Stages 0-8 done; resume at Stage 9 (ads + purchases).
> Test APKs: GitHub → Releases → `harbor-build-N` (prerelease) → tap the .apk.
> Game name: **Harpoon Harbor** ✅ (Android package ID: `com.harpoonharbor.game`).
> Quick web check on 2026-12-05 found no other game with this exact name.
> Other projects: ViceTopia (`sandbox-game/`) and Triad District (`zombie-game/`) are **paused**.

## 1. Summary

| | |
|---|---|
| **Platform** | Android (later on Google Play) |
| **Engine** | Godot 4 (GDScript), same setup as ViceTopia |
| **View** | 3D, camera above and behind at an angle (like the ad) |
| **Genre** | Idle arcade: hunt → cook → sell → upgrade |
| **Players** | Single player, plays fully **offline** |
| **Ads / purchases** | Later (see section 8). Not in the first version. |
| **Controls** | One finger: touch anywhere and drag = joystick. Everything else is automatic. |
| **Art** | Free low-poly 3D packs that can be used in a sold game. Claude makes simple models for anything missing. |
| **Testing** | Every change → GitHub Actions builds an APK → install on the phone |

The game uses the same **genre** as the mobile ad that inspired it, but it has its **own name,
art and look**. It must not copy the ad's game.

## 2. Core loop

```
SEA: swim + harpoon octopuses ──► catch stacks on your back (carry limit)
        │
        ▼
SHORE: drop catch at the cutting table ──► table makes food plates
        │
        ▼
COUNTER: carry plates to the counter ──► customers buy ──► cash
        │
        ▼
UPGRADE PADS: stand on a pad to pay cash ──► new machine / faster / bigger
        │
        └──► new zone opens (crocodile lake, ...) ──► back to hunting
```

## 3. Zones

| # | Zone | Animal | Notes |
|---|---|---|---|
| 1 | Octopus Bay | small octopus + **boss octopus** (health bar, big reward) | first zone |
| 2 | Crocodile Lake | crocodiles + boss | opens with a cash pad |
| 3+ | ideas: Shark Reef, Crab Beach | — | later updates |

## 4. Player

- Swims in water, walks on land (same joystick).
- **Harpoon fires automatically** at the nearest animal in range while you move or stand still.
- Animals take a few hits (health bar over them). When caught, they fly onto the player's **back stack**.
- **Carry limit** (starts small, e.g. 10). When full, a "MAX" label shows: go back to shore.

## 5. Shore base

- **Cutting table**: drop catch here (just walk next to it). It turns each animal into food plates over time.
- **Plate stack**: finished plates pile up. Walk past to pick them up.
- **Counter + customers**: a crowd waits behind a fence. Each customer buys plates, and cash flies to your money counter.
- **Cash on the ground**: cash piles up at the counter; walk over it to collect.

## 6. Upgrade pads (stand on them to pay)

| Pad | What it does |
|---|---|
| Bigger back | more carry limit |
| Better harpoon | more damage / faster / longer range |
| Swim speed | faster in water |
| 2nd cutting table | cut faster |
| Conveyor belt | moves plates from table to counter by itself |
| Auto harpoon turret | catches animals near the shore by itself |
| Helper worker | carries plates for you |
| Expand base / new zone | opens the next area |

Prices go up step by step. Exact numbers get tuned while playtesting.

## 7. Saving

- Progress (cash, upgrades, opened zones) saves on the phone automatically.
- Offline earnings (optional, later): machines keep earning a little while the app is closed.

## 8. Later (not in the first version)

- **Ads** (Google AdMob): watch an ad for double cash, a free upgrade, or a boss revive.
  Ads only need internet to **load**. The game itself still works offline with no server.
  When there's no internet, those ad buttons just hide.
- **Small purchases**: remove ads, cash packs.
- **Cloud save** (Google Play Games) so progress moves to a new phone.

## 9. Build stages

| Stage | What | Done? |
|---|---|---|
| 0 | Godot project + APK build in GitHub Actions | ✅ |
| 1 | 3D scene: sea, beach, camera, player with joystick (swim/walk) | ✅ |
| 2 | Octopuses swimming, auto harpoon, health bars, back stack | ✅ |
| 3 | Cutting table → plates → counter → customers → cash | ✅ |
| 4 | Upgrade pads + saving | ✅ |
| 5 | Boss octopus | ✅ |
| 6 | Conveyor, turret, helper worker | ✅ |
| 7 | Crocodile Lake zone | ✅ |
| 8 | Polish: art packs, effects (cash flying, splashes), sounds | ✅ |
| 9 | Ads + purchases | |

## 10. Open questions

- None right now.

## 11. For developers

- Project: `harpoon-game/game/` (Godot 4.5, GL Compatibility). World is built in code (`scripts/main.gd`).
- Automatic tests: `tests/smoke_test.tscn` (run headless; must print `ALL TESTS PASSED`).
- Screenshots: `tests/screenshot.tscn` with a display, env `SHOT_DIR=<folder>`.
- CI: `.github/workflows/harbor-android.yml` → test, export APK, publish prerelease.
