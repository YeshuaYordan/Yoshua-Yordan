# Triad District — Roblox Game Plan

> Status: **plan complete** ✅. Nothing is built yet. Building starts only when the owner says "start"
> (on the laptop, with Claude Code + Roblox Studio MCP).
> Game name: **Triad District** ✅

## 1. Summary

| | |
|---|---|
| **Platform** | Roblox |
| **Genre** | Co-op wave survival shooter / base defense |
| **Players per match** | 1–4 (one party room) |
| **Camera** | First person, with hands and gun visible ✅ |
| **Mode** | Endless waves — survive as long as possible ✅ |
| **Maps** | 1 map to start ✅ (more maps can come in later updates) |
| **Style** | Sci-fi / lab |
| **Earning** | Game passes, cosmetics/skins, developer products, gems (bought with Robux) |

Players gather in a lobby, join a party room (1–4 players), and get teleported together to a match.
They stand **on top of a big concrete wall** and shoot the waves of zombies below: earn cash, buy ammo
and weapons, and repair the wall segments that zombies try to break. Each player picks a role (Engineer, Soldier, Medic, Supplier).

## 2. Game flow

```
LOBBY ──► Party room (1–4 players) ──► Countdown ──► Teleport to MATCH
                                                          │
      ◄──────── back to lobby (with coin rewards) ◄─── Game over
```

### 2.1 Lobby
- Players spawn in a sci-fi lab hall.
- Several **party rooms / elevators** ("boxes"). Walk in to join, walk out to leave.
- Each room shows **player count (e.g. 2/4)** and a **countdown**:
  - Room full (4/4) → teleport after 5 seconds.
  - Not full → teleport after 20–30 seconds, so groups of 1–3 can still play.
- Lobby also has: **role select** (pick or change your role), **role shop** (buy roles with gems),
  **cosmetic shop**, **leaderboard** (best wave), **daily rewards**.

### 2.1.1 Lobby details ✅ confirmed

**Layout** — a sci-fi lab hall, "Triad District Evacuation Center":
```
 ┌───────────────────────────────────────────────────┐
 │  [Leaderboards]        SPAWN          [Daily reward]│
 │                                                     │
 │  [Role terminal]   [SHOOTING RANGE] [Cosmetic shop] │
 │  (select + buy roles)             (coins / Robux)   │
 │                                                     │
 │   ┌────┐  ┌────┐  ┌────┐  ┌────┐  ┌────┐  ┌────┐    │
 │   │ E1 │  │ E2 │  │ E3 │  │ E4 │  │ E5 │  │ E6 │    │
 │   └────┘  └────┘  └────┘  └────┘  └────┘  └────┘    │
 │            ELEVATORS (party rooms, 1–4 players)     │
 └───────────────────────────────────────────────────┘
```
- **6 elevators** (party rooms) along one wall. Each shows players (e.g. 2/4) and the countdown above the door.
- **Solo play:** walk into an empty elevator alone → after the countdown you play solo.
- ✅ **Elevators are always public**, but the **first player who enters chooses the size**:
  when they touch the elevator, a **settings pop-up** appears → "How many players can join? 1 / 2 / 3 / 4".
  - The door display then shows e.g. "1/3". Others can join until it's full.
  - Choosing **1** = solo, nobody else can join.
  - When the elevator empties, the setting resets for the next group.
- ✅ **Shooting range:** a lane with targets and zombie dummies where players can **try every gun** while
  waiting (shows damage numbers and headshots). Test guns only work in the range — no cash, no rewards.
- ✅ **Tutorial** for new players (if possible): the first time a player joins, a short guided match (or
  pop-up tips in their first real match) explains the wall, armory in the safe house, generator, turrets,
  roles and dropping items.
- **Role terminal:** pick/change your role; locked roles show their gem price and a Buy button.
- **Cosmetic shop:** skins and effects (section F, later).
- **Your stats panel** (in the menu): best wave, total kills, bosses killed, matches played.

**Leaderboards** (big screens on the wall, updated every few minutes)

| Board | Shows |
|---|---|
| Best wave | Highest wave reached (all time) |
| Total kills | Most zombies killed (all time) |
| Bosses killed | Most Triad bosses defeated |

**Daily rewards** (7-day streak, server time; missing a day resets to Day 1)

| Day | Reward |
|---|---|
| 1 | 100 coins |
| 2 | 150 coins |
| 3 | 10 gems |
| 4 | 200 coins |
| 5 | 15 gems |
| 6 | 300 coins |
| 7 | 50 gems + a special cosmetic (first time only) |

**Coins after a match** (needed — not defined before)
- **20 coins per wave survived** + **1 coin per kill** + **50 coins per boss killed**.
- Example: reach wave 10 with 120 kills and 1 boss → 200 + 120 + 50 = **370 coins**.
- Game pass **2x Coins** doubles this.

**Decisions about the lobby**
- [x] Layout, leaderboards, daily rewards, coin formula confirmed ✅
- [x] Elevators public; first player sets the max players (1–4) with a pop-up ✅
- [x] Tutorial ✅ (if possible)
- [x] Shooting range ✅

### 2.2 Teleport
- Use **TeleportService** with a **reserved (private) server** for each party, so each group gets
  its own match and strangers can't join.
- The experience has **two places**: `Lobby` and `Match`.

### 2.3 Match
1. Players enter with the **role they picked in the lobby** (see section 4).
2. **Wave starts** — zombies come from the **front** and attack the wall. If they break through, they hunt the players inside.
3. Kill zombies and repair walls to earn **cash**. ✅ Players can **buy from the shop at any time** (during waves too).
4. ✅ **A wave ends when all its zombies are killed.** No timer.
5. **Break between waves (cooldown, 20–30 s)** — repair the walls, restock, get back on the wall.
6. Each wave: more zombies, faster/stronger, new types. **Boss wave every 5 waves.**
7. **Downed and revive:** at 0 HP a player is downed; a teammate holds **E** for a few seconds to revive.
   After 30 s without a revive, the player dies.
8. ✅ **Endless:** waves never stop — the goal is to reach the highest wave possible.
9. **Game over** when everyone is down/dead → coin rewards based on waves survived → back to lobby.

## 3. Walls and barricades (base defense)

### 3.0 Core idea: fight from on top of the wall ✅ decided
- The base is protected by a **big concrete wall**. **Players stand on top of the wall** (a walkway
  along the top) and **shoot zombies below** from above.
- Zombies come from outside, run to the wall and **attack the wall base** to break through.
- The wall is split into **segments** (e.g. left / center / right). Each segment has its own **HP**,
  so players must watch every side.
- Inside the wall: the yard, the **safe house with the armory** ✅, and stairs up to the walkway.

### 3.0.1 Wall decisions
- ✅ **Shape:** the wall goes **all the way around** the base (closed ring), but **zombies only come from the
  front side**. The front segments take the attacks; the side/back walls keep the base closed.
- ✅ **When a segment breaks:** zombies **pour inside** through the hole, **hunt the players inside the base**
  and try to kill everyone. Players must kill them inside and repair the hole to close the breach.
  If every player is down → game over.
- ✅ **Sometimes** zombies go around and attack the **side walls** (see 5.2), so players can't stand only at the front.

- ✅ **Climber zombie:** a special zombie type that **climbs up the wall** to reach players on the walkway.
- ✅ **No falling:** players **cannot fall off** the wall (railing / invisible barrier on the outer edge).
- ✅ **Stairs at the back of the wall** lead down into the base yard; players run to the **armory inside the safe house** to buy ammo, bandages, etc.

### 3.0.2 Base layout (inside the wall)
```
                 FRONT  (zombies come from here)
   ┌──────────────[ wall walkway ]──────────────┐
   │                                            │
   │                  (yard)                    │
 wall          ┌──────────────┐               wall
   │           │  SAFE HOUSE  │  (last hope)    │
   │           │  + ARMORY    │                 │
   │           └──────────────┘                 │
   │      stairs ▲                ▲ stairs      │
   └────────────────────────────────────────────┘
                     BACK
```
- **Yard:** open area between the wall and the safe house, with stairs up to the walkway.
- ✅ **Armory is inside the safe house** — the only place to buy weapons, ammo, healing, armor and upgrades.
  Players must leave the wall to restock, which adds tension.
- **Safe house ✅ (last hope):** a small building inside the base. When the wall breaks, or when players
  feel they can't handle the wave, they **run into the safe house** and fight from there.
  - ✅ It has a **strong door** with HP that zombies attack. Players shoot out through windows;
    anyone can repair the door from inside (Engineer faster).
  - Because a wave only ends when **all zombies are dead**, the safe house is a **safer place to keep
    fighting**, not a place to wait out a timer.
- **Wave cooldown ✅:** after every wave there is a **break** where players **repair the walls**, restock,
  and return to the walkway.

### 3.0.3 Ideas that fit the "shoot from the wall" design
- **Climber zombie** — climbs up the wall; must be shot before reaching the top.
- **Spitter** — shoots acid up at players on the walkway.
- **Brute / Exploder** — main threat to the wall itself.
- Extra wall defense ideas (not decided): spikes at the wall base, electric fence, oil/fire trap.
- Turrets: see 3.3.

- Each wall segment has **HP**, shown with a health bar and visible cracks.
- When a segment **breaks**, zombies get inside and hunt the players (see 3.0.1).
- Walls can be **repaired** any time (hold E) and **upgraded** with cash — by **every role** ✅.

### 3.1 Repairing
- Stand at a damaged wall segment (on the walkway above it, or a repair panel) → **hold E** (or tap button on mobile) → progress bar → wall gains HP.
- Repairing gives **cash**, so the Engineer can earn without many kills.
- Repairing is **slower or blocked while taking damage**, so teammates must cover the repairer.
- ✅ **Every role can repair and upgrade walls.** The **Engineer does both 60% faster**.

### 3.2 Wall upgrade levels (in-match cash)

| Level | Wall | HP | Bonus |
|---|---|---|---|
| 1 | Wood barricade | 100 | — |
| 2 | Metal plate | 250 | — |
| 3 | Reinforced steel | 500 | Slows zombies |
| 4 | Laser barrier | 800 | Damages zombies touching it |

### 3.3 Turrets ✅
- **2 turrets are already on the wall**: one on the **left edge**, one on the **right edge**.
- They **can't be used directly** — they need **power from a generator** first ✅ (see 3.4).
- ✅ **Manual:** a player **sits in the turret, aims and shoots**.
- Turrets use **special turret ammo**, bought in the **armory**.
- **Only the Engineer can reload** the turrets.

### 3.4 Generator ✅
The turrets only work after the **generator is fixed**.

**Location ✅:** **outside the wall**, inside a **steel wire fence**. The fence is **not strong enough** to stop
zombies — they can break through it. Players must leave the safety of the wall to fix the generator.

**Breaking ✅:** **all zombie types can break the generator**. When broken, the turrets lose power until it is
**fixed again**.
- ✅ **Fixing again is 50% faster** than the first fix (e.g. 1 player: 10 min → 5 min; Engineer alone: 5 min → 2.5 min).
- ✅ **Minimum time for a re-fix is 30 seconds.**
- ✅ **The steel wire fence can be repaired** (like walls; Engineer 60% faster).

**Fixing rules**
- Fixing takes a long time: **10 minutes** for 1 player (normal role).
- While fixing, the player is **locked in**: they **can't shoot, move or do anything else**. Teammates must protect them.
- **If everyone stops fixing, progress slowly goes back** — 1 minute of progress lost for every 1 minute nobody is fixing.
  - Example: 1 player fixes for 2 min → 8 min left. They leave for 1 min → back to 9 min left.
- **More players fixing = faster.** Each extra player takes **2 minutes off** the total time.
- The **Engineer** fixes the generator much faster.
- ✅ **Engineer effect does not stack:** 2 Engineers on the same generator = only 1 Engineer effect
  (the second Engineer counts as a normal player).

**Total fix time (from 0%)**

| Who is fixing | Total time |
|---|---|
| 1 player | 10 min |
| 2 players | 8 min |
| 3 players | 6 min |
| 4 players | 4 min (following the same rule) |
| 1 Engineer | 5 min |
| Engineer + 1 player | 3 min ✅ |
| Engineer + 2 players | 1 min ✅ |
| Engineer + 3 players | 1 min ✅ (minimum) |

- ✅ **Minimum fix time is 1 minute** (first fix).

**How it works in code (simple idea):** the generator has a progress bar from 0% to 100%. Every second, progress
goes up by `100% ÷ (total time for the current group of fixers)`. When nobody is fixing, progress goes down at the
1-player speed (10% per minute).

**Decisions**
- [x] Engineer effect doesn't stack ✅
- [x] Engineer + 2 players = 1 min ✅
- [x] Minimum fix time 1 min ✅
- [x] All zombies can break the generator; it can be fixed again ✅
- [x] Outside the wall, inside a weak steel wire fence ✅
- [x] Re-fix after breaking: 50% faster, minimum 30 s ✅
- [x] Fence can be repaired ✅
- [x] Generator progress **carries over between waves** ✅

## 4. Roles

### 4.1 Role skills ✅ decided

| Role | Price | Skill |
|---|---|---|
| 🔫 **Soldier** | Free | **No skill** — plain, the first and lowest tier ✅ |
| 🔧 **Engineer** | Gems | **Repairs and upgrades 60% faster** (walls, safe house door) and is the **only role that can reload turrets** |
| 💉 **Medic** | Gems | **Heals without bandages, unlimited** — can heal **themself and teammates**: **30 HP per heal, 10 s cooldown** ✅ |
| 📦 **Supplier** | Gems | **Buys everything in the armory 50% cheaper**, and can **buy items for teammates** (given through the drop item system) |

### 4.2 Decisions about skills
- [x] Soldier: plain, no bonus ✅
- [x] Turrets: 2 fixed on the wall (left + right edge), special ammo from the armory, only Engineer reloads ✅
- [x] Turrets need power from the generator ✅ (3.4)
- [x] Turrets: a player sits in them, aims and shoots ✅
- [x] Medic: heals self and teammates, cooldown after each heal ✅
- [x] Medic: 30 HP per heal, 10 s cooldown ✅
- [x] Supplier: can buy for teammates ✅
- [x] Paid roles have **no weaknesses** — only bonuses ✅

### 4.3 Drop item system ✅
- Players can **drop items** (ammo, bandages, weapons, etc.) on the ground for teammates to pick up.
- This is how the **Supplier** gives cheap items to the team.
- ✅ **Every player can drop items.**
- ✅ **Dropped items never disappear.**
- ✅ **Zombies don't drop anything.**
- Tech note: items that never disappear can pile up in a long endless match. Because matches are small (1–4
  players), this should be fine, but a safety limit (e.g. max ~100 dropped items, oldest removed) may be needed later.



- ✅ **Players pick their role in the lobby** and can change it there any time. It's their own decision.
- ✅ **Same role allowed:** several players in one team can pick the same role (e.g. 4 Soldiers).
- ✅ **Roles are bought with gems** (see section 7).
- Roles can **level up** with permanent coins (e.g. Engineer Lv 5 = cheaper repairs).
- ✅ **Each role has its own unique skill** (table 4.1).
- ✅ **Soldier is free** for everyone. Engineer, Medic and Supplier are bought with gems (prices: section 7.1).

## 5. Zombies

| Type | Behavior | Against walls |
|---|---|---|
| **Walker** | Slow, basic | Hits walls slowly |
| **Runner** | Fast, low HP | Normal |
| **Brute** | Slow, tanky, hits hard | Breaks walls very fast — priority target |
| **Spitter** | Throws acid from range | Can hit players behind walls |
| **Exploder** | Runs in and explodes | Blows a big hole in a wall |
| **Climber** ✅ | Climbs up the wall | Reaches players on the walkway if not shot |
| **Boss** (every 5 waves) | One of "The Triad" (see 5.5) | Breaks a wall section fast |

### 5.1 Zombie stats ✅ confirmed

Reference: **player HP = 100**. Roblox normal walk speed = 16. Wall segment HP = 100–800 (by upgrade level).

| Type | First wave | HP | Speed | Damage to players | Damage to walls / generator / fence | Cash reward |
|---|---|---|---|---|---|---|
| **Walker** | 1 | 100 | 8 | 10 per hit (1 hit/s) | 5 per second | $10 |
| **Runner** | 3 | 60 | 20 | 8 per hit | 3 per second | $15 |
| **Climber** | 5 | 80 | 12 (climbs wall in ~6 s) | 12 per hit | — (climbs instead) | $20 |
| **Brute** | 7 | 600 | 6 | 30 per hit | **25 per second** | $60 |
| **Spitter** | 8 | 120 | 10 | 15 per acid shot (every 3 s, range 60 studs) | — | $30 |
| **Exploder** | 10 | 80 | 16 | 40 explosion (radius 10 studs) | **150 instantly** (dies) | $25 |
| **Boss** | 5, 10, 15… | 3,000 (+1,000 each boss wave) | 7 | 50 per hit | Breaks a wall segment fast | $500 |

### 5.2 What zombies target ✅
- Most zombies go to the **front wall** and attack it.
- About **1 in 5 zombies goes to the generator** (fence first, then generator) — so someone must defend it.
- **Climbers** go up the wall to attack players on the walkway.
- **Spitters** stay back and shoot players on the wall.
- ✅ **Sometimes zombies attack the side walls.** Suggestion for "sometimes": from **wave 10**, about **1 in 10**
  zombies goes around to a side wall; on **boss waves** about **1 in 5**. (Numbers can be tuned in testing.)
- After a **wall breach**, zombies inside **hunt the nearest player**.

### 5.3 Wave scaling ✅ confirmed

| Value | Formula | Wave 1 | Wave 5 | Wave 10 | Wave 20 |
|---|---|---|---|---|---|
| Zombies in the wave | 6 + 4 × wave | 10 | 26 | 46 | 86 |
| Zombie HP | base × (1 + 0.10 × (wave − 1)) | ×1.0 | ×1.4 | ×1.9 | ×2.9 |
| Zombie damage | base × (1 + 0.05 × (wave − 1)) | ×1.0 | ×1.2 | ×1.45 | ×1.95 |
| Wave clear bonus (cash) | 50 + 10 × wave | $60 | $100 | $150 | $250 |

- **Max zombies alive at once: 40** (more wait to spawn) — keeps the server fast.
- Zombies spawn in groups from the front, not all at once.
- Wave mix: early waves mostly Walkers; new types join at their "first wave"; later waves have more Brutes/Exploders.

### 5.4 Decisions about zombies
- [x] Numbers confirmed ✅
- [x] Crawler removed ✅
- [x] Zombies sometimes attack the side walls ✅

### 5.5 Bosses — "The Triad" ✅ confirmed

Idea: **"The Triad"** — three lab bosses that fit the game name *Triad District*. They take turns on boss waves:

| Boss wave | Boss |
|---|---|
| Wave 5 | **The Abomination** |
| Wave 10 | **Hive Mother** |
| Wave 15 | **Specimen X** |
| Wave 20, 25, 30… | The Triad repeats in the same order, stronger each time |

**Boss HP:** 3,000 at wave 5, **+1,000 every boss wave** (confirmed in 5.1). Damage scales like other zombies.

#### 1. The Abomination (wave 5) — the wall breaker
A huge mutant made of failed experiments. Slow but hits the wall extremely hard.
- **Ground Slam:** hits the wall base → **200 damage to that wall segment**; players standing above it take
  20 damage and their screen shakes.
- **Debris Throw:** throws a chunk of concrete at a player on the walkway → 30 damage.
- **Enrage (below 30% HP):** moves 50% faster.
- **Weak spot:** the glowing tumor on its back → 2x damage.

#### 2. Hive Mother (wave 10) — the spawner
A bloated creature covered in egg sacs.
- **Spawn Brood:** every 15 s, bursts out 4 Runners.
- **Acid Rain:** fires acid into the air that lands on the walkway → damage zone for 5 s (12 damage per second).
- **Weak spots:** 4 egg sacs that take 3x damage. Each sac destroyed = fewer Runners spawned.

#### 3. Specimen X (wave 15) — the armored hunter
A tall armored test subject that escaped containment.
- **Armor plates:** takes only 50% damage until its plates are shot off (Marksman / Grenade Launcher are best).
- **Charge:** runs at the **generator fence** and breaks through it.
- **EMP Roar:** turns off the **generator and turrets for 10 s**.
- **Climb:** can climb the wall like a Climber when below 50% HP.

#### Boss wave rules
- Boss waves have the boss **plus 50% of the normal zombie count**.
- A **big boss HP bar** shows at the top of everyone's screen, with the boss name.
- **Boss music** and a warning siren when the boss wave starts.
- **Reward:** every player still alive gets **$500 cash + 20 gems** when the boss dies (on top of the normal
  5 gems for the wave).

#### Decisions about bosses
- [x] The Triad: 3 rotating bosses ✅
- [x] Boss attacks confirmed ✅
- [x] Boss reward $500 + 20 gems per alive player ✅

## 6. Weapons and in-match shop

- **Pistol** — free starter, unlimited reserve ammo, slow reload.
- **Weapons** — bought in the **armory (inside the safe house)** with cash.
- **Ammo** — bought in the armory.
- **Bandages / medkits** — heal yourself (bandage = small heal, medkit = big heal).
- **Upgrades** — damage, magazine size, armor, health.
- **Turret ammo** (special) — only the Engineer can load it into the turrets.

### 6.1 Weapon list ✅ confirmed

All weapons are bought in the **armory** with in-match cash (Supplier pays 50%). Ammo is bought separately (section C, later).
**Headshots do 2x damage.** Reference: Walker = 100 HP at wave 1, ~190 HP at wave 10.

| Weapon | Price | Damage | Fire rate | Magazine | Reserve ammo | Reload | Notes |
|---|---|---|---|---|---|---|---|
| **Pistol** | Free | 20 | 3 / s | 12 | Unlimited | 1.5 s | Starter, always owned |
| **SMG** | $500 | 15 | 10 / s | 30 | 120 | 2 s | Cheap, fast, weak at range |
| **Shotgun** | $750 | 8 pellets × 12 | 1.2 / s | 6 | 36 | 0.5 s per shell | Great for Climbers on the walkway and after a breach |
| **Assault Rifle** | $1,200 | 30 | 8 / s | 30 | 180 | 2.2 s | All-round main gun |
| **Marksman Rifle** | $1,500 | 150 | 1 / s | 5 | 40 | 2.5 s | **Pierces** up to 3 zombies in a line — strong from the wall |
| **LMG** | $2,500 | 28 | 12 / s | 100 | 300 | 4.5 s | Holds the wall against big groups |
| **Grenade Launcher** | $3,000 | 120 splash (radius 8) | 1 / s | 4 | 16 | 3 s | Groups, Brutes at the wall base. No self-damage |
| **Laser Rifle** | $4,000 | 25 | 15 / s (beam) | 60 energy | 240 | 3 s | Sci-fi top gun, very high damage per second |

**Turret (on the wall, needs generator power):** 40 damage, 10 shots/s, 200 rounds per load of turret ammo.

### 6.2 Weapon rules ✅ confirmed
- **Slots:** Pistol + **1 primary weapon**. The "Extra weapon slot" game pass gives a **2nd primary**.
- Buying a new primary when your slot is full **drops** the old one (drop item system — a teammate can take it).
- **Weapon upgrades** at the armory: 3 levels, each **+20% damage** and **+20% magazine** (price: 50% of the gun's
  price per level).
- **First person** with hands and gun visible; aim down sights with right-click / aim button on mobile.

### 6.3 Armory prices ✅ confirmed

Everything below is bought with in-match cash. **Supplier pays 50%** of every price.

**Ammo** (full refill of reserve ammo for that gun)

| Gun | Full refill |
|---|---|
| Pistol | Free (unlimited) |
| SMG | $100 |
| Shotgun | $150 |
| Assault Rifle | $240 |
| Marksman Rifle | $300 |
| LMG | $500 |
| Grenade Launcher | $600 |
| Laser Rifle | $800 |
| **Turret ammo** (200 rounds, only Engineer can load) | $300 |

**Healing**

| Item | Heals | Time to use | Price | Max carried |
|---|---|---|---|---|
| Bandage | 25 HP | 3 s | $50 | 5 |
| Medkit | 75 HP | 5 s | $150 | 2 |

**Armor and health** (lasts the whole match)

| Item | Effect | Price |
|---|---|---|
| Light vest | 50 armor (takes damage before HP) | $400 |
| Heavy vest | 100 armor | $900 |
| Armor refill | Refills your vest | 50% of the vest price |
| Max HP upgrade | +25 max HP (buy up to 2 times) | $1,000 each |

**Wall, door and fence**

| Item | Price |
|---|---|
| Repairing walls / door / fence / generator | **Free** — and repairing **gives** a little cash ($1 per 10 HP repaired) |
| Wall segment → Lv 2 Metal (250 HP) | $300 |
| Wall segment → Lv 3 Steel (500 HP) | $800 |
| Wall segment → Lv 4 Laser (800 HP) | $1,500 |
| Safe house door upgrade (+50% HP, 2 levels) | $500 / $1,000 |

**Weapon upgrades:** 3 levels, each costs 50% of the gun's price (confirmed in 6.2).

**Throwable ✅:** Frag grenade — 100 splash damage, $150, carry max 3.

**Decisions about the armory**
- [x] Prices confirmed ✅
- [x] Frag grenades added ✅
- [x] Armory is inside the safe house ✅ (no terminals on the wall)

### 6.4 Decisions about weapons
- [x] Weapons and numbers confirmed ✅
- [x] Slots: Pistol + 1 primary (2nd primary with game pass) ✅
- [x] Cash is **personal** ✅ — you get cash for your own kills, so the best killer earns the most.
  **Helping teammates is important:** players with more cash buy items for others and give them with the
  drop item system.
- [x] No melee — the unlimited-ammo pistol is enough ✅
- [x] Players can **drop cash** for teammates, as well as items ✅
- [x] **Assists give cash** ✅ — suggestion: **half the kill reward** for players who did a lot of damage
  (e.g. 25%+ of the zombie's HP) but didn't get the kill.

## 7. Currencies

| Currency | Earned from | Spent on | Saved? |
|---|---|---|---|
| **Cash** (in-match, **personal** ✅) | Your own kills, repairing, clearing waves | Ammo, weapons, upgrades, wall upgrades | ❌ Resets every match |
| **Coins** (permanent) | Match rewards (based on waves survived) | Skins, role levels, permanent unlocks | ✅ Saved (DataStore) |
| **Gems** ✅ (premium) | Bought with **Robux**, and **5 gems for each wave survived** ✅ | **Roles**, premium items | ✅ Saved (DataStore) |

- Gems are bought with Robux through **developer products** (gem packs).
- ✅ **Keep both** coins and gems — they have different uses:
  - **Coins** (from playing): skins, role levels.
  - **Gems** (5 per wave, or bought with Robux): roles, premium items.
- Note: with endless waves, a strong team can earn many gems (wave 30 = 150 gems). Role prices must be set with
  this in mind.

### 7.1 Prices ✅ confirmed

| Role | Price |
|---|---|
| Soldier | Free |
| Supplier | 300 gems |
| Medic | 400 gems |
| Engineer | 500 gems |

| Gem pack | Robux |
|---|---|
| 100 gems | 49 R$ |
| 550 gems (+10%) | 199 R$ |
| 1,200 gems (+20%) | 399 R$ |
| 2,600 gems (+30%) | 799 R$ |

## 8. Monetization (Robux)

Keep it **fair** — sell convenience and looks, not "win buttons".

| Type | Examples ✅ all kept |
|---|---|
| **Game passes** (one-time) | VIP (bonus coins + name tag), 2x Coins, extra weapon slot, start with better gun, Engineer Pro kit, unlock all roles early |
| **Cosmetics** | Suits, role outfits, weapon skins, bullet trails, kill effects, turret skins, wall skins (neon/gold) |
| **Developer products** (repeatable) | **Gem packs** ✅, self-revive, coin packs, team ammo crate, Emergency Shield (instantly repair all walls, once per match) |

### 8.1 Cosmetics ✅ confirmed

Cosmetics only change **looks** — never stats. Bought **directly** (no random loot boxes: simpler, fairer,
and avoids Roblox's extra rules for paid random items).

**Rarity and price**

| Rarity | Paid with | Price |
|---|---|---|
| Common | Coins | 500 |
| Rare | Coins | 2,000 |
| Epic | Gems | 150 |
| Legendary | Gems | 400 |
| Bundles (outfit + gun skin + trail) | Robux | 199–499 R$ |

**Categories and examples**

| Category | Examples (sci-fi lab theme) |
|---|---|
| **Character suits** | Hazmat Suit, Lab Coat, Riot Armor, Containment Squad, Neon Cyber Suit, Golden Specimen |
| **Role outfits** (one per role) | Soldier: Tactical Camo · Engineer: Welder Gear · Medic: Field Medic Coat · Supplier: Cargo Vest |
| **Weapon skins** | Carbon, Toxic Green, Arctic, Circuit Board, Molten Gold, Triad Red |
| **Bullet trails** | Neon blue, Toxic green, Fire, Lightning, Rainbow |
| **Kill effects** | Zombie dissolves into green goo / turns to ash / pixel burst / freezes and shatters |
| **Turret skins** | Hazard Stripes, Chrome, Alien Tech |
| **Wall skins** | Neon edges, Gold plating, Graffiti — shown on wall segments **that player upgraded** |
| **Name titles** | "Wall Breaker", "Medic Main", "Triad Slayer" (some are only earned, not bought) |
| **Emotes** | Salute, dance, flex, "come here" wave (lobby + between waves) |

**Shop rotation**
- **Daily shop:** 4 random items change every day (server time).
- **Always available:** basic items + role outfits.
- **Earned-only items:** e.g. "Triad Slayer" title for killing all 3 bosses, special skin for reaching wave 30.

**Decisions about cosmetics**
- [x] Rarities, prices and categories confirmed ✅
- [x] Daily rotating shop ✅
- [x] Emotes ✅
- [x] Keep **all** game passes and developer products from the table above ✅

### 8.2 Robux prices ✅ confirmed

**Game passes (one-time)**

| Pass | What it does | Price |
|---|---|---|
| VIP | +20% coins, VIP name tag, VIP chat color | 299 R$ |
| 2x Coins | Doubles coins after every match | 399 R$ |
| Extra Weapon Slot | Carry a 2nd primary weapon | 249 R$ |
| Better Start | Start every match with an **SMG** instead of only the pistol | 199 R$ |
| Engineer Pro Kit | Engineer only: exclusive Engineer outfit + 1 free turret ammo load per match | 149 R$ |
| Unlock All Roles | Unlocks Engineer, Medic and Supplier at once (cheaper than buying 1,200 gems) | 349 R$ |

**Developer products (can buy again)**

| Product | What it does | Price |
|---|---|---|
| Gem packs | See 7.1 | 49–799 R$ |
| Coin packs | 1,000 / 5,000 / 12,000 coins | 29 / 99 / 199 R$ |
| Self-Revive | Get up by yourself when downed (once) | 25 R$ |
| Team Ammo Crate | Full ammo refill for the whole team | 39 R$ |
| Emergency Shield | Instantly repairs all walls (once per match) | 49 R$ |

- [x] Prices and pass contents confirmed ✅

Cash-out note: Roblox pays real money only through **DevEx** (minimum earned Robux applies).
Selling Robux to other players for real money is **against Roblox rules** and risks a ban — don't do it.

## 9. Technical parts

1. Two places: **Lobby** and **Match**.
2. **Party room system** — zones, player count, countdown, reserved-server teleport.
3. **Weapon system** — server checks every shot (anti-cheat).
4. **Zombie AI** — pathfinding to nearest wall/player, attacks, spawning.
5. **Wall system** — HP, damage states, repair (hold E), upgrades.
6. **Role system** — role select, role abilities, role levels.
7. **Wave manager** — counts, difficulty scaling, boss every 5 waves.
8. **Cash + armory** (inside the safe house) in the match.
9. **Downed / revive** system.
10. **DataStore** — coins, skins, role levels, best wave.
11. **UI** — health, ammo, cash, wave counter, wall HP, shop menus, lobby menus (works on phone + PC).
12. **Monetization** — game passes, developer products, cosmetic shop.

### Anti-cheat rules for this game
- Server decides damage, cash, coins and rewards — never trust the client.
- Validate shots on the server (range, rate of fire, line of sight).
- Every purchase/reward is handled once (unique IDs, no double-claims).
- Use server time for daily rewards.

## 10. Build order

1. Lobby + party rooms + teleport (no gameplay yet)
2. Basic gun with server-checked shooting
3. One zombie type + wave spawning
4. Walls with HP + zombies attacking walls + repair (hold E)
5. Cash for kills/repairs + ammo station
6. Downed / revive + game over + return to lobby
7. Roles (Soldier = no skill, then Engineer, Medic, Supplier skills)
8. More zombie types, more weapons, wall upgrades, boss
9. Saving coins + lobby cosmetic shop
10. Game passes + developer products
11. Map, UI and sound polish
12. Test with friends → launch

## 11. Decisions checklist

- [x] **Camera:** first person with hands and gun visible ✅
- [x] **Map:** 1 map to start ✅
- [x] **End:** endless waves ✅
- [x] **Roles:** same role allowed; chosen/changed in the lobby ✅
- [x] **Roles:** bought with gems; gems bought with Robux ✅
- [x] **Free role:** Soldier ✅
- [x] **Gems from playing:** 5 gems per wave survived ✅
- [x] **Currencies:** keep both coins and gems ✅
- [x] Role prices and gem pack prices confirmed ✅ (7.1)
- [x] **Role skills:** designed ✅ (section 4.1)
- [x] **Game name:** Triad District ✅
- [x] **Where to build:** laptop with Claude Code + Roblox Studio MCP connected ✅

## 11.5 Art and models plan

- **Art can be added or upgraded at any time.** Start with simple grey-box parts so the gameplay can be built and
  tested first, then swap in nicer models.
- **Build so swapping is easy:** every placeholder gets a clear name (e.g. `Zombie_Walker`, `Gun_SMG`,
  `Wall_Segment_Front_1`) and scripts find things by name/tag, not by shape. A nicer model then just replaces the
  placeholder with the same name and structure.
- **Suggested timing:** after build-order step 8 (core gameplay works), replace the most-seen things first:
  1. Guns + first-person hands (seen all the time)
  2. Zombies + the 3 Triad bosses
  3. The wall, safe house, generator and fence
  4. Lobby, elevators, shooting range
  5. Icons, thumbnail and game icon (needed before launch)
- **Where art can come from:**
  - **Roblox Creator Store / Toolbox** — free and paid models, animations, sounds. Check every free model for
    hidden scripts before using it (some contain backdoors/viruses).
  - **Roblox's built-in AI tools in Studio** — e.g. generating materials/textures and simple 3D objects from text.
  - **Asset packs** bought from creators (sci-fi lab packs, weapon packs, zombie packs).
  - **Hired artists/modelers** via the Roblox Talent Hub (paid in Robux or money).
  - **Blender** (free) — make your own models and import them as `.fbx`.
  - **AI image tools** — for icons, thumbnails and UI images.
- **Claude Code can:** place and set up models, make simple shapes/buildings, build UI, wire animations and sounds
  into scripts. **It can't** sculpt detailed 3D models or draw high-quality art by itself.

### 11.6 First-person guns with real reload animations (goal ✅)

Goal: detailed 3D guns (not blocky parts) with animations like **taking the magazine out and putting it back**.

**What's needed for each gun**
1. **A 3D model split into separate parts:** body, **magazine**, slide/bolt, trigger (minimum: body + magazine).
   A single solid mesh can't move its magazine — it must be split (Blender) before importing.
2. **First-person arms** (viewmodel) — hands that hold the gun.
3. **A rig:** arms + gun parts joined with `Motor6D`s so each part can move.
4. **Animations:** idle, fire, **reload** (mag out → new mag in → pull slide), equip, aim. Made in the Roblox
   Animation Editor or **Moon Animator** (plugin), or in Blender, then uploaded to Roblox.
5. **Script hooks:** animation events (KeyframeMarkers) like `MagOut`, `MagIn`, `SlideRelease` play sounds at the
   right moment; ammo refills only when the reload animation finishes (server checks the timing).

**Where to get it**
| Option | Notes |
|---|---|
| FPS gun packs with arms + animations (Creator Store / asset stores) | Fastest. Check free kits for hidden scripts |
| Meshy (or similar) model → split magazine in Blender → animate | Unique look, more work |
| Hire a modeler/animator (Roblox Talent Hub) | Best quality, costs money |

**Who does what**
- **You / an artist:** get or make the models, split the magazine, make (or buy) the animations, upload them.
- **Claude Code:** set up the viewmodel camera, rig with Motor6Ds, load and play animations, sync sounds and
  ammo with animation events, weapon sway/recoil, make it work on phone and PC.

## 12. Tools notes
- **ForgeGUI** (AI art for thumbnails, icons, UI images) — maybe later for polish. It makes images, not working UI or gameplay.
  Only download from the official site; the name is also used for exploit tools.
- **Roblox Assistant** (built into Studio) — free AI help for scripts and building.
- A custom **Roblox UI skill** for Claude (style rules + responsive UI patterns) can be created when we start the UI.
