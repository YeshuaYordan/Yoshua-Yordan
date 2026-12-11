# Indo Lemon: economy audit (2026-12-11)

Verified against `web/index.html` (commit fb5bb67) and the bots in `tools/bot_sim.js`.
Bot runs use 5 seeds; the tables show the median with the (min-max) range. Ads take 25 s each, like a real rewarded ad (the old sim used 3 s).

## 1. How the economy works now (from the code)

| System | Formula / value |
|---|---|
| Cup price | `1000 x city price x stand mult (x1.5 per stand) x (1 + 0.2 x Resep) x 2^(x2 Harga)` |
| Brew time | `max(0.6, 3 x 0.9^Kecepatan)` s; every tap adds 10% of a brew |
| Buyer spawn | `max(0.6, 5 x 0.9^Promosi)` s; a tap with nobody to serve pulls the next buyer 35% sooner |
| Idle income | `60 x price / max(brew, spawn)` per minute (used for offline, ads, top-ups) |
| Coin upgrade cost | Resep 5Rb x1.6; Kecepatan 8Rb x1.7 (max 25); Promosi 6Rb x1.65 (max 25); x2 Harga 10Rb x5; all x city cost |
| Stands | 0 / 500Rb / 5Jt / 50Jt / 500Jt / 5M, x city cost |
| Cities | Balikpapan (price 1, cost 1); Yogyakarta (price 3, cost 10, 10Jt bank); Tambang (1Jt bank); Surabaya (price 3, cost 100, 400 diamonds; Resep/Kecepatan/Promosi paid in diamonds: 10 x1.25, 16 x1.22, 12 x1.22) |
| Background cities | 80% of their rate while the game is open, nothing while away |
| Offline | last city only, 40% of the idle rate, up to 24 h |
| Bank | SETOR keeps 0.01%; AMBIL 100%; Tukar 500M money = 1 diamond |
| Ads | an offer every 50 s of play; 1 random reward: 10 min of income, Ketukan x3 / Harga x2 / Pembeli Ramai for 60 s, or 5 diamonds |
| Rich buyer | 1 in 50 buyers pays 1 diamond instead of money |
| Fever | 200 taps fill it, 6 s of instant brews |
| Tambang | 3 Lantai (robots 0.2/0.1/0.1 to 10 per min at Lv 50), Lift 0.25 to 30/min, Gudang 60 to 18000; level costs start at 100Rb (Lift 150Rb) bank, x1.1 per level; Lantai 2 opens at 2Jt, Lantai 3 at 10Jt bank; runs on real time, also while away |
| Save | `localStorage["indo-lemon-save"]`, loaded with `Object.assign` onto defaults, written every 5 s |

## 2. Baseline bots (old balance)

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

## 3. Problems found

1. **Ads decide everything in the first hours.** An offer every 50 s, and the money ad pays 10 min of income. A player who watches no ads never opens Yogyakarta in 3 h; at 30% of ads, Tambang only opens at ~3 h. Ads feel mandatory, which goes against "ads always optional".
2. **Boost ads are weak next to the money ad.** Harga x2 for 60 s = 1 extra minute of income, while the money ad = 10 minutes. Players learn to want only one kind.
3. **Kecepatan and Promosi levels that do nothing.** Brew time hits its 0.6 s floor at Kecepatan 16 and spawn at Promosi 21, but both go to 25. Levels 17-25 and 22-25 cost money and give 0.
4. **Kecepatan alone gives nothing early.** Income uses `max(brew, spawn)`, and spawn starts slower (5 s vs 3 s), so Kecepatan only helps once Promosi is ~5 levels ahead. The panel does not say this; players waste money.
5. **Resep fades late.** +20% per level (linear) against x1.6 cost: at level 30+ the payback is hours, and x2 Harga is always the better buy. (Not broken, but the late game becomes "only x2 Harga".)
6. **The mine floods diamonds long-term.** A maxed mine makes up to 30 diamonds/min, all day (it runs while away). In the week runs it made 25-33k diamonds, while every diamond sink in the game together is about 4k for normal goals (Surabaya 400 + Kecepatan 16 levels ~1.7k + Promosi 21 levels ~3.5k; Resep is open-ended). Diamonds are worthless by day 3.
7. **Lantai 2/3 are copies of Lantai 1 that start worse.** Same top rate (10/min), lower start (0.1 vs 0.2), plus an opening price. A level of Lantai 1 is always better value, so Lantai 2 waits until Lantai 1 is nearly maxed (day 4-5) and Lantai 3 is never opened.
8. **Gudang only matters while away.** The old 3 h bots never left the game, so they never bought it. In the week runs, bots buy it (Gudang 34-38), so it works; no redesign needed.
9. **Surabaya stand is blocked by coins, not diamonds.** Cups are x3 but the stand and x2 Harga cost x100. Stand 2 costs 50Jt while the stand earns ~36Rb/min: about a day of play. Diamonds are not the blocker.
10. **Yogyakarta unlock is far for players without ads.** 10Jt bank = 100M money after the 0.01% tax; a maxed Balikpapan without ads needs about 2 h more.
11. **Rich buyers scale with buyer speed.** 1 in 50 buyers is up to ~2 diamonds/min at max Promosi, more with Pembeli Ramai. It is the biggest diamond source before the mine and fine as a reward for active play; noted, not changed.
12. **Tukar is an unlimited diamond source** (fixed 500M per diamond while income grows forever). Today money is better spent on the mine (500M = 50Rb bank), so it is a choice, not an exploit.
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
So the fixes make Yogyakarta reachable without ads and shorten the Yogyakarta grind (all-ads 114m -> 83m); Misi rewards add the rest (about 10-20 min earlier, and the 30% / no-ads players reach Surabaya in 3 h).

Tested: old-format save loads (no errors, new fields filled); daily claim once a day, refused after moving the clock back, missed days keep the cycle (`node` vm test); Misi and Upgrade panels fit at 390x844 and 360x640; no page errors.

### 7 days of sessions
| Bot | Yogya open | Tambang | Surabaya | Sby stand 2 | Sby stand 4 | mine diamonds | day 7 |
|---|---|---|---|---|---|---|---|
| 3 tap/s, 30% ads | 4.3h (was 8.5h) | 19h (27h) | 23h (38h) | 27h (46h) | 42h (75h) | 15.5k (33k) | Lantai 36/28/22, 4.6 dia/min (12.5), 2.6k unspent (4.8k), Untung Offline max |
| 3 tap/s, no ads | 4.3h (19h) | 19h (42h) | 27h (46h) | 38h (56h) | 46h (75h) | 15.9k (30k) | Lantai 36/29/22, 4.6 dia/min, 2.8k unspent |
| idle 2 x 10 min, 30% ads | 16h (24h) | 33h (49h) | 41h (57h) | 49h (65h) | 57h (82h) | 16.5k (25k) | Lantai 33/26/20, 4.2 dia/min, 2.2k unspent |

What changed for players:
- Ads are a speed-up, not a gate: the no-ads player now reaches every city (Yogyakarta at 81 min of play, Surabaya on day 2 with normal sessions).
- Lantai 2 and 3 are bought (Lantai 2 as soon as the mine opens, Lantai 3 within the first days); the mine still has goals after a week (no Lantai at 50).
- Surabaya's stand moves again: stand 2 within ~4-11 h of opening it, stand 4 within ~1 day.
- Diamond output in week 1 is halved; the unspent pile at day 7 is about half of before, and Untung Offline absorbs 12.7k.

## 6. Retention features (implemented)
Misi button: left side under the diamond pill (picture: `diamond_x10.webp`, green "MISI" label, red count badge when something can be claimed). Panel with 3 tabs:
- **Harian**: 7-day cycle: 10 min income, 5 diamonds, 20 min income, Harga x2 for 5 min, 10 diamonds, 45 min income, 25 diamonds. One claim per calendar day; a missed day does not reset the cycle. Countdown to midnight when claimed.
- **Misi**: 3 missions a day, picked by the date from 7 kinds (serve 150 buyers, 600 taps, 2x SUPER CEPAT, buy 5 upgrades, earn 30 min of income (offline money counts), 2 rich buyers, collect 1 h of mine diamonds once the mine is open). Each pays 5 min of income + 2 diamonds; all 3 pay 8 more diamonds. No mission needs an ad.
- **Prestasi** (milestones): 9 categories with tiers (buyers, total money, cities opened, max stands, SUPER CEPAT, rich buyers, Lantai opened, mine diamonds, daily claims); each tier pays 2-25 diamonds once. Shows the next tier with a progress bar.
- Bot effect: Misi pays ~100-140 diamonds in the first 3 h (mostly first-tier milestones) and ~25 a day after that.

## 7. Save migration
- All new fields get safe defaults when missing (old saves load unchanged; tested with an old-format save: no errors, progress kept):
  `offline` 0; `life` (lifetime stats) built from the save's existing served/earned of every city; `daily` {n 0, last ""}; `ach` {}; `mis` rolled for today; `seenT`.
- Kecepatan/Promosi above the new caps simply show MAX (no refund, nothing lost: those levels did nothing).
- Mine levels keep their numbers; the rate per level is lower than before (deliberate, see 7).
- Clock guard: `seenT` = latest time seen; if the phone clock is more than 10 min behind it, daily claims are blocked ("Jam HP mundur"). Missions and the daily reward are once per calendar day, so reopening the game gives nothing extra.

## 8. Status
Fully implemented and tested: changes 1-11, Misi panel (3 tabs), save migration, bot sim v2.
Partly: the Misi button uses the existing `diamond_x10` picture (no own icon art yet); the clock guard only blocks the clock moving back (moving it forward still gives up to 24 h of offline money and mine time, as before).
Recommended only (not built):
- **Prestige / rebirth** (e.g. "Waralaba": reset the cities for a permanent income multiplier): the only real fix for the weeks-long game; after ~1 week every city is maxed and diamonds pile up again (~4.5/min with no sink left besides Surabaya Resep).
- **Limited-time events** (weekend Harga x2, a festival buyer) and **collections** (buyer album, city souvenirs): good next steps once prestige exists.
- Tukar (500M = 1 diamond) is a fixed rate; tie it to the current income if diamonds become too easy late.
- Real ad SDK: rewards are already given only in the ad's success callback (`nativeShowRewardedAd().then(ok => ok ? giveAd() : closeAd())`).
- Before release: `FREE_IAP` = false.
