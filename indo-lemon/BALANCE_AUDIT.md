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

## 4. Plan (stages)
1. Balance: ad pacing and boost value, Kecepatan/Promosi caps, Yogyakarta unlock, Surabaya coin prices, mine (richer deeper Lantai, lower maximum rate), with before/after bots.
2. Retention: daily reward (7-day cycle, missed days do not reset it), daily missions, achievements; one new panel; save migration with defaults; clock-back guard.
3. Recommended only (not built): prestige / rebirth for the weeks-long game, limited-time events, collections.

Results of each stage: `indo-lemon/NOTES.md` (Balance v2 section).
