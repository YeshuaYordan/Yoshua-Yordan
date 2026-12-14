# Arcane Fusion: Merge & Defend — Full Game Detail

Version 1.1.2 (versionCode 12) · Source: `web/index.html` (14878 lines), branch `claude/game-project-mzv2uw` · Updated 2026-12-14
Values in this document were checked against the code. Code names are in `backticks` so they can be searched.

---

## 1. Concept

| Item | Detail |
|---|---|
| Genre | Tower defense + merge/fusion card game |
| View | Portrait, logical 720 × 1280 canvas (safe-area strip on top for phone cameras) |
| Platforms | Android (Google Play, closed test running), web preview, CrazyGames (basic / full / "soon" builds) |
| Engine | One HTML file, Canvas 2D, plain JavaScript; Android wrapper is a WebView app (`app-android/`, package `arcanefusion.app`) |
| Players | Single player; online parts are leaderboards, cloud save, purchases and ads |

**Premise:** monsters march down a path toward your castle. You buy elemental cards, merge them to level up, fuse them into new elements and higher tiers, place the best ones in the attack row, and draw runes to cast spells and beat special bosses.

**Goal:** survive as many waves as possible. There is no final victory; progress is measured by best wave, Boss Break Out kills and the card collection.

**Loss:** castle HP reaches 0 (base max HP 100, `CASTLE_MAX`). Before game over the player gets:
- **Second Wind** (permanent castle upgrade): once per run, back up at 30% HP.
- **Revive offer** (once per run, 6 s timer, `REVIVE_TIME`): watch a rewarded ad (optional) to kill every enemy on the field and refill the castle.

---

## 2. Game loop

### 2.1 Inside a run
1. **Break phase** (15 s, `BREAK_TIME`): the shop offers 3 cards (`SHOP_N`). Buy cards (the first card of a run is free), reroll the shop (2 gold, x1.4 per stage, `REROLL_BASE`), move cards.
2. **Board:**
   - Attack row: 5 slots (`SLOTS`). Only these cards attack.
   - Storage: 15 slots in 3 pages of 5 (`STORAGE_N`).
   - Sell box: drag a card in to sell it.
3. **Next Wave** starts the wave (or the break timer runs out). A new wave can be called while one is still running; waves then stack.
4. **Battle:** cards fire automatically; the player casts spells, handles bosses, drops wild cards on the path.
5. **Wave clear:** gold. After every stage (10 waves): stage gems, a relic pick, and a stage blessing pick.
6. Repeat until the castle falls.

**Continue Run (Phase 01):** a campaign run is saved (`save.run`) at the start of every break, after each relic / blessing pick, when the app goes to the background (Android onPause, tab hidden, page closed) and when returning to the lobby. Nothing is saved during a wave, so a reload or app kill resumes at the last break (no undoing a bad wave). The snapshot holds the wave, gold, castle HP / max HP / armor, Second Wind and revive flags, the 5 attack cards and 15 storage cards (element, rarity, stars, Elyndor lock timer), the shop, relics and any pending relic / blessing offer, the active blessing, curses, spell cast counts, quick-call streak, special-boss shuffle bag, wild cards and run stats. The lobby then shows a green **Continue Run · Wave X** button above the mode switch and PLAY reads **NEW RUN**, which asks "Start a new run? Your saved run (Wave X) will be lost." first. The snapshot is cleared by game over, New Run and Delete My Data. Daily Challenge, Boss Break Out and training never write or clear it.

Start of a run: 10 gold (`START_GOLD`) + castle upgrades; if the player owns any Special, a **Choose a Companion** panel lets them start with one Special on the board.

### 2.2 Between runs (lobby)
- Claim daily reward, missions, quests and achievements.
- Summon cards with gems, upgrade cards, castle and spells.
- Play the Daily Challenge or Boss Break Out.

---

## 3. Controls & UI

### 3.1 Input
| Input | Result |
|---|---|
| Tap | Buttons, panels |
| Drag a card | Move between attack row, storage, Chamber, altar; drop on a same card to merge/level; drop on another to swap |
| Drag to Sell | Sell the card |
| Swipe | Lobby pages, storage pages, Divine Altar ring |
| Draw on screen (Spell mode) | Rune recognition casts a spell; Dragon runes damage special bosses |
| Mouse wheel | Scroll card info, spin altar (web) |
| Android Back / ESC | Closes the top panel → pauses a battle → (Android only) in the lobby/game over asks "Exit the game?". Panels that must be answered (Pick 2 recovery, relic pick, revive offer, cloud save choice, Choose a Companion) swallow Back. All modals live in one ordered panel registry (`PANELS`), used by Back, ESC, the panel pop-in count and lobby swipe blocking |

### 3.2 Battle screen
| Element | What it shows |
|---|---|
| Top bar | Wave badge (WAVE 2-4 or BOSS RUN), castle HP bar with heart, damage trail and segments, pause |
| Next Wave (top left) | Start/call the next wave; quick-call bonus window |
| Spell / Runes / Altar | Cast spells, spellbook, Divine Altar |
| 2X | Game speed (paid on Android, free on CrazyGames) |
| Quests | Battle quest chains (hidden in Boss Break Out) |
| Weak tag | The stage's weak element |
| Green tags | Active stage blessings |
| DRAW box | The rune to draw during a special boss |
| Synergy badges | Above the attack row |
| Combo meter | Right side |
| Gold pill | Bottom |
| Wave banner | Slides in at wave start ("STAGE n", "BOSS WAVE: …") |

### 3.3 Lobby
- Top bar: profile pill (name + level), gem pill, gear (Settings).
- Page tabs: **Cards / Home / Summon** (swipe works too).
- Left tray: Castle, Shop, Daily, current deal. Right tray: Leaderboard, Missions, Spellbook, Tutorial, Challenge.
- Bottom: Campaign / Boss Break Out switch and the PLAY button.
- Cards page: card library by group (Legend, Divine, Special, Myth, Epic, base); card info panel scrolls.

### 3.4 Settings
Main volume, attack sounds, vibration, damage numbers, Low settings (simpler battle effects only), FPS counter, Rate the game, Share with friends (both hidden on CrazyGames), Ad privacy choices (only when consent requires it), Delete my data.

---

## 4. Cards

### 4.1 Rarity
`RARITY_NAMES` = Common, Uncommon, Rare, Epic, Myth, Legend, Special, Divine.

| Rarity | Damage mult (`RARITY_DMG`) | Rate mult (`RARITY_RATE`) | Base price (`RARITY_PRICE`) |
|---|---|---|---|
| Common | 1.0 | 1.00 | 3 |
| Uncommon | 1.7 | 1.08 | 6 |
| Rare | 2.8 | 1.16 | 12 |
| Epic | 4.5 | 1.26 | 24 |
| Myth | 7.0 | 1.38 | 45 |
| Legend | 11.0 | 1.50 | 80 |
| Special | 4.5 | 1.26 | 15 |
| Divine | 16.0 | 1.60 | 140 |

Card price = base price × element tier (`priceOf`). Sell value = half the price, except fixed: Myth 200, Legend 500, Divine 1,200 gold (`SELL_FIXED`).

Shop rarity odds rise with the wave (`rollRarity`): early waves are mostly Common; Epic appears from wave ~2, Myth-level rolls from wave ~8, Legend-level from wave ~15.

### 4.2 Elements
- **6 base elements:** Fire, Water, Earth, Wind, Dark, Light.
- **Counters** (`COUNTERS`): Water beats Fire, Fire beats Wind, Wind beats Earth, Earth beats Water, Dark and Light beat each other.
- **Damage vs resist:** a card that contains the enemy's element deals x0.5; a card containing the element that counters it deals x1.5. Wind cards deal x1.6 to flying enemies; pure Earth deals x0.6 to them.
- **15 "Next" elements** (two bases fused): Lava, Steam, Lightning, Plant, Dust, Ice, Hellfire, Abyss, Grave, Shade, Sunfire, Prism, Gem, Halo, Eclipse.
- **Epics:** 105 in total — every pair of different Next elements fuses into one Epic (single form, animated emblem).

### 4.3 Levels (permanent, per card type)
- Copies from summons raise a card's level: copies needed 5 / 10 / 20 / 40 (`LEVEL_NEED`), max Lv 5.
- Each level: +20% damage (`LEVEL_BONUS`).
- In a run, merging two equal cards raises the card's rarity (V1 → V2 → V3) and gives stars.

### 4.4 Myths (10)
Kitsune, Fenrir, Serpent, Phoenix, Cerberus, Basilisk, Griffin, Qilin, Kraken, Banshee. Each has its own illustrated art, shot and hit effect (Kitsune and Fenrir keep their original shots).

### 4.5 Legends (10)
Zeus, Hades, Poseidon, Athena, Ares, Apollo, Artemis, Hermes, Hephaestus, Hera. Gold frame, god aura, orbit icons, own shots. Examples:
- **Ares:** hurls 2 blazing axes; every throw makes him faster, up to x2 speed (resets when no enemies are left).
- **Hera:** feather burst that marks foes (+15% damage taken); the cards right next to her deal +25% damage.

### 4.6 Specials (10)
Never attack, one of each per board, power up by dropping copies (Lv 1–5). Two totems and eight idols:

| Special | Effect (Lv1 → +per level) |
|---|---|
| Fight (totem) | Cards left and right deal x(1 + boost) damage; another copy adds +0.5x |
| Flight (totem) | Cards left and right attack x(1 + boost) faster; another copy adds +0.5x |
| Midas | Kills by neighbours give +L gold |
| Mirror | Copies the attack of the card on its left at 40% (+10%/level) |
| Hourglass | All enemies 8% slower (+3%/level; bosses half) |
| Bulwark | Castle takes 12% less damage (+4%/level) |
| Seer | Neighbours get 15% (+5%/level) chance of x2 damage |
| Chain | Neighbours' hits jump to 1 more enemy at 40% (+10%/level) |
| Chalice | Every kill heals the castle 0.25 HP (+0.1/level) |
| Hex | Neighbours' hits curse enemies: +10% (+5%/level) damage taken for 3 s |

How to get: summon (0.5% per pull, `SPECIAL_RATE`), guaranteed by pull 200 (`PITY`), the shop ($2.99 each) or deals.

### 4.7 Divine cards (3)
Made only at the Divine Altar. Unique: one of each per board (a duplicate recipe is refused and the cards are lost). Damage scales with the wave: `max(1, 0.5 × √hpScale(wave))`.

| Card | Recipe | Ability |
|---|---|---|
| **Nyxarion** | Black Hole (Epic) ×2 + Banshee + Kraken + Hades | Black orb shots; every 7 s casts a black hole that pulls enemies (radius 140) and explodes for 3x damage (radius 175) |
| **Elyndor** | Kitsune ×2 + Serpent ×2 + Corona + Equinox + Apollo | Never targets. Red sun orb → blue moon orb → fuse → charge → a 140-wide laser up its column that kills every enemy it touches (stage bosses too; special bosses still need runes). Locked in its slot for 30 s after placement |
| **Tychor** | Gold Dust + Molten Gold + any Legend + any 2 Myths | A slot machine card with coin shots. Every 15 s: 30% triple (111–888) = +100…1,000 gold; 20% "999" = every enemy destroyed; 10% "777" = JACKPOT (15 s: cards x5 faster, x3 damage, own music); 40% nothing |

---

## 5. Fusion and the Divine Altar

### 5.1 Chamber (Myth and Legend fusion)
- **Myth:** 3 / 4 / 5 Epics → 45% / 60% / 75% shown chance (`CHAMBER_CHANCE`).
- **Legend:** built from Myths and Epics (12 per Myth, 4 per Epic, max 60%; shown chances fall to 36/28/20% with weaker input).
- **Hidden bad-luck protection** (never shown to players): each failed fusion in a row adds +15 points (Myth) / +25 points (Legend) to the real chance (`FUSE_PITY_STEP`), kept across runs, reset on success. Measured real chances: Myth ~78/67/55%, Legend ~70/52/47/42%; longest losing streak 2–4.
- The Chamber altars take only Epic and Myth cards.

### 5.2 Divine Altar
- Unlocked with a one-time intro at wave 25; the Altar button stays hidden before that for new players.
- 10 slots on a spinning 3D ring around a globe; only front slots take cards; Specials are refused.
- Cards on the altar must match one recipe exactly (order doesn't matter; ingredients can be exact cards or wildcards such as "any Legend" or "Any Dark Myth").
- Correct recipe: always succeeds, 7.2 s "Divine Ascension" sequence.
- Wrong recipe: tapping Ascend first opens an **Unstable Offering** warning ("The altar hums unstably — no known recipe matches. Offer these cards anyway?") that says how many cards would be destroyed; "Take them back" (or Back / ESC) keeps the cards on the altar, only "Offer anyway" consumes them ("The gods refused..."). A recipe for a Divine card the player already has gets the same warning with its own text.
- The recipe book inside the altar lists every recipe as text, with names in green when that card is on the board.
- Since Phase 02 the Altar (and Chamber) button glows gold while the board holds a complete recipe (see 8.5).

---

## 6. Enemies, waves and bosses

### 6.1 Maps
6 maps of 10 waves each (`STAGES`, `STAGE_LEN`): Grass Field, Desert Sands, Crystal Cave, Frozen Peaks, Volcano, Haunted Swamp. After map 6 they repeat from Grass Field with one more boss per boss wave.

Each stage has a weak element ("enemies are weak to X", x2 damage).

### 6.2 Waves
- Enemy count: min(6 + 2 × wave, 70), plus extra after wave 80.
- Enemy HP: `hpScale(w) = (1 + 0.18w) × 1.034^w`.
- Quick call: calling the next wave within 3 s of it becoming available gives (2 + 0.3 × wave) gold × streak bonus (+50% per extra streak, max x4). Not in Boss Break Out or training.

### 6.3 Elites (from wave 8)
Chance min(10%, 3% + 0.2% per wave after 8). HP x2.5, size x1.18, gold x3, glow and badge.

| Trait | Effect |
|---|---|
| Shielded | Shield of 50% max HP absorbs damage first |
| Splitter | Splits into 3 small copies (35% HP) |
| Healer | Every 3 s heals nearby enemies (radius 130) by 8% |
| Blinker | Teleports 80 forward every 4 s |
| Berserk | x1.8 speed below 50% HP |

### 6.4 Stage bosses and curses
- A stage boss on every 10th wave (each map has its own boss, including Frost Giant, Lava Dragon and Lich King; `BOSS_ROTATION`).
- Killing a stage boss adds a **curse** for the run:

| Curse | Effect |
|---|---|
| Crumbling Wall | Castle max HP −50% |
| Sluggish | Cards attack 35% slower |
| Weakness | Cards deal 35% less damage |
| Smoke | Battlefield hidden, cards −20% damage |
| Hellfire | Every 5 s a storage card burns away |

Curses are removed with free "cure" spells (Mend Walls, Quicken, Empower, Clear Skies, Douse). **Curse-to-cure cue:** when a stage-boss kill curses, the Spell and Runes buttons pulse with a purple halo and a CURE tag, spell mode shows the matching cure rune in a CURE box on the left, and the Runes book scrolls to the cure and highlights it ("CURES <curse>"). The cue ends when the curse is lifted.

### 6.5 Special bosses (every 10th wave, shuffle bag)
Not normal enemies: cards can't hit them. Waves keep coming while they live. They die after 5–15 runes drawn with the Spell button. +50 gems. **Rune bullet-time:** while the player's finger is drawing a stroke, the fight eases down to x0.5 (in 0.18 s, also from 2x speed) and returns to normal the moment the stroke ends or the touch is cancelled. A one-time "Special boss!" tip explains the runes at the first one.

| Boss | Attacks |
|---|---|
| **Fire Dragon** | Fireball (8% castle max HP, wall burns); Roar (cards x0.7 speed for 15 s, enemies x2 speed for 3 s) |
| **Kraken** | Ink ball (8% castle HP, 1–2 cards stop attacking for 5 s); Tentacles grab the attack row for 5 s |
| **Soul Eater** | Blue soulfire shot (50%); Soul Shield, immune for 10 s (25%); Summon 3 + wave/10 enemies (max 10) (25%) |

### 6.6 Boss Break Out (separate mode)
A rush of bosses only, older HP curve; goal 10 kills; cooldown 3 h if the goal is reached, 6 h otherwise; an optional rewarded ad skips the cooldown. Own leaderboard.

Doom here is only a rescue: a boss killed by Doom adds no kill and gives no gems, and Doom damage gives half the usual boss gold. So spamming Next Wave + Doom earns nothing.

---

## 7. Spells

| Spell | Gold cost | Effect |
|---|---|---|
| Meteor | 5 | Meteors hit the 3 strongest enemies |
| Freeze | 12 | Every enemy frozen for 6 s |
| Speed Up! | 20 | Cards attack 2.5x faster for 8 s |
| Healing | 25 | Restores 25 castle HP |
| Earthquake | 60 | Every enemy stunned for 2 s |
| Rewind | 80 | Undoes the wall damage taken in the last 5 seconds |
| Doom | 200 | A giant meteor destroys every enemy (no gold) |
| Cures (5) | 0 | Remove a matching curse |

- Each cast in a run costs x1.5 more than the last (`spellCost`).
- Spells are upgraded permanently with gold-priced spell upgrades (`SPELL_UPS`).

---

## 8. Run modifiers

### 8.1 Synergy
3 / 4 / 5 attack-row cards sharing a base element: +15% / +22% / +30% damage for those cards. Specials don't count.

### 8.2 Combo
Kills within 2.5 s of each other build a combo (`COMBO`):

| Kills | Name | Kill gold | Card damage |
|---|---|---|---|
| 10 | Nice! | +10% | +0% |
| 25 | Great! | +25% | +5% |
| 50 | Awesome! | +50% | +10% |
| 100 | Unstoppable! | +100% | +15% |

### 8.3 Relics (pick 1 of 3 after each stage, last for the run)
Ember Heart / Tide Pearl / Stone Idol / Gale Feather / Night Veil / Sun Crest (+25% damage for that element), Whetstone (+15% all), Hourglass Charm (+15% speed), Mage's Purse (spells −30%), Living Stone (+1 HP/s), Giant Slayer (bosses +30% damage taken), Bounty Board (+1 gold per kill), Lucky Clover (wild cards x2), War Drums (+15% next to totems), Mason's Blessing (+40 max HP), Aegis (−10% castle damage), Thorn Wall (wall hurts attackers), Lucky Strike (10% double damage), Star Shard (starred cards +20%), Blood Mortar (+0.3 HP per kill).

### 8.4 Stage blessings (pick 1 of 3 for the next stage)
Inferno, Tidal Surge, Stoneheart, Tempest, Umbral Night, Radiance (element +50%, the element it beats −25%), Gold Rush, Glass Cannon, Swarm, Giants, Frenzy (cards +25% speed, enemies +15% speed), Bounty Hunt, Arcane Tide. Not in training or the Daily Challenge.

### 8.5 Combat feedback (Phase 02)
- **Merge chain:** every merge in one break raises a chime one pentatonic step (C5 upward, a fifth and an octave on top), bounces the merged card a little more (scale 1.35 up to 1.60) and, from the 2nd merge, sprays more gold sparkles and shows "Chain xN!". Moves and swaps don't break the chain; it resets when the next wave or a new run starts. Merges during a wave don't count.
- **Ready glow:** a pulsing gold glow (with three sparks running round it, off in Low settings) surrounds the Chamber button while the board, storage and Chamber hold 3+ Epic/Myth cards, and the Altar button while they hold every ingredient of a Divine recipe the player doesn't already own (wildcards count). It is only drawn while the button itself is shown (Chamber from wave 5, Altar from wave 25). It is checked every 0.4 s.
- **Reaction tags:** small floating tags above hit enemies: "WEAK x2" (x3 with Sage's Eye) the first time an enemy is hit by the stage-weakness element, and the real element multiplier ("x1.5!", "x1.6!" vs flying, "x2.4!") at most once per 1.2 s per enemy. Across the field, at most one tag shows every 0.1 s. Tags follow the damage-number setting.
- **Card tooltip:** tapping a card in the attack row (during a break or a wave) opens a small panel above it: damage per hit, attacks per second and DPS (live, same formulas as the game), then every active bonus, green for a bonus and red for a penalty (card level, stage weakness, element relics, Whetstone, Divine scaling, synergy, blessing, Hera's aura, adjacent totems, War Drums, stars, combo, jackpot, curses, speed bonuses, dragon roar, ink). Beams show DPS, Elyndor shows its laser interval, totems show their support role. Any tap, Back or ESC closes it; so does a drag, a spell, the Chamber, pause, or the card leaving the row. It closes on its own after 8 s.

### 8.6 Wild cards
Dropped by bosses (always) and rarely by enemies (1.5%, 15 s cooldown): Pause (field stops 15 s), Stalwart (+25 wall HP, +0.5% armour), Spike Trap, Barricade (stops enemies 20 s), Tar Pit (−40% speed 10 s).

---

## 9. Progression and retention

### 9.1 Castle upgrades (gold, permanent)
| Upgrade | Max | Effect per level |
|---|---|---|
| Thick Walls | 10 | +20 max HP |
| Stone Armor | 5 | −3% damage taken |
| War Chest | 5 | +10 starting gold |
| Arcane Study | 5 | Spells −5% cost |
| Castle Archers | 5 | Wall archers shoot the closest enemy |
| Second Wind | 1 | Once per run, back up with 30% HP |

### 9.2 Gem sources
| Source | Gems |
|---|---|
| Daily reward (7-day cycle) | 20, 30, 40, 50, 70, 100, 200 (x2 with an optional ad) |
| Battle quests (7 chains: kills, bosses, waves, merges, fusions, Epics, spells) | 20 / 100 / 200 per step, chains repeat |
| Daily missions | 30–60 each |
| Stage clear | 20 per stage (`GEMS_PER_STAGE`) |
| Special boss kill | 50 |
| Daily Challenge | +3 per new best wave, max 300 a day |
| Training (first time) | 100 |
| Achievements | various |

### 9.2b Collection milestones (Choice B)
The Cards page starts with a **Collection** panel: one progress bar per group (Next 15, Epics 105, Myths 10, Legends 10, Divines 3) with diamond markers for each milestone, and a "Claim +N" button when one is reached. A red dot on the Cards tab shows a reward is waiting. A card counts once the library shows it (discovered by fusion, the Chamber or the Altar). Rewards are one-time gems, claimed in order:

| Group | Milestones (cards: gems) |
|---|---|
| Next | 8: 40, all: 100 |
| Epics | 10: 30, 25: 60, 50: 120, 75: 200, all 105: 400 |
| Myths | 3: 60, 6: 120, all: 300 |
| Legends | 3: 80, 6: 160, all: 400 |
| Divines | 1: 100, all: 300 |

Total 2,370 gems. Old saves get the rewards for what they already found. Claim flags live in `save.colMs` (fixed keys like `epic25`, `mythAll`): only known keys with the value `true` survive loading; the cloud merge keeps a milestone claimed if either copy claimed it (gem balances are still never added); Delete My Data removes them with the rest of the save.

### 9.3 Gem uses
Summon: 100 gems per pull, 900 for 10 (`PULL_COST`, `PULL10_COST`). Pool: base and Next cards, Epics, Myths (5%), Specials (0.5%); a Special is guaranteed by pull 200.

### 9.4 Other systems
- **Profile:** name (change once per 7 days), avatar, XP level (10 XP per wave).
- **Daily Challenge:** one run a day with 2 fixed modifiers from the date, the same for everyone.
- **Leaderboards (Android):** Best Wave and Boss Break Out (Google Play Games).
- **Cloud save (Android):** Google Play Games Saved Games. A one-time "Keep your progress" prompt asks players to sign in after their first stage clear (also a Play Games row in Settings). When a cloud copy is found, the player picks which save to keep ("Cloud Save Found"); it is only taken automatically when this phone has no progress, no purchases and no unlocks. Purchases from the other save are merged in (see 12).
- **Training (streamlined in Phase 01):** first launch plays a short forced training of 7 panels (buy a card, merge two, move to the attack row, Next Wave, draw the Meteor rune, win the wave, done; +100 gems). The owl replays the full 17-step training. The other basics (gold/reroll/sell, spells, Chamber) show as short tips during the first real runs.
- **Gradual unlocks:** the Chamber button appears at wave 5 and the Altar button at wave 25 (both hidden before for new players; saves whose best wave is already past count as unlocked). A one-time gold "NEW" banner announces the Fusion Chamber (wave 5), Relics & Blessings (when wave 10 starts) and Special cards (in the lobby after the first finished run); the Divine Altar keeps its own intro popup at wave 25.

---

## 10. Monetization

### 10.1 Products (Android, Google Play)
| ID | Price (USD fallback; the game shows Google Play's local price) | Contents | Type |
|---|---|---|---|
| gems_250 | $0.99 | 200 + 50 gems | Consumable |
| gems_1500 | $4.99 | 1,200 + 300 | Consumable |
| gems_4000 | $9.99 | 3,200 + 800 | Consumable |
| gems_10000 | $19.99 | 8,000 + 2,000 | Consumable |
| gems_35000 | $49.99 | 28,000 + 7,000 | Consumable |
| gems_100000 | $99.99 | 80,000 + 20,000 | Consumable |
| special_<name> ×10 | $2.99 each | One Special | One-time |
| no_ads | $4.99 | Rewarded-ad bonuses given instantly | One-time |
| speed_2x | — | 2x game speed | One-time |
| starter_deal | $1.00 | 2,000 gems + Fight + Flight + Chalice, 24 h | One-time |
| hex_deal | $3.00 | 5,000 gems + Hex, 24 h | One-time |
| pick2_deal | $3.00 (shown $5.98, −50%) | Pick any 2 unowned Specials, 24 h | One-time |

Deal order: Beginner Deal → 1-day break → Hex Deal → 1-day break → Pick 2 Deal (only while 2+ Specials are unowned).

- **Local prices:** buttons and deal panels use Google Play's own price strings (e.g. "Rp 16.000"); the crossed-out "was" price is computed in the same currency format.
- **Purchase safety:** every purchase is recorded on the phone before it is granted, and Google Play is told to consume / acknowledge it only after the gems or unlocks are saved. A purchase that was interrupted (app closed, save failed, phone off) is finished at the next start. One purchase at a time; after 120 s with no answer the screen is freed ("No answer from Google Play yet. If you paid, the item arrives by itself.").
- **Restores:** one-time products (Specials, No Ads, 2x Speed, deal Specials) come back on a new phone or after Delete My Data; deal gems never come back.
- **Pick 2 Deal:** the 2 chosen Specials are stored on the phone before Google Play opens and bound to that purchase. If the choice is lost, a "Choose your Specials" panel asks again (2+ unowned: choose 2; 1 unowned: choose 1 + 900 gems; 0 unowned: 1,800 gems). A pick that is already owned when granted becomes 900 gems. Compensation is paid once per purchase.

### 10.2 Ads
- Rewarded only, always optional: daily x2, revive, Boss Break Out cooldown skip.
- An ad with no answer counts as failed after 20 s of visible time; a reward that arrives late is still given if its offer is still open.
- Revive: a failed ad keeps the offer open ("Ad not ready, try again"), adds 3 s (max 9 s), and the timer waits while the ad loads. Only "No thanks" or the timer ends the run.
- Android: AdMob with Google UMP consent. CrazyGames: their SDK (rewarded + one midgame ad after game over, at most every 3 min); the "basic" build has no ads.
- Web builds without an ad network give the bonus directly.

### 10.3 Platform rules
- Web builds hide the shop and deals unless tester mode is on.
- CrazyGames: shop hidden, 2x speed free.

---

## 11. Audio and visuals

- **Feedback:** damage numbers (pop, arc, big gold numbers for crits and big hits), hit-stop and white flash on boss/elite kills, screen shake, flying gems/coins into rolling counters, wave banners, iris screen transitions, panel pop-in.
- **Danger:** red edge tint when enemies near the wall, DANGER sign and alarm sound on castle hits.
- **Boss cinematics:** title card, light rays, ground magic circle, charge-up before attacks, recoil + flash on rune hits, slow-motion death.
- **Doom spell:** blood-red sky, vortex, lightning, rune glyphs, meteor with plasma tail, crater, mushroom fireball, skull souls.
- **Low settings:** only affect battles (fewer particles, no glows/rays/vortex); the lobby always keeps the full look. Since Phase 01 every battle particle burst (Myth hits, boss blasts, Nyxarion explosions) keeps half its particles under a cap of 160, and Myth hit explosions are limited to one per 0.08 s and play 30% shorter (damage unchanged).
- **Audio:** recorded sound effects for cards, bosses, Specials and summons (ElevenLabs, packed into a few files), music loops for the lobby, battle, special bosses and the jackpot. Music streams through HTML `<audio>` elements routed into Web Audio (`MUSIC_STREAM`, `musicNode`): no decoded PCM buffers (a 60 s loop is ~21 MB as PCM, ~1 MB as mp3); plain files stream from disk, the jackpot loop (packed) plays from a small blob URL; tracks pause in the background and carry on where they stopped.

---

- Music resumes where it stopped after the app returns from the background (the saved position is put back if the browser resets it to 0).

## 12. Technical notes

- **Saves (format v2):** `writeSave()` writes a backup (the last good copy), the main copy and, on Android, a native copy (`AndroidSave`, AtomicFile + fsync). Each save has `seq` (+1 per save; decides the newest copy, never the clock), `epoch` (one "life" of the save; Delete My Data retires it first), `seqStamp` / `stampHash` (detect writes by an old app version = `taint`). Damaged fields are repaired one by one; a broken main copy is kept, never silently replaced. Android Auto Backup is off (purchases come back from Google Play, progress from the cloud save). Mirrored to the CrazyGames account on CrazyGames and to Play Games Saved Games on Android. Campaign runs are saved at breaks (Continue Run, see 2.1).
- **Purchase ledger (Android):** `files/iap/ledger.json` (`Ledger`, `IapFlow`): seen → granted (after the game saved) → consumed / acknowledged. It survives Delete My Data and keeps the epoch log and the Pick 2 choices.
- **Cloud merge:** the kept save gives all progress. Purchases in the other save are copied in with their unlocks; their gems are added only when it is provable the kept save never had them (the kept save is a fresh new-version save, or the purchase is newer than its first recorded purchase, and the save isn't tainted, the entry isn't damaged and its order ID isn't already used). Otherwise 0 gems and one support notice with the order ID. Balances are never added or compared; the device clock is never used.
- **Android crash recovery:** if the WebView's renderer dies, the app builds a new WebView and reloads the game (closes after 3 crashes in a minute). Epic animation sheets load on Android the first time their card is drawn instead of all at start.
- **Android bridges:** `AndroidBilling` (Play Billing 8.0.0), `AndroidGames` (leaderboards + cloud save), `AndroidAds` (AdMob + UMP), `AndroidApp` (rate, share, exit).
- **Assets:** 157 images, 244 audio files, ~51 MB; boss sprite sheets load near boss waves and are freed after. Web builds load most art and sound after PLAY (8.9 MB before PLAY).
- **Performance:** card picture caches, live-card snapshots when FPS drops, crowd freeze over 30 enemies, Low settings, slow-start guard on Android.
- **Self-healing assets:** failed images and sounds retry; canvas caches rebuild after the app returns from the background.
- **Tester mode:** tap the version text 5 times on the loading screen (test shop, card picker, reset).

---

- **Fonts (T10):** Fredoka and Cinzel Decorative (Latin + Latin Extended, ~72 KB) are embedded in `index.html` as data URIs, so there is no font request and text looks right from the first frame, even offline. No extra file counts toward the preview's 511-file limit. License texts (SIL OFL 1.1) and the source woff2 files are in `tools/fonts/`.
- **Rate prompt:** on Android, Google's in-app review sheet is offered once, in the lobby after the second stage clear (Google decides if it actually shows). No reward is given for it.
- **Trusted time (T11):** daily rewards, the Daily Challenge day and the Boss Break Out cooldown use `gameNow()`. Once a network time is known, the game clock runs from it on the monotonic `performance.now()`, so changing the phone's clock has no effect. It re-syncs on resume, and every minute on Android.
  - **Android:** the `AndroidTime` bridge (`TimeBridge` + `NetTime`) takes the time from Android's network clock (Android 13+) or from the `Date` header of a tiny HTTPS request to google.com/generate_204 (no data sent). It stores that sample with the boot clock, so it stays valid offline after an app restart, until the next reboot.
  - **Web:** the server's `Date` header gives the time.
  - **Offline with no network time** (since a reboot): the phone clock is used and nothing is blocked. Moving the clock back pauses rewards ("Your phone's clock was changed..."). Moving it forward gives at most one early claim; once the network time returns, rewards pause until real time catches up.

## 13. Known issues (from the Phase 00 audit)

| ID | Issue | Severity | Status (Phase 00, in 1.1.1 / code 11, built 2026-12-14, not released yet) |
|---|---|---|---|
| C1 | Gem packs are consumed before the gems are granted and saved; a paid purchase can be lost | Critical | Fixed (T2 ledger) |
| C2 | Pick 2 Deal restored after Delete My Data / new phone unlocks 0 Specials | Critical | Fixed (T4) |
| H1 | No recovery if the Android WebView renderer crashes; high memory use | High | Fixed: crash recovery + lazy epic sheets (T9), streaming music (Phase 01) |
| H2 | A failed revive ad ends the run at once | High | Fixed (T7) |
| H3 | Runs are not saved (app kill loses the run) | High | Fixed (Phase 01 Continue Run) |
| H4 | Restore after Delete My Data grants deal gems again | High | Fixed (T2, D2) |
| H5 | Store prices are hardcoded in USD | High | Fixed (T12) |
| H6 | A corrupt save is silently replaced with a blank one | High | Fixed (T1) |
| M1 | Cloud apply can wipe a new purchase | Medium | Fixed (T6) |
| M3 / M4 | Stuck ad callbacks; training feeds quests | Medium | Fixed (T5, T8) |
| — | Back / ESC / input blocking handled differently per panel | Medium | Fixed (Phase 01 panel registry, "M5" in the Phase 01 plan) |
| — | Wrong Divine recipe destroyed cards with no warning | Medium | Fixed (Phase 01 Unstable Offering) |
| M2, M6 | Online fonts; Android clock check used the phone clock | Medium | Fixed (T10, T11) |
| M5, M7 | One huge file; combat performance on weak phones | Medium | Open |

Not testable here (need a real phone / Play Console): real purchases with a license tester, Billing Lab, renderer crash, memory in boss waves, Auto Backup. The fix plan is in `ARCANE_FUSION_FIX_AND_POLISH_PLAN.md`.
