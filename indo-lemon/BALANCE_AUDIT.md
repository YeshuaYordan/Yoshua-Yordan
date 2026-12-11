# Indo Lemon: economy audit (2026-12-11)

Verified against `web/index.html` (commit fb5bb67) and the bots in `tools/bot_sim.js`.
Bot runs use 5 seeds; the tables show the median with the (min-max) range. Ads take 25 s each, like a real rewarded ad (the old sim used 3 s).

## 1. How the economy works now (end of Phase 01, verified against `web/index.html`)

| System | Formula / value |
|---|---|
| Cup price | `1000 x city price x stand mult (x1.5 per stand) x (1 + 0.2 x Resep) x 2^(x2 Harga)` (`price()`, line ~133) |
| Brew time | `max(0.6, 3 x 0.9^Kecepatan)` s; every tap adds 10% of a brew (`brewTime`, `tapBrew`) |
| Buyer spawn | `max(0.6, 5 x 0.9^Promosi)` s; a tap with nobody to serve pulls the next buyer 35% sooner (`spawnTime`) |
| Idle income | `60 x price / max(brew, spawn)` per minute (`perMin`); used for offline, ads, top-ups, Misi money |
| Coin upgrades | Resep 5Rb x1.6 (no cap); Kecepatan 8Rb x1.7 (max 16); Promosi 6Rb x1.65 (max 21); x2 Harga 10Rb x5 (no cap); all x city cost. Stand: next stand cost x city cost |
| Untung Offline | global, diamonds: 50 x2 per level, max 8 levels; offline rate 40% + 5% per level (max 80%) |
| Stands | 0 / 500Rb / 5Jt / 50Jt / 500Jt / 5M (Balikpapan), x city cost; max stand = 6 (index 5) |
| Cities | Balikpapan (price 1, cost 1). Yogyakarta (price 5, cost 10, unlock 3Jt bank). Tambang (unlock 1Jt bank; needs Yogyakarta). Surabaya (price 3, cost 20, unlock 400 diamonds; needs Tambang). Surabaya Resep/Kecepatan/Promosi cost diamonds (base 10 x1.25, 16 x1.22, 12 x1.22); its stand and x2 Harga cost coins |
| Background cities | 80% of their rate while the game is open (`BG_RATE`); nothing while away |
| Offline | last city only, at the offline rate, max 24 h (`checkAway`, `OFFLINE_MAX`) |
| Bank | SETOR keeps 0.01% (`TRANSFER_TAX` 0.0001); AMBIL 100%; Tukar 500M money = 1 diamond (`DIA_RATE`) |
| Ads | an offer every 120 s of real play; 1 random reward: 10 min of income (money), Ketukan x3 / Harga x2 / Pembeli Ramai for 120 s, or 5 diamonds. Rewards are granted in `giveAd()` |
| Rich buyer | 1 in 50 buyers (`DIA_BUYER`) pays 1 diamond instead of money |
| Fever | 200 taps fill it, 6 s of instant brews (`FEVER`) |
| Tambang | Lantai 1 / 2 / 3 robots per min at Lv 1 to Lv 50: 0.2-1.5 / 0.5-3 / 1.2-6 (Lantai 2 opens at 2Jt bank, Lantai 3 at 15Jt). Level prices x1.15 per level (Lantai 1 starts 100Rb, Lantai 2 400Rb, Lantai 3 1,5Jt). Lift 0.25 to 10.5/min (starts 150Rb). Gudang capacity 60 to 8000 (starts 100Rb). Runs on real time, also while away (`mineTick`, `MINE`) |
| Misi | daily reward (7-day cycle), 3 missions a day, 9 achievement categories (see section 6 and 9) |
| Top-up / No Ads | `FREE_IAP` = true (test only): top-ups and No Ads are free. Real payment not connected |
| Save | `localStorage["indo-lemon-save"]`, loaded with `Object.assign` onto defaults (`save`, line ~123), written every 5 s and on each purchase |

## 2. Baseline bots (BEFORE Phase 01: the balance this audit started from)

### 3 h of continuous play
| Bot | BPN max | Yogya open | Yogya max | Tambang | Lantai 2 | Surabaya | Sby stand 2 | ads | diamonds buyer/ad/mine |
|---|---|---|---|---|---|---|---|---|---|
| Hardcore 6 tap/s, all ads | 19m | 36m | 112m | 112m | - | 144m | - | 144 | 244/170/154 |
| Normal 3 tap/s, all ads | 25m | 41m | 114m | 114m | - | 154m | - | 144 | 228/145/188 |
| Normal 3 tap/s, 30% ads | 36m | 69m | 178m | 178m | - | - | - | 56 | 211/50/0 |
| Normal 3 tap/s, no ads | 52m | - | - | - | - | - | - | 0 | 263/0/0 |
| Santai 1.5 tap/s, 30% ads | 46m | 72m | - | - | - | - | - | 56 | 175/45/0 |
| Idle, 30% ads | 49m | 77m | - | - | - | - | - | 56 | 159/60/0 |

### 7 days of sessions (3 x 15 min a day, 4 h gaps, 10 h night)
| Bot | Yogya open | Tambang | Lantai 2 | Surabaya | Sby stand 2 | Sby stand 4 | diamonds buyer/ad/mine | day 7 |
|---|---|---|---|---|---|---|---|---|
| 3 tap/s, 30% ads | 8.5h | 27h | 102h | 38h | 46h | 75h | 382/115/**33116** | Lantai 50/36/0, 12.5 dia/min, 4796 unspent |
| 3 tap/s, no ads | 19h | 42h | 112h | 46h | 56h | 75h | 373/0/**29949** | Lantai 50/29/0, 4104 unspent |
| idle 2 x 10 min, 30% ads | 24h | 49h | - | 57h | 65h | 82h | 141/45/25281 | Lantai 48/0/0, 4787 unspent |

(Times are hours since the first start, counting time away.)

## 3. Problems found (baseline, before Phase 01)

1. **Ads decide everything in the first hours.** An offer every 50 s, and the money ad pays 10 min of income. A player who watches no ads never opens Yogyakarta in 3 h; at 30% of ads, Tambang only opens at ~3 h. Ads feel mandatory, which goes against "ads always optional".
2. **Boost ads are weak next to the money ad.** Harga x2 for 60 s = 1 extra minute of income, while the money ad = 10 minutes. Players learn to want only one kind.
3. **Kecepatan and Promosi levels that do nothing.** Brew time hits its 0.6 s floor at Kecepatan 16 and spawn at Promosi 21, but both go to 25. Levels 17-25 and 22-25 cost money and give 0.
4. **Kecepatan alone gives nothing early.** Income uses `max(brew, spawn)`, and spawn starts slower (5 s vs 3 s), so Kecepatan only helps once Promosi is ~5 levels ahead. The panel does not say this; players waste money.
5. **Resep fades late.** +20% per level (linear) against x1.6 cost: at level 30+ the payback is hours, and x2 Harga is always the better buy. (Not broken, but the late game becomes "only x2 Harga".)
6. **The mine floods diamonds long-term.** A maxed mine makes up to 30 diamonds/min, all day (it runs while away). In the week runs it made 25-33k diamonds, while every diamond sink in the game together is about 4k for normal goals (Surabaya 400 + Kecepatan 16 levels ~1.7k + Promosi 21 levels ~3.5k; Resep is open-ended). Diamonds are worthless by day 3.
7. **Lantai 2/3 are copies of Lantai 1 that start worse.** Same top rate (10/min), lower start (0.1 vs 0.2), plus an opening price. A level of Lantai 1 is always better value, so Lantai 2 waits until Lantai 1 is nearly maxed (day 4-5) and Lantai 3 is never opened.
8. **Gudang only matters while away.** The old 3 h bots never left the game, so they never bought it. In the week runs, bots buy it (Gudang 34-38), so it works; no redesign needed.
9. **Surabaya stand is blocked by coins, not diamonds.** Cups are x3 but the stand and x2 Harga cost x100 (fixed in Phase 01: x20). Stand 2 costs 50Jt while the stand earns ~36Rb/min: about a day of play. Diamonds are not the blocker.
10. **Yogyakarta unlock is far for players without ads.** Unlock was 10Jt bank, which needs 100M money after the 0.01% tax (fixed in Phase 01: 3Jt bank).
11. **Rich buyers scale with buyer speed.** 1 in 50 buyers is up to ~2 diamonds/min at max Promosi, more with Pembeli Ramai. It is the biggest diamond source before the mine and fine as a reward for active play; noted, not changed.
12. **Tukar is an unlimited diamond source** (fixed 500M per diamond while income grows forever). Today money is better spent on the mine (500M = Rp 500 miliar = 50Jt bank after the 0.01% SETOR rate), so it is a choice, not an exploit.
13. **No reason to come back daily.** No daily reward, missions or milestones; the 3 "Segera" slots are not in the bar (the bar has Upgrade, Dunia, Transfer, Gamepass).
14. **Clock exploit risk.** Offline money and the mine trust `Date.now()`; moving the phone clock forward gives up to 24 h at once (capped), and a future daily reward would be exposed the same way.

## 4. Changes made (balance v2, all in `web/index.html`)

| # | Change | Old | New | Why (problem #) |
|---|---|---|---|---|
| 1 | Ad offer interval | 50 s | 120 s | Ads felt mandatory (1). With 25 s ads, a full-ads player is ~1.5x faster than a no-ads one instead of "no ads = stuck". |
| 2 | Boost ads (Ketukan x3, Harga x2, Pembeli Ramai) | 60 s | 120 s | One boost lasts until the next offer, so boosts are worth about as much as the money ad (2). |
| 3 | Kecepatan / Promosi max | 25 / 25 | 16 / 21 | Levels past the 0.6 s floor did nothing (3). Old saves above the cap show MAX. |
| 4 | Upgrade panel text | effect only | effect + "(+Rp X/mnt)" next level; Kecepatan says "naikkan Promosi dulu!" when it would add nothing (and Promosi the other way) | Players can see which upgrade helps (4). |
| 5 | Yogyakarta | cups x3, unlock 10Jt bank | cups x5, unlock 3Jt bank | Unlock was too far without ads; Yogya was 3.3x worse value than Balikpapan, now 2x (10). |
| 6 | Surabaya coin prices (stand, x2 Harga) | x100 | x20 | Stand 2 took about a day (9). Cups stay x3 and Resep/Kecepatan/Promosi stay in diamonds, as you set. |
| 7 | Mine: Lantai 1 / 2 / 3 robot rate (Lv 1 to Lv 50) | 0.2-10 / 0.1-10 / 0.1-10 | 0.2-1.5 / 0.5-3 / 1.2-6 | Deeper Lantai are richer, so opening one is a real milestone (7); max total 10.5/min instead of 30 (6). |
| 8 | Mine level prices | x1.1 per level; every Lantai 100Rb | x1.15 per level; Lantai 1/2/3 start 100Rb / 400Rb / 1,5Jt; Lantai 3 opens at 15Jt (was 10Jt) | The old mine was maxed within days (6). |
| 9 | Lift / Gudang top | 30/min / 18000 | 10.5/min / 8000 | Match the new maximum (Gudang Lv 50 still holds ~12 h). |
| 10 | New upgrade "Untung Offline" (diamonds, all cities) | - | offline earnings 40% +5% per level to 80%; 50 diamonds x2 per level (12750 total) | A late diamond sink that players want (6); no red "!" badge for it, so new players keep saving for Surabaya. |
| 11 | Misi panel (new, button under the diamond pill) | - | Daily reward, daily missions, achievements (see 6) | Reasons to come back (13). |

### New mine table (value per minute; level price in bank money)
| Level | Lantai 1 | Lantai 2 | Lantai 3 | Lift | Gudang | Lantai 1 / 2 / 3 price |
|---|---|---|---|---|---|---|
| 1 | 0.20 | 0.50 | 1.20 | 0.25 | 60 | 100Rb / 400Rb / 1,5Jt |
| 10 | 0.29 | 0.69 | 1.61 | 0.50 | 147 | 350Rb / 1,4Jt / 5,3Jt |
| 25 | 0.54 | 1.20 | 2.64 | 1.56 | 659 | 2,9Jt / 11Jt / 43Jt |
| 40 | 0.99 | 2.08 | 4.32 | 4.90 | 2947 | 23Jt / 93Jt / 350Jt |
| 50 | 1.50 | 3.00 | 6.00 | 10.50 | 8000 | 94Jt / 380Jt / 1,4M |
Opening price: Lantai 2 = 2Jt, Lantai 3 = 15Jt bank. Lift and Gudang prices unchanged in base (150Rb / 100Rb) but grow x1.15.

## 5. Results after the changes (same bots, 5 seeds, median)

### 3 h continuous
| Bot | BPN max | Yogya open | Yogya max | Tambang | Surabaya | diamonds buyer/ad/mine/Misi |
|---|---|---|---|---|---|---|
| Hardcore, all ads | 19m (was 19m) | 34m (36m) | 79m (112m) | 79m (112m) | 123m (144m) | 269/70/200/132 |
| Normal, all ads | 23m (25m) | 36m (41m) | 82m (114m) | 82m (114m) | 135m (154m) | 233/60/164/132 |
| Normal, 30% ads | 33m (36m) | 58m (69m) | 116m (178m) | 116m (178m) | 170m (-) | 215/35/57/142 |
| Normal, no ads | 40m (52m) | 81m (-) | 173m (-) | 173m (-) | - (-) | 220/0/3/112 |
| Santai, 30% ads | 31m (46m) | 51m (72m) | 144m (-) | 144m (-) | 1 of 5 runs | 195/35/26/95 |
| Idle, 30% ads | 34m (49m) | 62m (77m) | 147m (-) | 147m (-) | - | 188/30/24/73 |

Balance changes alone (same bots, nobody claims Misi; `node tools/bot_sim.js web/index.html 3h-noclaim`), to separate the economy fixes from the new rewards:
| Bot | BPN max | Yogya open | Yogya max | Tambang | Surabaya |
|---|---|---|---|---|---|
| Normal, all ads | 27m | 38m | 83m | 83m | 157m |
| Normal, 30% ads | 40m | 75m | 151m | 151m | - |
| Normal, no ads | 52m | 94m | - | - | - |
So the economy fixes make Yogyakarta reachable without ads and shorten the all-ads Yogyakarta grind (114m -> 83m). Misi rewards add the rest: they bring the Yogyakarta open for all-ads players from 83m to 82m (no change), and make Yogyakarta and Tambang open earlier only for the 30%-ads player. Measured separately in section 9.

Tested: old-format save loads (no errors, new fields filled); daily claim once a day, refused after moving the clock back, missed days keep the cycle (`node` vm test); Misi and Upgrade panels fit at 390x844 and 360x640; no page errors.

### 7 days of sessions
| Bot | Yogya open | Tambang | Surabaya | Sby stand 2 | Sby stand 4 | mine diamonds | day 7 |
|---|---|---|---|---|---|---|---|
| 3 tap/s, 30% ads | 4.3h (was 8.5h) | 19h (27h) | 23h (38h) | 27h (46h) | 42h (75h) | 15.5k (33k) | Lantai 36/28/22, 4.6 dia/min (12.5), 2.6k unspent (4.8k), Untung Offline max |
| 3 tap/s, no ads | 4.3h (19h) | 19h (42h) | 27h (46h) | 38h (56h) | 46h (75h) | 15.9k (30k) | Lantai 36/29/22, 4.6 dia/min, 2.8k unspent |
| idle 2 x 10 min, 30% ads | 16h (24h) | 33h (49h) | 41h (57h) | 49h (65h) | 57h (82h) | 16.5k (25k) | Lantai 33/26/20, 4.2 dia/min, 2.2k unspent |

What changed for players:
- Ads are a speed-up, not a gate: the no-ads player now reaches Yogyakarta (81 min of play with Misi, 94 min without). Surabaya is not reached by the no-ads player within 3 h; with normal sessions (7-day runs) it opens at about 23 h of play (end of day 1) for the 3-session player.
- Lantai 2 and 3 are bought (Lantai 2 when the mine opens; Lantai 3 0-24 h after the mine opens, depending on the player). The mine still has goals after a week (Lantai 1 is at 36-45, not 50).
- Surabaya's stand moves again: measured after opening Surabaya, stand 2 came after 3-4 h and stand 4 after 15-19 h (Hardcore and 3-session Normal, 7-day runs).
- Diamond output in week 1 is halved; the unspent pile at day 7 is about half of before, and Untung Offline absorbs 12.7k.

## 6. Retention features (implemented)
Misi button: left side under the diamond pill (picture: `diamond_x10.webp`, green "MISI" label, red count badge when something can be claimed). Panel with 3 tabs:
- **Harian**: 7-day cycle: 10 min income, 5 diamonds, 20 min income, Harga x2 for 5 min, 10 diamonds, 45 min income, 25 diamonds. One claim per calendar day; a missed day does not reset the cycle. Countdown to midnight when claimed.
- **Misi**: 3 missions a day, picked by the date from 7 kinds (serve 150 buyers, 600 taps, 2x SUPER CEPAT, buy 5 upgrades, earn 30 min of income (offline money counts), 2 rich buyers, collect 1 h of mine diamonds once the mine is open). Each pays 5 min of income + 2 diamonds; all 3 pay 8 more diamonds. No mission needs an ad.
- **Prestasi** (milestones): 9 categories with tiers (buyers, total money, cities opened, max stands, SUPER CEPAT, rich buyers, Lantai opened, mine diamonds, daily claims); each tier pays 2-25 diamonds once. Shows the next tier with a progress bar.
- Measured Misi diamonds (see section 9 for the corrected figures): 73-142 in the first 3 h depending on the player, and 14-20 a day over 30 days.

## 7. Save migration
- All new fields get safe defaults when missing (old saves load unchanged; tested with an old-format save: no errors, progress kept):
  `offline` 0; `life` (lifetime stats) built from the save's existing served/earned of every city; `daily` {n 0, last ""}; `ach` {}; `mis` rolled for today; `seenT`.
- Kecepatan/Promosi above the new caps simply show MAX (no refund, nothing lost: those levels did nothing).
- Mine levels keep their numbers; the rate per level is lower than before (deliberate, change 7 in section 4), so a player who already bought many Lantai levels will see a lower mine rate.
- Clock guard: `seenT` = latest time seen; if the phone clock is more than 10 min behind it, daily claims are blocked ("Jam HP mundur"). Missions and the daily reward are once per calendar day, so reopening the game gives nothing extra.

## 8. Status
Fully implemented and tested: changes 1-11, Misi panel (3 tabs), save migration, bot sim v2.
Partly: the Misi button uses the existing `diamond_x10` picture (no own icon art yet); the clock guard only blocks the clock moving back (moving it forward still gives up to 24 h of offline money and mine time, as before).
Recommended only (not built):
- **Prestige / rebirth** (e.g. "Waralaba": reset the cities for a permanent income multiplier): the proposed long-term sink. Phase 01 data: the mine makes 3.7-6.2 diamonds/min at day 7 and 9.3-10.5/min at day 30 with only Surabaya Resep left to buy (section 9). Not built, not started.
- **Limited-time events** (weekend Harga x2, a festival buyer) and **collections** (buyer album, city souvenirs): good next steps once prestige exists.
- Tukar (500M = 1 diamond) is a fixed rate; tie it to the current income if diamonds become too easy late.
- Real ad SDK: NOT fully true yet. The reward is also granted by the 9999 s countdown if the SDK never answers, and can be granted twice if the SDK answers after that countdown. See section 9 and KNOWN_ISSUES.md (issue 3). **Fixed in the ad hotfix (commit a57ece2, 2026-12-11)**: reward only on SDK answer `true`, once per attempt; see KNOWN_ISSUES.md "Resolved after Phase 01".
- Before release: `FREE_IAP` = false.

## 9. Phase 01 final audit (2026-12-11): evidence and corrections

Method: all constants read from `web/index.html` and matched against the tables above. Long runs use a scratch copy of the bot (`tools/bot_sim.js`, `long7`/`long30` mode, not committed): 7 days with 3 seeds, 30 days with 1 seed, against the baseline HTML from commit `fb5bb67`. Each player type (`sessions`):
- Hardcore: 6 taps/s, 5 x 30 min a day, every ad.
- Normal: 3 taps/s, 3 x 15 min a day, 30% of ads.
- Casual: 1.5 taps/s, 2 x 10 min a day, 30% of ads.
- Idle: 0 taps/s, 1 x 5 min a day, no ads.

### 9.1 Diamond economy, 30 days (new = Phase 01 end, old = baseline; 1 seed)
| Player | Diamonds earned old -> new | Mine old -> new | Unspent day 7 new | Unspent day 30 old -> new | Diamonds/day after day 7 old -> new | Spent (new) |
|---|---|---|---|---|---|---|
| Hardcore | 734k -> 228k | 30/min, maxed (Lantai 50/50/50) -> 10.5/min, maxed | 2.4k | 141k -> 17k | 27.8k -> 8.6k | 13,150 |
| Normal | 517k -> 155k | 30/min -> 9.8/min | 1.4k | 41k -> 13k | 20.9k -> 6.0k | 13,150 |
| Casual | 508k -> 182k | 30/min -> 9.3/min | 2.7k | 32k -> 9k | 20.8k -> 7.1k | 13,150 |
| Idle | 406k -> 186k | 30/min -> 9.8/min | 5.4k | 24k -> 14k | 17.6k -> 7.6k | 13,150 |

Diamond sources, new, 30 days (seed 7): the mine is 96-99.6% of all diamonds (Hardcore 218k of 227k; Idle 185k of 186k). Buyers and ads add the rest (Hardcore: buyers 1.6k, ads 1.8k, Misi 0.6k).
Spending, new: 13,150 = Untung Offline max (12,750) + Surabaya unlock (400). Surabaya Resep is the only open sink after that; it reached level 36-38 by day 30, costing ~31k-48k diamonds for the next level (about 5 days of diamond income).
Mine output: 3.7-6.2 diamonds/min at day 7, 9.3-10.5/min at day 30 (the cap is 10.5/min). Surplus growth after day 7: about +520 diamonds a day (Normal) to +620 a day (Hardcore), because the income approaches its cap while the next Surabaya Resep level costs 1.25x the last. Surplus is not bounded: it grows from 1.4-5.4k at day 7 to 9-17k at day 30.
Sustainability verdict: the economy is not sustainable as diamonds accumulate. Diamonds keep their value only while the mine is still growing (days 1-7 for these runs). After the mine nears its cap, the only sink is Surabaya Resep, at about 5 days of diamond income per level. Old diamonds at day 30 were 24k-141k, new are 9k-17k (about 4-8x smaller), but still piling up.

### 9.2 Mine progression (raw run output, new vs old; "mine open" = Tambang unlocked)
| Player | Mine open new / old | Lantai 2 open new / old | Lantai 3 open new / old | Lantai 1-3 at day 7 new / old | Lantai 1-3 at day 30 new / old |
|---|---|---|---|---|---|
| Hardcore | 6.3 h / 6.3 h | 6.3 h / 50 h | 9 h / 94 h | 45/37/30 / 50/50/50 | 50/50/50 / 50/50/50 |
| Normal | 18.8 h / 27 h | 18.8 h / 98 h | 23 h / 206 h | 36/28/22 / 50/36/0 | 50/50/46 / 50/50/50 (old 30-day: 206 h for L3) |
| Casual | 32.7 h / 40.8 h | 32.7 h / 147 h | 32.7 h / 294 h | 33/26/20 / 48/0/0 | 50/50/43 / 50/50/50 |
| Idle | 96 h / 168 h | 96 h / 192 h | 120 h / 360 h | 29/22/17 / 1/0/0 | 50/50/46 / 50/50/50 |

Reading: Lantai 2 now opens the moment the mine opens (before: 50-192 h later). Lantai 3 opens 0 to 24 h after the mine (before: 3.7 to 10.5 days after the mine). Mine opens earlier for Idle (96 h vs 168 h) because Yogyakarta opens earlier. By day 30 every player maxes or nearly maxes all three Lantai (new) and every Lantai is at 50 (old), so the mine is no longer the slow part: its output (9-10.5/min) is the surplus source (9.1).
Gudang: bought by every active player (Lv 29-37 at day 7 in new runs; Lv 35-39 in old). Cap at Lv 50 is 8000 (new) vs 18000 (old).

### 9.3 Unlock progression (7-day runs, new; old where it changed)
| Player | Yogyakarta open new / old | Tambang open new / old | Surabaya open new / old | Surabaya stand 2 new / old | Surabaya stand 4 new / old | Surabaya stand 6 (max) new / old |
|---|---|---|---|---|---|---|
| Hardcore | 3 h / 3 h | 6.3 h / 6.3 h | 9 h / 9 h | 12 h / 20.5 h | 23.5-26.5 h / 41 h | 61.5 h / not in 7 d |
| Normal | 4.3 h / 8.5 h | 18.8 h / 27 h | 23 h / 37.5 h | 27.3 h / 46 h | 41.8 h / 75 h | 75 h / not in 7 d |
| Casual | 16.3 h / 16.3 h | 32.7 h / 40.8 h | 40.8 h / 49 h | 49 h / 57.2 h | 57-65 h / 73.5 h | 81.7 h / not in 7 d |
| Idle | 48 h / 72 h | 96 h / 168 h | 120 h / 192 h | 144 h / 216 h | 168 h / 240 h | 192 h (30-day run) / 624 h |

Surabaya for Idle is the 30-day run; the 7-day Idle run does not reach stand 6 (it is marked "-" there).
Every unlock is earlier than before for every player type. Surabaya stand 6 comes 41-52 h after Surabaya opens for active players (Casual 41 h, Hardcore and Normal 52 h).

### 9.4 Misi, corrected figures (measured)
- 3 h (claim on): 132 (Hardcore), 132 (Normal, all ads), 142 (Normal, 30% ads), 112 (Normal, no ads), 95 (Santai), 73 (Idle).
- 7 days (3 seeds): 307 (Hardcore), 223 (Normal), 166-176 (Casual), 190 (Idle), median.
- 30 days (1 seed): 590 (Hardcore), 528 (Normal), 423 (Casual), 443 (Idle) = 14-20 a day on average.
- Ceiling per day without the mine: missions 3 x 2 + 8 bonus = 14 diamonds, daily reward average 40/7 = 5.7 diamonds, so 20 a day plus achievements. The earlier estimate of "~25 a day" in section 6 was too high.

### 9.5 Ads and No Ads (browser test, Playwright, Phase 01 end)
- Update: the countdown bug below was fixed in commit a57ece2 (ad hotfix). Text below is the Phase 01 record.
- Placeholder ad: reward after 3 s, no reward while it runs.
- Native SDK that answers false: no reward, panel closes, offer resets (0 diamonds).
- Native SDK that answers true: reward given once (+5 diamonds).
- No Ads (`save.noAds` = 1): the panel button gives the reward at once, without calling the SDK (+5 diamonds in the test).
- Native SDK that never answers: the panel counts down 9999 s (about 2.8 hours of game time) and then grants the reward WITHOUT a success callback. Bug: see KNOWN_ISSUES.md issue 3. (The earlier audit called this "low risk"; it violates the rule that rewards come only from the callback.)
- Possible double reward: if the SDK answers after the countdown, `giveAd()` runs again (not tested in the browser; from code reading, `adPanel` is set to null by the countdown, but the `.then` still calls `giveAd`).

### 9.6 Clock manipulation (vm test, `Date` controlled)
- Forward +3 days: offline earnings 24 h (1440 min, capped) = 576 min of income; mine stock fills to the Gudang cap (147 of 147 at that level).
- Forward +3 days: one daily claim allowed; forward +4 days: one more claim; missions re-roll each day.
- Backward 1 day (clock moved back): daily claims refused, offline earnings 0, mine stock does not grow until real time catches up. The guard is `save.seenT` (latest time seen) with 10 min tolerance.
- Back to real time, then 6 h away: offline 6 h x 40% (144 min of income at the test's rate). Correct.
- Not fixed: forward jumps still give offline money, a full Gudang, and a new daily reward and missions per fake day. Fix needs server time (see KNOWN_ISSUES.md issue 2).

### 9.7 Corrections to earlier text
- Misi diamonds per day: "~25 a day" -> 14-20 a day over 30 days (9.4).
- Misi 3 h: "100-140" -> 73-142 depending on player (9.4).
- Ad reward: "only after the success callback" -> not true for the no-response case (9.5).
- Surabaya unlock: the code comment at `index.html` line ~110 says "unlock paid from the World Bank (Rp 10Jt)". That is stale. Surabaya is unlocked with 400 diamonds (`CITIES`, `unlockDia: 400`). Code not changed in Phase 01 final audit (no code changes allowed); fix in the next code commit.
- Lantai 2 and 3 old timing: "Lantai 2 ... bought as soon as" was from the Phase 01 new runs only. Baseline: Lantai 2 opened 50-192 h after the mine (day 2 to day 8), Lantai 3 at 94-360 h (day 4 to day 15), and Lantai 3 was never reached in the 7-day Normal and Casual runs.
- Resep effect in Surabaya: "adds ~2.4%" -> formula gives about +3.1% per level at level 27 (1.2 x 28 / (1.2 x 27 + ...) = 6.6 / 6.4); the 2.4% number was not measured and is replaced.
- Mine share of diamonds: "95-99%" -> 96-99.6% (9.1).

### 9.8 Verdict
APPROVED WITH ISSUES. See KNOWN_ISSUES.md for the list and ROADMAP.md for what Phase 02 starts with.
