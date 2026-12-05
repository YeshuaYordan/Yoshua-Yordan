# ViceTopia — 2D Sandbox World Game Plan

> **Paused on 2026-12-05 (saved).** Last build: v0.0.15 (release `vicetopia-build-15`), branch `ccr-3d3465bf-edxz0h`.
> Offline game logic is complete (stages 0-10) and all automatic tests pass.
> To resume: (1) the owner draws their character as 32x32 sprite frames (sheet rows: idle, walk, jump, punch, 6 columns = 192x128 PNG, facing right);
> (2) polish the look; (3) start the online phase (headless server, Google login, Play Integrity).


> Status: **plan draft**: waiting for the owner to check it. Nothing is built yet.
> Building starts only when the owner says **"start"**.
> Game name: **ViceTopia** ✅ (Android package ID: `com.vicetopia.game`)

## 1. Summary

| | |
|---|---|
| **Platform** | Android (standalone app, later on Google Play) |
| **Genre** | 2D online sandbox: build, farm and hang out in player-made worlds |
| **Engine** | Godot 4 (GDScript) for the app **and** the server logic |
| **World size** | 100 × 100 tiles |
| **Players per world** | up to 100 (lowered later if phones feel crowded) |
| **Art** | Original pixel art (placeholders made by Claude, replaced later by the owner) |
| **Login** | Google login + Play Integrity (built from day 1, fully tested once online) |
| **First feature** | Building. Farming comes next. |
| **Testing** | Every change → GitHub Actions builds an APK → install on the phone |

The game is in the same genre as world-building sandbox games, but it has its **own name, art,
items and look**. It must not copy any existing game.

## 2. Game flow

```
App start ──► Device checks ──► LOGIN (Google) ──► LOBBY (world list)
                                                       │
                       type a world name ──► exists? ──┼─ yes ─► ENTER WORLD
                                                       └─ no ──► CREATE WORLD ─► ENTER WORLD
                                                                                    │
                        ◄──────────── "Exit world" button back to lobby ◄───────────┘
```

### 2.1 Login screen
- "Sign in with Google" button.
- Offline phase: a **dev login** (type any name). It is **removed from release builds** by a build flag.
- Shows the build version (e.g. `v0.3.12`) so the owner always knows which build is installed.

### 2.2 Lobby
- Text box: **World name** (letters A–Z and numbers 0–9 only, 3–24 characters, saved in capitals).
- Button: **Enter World** (it creates the world if the name doesn't exist).
- Lists:
  - **Top Worlds** (most players right now)
  - **My Worlds** (worlds you own)
  - **Recently Visited** (your last 10 worlds)
- Shows the number of players online.
- Blocked words list for world names (rude words, ads, links).

### 2.3 Creating a world
- A new world is 100 × 100 tiles:
  - Rows near the bottom: bedrock (can't be broken).
  - Above that: dirt and rock with a few random ores and caves.
  - Top part: empty sky.
  - A **spawn door** placed on the surface.
- The world gets a **creation-rate limit** of 5 new worlds per account per day, so bots can't spam
  worlds.

## 3. In the world

### 3.1 Movement and controls (touch)
- Left and right buttons on the bottom left, a jump button on the bottom right.
- **Tap a tile** to use the selected hotbar item: punch to break, or place a block or seed.
- **Hotbar** with 4 slots at the bottom, plus a button to open the full inventory.
- Chat bar at the top, with a chat log.
- Menu button: exit world, settings, report a player.

### 3.2 Tiles and layers
- **Foreground** layer: solid blocks you stand on.
- **Background** layer: decoration walls behind you.
- Each block has **health**. Breaking one takes several punches, and a hard block takes more.
- Breaking a block drops the block item (and sometimes a seed, once farming is in).
- **Reach limit:** you can only edit tiles within 4 tiles of your character.

### 3.3 Starter blocks (original pixel art, 32×32)

| Block | Layer | Hits to break | Notes |
|---|---|---|---|
| Dirt | Foreground | 3 | Common |
| Rock | Foreground | 5 | Common |
| Bedrock | Foreground | — | Can't be broken |
| Wood plank | Foreground | 3 | Building block |
| Brick | Foreground | 5 | Building block |
| Glass | Foreground | 2 | See-through |
| Platform | Foreground | 2 | You can jump up through it |
| Cave wall | Background | 2 | Natural background |
| Wallpaper | Background | 2 | Decoration |
| Spawn door | Special | — | One per world, can be moved by the owner |
| World lock | Special | 8 | Claims the world (see 3.4) |

The list grows later with signs, doors, lights and so on.

### 3.4 World ownership (chosen: "anyone builds until locked")
- A new world has **no owner**, and anyone can build there.
- Placing a **World Lock** makes you the owner. Only one lock is allowed per world.
- The owner can **add friends** (who can build) and **remove** them.
- The owner can **kick**, **ban for 1 hour / 1 day / forever**, and **mute** players in their world.
- The owner can set the world to **public build** (anyone builds, even though it's locked).
- Players get World Locks from a starter gift (1 free). Shop and crafting come later.

### 3.5 Chat
- World chat: everyone in the same world sees it.
- Speech bubbles above the character's head.
- Rules are in section 5.4.

### 3.6 Farming (next feature, after building works)
- Breaking blocks sometimes drops a **seed** of that block.
- Plant the seed on a tile. It grows in **real time**, even while you're offline.
- Harvest it for blocks and a chance of more seeds.
- **Daily reward caps** apply (section 5.2).

## 4. How it's built (architecture)

```
┌──────────────────── Android app (Godot) ────────────────────┐
│  UI, drawing, touch controls, sounds                         │
│        │  (only sends "requests", e.g. "break tile 10,40")   │
│        ▼                                                     │
│  ┌──────────── Server logic (Godot, separate module) ──────┐ │  ◄── OFFLINE PHASE:
│  │ accounts, worlds, rules, anti-cheat checks, saving      │ │      runs inside the app
│  └─────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘

ONLINE PHASE: the same server-logic module runs on a real server (Godot headless):
  phones ──(encrypted WebSocket, wss://)──► game server ──► database
```

- **The server decides everything.** The app only shows things and sends requests. It never decides
  "I broke this block", "I have 500 blocks" or "I'm here now".
- **Offline phase:** the server module runs inside the app, and worlds are saved on the phone. Since
  it's the same code with the same checks, going online later doesn't need a rewrite.
- **Online phase:**
  - One server process holds many worlds. A world loads when the first player enters and unloads
    when it's empty.
  - Database: SQLite to start, PostgreSQL when it grows.
  - A world (100×100×2 layers) is small, a few tens of KB compressed, and is saved every 30 seconds
    and when it unloads.
- **Hosting:** decided when we go online (free tier to test, then a cheap paid server).

## 5. Anti-bot and anti-cheat (all layers)

Goal: bots **can't cheat**, **aren't worth running**, and are **easy to clean up**.
No game is 100% bot-proof, so we use many layers together.

### 5.1 Layer 1: the server checks every action (from day 1)
For every request, the server checks:
- **Reach:** is the tile within 4 tiles of the player?
- **Speed:** max 5 punches or places per second. More than that is rejected and counted as
  suspicious.
- **Movement:** the server knows the max run and jump speed and rejects teleports and speed hacks.
  The player gets "snapped back".
- **Inventory:** do you really own the item you're placing or dropping?
- **Permissions:** are you allowed to build in this world (lock owner, friends, public build)?
- Every reject is **logged per account**. Too many in a short time leads to a kick, then a flag for
  review.

### 5.2 Layer 2: make bots not worth it (from day 1)
- **Daily caps:** after a normal day's amount of farming and breaking, rewards slowly shrink, for
  example 100% → 50% → 10%. They reset every day.
- **New accounts are limited** until they reach **3 hours of play AND level 5**:
  - they can't trade
  - they can't drop items for other players
  - they can't use global or broadcast chat (world chat only)
- **Starter items can't be traded** (the free World Lock, the starter blocks).
- Items moving between accounts (trades, drops) are logged so alt-account funnelling is visible.

### 5.3 Layer 3: make fake accounts expensive (from the beginning, chosen by the owner)
- **Google login required** for online play. One game account per Google account.
- **Play Integrity API:** every login sends an integrity token. The server checks that:
  - the app is our real, unmodified app from Google Play
  - the device is a real Android device (not a known emulator farm or a rooted phone that fails
    the device check)
  - Failing → login refused (or "limited account" mode, decided during online testing).
- **Account limits:**
  - max **3 accounts per device** (ever)
  - max **3 new accounts per IP address per day**
  - max **10 logged-in accounts per IP at the same time** (adjustable, for families and shared Wi-Fi)
- Offline phase: the login screen and the code paths are built now. Real verification happens when
  the server goes online (needs a Google Cloud project and a Play Console app).

### 5.4 Layer 4: stop chat spam (from day 1)
- Max **3 messages per 5 seconds**. More gives a 30-second mute that grows if it repeats.
- The **same message repeated** 3 times in a row is blocked.
- **Link and advert filter:** web addresses, "join my world" spam patterns and blocked words.
- New accounts (see 5.2) can only use world chat.
- **Report button:** enough reports from different, established accounts → automatic temporary mute
  until a moderator checks.
- World owners can mute, kick and ban (see 3.4).

### 5.5 Layer 5: detect auto-farm patterns (online phase)
The server watches for inhuman behaviour:
- perfectly even timing between actions (humans are never exactly regular)
- the same path or pattern repeated for a long time
- very long sessions (e.g. 12+ hours without a break)
- many accounts on the same device or IP doing the same thing

This leads to a **flag for review**, not an instant ban, so real players are safe from mistakes.
Confirmed bots get banned (account plus device).

### 5.6 Layer 6: admin tools (online phase)
- An admin panel (a web page for the owner and moderators):
  - search for players, see their reports and flags
  - ban or unban by account, device or IP, with a reason and length
  - view trade and drop logs
  - **roll back** items from bans or duplication bugs
  - send a server-wide announcement
- Every admin action is logged.

### 5.7 Layer 7: secure connection (online phase)
- Encrypted connection only (wss://).
- **Login tokens** that expire. No passwords are stored.
- The server **refuses old or modified app versions** (version check plus Play Integrity).
- The server never trusts numbers sent by the app (see layer 1).

### 5.8 Device checks inside the app (from the beginning)
"Auto-close when another app runs" isn't possible on modern Android (apps can't see other running
apps, and Google Play rejects apps that try). Instead we use:

| Cheat | Check | Result |
|---|---|---|
| Auto-clicker apps (use Android accessibility services) | Read the list of **enabled** accessibility services and match it against a list of known auto-clickers | Warning screen: "Turn off X to play". The game won't continue until it's off |
| Modified or hacked APK | App signature check plus Play Integrity | Login blocked |
| Rooted phone or emulator | Play Integrity device verdict | Login blocked or limited |
| Hooking tools (Frida, Xposed, etc.) | Detection checks inside the app | The game closes |

- Only **known auto-clicker apps** are blocked, not all accessibility services, so players with
  disabilities aren't blocked.
- The known auto-clicker list comes from the server (online), so it can be updated without a new app
  version.
- These phone-side checks can be bypassed by skilled hackers. **The server checks (layer 1) are
  the real guard.**
- Needs a small **Android plugin** (Kotlin) for Godot: accessibility check, signature check,
  Google login, Play Integrity.

## 6. Testing on the phone

### Phase 1 (offline): APK on every change
1. Claude changes code and pushes to the branch.
2. **GitHub Actions** builds the APK automatically (about 5–10 minutes).
3. The owner downloads the APK on the phone (from the Actions run or a GitHub Release) and installs
   it.
4. The owner plays and reports back.

- All test builds are signed with the **same test key** (stored as a GitHub secret), so a new APK
  installs **over** the old one and keeps the test worlds.
- The version is shown on the login screen.
- The first time, Android asks to allow "Install unknown apps". That's normal.

### Phase 2 (online): Google Play internal testing
- Same as Arcane Fusion: updates come through the Play Store.
- GitHub Actions can upload each build to the internal testing track automatically.
- Needed anyway, because Google login and Play Integrity only work for apps registered on Play.

## 7. Build stages

Each stage ends with an APK the owner tests on the phone before the next stage starts.

| # | Stage | What you can test |
|---|---|---|
| 0 ✅ | Project setup + GitHub Actions APK build (Gradle build; works on ROG Phone 8, Android 16) | An empty app with a version number installs on the phone |
| 1 ✅ | Login (dev login) + lobby screen + world list | Type a name, see the lists |
| 2 ✅ | World creation + drawing the 100×100 world + camera | Enter a world and look around |
| 3 ✅ | Character (1×1) movement + multi-touch controls + camera follows player, limited zoom (20–35 tiles across) + server move checks | Walk, jump, collisions |
| 4 ✅ | Breaking and placing blocks + inventory + hotbar (server-checked) | Build things |
| 5 ✅ | Saving worlds + My Worlds and Recently Visited | Close the app, come back, the world is still there |
| 6 ✅ | World Lock + friends + kick, ban, mute | Ownership rules |
| 7 ✅ | Chat + spam limits + report button | Chat rules |
| 8 ✅ | Fake "bot players" for testing 100 players in a world | Performance with a crowd |
| 9 ✅ | Device checks (auto-clicker, hooks, root; APK signature check comes with Play Integrity online) | Warning screens |
| 10 ✅ | Farming (seeds, real-time growing, harvest, daily caps) | Farming |
| — | **Online phase:** server hosting, Google login, Play Integrity, account limits, admin panel, auto-farm detection, Play internal testing | Real multiplayer with friends |

## 8. What the owner needs to set up (later, with step-by-step help)
- **Online phase:**
  - **Google Cloud project** (free), for Google login and Play Integrity.
  - **Google Play Console app** (the existing developer account can be used), for Play Integrity
    and internal testing.
  - **Server hosting** (free tier first).
- Nothing is needed for Phase 1 except a GitHub account (already have) and the phone.

## 9. Open questions (to decide later)
- Character look and customization.
- Currency, shop, trading rules and how money is made (cosmetics, etc.).
- What happens on a failed Play Integrity check: block or limited mode.
- Exact numbers for daily caps and new-account limits (tuned during testing).
