# Indo Lemon: Phase 02 design, core progression (revision 5: 02A plan for review)

Status: design only, 2026-12-11. Nothing here is built. No game code was changed.

Revision 3 applied the user's second set of decisions (0.2) and re-ran every simulation with 5 seeds. Revision 4 applies the third set (0.3) and adds two measured variants: Normal without ads under the +25% rule, and the player who never buys Resep Rahasia under the +25% rule (13.6).

- Sources: `ROADMAP.md`, `DEVELOPMENT_LOG.md`, `BALANCE_AUDIT.md`, `KNOWN_ISSUES.md`, `WORKFLOW.md`, `web/index.html`.
- **Measured** = output of a bot run that executes the real game code, with the Phase 02 rules patched in at run time in a scratch copy. The game file was not changed.
- **Projection** = a calculation from formulas, not a run. Every table says which one it is.
- A "day" is one play-day of the bot's routine (sessions, gaps, night), the same unit as the Phase 01 audit.
- Results are **median (min-max) over 5 seeds**. A criterion passes only if **all 5 seeds** pass.
- Open decisions: section 19.

---

## 0. Decisions

### 0.1 First set (user, 2026-12-11)
| # | Decision | Where |
|---|---|---|
| 1 | Bintang grow with the cube root of earnings; +10% income per Bintang (added together). Exact formula | 4.2, 4.3 |
| 2 | Mine progression kept through Waralaba | 4.5, 8 |
| 3 | Surabaya diamond upgrades reset on each Waralaba | 4.5 |
| 4 | Forward-clock exploit accepted for now; limits documented | 14.1 |
| 5 | Top-up money never counts toward Bintang | 4.4 |
| 6 | Real background-city income counts; no double counting | 4.4 |
| 7 | City 4 and City 5 stay unnamed placeholders | 7 |
| 8 | Temporary placeholders for the Waralaba button and Bintang icon | 4.6 |
| 9 | No weekly goals in Phase 02 | 10.2 |
| 10 | KNOWN_ISSUES issue 6 (Tukar) corrected | done |
| 11 | Indonesian names kept for now | throughout |

### 0.2 Second set (user, 2026-12-11)
| # | Decision | Where | Status |
|---|---|---|---|
| 12 | Show Bintang per jam and a "reset now" suggestion for long runs | 4.6, 12.3 | approved as +25% Bintang (decision 22); per hour is information only (decision 23) |
| 13 | A3 limit = next Resep Rahasia cost + 15k (not a fixed 25k) | 18 | applied |
| 14 | Indicator on the Waralaba button when the next permanent upgrade is affordable | 4.6 | designed |
| 15 | Old saves start `wl.earn` at 0 | 4.4, 15 | applied |
| 16 | Ad money reward does not count toward Bintang | 4.4 | applied, and in every Phase 02 sim |
| 17 | Offline money unchanged; document the forward-clock limit | 14.1 | applied (old Q6 closed) |
| 18 | City 4 / City 5 shown as locked placeholders with their Bintang requirement | 7 | applied |
| 19 | First Waralaba needs 10 Bintang | 4.1 | kept |
| 20 | `BALANCE_AUDIT.md`: Rp 500 miliar = 50Jt bank (not 50Rb) | done | fixed (line 63) |
| 21 | Same coin-upgrade payback in all sims before comparing | 13.1 | all runs (baseline included) use 30 min |

### 0.3 Third set (user, 2026-12-11)
| # | Decision | Where |
|---|---|---|
| 22 | Reset suggestion rule approved: gain >= max(10, 25% of owned Bintang) | 4.6 |
| 23 | Bintang per jam is information only (never a trigger) | 4.6 |
| 24 | Target Waralaba deferred until its gameplay value and simulation results are verified | 12.3, 17 |
| 25 | Unused diamonds shown in the upgrade panel as information ("Diamond menganggur: N") | 4.6, 5.4 |
| 26 | A3 limit kept (next Resep Rahasia cost + 15k); the 25-diamond failure is rechecked in 02E | 18 |
| 27 | Sales made during an ad boost count toward Bintang; the instant money reward ("Uang Instan") does not | 4.4 |
| 28 | Permanent-upgrade indicator counts Resep Rahasia, Modal Awal and Untung Offline, gated on Surabaya Kecepatan and Promosi maxed this run | 4.6 |
| 29 | Cities unlocked by rank but without art show "Segera Hadir" | 7 |
| 30 | Run Normal without ads under the +25% rule now | 13.6 |
| 31 | Re-run the no-Resep-Rahasia player under the +25% rule, 5 seeds per type | 13.6 |

### 0.4 Fourth set (user, 2026-12-11)
| # | Decision | Where |
|---|---|---|
| 32 | A3 and A4 apply to the main strategy (buys Resep Rahasia). Non-buying players are reported separately as a documented behavioral risk, failures shown | 5.4, 18 |
| 33 | One-time informational pointer to Resep Rahasia after the first Waralaba; no forced purchase, no economy change | 4.6, 17 (02C) |
| 34 | Late-run stagnation accepted as a known Phase 02 issue; reassessed in 02E; Target Waralaba not implemented | 12.3, 19 |
| 35 | City 4 / City 5 stay locked "Segera Hadir" placeholders; no invented names or art | 7 |
| 36 | Phase 02A Foundation approved to plan only; implementation waits for approval of the plan in section 20 | 20 |

---

## 1. Summary

| Problem today | Measured baseline (no Waralaba, 5 seeds) | Design answer | Measured with the design (rule Q, 5 seeds) |
|---|---|---|---|
| Income dead end | Peak income/min 8.4e9-1.2e10 at day 14, 1.1e10-1.2e10 at day 90 (flat) | Waralaba + Bintang | 1.1e12-3.4e12 at day 60, 4.0e12-6.2e12 at day 90, still rising |
| Diamonds lose value | Unspent peak 1.1e5-1.5e5 by day 90 | Surabaya rebuild each run + Resep Rahasia + Modal Awal | Unspent peak 19,660-28,756 by day 90 |
| No long-term goals | - | Ranks, locked City 4/5 slots, achievements | Rank 5 at day 44-61 |
| Player speeds differ | - | Lifetime cube root (catch-up) | Hardcore / Idle Bintang at day 60 = 1.4x |
| Long waiting late in runs | - | +25% reset suggestion (approved); Target Waralaba deferred | Longest run 8.5-12.6 play-days by day 60; still 60-100% of late runs after stand 6 |

Ads are never needed for Waralaba, Bintang, ranks or any new reward. Ad money does not count toward Bintang.

---

## 2. Current game formulas (verified in `web/index.html`, 2026-12-11)

| Item | Code (line) | Formula / value |
|---|---|---|
| Cup price | `price` (133) | `round(1000 x city.price x stand.mult x (1 + 0.2 x recipe) x 2^double)` |
| Brew / spawn | `brewTime`, `spawnTime` (134-135) | `max(0.6, 3 x 0.9^speed)`, `max(0.6, 5 x 0.9^promo)` |
| Income per minute | `perMin` (137) | `60 x price / max(brew, spawn)` |
| Other cities | `perMinFor` (~709) | same formula from parked fields, no rounding |
| Coin upgrade cost | `upCost` (139) | `round(base x grow^level) x city.cost`; stand: `STANDS[next].cost x city.cost` |
| Diamond upgrade cost | `upCost` (139) | `round(base x grow^level)` (no city cost) |
| UPG | 114-120 | Resep 5e3 x1.6; Kecepatan 8e3 x1.7 max 16; Promosi 6e3 x1.65 max 21; x2 Harga 1e4 x5; Untung Offline 50 x2 max 8 (diamonds, global) |
| Cities | `CITY_CFG` (106-110), `CITIES` (696-701) | Balikpapan 1/1; Yogyakarta 5/10, unlock 3e6 bank; Tambang 1e6 bank; Surabaya 3/20, 400 diamonds, diamond Resep 10 x1.25, Kecepatan 16 x1.22, Promosi 12 x1.22; slots `c4`, `c5` = "???" |
| Stands | `STANDS_BPN` (79-86) | cost 0 / 5e5 / 5e6 / 5e7 / 5e8 / 5e9, mult x1.5 per stand (max 7.59) |
| Background cities | `update` (387) | `v = perMinFor / 60 x dt x 0.8` added to that city's `money` and `earned` only |
| Sales, ad money, top-ups | `earn` (340) -> coin lands (434) | `money`, `earned`, `life.earned` all += value |
| Offline | `checkAway` (516), `collectWelcome` (523) | `min(24 h, now - save.t) x perMin/60 x (0.4 + 0.05 x Untung Offline)`; only if away > 60 s; current city only |
| Misi money | `giveReward` (1123) | `perMin x minutes` into `money`, `earned`, `life.earned` |
| Ad kinds | `AD_KINDS` (898-904) | `money` (Uang Instan, `perMin x 10`), `tap` x3, `sell` Harga x2 (120 s), `rush`, `dia` +5 |
| Top-up | `topupAmount` (1039) | `perMin x 15 / 25 / 50 / 100` via `earn` |
| SETOR / AMBIL | `tfTap` (1306-1322) | bank += 0.01% of money / money += bank 1:1; neither touches `earned` |
| Tukar | `tfTap`, `DIA_RATE` (1298) | `n = floor(money / 500e9)` |
| Mine | `MINE` (~1762), `mineTick` (~1781) | wall-clock; output `min(sum of Lantai, Lift)`; capped by Gudang; costs from bank |
| Clock guard | `seenT`, `clockBack` (~1120) | daily claims blocked if the clock is more than 10 min behind the latest time seen |

---

## 3. Core loop

```
SHORT LOOP (unchanged): tap / serve -> coins -> Resep, Kecepatan, Promosi, x2 Harga, Toko
MID LOOP (unchanged in run 1): coins -> SETOR -> Yogyakarta, Tambang -> mine diamonds
                               -> Surabaya (400 diamonds) -> Surabaya diamond upgrades, Untung Offline
LONG LOOP (new): Surabaya stand 6 -> WARALABA -> +Bintang (income x everywhere)
                 -> replay the run faster (rank shortcuts, Modal Awal) -> diamonds into Resep Rahasia
                 -> ranks -> locked City 4 / City 5 slots
```

```mermaid
flowchart LR
  A[Balikpapan] -->|3Jt bank| B[Yogyakarta]
  B -->|1Jt bank| C[Tambang - kept forever once open]
  C -->|400 diamonds, needs Yogyakarta| D[Surabaya]
  D -->|stand 6 + gain rule| W{WARALABA}
  W -->|+Bintang, reset run| A
  C -->|diamonds| P[Resep Rahasia, Modal Awal]
  P -.->|income x, start bank| A
  W --> R[Ranks: Yogyakarta / Surabaya stay open, City 4 / 5 slots locked]
```

---

## 4. Waralaba (rebirth)

### 4.1 When it can be used (decision 19)
- The current run has Surabaya at **stand 6 (Balai Suroboyo)**, and
- **first Waralaba:** gain of at least **10** Bintang (Bintang earnings of at least Rp 10T = 1e13);
- **later Waralaba:** gain of at least **1** Bintang.

The button is visible once Surabaya has ever been opened, greyed out until the rules are met. It is disabled while the offline "welcome" panel is open, so offline money is collected first.

### 4.2 Bintang (cube root, lifetime based)
```
E      = save.wl.earn                       (Bintang earnings, 4.4; never reset)
total  = floor( 10 x cbrt( E / 1e13 ) )
gain   = total - save.wl.stars
```
| E | total Bintang | Bintang part of M |
|---|---|---|
| 1e13 | 10 | x2.0 |
| 8e13 | 20 | x3.0 |
| 1e15 | 46 | x5.6 |
| 1e16 | 100 | x11.0 |
| 1e17 | 215 | x22.5 |
| 1e18 | 464 | x47.4 |

Resetting again at once gives 0, so quick resets cannot farm Bintang.

### 4.3 Exact income multiplier
```
B   = save.wl.stars
RR  = save.wl.rr
M   = (1 + 0.10 x B) x 1.05^RR

price()      = round(1000 x city.price x stand.mult x (1 + 0.2 x recipe) x 2^double x M)
perMinFor()  = 60 x (1000 x city.price x stand.mult x (1 + 0.2 x recipe) x 2^double x M) / max(brew, spawn)
```
- Example: B = 124, RR = 9 -> M = 13.4 x 1.551 = **20.79** (Normal, rule Q, day 60, measured).
- M reaches everything that uses `price()` / `perMin()`: sales, background cities, offline, ad money size, Misi money, top-up size, Tukar price (6.2).
- M does not change diamonds, the mine, the rich-buyer chance, fever, boost lengths or upgrade costs.
- Old saves: B = 0, RR = 0 -> M = 1 (identical income).

### 4.4 Bintang earnings `save.wl.earn`
Separate counter. `save.life.earned` is unchanged, so Misi and achievements are unchanged.

| Money event (code) | Counts? | Note |
|---|---|---|
| Sale coin lands (`earn` from `sell`, 354 -> 434) | Yes | real income |
| Sales made during an ad boost (Harga x2, Ketukan x3, Pembeli Ramai) | Yes (decision 27) | they are real sales; the ad only changes speed or price for 120 s |
| Ad money reward "Uang Instan" (`earn(adReward())`, 971) | **No** (decision 16) | the coin carries the same "no Bintang" flag as a top-up |
| Offline welcome collected (523) | Yes, with a clock guard | money paid unchanged; Bintang credit uses `starAway = min(24 h, now - max(save.t, seenT))` |
| Misi money (`giveReward`, 1123) | Yes | reward in income minutes |
| Background city income (387) | Yes | real income of other open cities |
| Top-up (`earn(topupAmount)`, 1042-1043), incl. free test top-ups | **No** (decision 5) | flagged coin |
| AMBIL, SETOR, Tukar, city switch | No | money moved or spent, not earned |

**No double counting:** `wl.earn` is added in exactly 4 places (sale coin landing without the flag, offline collect, Misi money, background income), each once per money event. No other path adds to it. Checked in the code: transfers and Tukar never touch `earned`; city switch only moves fields; background cities earn only while the game is open, so they never overlap with offline money.

**Indirect effect:** top-up and ad money are never counted, but upgrades bought with them raise later income, and that income counts. Stopping this would mean removing top-ups and ad money; the design applies decisions 5 and 16 to the counter only.

**Measured effect of excluding ad money:** small. Hardcore (all ads, rule P) has 153 Bintang at day 60 with ad money excluded, the same as revision 2 with ad money counted.

### 4.5 What resets and what stays (every save field)

| Save field | On Waralaba |
|---|---|
| `money`, `earned`, `served`, `stand`, `recipe`, `speed`, `promo`, `double` (current city) | reset to 0 |
| `cities` (every parked city, incl. Surabaya's diamond Resep / Kecepatan / Promosi) | cleared `{}` (decision 3) |
| `city` | `balikpapan` |
| `unlocked` | `balikpapan`, `tambang` (kept), plus `yogyakarta` from Rank 2, plus `surabaya` from Rank 4 |
| `bank` | Modal Awal amount (0 without it) |
| `mine.sh`, `mine.lift`, `mine.wh` | **kept** (decision 2) |
| `mine.stock` | collected into diamonds first, then 0; `mine.at` = now |
| `diamonds`, `offline` (Untung Offline), `boost`, `noAds`, `mute`, `hint`, `adT`, `adKind`, `adKindV` | kept |
| `life`, `daily`, `mis`, `ach` | kept |
| `wl`: `stars`, `n`, `earn`, `rr`, `modal`, `rank`, `best`, `runAt` | `stars` += gain, `n` += 1, `best` updated, `runAt` = now; others kept |
| Screen state (buyers, brew, fever bar, floating text) | cleared |
| Coins in flight | landed and counted before the gain is computed |

**Unlock rule change:** Tambang stays open, so Surabaya now needs Yogyakarta **and** Tambang open. Saves that already own Surabaya are not affected.

### 4.6 Screen and placeholders (decisions 8, 12, 14)
- **Button:** on the Dunia map, next to the city list. Temporary art: a code-drawn gold star plus "WARALABA". The Bintang icon is the same star. Both are named placeholders in the code.
- **Panel:**
  - Bintang owned, "+N Bintang" now, and the multiplier now and after ("x20,8 -> x27,0").
  - **Bintang per jam** (decisions 12, 23): Bintang gained this run (unrounded) divided by hours since the last Waralaba. Information only; it never triggers anything.
  - **Reset suggestion** (decisions 12, 22, approved): a green line "Saatnya Waralaba!" when the rules in 4.1 are met **and** the gain is at least `max(10, 25% of the Bintang owned)`. This is exactly the measured rule Q: below 40 Bintang owned it still needs +10.
  - What resets and what stays; best run time.
- **Indicator (decisions 14, 28, approved):** a red "!" on the Waralaba button (and on the Dunia tab) when diamonds can pay the next level of **Resep Rahasia, Modal Awal or Untung Offline**, **and** Surabaya Kecepatan and Promosi are maxed in the current run (or Surabaya is not open in this run). The gate keeps the "Surabaya first" order.
- **Unused diamonds (decision 25):** the upgrade panel shows "Diamond menganggur: N" (diamonds owned minus the cost of whatever the Surabaya rebuild still needs this run, never below 0). Information only; it buys nothing by itself.
- **Resep Rahasia pointer (decision 33):** after the first Waralaba only, a one-time info box: "Resep Rahasia: diamond untuk penghasilan permanen x1,05 per level." with an OK button. Shown once (`wl.tip = 1`), never again; buys nothing.
- **Confirm:** red "Ya, Waralaba!". The gain is recomputed on confirm. The reset is one synchronous function followed by one `writeSave()`.

---

## 5. Diamond economy

### 5.1 Sources (unchanged)
Mine up to 10.5/min (15,120/day at max; 96-99% of all diamonds), rich buyers (1 in 50), ads +5 (optional), Misi 14-20/day, rank gifts, Tukar (small, 6.2).

### 5.2 Sinks (exact costs from the game formulas)

| Sink | Cost (diamonds) | Repeats | Effect |
|---|---|---|---|
| Surabaya unlock | 400 | each run until Rank 4 | opens the best city |
| Surabaya Kecepatan, 16 levels | 1,680 | each run | needed for max income |
| Surabaya Promosi, 21 levels | 3,497 | each run | needed for max income |
| Surabaya Resep | `round(10 x 1.25^n)`: to Lv 25 = 10,549; Lv 30 = 32,273 | each run | +20% Surabaya price per level |
| Untung Offline | 12,750 for 8 levels | once | offline 40% -> 80% |
| **Modal Awal** (new) | 500 / 1,000 / 2,000 / 4,000 / 8,000 = 15,500 | once, max 5 | start bank 1Jt / 3Jt / 10Jt / 30Jt / 100Jt |
| **Resep Rahasia** (new) | `round(1000 x 1.35^(level-1))` | permanent, no cap | x1.05 income per level |

| Resep Rahasia level | This level | Total | Multiplier part |
|---|---|---|---|
| 1 | 1,000 | 1,000 | x1.05 |
| 5 | 3,322 | 9,955 | x1.28 |
| 10 | 14,894 | 54,590 | x1.63 |
| 15 | 66,784 | 254,739 | x2.08 |
| 20 | 299,462 | 1,152,211 | x2.65 |

### 5.3 Diamond results (measured, 5 seeds; full tables in 13.5)

| Variant | Peak unspent by d30 | by d60 | by d90 | A3 (next RR + 15k) |
|---|---|---|---|---|
| A baseline | 27,654-48,881 (medians) | 71,592-95,912 | 1.1e5-1.4e5 | no Resep Rahasia exists |
| Q (+25% rule) | 7,690-12,488 | 13,203-19,057 | 21,213-24,648 | **fails in 1 of 20 runs** (one Idle seed, day 45) by **25 diamonds** |
| P (+50% rule) | 8,947-12,488 | 18,128-26,183 | 31,069-40,046 | pass, all seeds |
| R (per-hour rule) | 14,034-18,110 | 27,869-38,276 | 40,904-52,946 | pass, all seeds |
| D (no Resep Rahasia, rule R) | 16,241-30,073 | 30,177-48,517 | 51,344-97,151 | **fails, all seeds** (+35k to +83k) |
| **E (no Resep Rahasia, rule Q)** | 7,999-15,097 | 16,645-26,951 | 25,163-33,366 | **fails, all seeds** (+8.7k to +21.4k) |
| Q, Normal no ads | 7,546 | 11,926 | 19,744 | pass |

### 5.4 Players who never buy Resep Rahasia (measured: E under the approved rule Q; D under rule R)
- After Untung Offline and Modal Awal are maxed (15,500 by day 60), the only sink left is the Surabaya rebuild each run (about 16k: Kecepatan, Promosi, Resep to Lv 25).
- **Under rule Q (E):** unspent peaks by day 90 are Hardcore 31,788 (31,157-37,401), Normal 25,163 (24,722-25,827), Casual 33,366 (33,082-35,874), Idle 28,166 (26,189-32,574). The pile drops at each reset (rebuild) and climbs again; more frequent resets keep it in this range.
- Under rule R (D) the same player reached 51k-99k, because rule R's long runs mean fewer rebuilds. Rule R is not the approved rule, so E is the reference.
- Progress cost (E vs Q): M at day 90 = 13.4-16.5 versus 30.3-43.3; Bintang 124-155 versus 176-243; Rank 5 at day 64-85 versus 45-56; Rank 6 not reached.
- Response (decisions 25, 28): the "!" indicator (lit for these players after the Surabaya rebuild, because the next Resep Rahasia level costs 1,000) and "Diamond menganggur: N" in the upgrade panel. Both are information; no forced spending.
- **Behavioral risk (decision 32):** these players fail A3 on every seed (+8.7k to +21.4k) and A4 (15,500). This is reported separately from the main strategy and not hidden. Extra response: a one-time pointer after the first Waralaba (decision 33, 4.6).

---

## 6. Coin economy

### 6.1 Inside a run (unchanged)
x2 Harga has no cap: each level doubles income and costs 5x, so payback grows 2.5x per level. Surabaya cost from level n to n+1 = `1e4 x 5^n x 20` (9->10 = 3.91e11; 10->11 = 1.95e12; 11->12 = 9.77e12; 12->13 = 4.88e13). After Surabaya stand 6, this is almost the only coin purchase left, which is the root of the late-run waiting (12.3).

### 6.2 Tukar
- Today: `DIA_RATE = 500e9` (Rp 500 miliar). At 1.9e12-5.6e12 coins Tukar gives 3-11 diamonds (KNOWN_ISSUES issue 6, corrected).
- Design: `DIA_RATE = max(500e9, 60 x perMin())`, so one diamond always costs at least 1 hour of current income including M.
- `BALANCE_AUDIT.md` line 63 corrected: Rp 500 miliar deposited = **50Jt** bank (0.01% SETOR rate), not 50Rb.

### 6.3 Coins and bank across runs
Reset on Waralaba. Income was counted in `wl.earn` when earned, so leftover money is not lost.

---

## 7. Cities (decisions 7, 18)

- Existing chain unchanged: Balikpapan -> Yogyakarta -> Tambang -> Surabaya.
- **City 4 and City 5 are shown as locked placeholders** on the Dunia map in the existing `c4`, `c5` slots:
  - name "???", a padlock, and the requirement: "Butuh 30 Bintang" (City 4) and "Butuh 100 Bintang" (City 5);
  - after the requirement is met the text becomes **"Segera Hadir"** (coming soon, decision 29); they cannot be opened until the user gives names and art.
- Planned role (not simulated): City 4 at Rank 3, coin upgrades, price x8, cost x60, unlock 5e8 bank; City 5 at Rank 5, diamond upgrades, price x12, cost x150, unlock 2,000 diamonds. Target: beat the best city's income within about 1 hour of opening.
- Rank shortcuts: Rank 2 keeps Yogyakarta open, Rank 4 keeps Surabaya open (stand and upgrades still reset; the 400 diamonds are not charged again).

---

## 8. Mine (decision 2)
Kept through Waralaba; stock collected first. Bank money for the mine still comes from each run. Measured: maxed (10.5/min) by day 14-21. No new mine content in Phase 02.

---

## 9. Upgrades

| Upgrade | Currency | Cap | Scaling | Phase 02 change |
|---|---|---|---|---|
| Resep | coins (Surabaya: diamonds) | none | +20%/level; cost x1.6 (x1.25) | Surabaya's resets each run |
| Kecepatan | coins (Surabaya: diamonds) | 16 | brew floor 0.6 s | Surabaya's resets each run |
| Promosi | coins (Surabaya: diamonds) | 21 | spawn floor 0.6 s | Surabaya's resets each run |
| x2 Harga | coins | none | x2 income, cost x5 | none |
| Toko | coins | 6 stands | x1.5 per stand | none |
| Untung Offline | diamonds | 8 | +5% offline per level | counted by the "!" indicator |
| Resep Rahasia | diamonds | none | x1.05 per level, cost x1.35 | new, permanent |
| Modal Awal | diamonds | 5 | start bank 1Jt-100Jt | new, permanent |
| Bintang | Waralaba | none | +10% each, additive | new |

---

## 10. Objectives

### 10.1 Daily (unchanged)
7-day reward, 3 missions, bonus. Money rewards are minutes of income, so they follow M.

### 10.2 Weekly: deferred (decision 9)

### 10.3 Ranks
| Rank | Bintang | Title (provisional) | Gift (once) | Lasting effect |
|---|---|---|---|---|
| 1 | 0 | Pedagang Kaki Lima | - | - |
| 2 | 10 | Juragan Lemon | 50 diamonds | Yogyakarta stays open after Waralaba |
| 3 | 30 | Pengusaha | 100 diamonds | City 4 slot ("Segera Hadir" until art) |
| 4 | 60 | Bos Waralaba | 150 diamonds | Surabaya stays open after Waralaba |
| 5 | 100 | Konglomerat | 250 diamonds | City 5 slot ("Segera Hadir" until art) |
| 6 | 200 | Sultan Lemon | 400 diamonds | gold name frame |

### 10.4 Achievement tiers
New category "Waralaba" (number done): 1 / 3 / 5 / 10 / 20 for 5 / 10 / 15 / 25 / 40 diamonds. Extended tiers: Juragan 1e18, 1e21; Diamond 1e5, 1e6; Pembeli 1e6.

### 10.5 Target Waralaba: deferred (decision 24)
Not part of Phase 02 until its gameplay value and simulation results are verified. The proposal stays in 12.3 as a note.

---

## 11. Player types (measured, rule Q, 5 seeds)

Profiles as in Phase 01: Hardcore 5 x 30 min a day, 6 taps/s, every ad; Normal 3 x 15 min, 3 taps/s, 30% of ads; Casual 2 x 10 min, 1.5 taps/s, 30% of ads; Idle 1 x 5 min, no taps, no ads. Extra: Normal without ads (variants A, P, R, D).

| Player | First Waralaba (day) | Bintang d30 / d60 / d90 | M d60 / d90 | Peak income/min d60 / d90 | Waralaba by d90 |
|---|---|---|---|---|---|
| Hardcore | 2.4 (2.3-2.4) | 63 / 155 / 243 | 26.88 / 43.27 | 3.3e12 / 6.1e12 | 12 |
| Normal | 5 (4.2-5) | 50 / 124 / 194 | 20.79 / 33.23 | 1.3e12 / 4.6e12 | 11 |
| Casual | 6 (6-6.5) | 51 / 104 / 202 | 18.24 / 36.26 | 1.3e12 / 4.7e12 | 11 |
| Idle | 8 | 41 / 108 / 176 | 18.31 / 30.30 | 1.2e12 / 4.2e12 | 10 |
| Normal no ads | 5 | 51 / 126 / 198 | 21.10 / 33.88 | 1.3e12 / 4.4e12 | 11 |

Medians; ranges in 13.5. The Idle player (no taps, no ads) is behind early and within 1.4x of Hardcore at day 60.

---

## 12. Pacing and late-run waiting

### 12.1 Day 1 to 90 (measured, rule Q, medians)
| Days | What happens |
|---|---|
| 1-3 | Phase 01 pacing unchanged: Balikpapan -> Yogyakarta -> Tambang -> Surabaya |
| 2-8 | First Waralaba (Hardcore 2.4, Normal 5, Casual 6, Idle 8) = Rank 2 |
| 12-21 | Rank 3 (Hardcore 12, Normal 16.2, Casual 18.5, Idle 20); mine maxed; Modal Awal, first Resep Rahasia levels |
| 25-43 | Rank 4 (25 / 32 / 35 / 39) |
| 44-61 | Rank 5 (45.2 / 56 / 51 / 55) |
| 83-90 | Rank 6: Hardcore day 83.4 (5/5 seeds), Normal 85 (1/5), Casual 89 (3/5), Idle not by day 90 |

### 12.2 Beyond day 90 (projection)
Bintang earnings at day 90 are about 1e17. Bintang grow about x1.5-1.6 per 30 days if the day 60-90 trend holds. `fmt()` gets suffixes up to 1e30 in 02A as a precaution.

### 12.3 Investigation: the 80-99% waiting in late runs

**What was measured (share of each run spent after Surabaya stand 6, runs starting after day 15, all seeds):**

| Reset rule | Hardcore | Normal | Casual | Idle | Longest run by d60 (worst seed) | Bintang d90 (median H/N/C/I) |
|---|---|---|---|---|---|---|
| P: +50% Bintang | 98% (94-100) | 98% (84-99) | 92% (77-98) | 83% (71-91) | 19.6 | 230 / 153 / 157 / 166 |
| **Q: +25% Bintang** | 98% (83-100) | 93% (78-98) | 86% (67-96) | 75% (60-86) | **12.6** | **243 / 194 / 202 / 176** |
| R: Bintang per jam < 80% of its best | 98% | 99% (97-99) | 97% (95-97) | 97% (97-98) | 37 | 238 / 128 / 119 / 137 |

**Findings:**
1. **Rule R (reset when Bintang per jam drops) makes it worse.** Inside a run, x2 Harga keeps raising income exponentially, so Bintang per jam keeps rising for many days. A per-hour trigger waits too long: runs of 23-37 play-days, fewer Bintang, and it breaks A6 and A7. The per-hour number is still useful to show, but not as the trigger.
2. **Rule Q (+25%) is the best measured:** most Bintang for every type and the shortest runs (max 12.6 play-days by day 60). Shorter runs mean more time in the rebuild (Balikpapan -> Yogyakarta -> Surabaya upgrades), which is the real gameplay.
3. **The share after stand 6 stays high under every rule (60-100%).** The cause is structural: with rank shortcuts and M, Surabaya stand 6 comes 0-3 play-days into a run; after that the only purchases are x2 Harga (each level costs 5x for 2x income), Surabaya Resep and Resep Rahasia. A reset rule changes run length, not what the player does inside it.

**Proposed solution, DEFERRED (decision 24; not measured): "Target Waralaba", run goals that turn the wait into play, without City 4/5.** Kept here as a note only. The late-run waiting therefore remains an open issue in Phase 02 (19).
- Each run shows 3 goals in the Waralaba panel, built from the current run (existing data, no art):
  1. "x2 Harga Surabaya Lv N+1" (next level the player can reach this run);
  2. "Jual X gelas di run ini" (X = about 2 play-hours of cups at the current rate);
  3. "Waralaba dengan +25% Bintang" (the suggestion rule as a goal).
- Reward per goal: **30 minutes of current income** (counts toward Bintang, like Misi money) and progress on a run counter for the "Waralaba" achievement.
- Completing all 3 lights the reset suggestion; goals reset each run, so they never pile up.
- Why this and not a new currency or city: it uses the Misi panel pattern and existing numbers, gives a concrete next target during the x2 Harga phase, rewards active play (taps raise cup sales), and pushes toward the +25% reset rule that measured best. It adds no new resource, so no new inflation.
- Expected effect (projection from measured numbers): 3 x 30 min = 90 min of income. Normal, rule Q, run ending day 71: income about 1.6e12/min, so 1.4e14, against 1.9e16 earned in that run = **about 0.75%**. Bintang change very little; the value is direction, not power.
- Goal 3 pays **before** the reset (when the suggestion appears and the player opens the confirm screen), so its income lands in the run that earned it and counts toward that Waralaba's gain. It must be measured in 02E (bot completes goals) before final approval of the numbers.
- Alternative (not recommended now): "Pesanan Besar", active timed bulk orders every 10-15 min online after stand 6. More engaging for active players but does nothing for Idle players and needs new UI and tuning.

---

## 13. Simulations

### 13.1 Method
- Scratch bot `simp5.js` (session scratch folder, not in the repo), based on the Phase 01 long-run bot; it runs the real `web/index.html` code with the Phase 02 rules patched in at run time.
- `wl.earn` = `life.earned` + background income - ad money rewards ("Uang Instan": `perMin x 10` each). The bot makes no top-ups.
- **Standard assumptions (decision 21), same for every variant including the baseline:**
  - coin upgrades bought if they pay back in 30 min or less;
  - diamonds: Surabaya upgrades when affordable, then Modal Awal if it costs at most half of the diamonds, then Resep Rahasia when it gives more income per diamond than the next Surabaya Resep level;
  - city flow with shortcuts: Balikpapan stand 6 -> Yogyakarta stand 6 -> Surabaya;
  - 90 play-days, seeds 7, 11, 23, 5, 31; 5 player types.
- **Comparison with Phase 01:** Phase 01 tables used an 8-minute payback, so they are not compared directly. The Phase 01 game is represented here by baseline A, run with the same 30-minute payback as every Phase 02 variant.
- Normal without ads gives nearly identical results on every seed (ranges under 1-2%).
- Not modelled: City 4/5, Target Waralaba, the Tukar change, top-ups, the "!" indicator, rank 6 frame.
- Variant D uses reset rule R, so compare D with R. Variant E uses rule Q, so compare E with Q.

### 13.2 Variants
| ID | Rule | Purpose |
|---|---|---|
| A | no Waralaba | baseline (today's game) |
| P | reset when gain >= max(10, 50% of owned) | player who waits for big resets |
| Q | reset when gain >= max(10, 25% of owned) | the proposed suggestion rule |
| R | reset when Bintang per jam (unrounded) < 80% of its best this run | decision 12 as first written |
| D | rule R, never buys Resep Rahasia | diamond-hoarding player (revision 3) |
| E | rule Q, never buys Resep Rahasia | diamond-hoarding player under the approved rule (revision 4) |

### 13.3 Headline results (measured, medians, 5 seeds)
| Variant | Bintang d60 (H/N/C/I) | Peak income/min d60 (H/N/C/I) | Longest run by d60 (worst seed) | Peak unspent diamonds by d90 (worst seed) |
|---|---|---|---|---|
| A | - | 1.1e10 / 1.1e10 / 1.1e10 / 1.2e10 | - | 1.5e5 |
| P | 153 / 102 / 104 / 110 | 4.0e12 / 1.4e12 / 1.5e12 / 1.3e12 | 19.6 | 43,415 |
| Q | 155 / 124 / 104 / 108 | 3.3e12 / 1.3e12 / 1.3e12 / 1.2e12 | 12.6 | 28,756 |
| R | 131 / 43 / 59 / 49 | 3.7e12 / 7.8e11 / 1.0e12 / 8.3e11 | 37 | 60,174 |
| D | 66 / 67 / 68 / 87 | 3.1e11 / 3.0e11 / 3.1e11 / 2.1e11 | 32 | 98,925 |
| E | 99 / 79 / 79 / 85 | 7.9e11 / 6.6e11 / 3.2e11 / 3.1e11 | 15 | 37,401 |
| Q, Normal no ads | 126 | 1.3e12 | 11.5 | 21,416 |

### 13.4 Consistency check (income ratio vs M, recomputed for revision 3)
The income ratio versus the baseline is not M alone. With both runs at Surabaya stand 6:
```
ratio = M x 2^(x2 Harga levels gained) x (1 + 0.2 x Resep_Q) / (1 + 0.2 x Resep_A)
```
| Day 60, seed 7, rule Q vs A | M | x2 Harga Q vs A | Resep Q vs A | Predicted ratio | Measured ratio (income/min Q / A) |
|---|---|---|---|---|---|
| Hardcore | 26.88 | 13 vs 9 | 29 vs 42 | 311.1 | 311.1 |
| Normal | 20.79 | 12 vs 9 | 29 vs 41 | 122.9 | 122.9 |
| Casual | 17.92 | 12 vs 9 | 34 vs 42 | 119.0 | 118.9 |
| Idle | 15.37 | 12 vs 9 | 33 vs 41 | 101.6 | 101.5 |

M is the Bintang and Resep Rahasia part; the rest comes from the extra x2 Harga levels the larger income affords.

### 13.5 Full results: median (min-max) of 5 seeds at days 1, 7, 14, 30, 45, 60, 90

"Peak" columns are the highest value seen up to that day. "A3 worst margin" is the highest value over days 7-90 of `unspent - (next Resep Rahasia cost + 15,000)`; a positive number is a failure.

#### Variant A: baseline, no Waralaba (income and diamonds only)

**Hardcore** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Peak income/min | 3.3e6 (3.1e6-3.3e6) | 7.9e9 (7.7e9-7.9e9) | 9.1e9 | 1.0e10 | 1.1e10 | 1.1e10 | 1.1e10 |
| Peak unspent diamonds | 571 (567-662) | 3,168 (2,784-6,421) | 12,143 (11,733-12,939) | 48,881 (48,625-49,708) | 67,753 (67,508-68,552) | 90,282 (90,105-91,082) | 1.4e5 (1.4e5-1.4e5) |

**Normal** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Peak income/min | 3.9e8 (9.2e7-1.8e9) | 7.0e9 (6.8e9-7.2e9) | 8.4e9 | 9.8e9 | 1.0e10 | 1.1e10 | 1.1e10 |
| Peak unspent diamonds | 123 (117-128) | 2,248 (2,039-3,436) | 7,772 (6,756-11,029) | 27,654 (26,334-32,499) | 57,936 (56,534-62,760) | 71,592 (70,214-76,407) | 1.1e5 (1.1e5-1.2e5) |

**Casual** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Peak income/min | 2.5e9 (1.2e9-2.5e9) | 6.8e9 (6.5e9-6.8e9) | 8.4e9 | 1.0e10 | 1.0e10 | 1.1e10 | 1.1e10 |
| Peak unspent diamonds | 55 (49-59) | 3,257 (2,953-4,219) | 9,605 (7,616-11,863) | 41,460 (34,122-42,961) | 60,049 (57,573-62,859) | 95,912 (89,350-98,366) | 1.4e5 (1.4e5-1.5e5) |

**Idle** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Peak income/min | 1.2e6 | 1.2e10 | 1.2e10 | 1.2e10 | 1.2e10 | 1.2e10 | 1.2e10 |
| Peak unspent diamonds | 8 (6-9) | 5,645 (5,620-5,780) | 11,542 (11,514-11,681) | 34,450 (34,412-34,589) | 53,290 (53,269-53,422) | 81,272 (81,233-81,397) | 1.2e5 (1.2e5-1.2e5) |

**Normal no-ads** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Peak income/min | 9.2e7 (9.2e7-1.6e8) | 7.0e9 (6.8e9-7.0e9) | 8.4e9 | 9.8e9 | 1.0e10 | 1.1e10 | 1.1e10 |
| Peak unspent diamonds | 110 (109-113) | 2,145 (1,880-3,736) | 7,364 (7,303-7,371) | 26,815 (26,789-26,901) | 56,886 (56,858-56,955) | 70,466 (70,436-70,541) | 1.1e5 (1.1e5-1.1e5) |
#### Variant P: reset at +50% Bintang

**Hardcore** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 30 | 68 (68-69) | 102 (102-104) | 153 (153-156) | 230 (230-234) |
| M | 1 | 2 | 5.11 (4.41-5.11) | 12.1 (12.1-12.26) | 18.24 (18.24-18.57) | 29.27 (29.27-29.81) | 45.26 (45.26-46.01) |
| Resep Rahasia lvl | 0 | 0 | 5 (2-5) | 9 | 10 | 12 | 13 |
| Peak income/min | 3.3e6 (3.1e6-3.3e6) | 3.0e10 (3.0e10-3.1e10) | 1.4e11 (6.2e10-1.4e11) | 7.9e11 (7.5e11-7.9e11) | 1.3e12 (1.3e12-1.3e12) | 4.0e12 (3.9e12-4.0e12) | 6.9e12 (6.9e12-7.0e12) |
| Peak unspent diamonds | 571 (567-662) | 2,552 (2,339-3,568) | 4,117 (3,863-5,484) | 9,418 (8,789-9,611) | 16,747 (15,852-17,197) | 26,183 (25,749-26,757) | 35,472 (31,536-35,927) |

Run facts: first Waralaba day 2.4 (2.3-2.4); Waralaba by d90 8; longest run by d60 19.4 (19.4-19.6), by d90 20.4 (20.4-21); Rank 3/4/5/6 day 12 / 26.1 (26.1-27) / 35.6 (35.6-37.4) / 75.4 (75.4-78); time after Surabaya stand 6 (runs starting after d15) 98 (94-100)%; A3 worst margin (unspent - (next RR + 15k)) -11,883 (-12,137--10,516); permanent diamonds spent by d60 1.2e5.

**Normal** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 45 (45-46) | 102 (68-104) | 102 (102-104) | 153 (153-230) |
| M | 1 | 2 | 3 | 7.74 (7.74-7.88) | 17.37 (12.1-18.57) | 18.24 (18.24-18.57) | 29.27 (29.27-43.1) |
| Resep Rahasia lvl | 0 | 0 | 0 | 7 | 10 (9-10) | 10 | 12 |
| Peak income/min | 3.9e8 (9.2e7-1.8e9) | 9.5e9 (9.4e9-1.2e10) | 4.6e10 (4.5e10-4.8e10) | 2.6e11 (2.6e11-2.7e11) | 8.9e11 (8.6e11-1.0e12) | 1.4e12 (1.3e12-1.4e12) | 4.6e12 (4.6e12-4.7e12) |
| Peak unspent diamonds | 123 (117-128) | 1,716 (1,635-2,152) | 5,052 (4,195-6,799) | 8,947 (8,238-10,602) | 14,753 (12,384-17,271) | 19,627 (17,570-20,557) | 32,308 (27,626-34,727) |

Run facts: first Waralaba day 5 (4.2-5); Waralaba by d90 7 (7-8); longest run by d60 11.2 (11-12), by d90 22.5 (21.8-23.2); Rank 3/4/5/6 day 16.2 (16-16.5) / 33.2 (33-33.5) / 44.5 (44-45.5) / 89.2 [1/5 seeds]; time after Surabaya stand 6 (runs starting after d15) 98 (84-99)%; A3 worst margin (unspent - (next RR + 15k)) -8,545 (-11,189--7,918); permanent diamonds spent by d60 70,090.

**Casual** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 46 (45-47) | 69 (68-71) | 104 (102-107) | 157 (153-162) |
| M | 1 | 2 | 3 | 8.02 (7.74-8.27) | 12.87 (12.1-13.19) | 19.5 (18.41-20.01) | 30.89 (29.81-31.68) |
| Resep Rahasia lvl | 0 | 0 | 0 | 7 (7-8) | 10 (9-10) | 11 (10-11) | 13 (12-13) |
| Peak income/min | 2.5e9 (1.2e9-2.5e9) | 6.0e9 (6.0e9-6.3e9) | 3.2e10 (3.0e10-3.2e10) | 2.7e11 (2.6e11-2.8e11) | 9.2e11 (8.8e11-9.4e11) | 1.5e12 (1.4e12-1.5e12) | 4.9e12 (4.7e12-5.1e12) |
| Peak unspent diamonds | 55 (49-59) | 2,692 (2,562-3,271) | 6,383 (6,282-8,864) | 12,157 (10,770-12,863) | 19,047 (16,766-19,771) | 22,342 (19,047-24,569) | 40,046 (35,344-43,415) |

Run facts: first Waralaba day 6 (6-6.5); Waralaba by d90 7; longest run by d60 12.5 (12-13), by d90 22.5 (21.5-23.5); Rank 3/4/5/6 day 18.5 (18.5-19) / 37 (36-38) / 49.5 (48-51) / not reached; time after Surabaya stand 6 (runs starting after d15) 92 (77-98)%; A3 worst margin (unspent - (next RR + 15k)) -7,581 (-7,752--7,136); permanent diamonds spent by d60 90,197 (70,090-90,197).

**Idle** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 0 | 10 | 47 (47-52) | 72 (71-79) | 110 (107-119) | 166 (161-179) |
| M | 1 | 1 | 2 | 6.93 (6.93-8.04) | 11.97 (11.54-13.15) | 18.62 (18.15-20.01) | 30.1 (29.25-33.94) |
| Resep Rahasia lvl | 0 | 0 | 0 | 4 (4-6) | 8 (7-8) | 9 | 11 (11-12) |
| Peak income/min | 1.2e6 | 1.2e10 | 3.1e10 | 1.6e11 (1.6e11-1.9e11) | 7.8e11 (3.2e11-8.2e11) | 1.3e12 (1.3e12-1.3e12) | 4.6e12 (4.5e12-4.8e12) |
| Peak unspent diamonds | 8 (6-9) | 5,645 (5,620-5,780) | 9,648 (9,565-9,722) | 12,488 (12,398-12,560) | 16,239 (12,788-18,099) | 18,128 (17,777-19,519) | 31,069 (30,726-32,468) |

Run facts: first Waralaba day 8; Waralaba by d90 7; longest run by d60 13 (12-14), by d90 22 (22-23); Rank 3/4/5/6 day 20 (20-21) / 39 (39-42) / 52 (51-56) / not reached; time after Surabaya stand 6 (runs starting after d15) 83 (71-91)%; A3 worst margin (unspent - (next RR + 15k)) -3,512 (-3,602--3,440); permanent diamonds spent by d60 47,196 (47,196-55,196).

**Normal no-ads** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 45 | 103 (102-103) | 103 (102-103) | 155 (153-155) |
| M | 1 | 2 | 3 | 7.74 | 17.53 (17.53-18.24) | 18.41 (18.24-18.41) | 29.63 (29.27-29.63) |
| Resep Rahasia lvl | 0 | 0 | 0 | 7 | 9 (9-10) | 10 | 12 |
| Peak income/min | 9.2e7 (9.2e7-1.6e8) | 9.4e9 | 4.5e10 | 2.6e11 | 8.8e11 | 1.4e12 (1.4e12-1.4e12) | 4.6e12 (4.6e12-4.6e12) |
| Peak unspent diamonds | 110 (109-113) | 1,680 (1,650-1,707) | 6,619 (6,397-6,643) | 10,467 (10,158-10,500) | 12,113 (11,770-12,143) | 20,179 (19,828-20,221) | 31,602 (31,283-31,638) |

Run facts: first Waralaba day 5; Waralaba by d90 7; longest run by d60 10.8 (10.8-11), by d90 23 (22-23); Rank 3/4/5/6 day 16.5 / 33.2 (33.2-33.5) / 44 (44-44.5) / not reached; time after Surabaya stand 6 (runs starting after d15) 94 (88-98)%; A3 worst margin (unspent - (next RR + 15k)) -8,730 (-8,972--8,725); permanent diamonds spent by d60 70,090.
#### Variant Q: reset at +25% Bintang (recommended suggestion rule)

**Hardcore** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 30 | 63 (63-79) | 99 (99-124) | 155 (155-156) | 243 (243-244) |
| M | 1 | 2 | 5.11 (4.41-5.11) | 10.27 (10.27-12.52) | 16.91 (16.91-20.79) | 26.88 (26.88-27.04) | 43.27 (43.27-43.44) |
| Resep Rahasia lvl | 0 | 0 | 5 (2-5) | 7 | 9 | 10 | 11 |
| Peak income/min | 3.3e6 (3.1e6-3.3e6) | 3.0e10 (3.0e10-3.1e10) | 1.4e11 (6.2e10-1.4e11) | 6.9e11 | 1.2e12 | 3.3e12 (1.6e12-3.4e12) | 6.1e12 (6.0e12-6.2e12) |
| Peak unspent diamonds | 571 (567-662) | 2,552 (2,339-3,568) | 4,117 (3,863-5,484) | 8,234 (6,538-9,408) | 12,299 (9,399-13,233) | 16,026 (14,262-20,302) | 21,213 (19,998-22,918) |

Run facts: first Waralaba day 2.4 (2.3-2.4); Waralaba by d90 12; longest run by d60 12.1 (11.6-12.6), by d90 15.1 (15-15.4); Rank 3/4/5/6 day 12 / 25 (24-25.1) / 45.2 (44.4-46) / 83.4 (83-84); time after Surabaya stand 6 (runs starting after d15) 98 (83-100)%; A3 worst margin (unspent - (next RR + 15k)) -11,883 (-12,137--10,516); permanent diamonds spent by d60 70,090.

**Normal** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 50 (50-51) | 79 (79-80) | 124 (124-126) | 194 (194-200) |
| M | 1 | 2 | 3 | 8.04 (7.66-8.17) | 12.52 (12.52-12.66) | 20.79 (20.79-21.1) | 33.23 (33.23-34.21) |
| Resep Rahasia lvl | 0 | 0 | 0 | 6 (5-6) | 7 | 9 | 10 |
| Peak income/min | 3.9e8 (9.2e7-1.8e9) | 9.5e9 (9.4e9-1.2e10) | 4.6e10 (4.5e10-4.8e10) | 2.6e11 (2.4e11-2.6e11) | 8.6e11 (8.4e11-8.6e11) | 1.3e12 (1.3e12-1.4e12) | 4.6e12 (4.5e12-4.6e12) |
| Peak unspent diamonds | 123 (117-128) | 1,716 (1,635-2,152) | 5,052 (4,195-6,799) | 7,690 (6,547-8,082) | 9,371 (8,962-10,510) | 13,203 (12,247-14,386) | 21,740 (19,660-22,321) |

Run facts: first Waralaba day 5 (4.2-5); Waralaba by d90 11; longest run by d60 10.5 (10.2-11), by d90 14.8 (14-15); Rank 3/4/5/6 day 16.2 (16-16.5) / 32 (32-32.5) / 56 (46-57) / 85 [1/5 seeds]; time after Surabaya stand 6 (runs starting after d15) 93 (78-98)%; A3 worst margin (unspent - (next RR + 15k)) -8,545 (-11,189--7,918); permanent diamonds spent by d60 47,196.

**Casual** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 51 (50-52) | 81 (79-83) | 104 (100-124) | 202 (194-204) |
| M | 1 | 2 | 3 | 8.58 (8.44-8.72) | 13.44 (13.09-13.81) | 18.24 (17.69-21.83) | 36.26 (34.89-36.6) |
| Resep Rahasia lvl | 0 | 0 | 0 | 7 | 8 (7-9) | 10 (9-10) | 11 |
| Peak income/min | 2.5e9 (1.2e9-2.5e9) | 6.0e9 (6.0e9-6.3e9) | 3.2e10 (3.0e10-3.2e10) | 2.4e11 (2.4e11-2.6e11) | 8.7e11 (8.2e11-9.3e11) | 1.3e12 (1.3e12-1.4e12) | 4.7e12 (4.5e12-4.9e12) |
| Peak unspent diamonds | 55 (49-59) | 2,692 (2,562-3,271) | 6,383 (6,282-8,864) | 10,864 (9,498-12,035) | 14,305 (11,830-15,982) | 19,057 (17,664-21,953) | 24,648 (22,715-28,756) |

Run facts: first Waralaba day 6 (6-6.5); Waralaba by d90 11; longest run by d60 8.5 (8-10.5), by d90 13.5 (12.5-13.5); Rank 3/4/5/6 day 18.5 (18.5-19) / 35 (34.5-35.5) / 51 (49.5-59) / 89 (87.5-89) [3/5 seeds]; time after Surabaya stand 6 (runs starting after d15) 86 (67-96)%; A3 worst margin (unspent - (next RR + 15k)) -7,581 (-7,752--7,136); permanent diamonds spent by d60 70,090 (47,196-70,090).

**Idle** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 0 | 10 | 41 (40-46) | 69 (66-75) | 108 (94-110) | 176 (171-193) |
| M | 1 | 1 | 2 | 6.2 (6.08-6.81) | 11.12 (10.18-11.39) | 18.31 (15.37-18.62) | 30.3 (28.54-33.07) |
| Resep Rahasia lvl | 0 | 0 | 0 | 4 (4-5) | 6 (6-7) | 9 (8-9) | 10 (9-10) |
| Peak income/min | 1.2e6 | 1.2e10 | 3.1e10 | 2.0e11 (1.7e11-2.1e11) | 6.9e11 (3.0e11-7.3e11) | 1.2e12 (1.1e12-1.2e12) | 4.2e12 (4.0e12-4.3e12) |
| Peak unspent diamonds | 8 (6-9) | 5,645 (5,620-5,780) | 9,648 (9,565-9,722) | 12,488 (12,398-12,560) | 13,843 (12,398-21,078) | 14,408 (12,706-21,078) | 22,749 (22,157-22,813) |

Run facts: first Waralaba day 8; Waralaba by d90 10; longest run by d60 9, by d90 13 (12-14); Rank 3/4/5/6 day 20 (20-21) / 39 (38-43) / 55 (54-61) / not reached; time after Surabaya stand 6 (runs starting after d15) 75 (60-86)%; A3 worst margin (unspent - (next RR + 15k)) -3,506 (-3,602-25); permanent diamonds spent by d60 47,196 (36,164-47,196).
**Normal no-ads** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 51 (50-51) | 80 (79-80) | 126 (124-126) | 198 (194-199) |
| M | 1 | 2 | 3 | 8.17 (8.04-8.17) | 12.66 (12.52-12.66) | 21.1 (20.79-21.1) | 33.88 (33.23-34.04) |
| Resep Rahasia lvl | 0 | 0 | 0 | 6 | 7 | 9 | 10 |
| Peak income/min | 9.2e7 (9.2e7-1.6e8) | 9.4e9 | 4.5e10 | 2.5e11 (2.5e11-2.5e11) | 8.5e11 (8.4e11-8.5e11) | 1.3e12 (1.3e12-1.4e12) | 4.4e12 (4.4e12-4.6e12) |
| Peak unspent diamonds | 110 (109-113) | 1,680 (1,650-1,707) | 6,619 (6,397-6,643) | 7,546 (7,316-7,585) | 10,228 (10,012-10,257) | 11,926 (11,872-15,215) | 19,744 (19,684-21,416) |

First Waralaba day 5; Waralaba by d90 11; longest run by d60 11 (10-11), by d90 15 (14.2-15); Rank 3/4/5/6 day 16.5 / 33 (32.2-33) / 47 (46.5-56) / not reached; time after Surabaya stand 6 (runs starting after d15) 93 (79-98)%; A3 worst margin (unspent - (next RR + 15k)) -8,730 (-8,972--8,725); permanent diamonds spent by d60 47,196.

#### Variant E: never buys Resep Rahasia, rule Q (+25%) (revision 4)

**Hardcore** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 30 | 63 | 79 | 99 | 155 |
| M | 1 | 2 | 4 | 7.3 | 8.9 | 10.9 | 16.5 |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 3.3e6 (3.1e6-3.3e6) | 3.0e10 (3.0e10-3.1e10) | 5.8e10 | 2.1e11 (2.1e11-2.1e11) | 3.2e11 (3.1e11-3.2e11) | 7.9e11 (7.7e11-8.1e11) | 1.2e12 (1.2e12-1.2e12) |
| Peak unspent diamonds | 571 (567-662) | 2,552 (2,339-3,568) | 5,255 (3,863-7,999) | 7,999 (5,951-13,229) | 15,545 (14,242-16,227) | 21,282 (20,037-21,662) | 31,788 (31,157-37,401) |

First Waralaba day 2.4 (2.3-2.4); Waralaba by d90 10; longest run by d60 12.6 (12.1-12.9), by d90 19 (18.9-19); Rank 3/4/5/6 day 12 / 28.4 (28.3-29.3) / 64.1 (62.1-65.3) / not reached; time after Surabaya stand 6 (runs starting after d15) 99 (93-100)%; A3 worst margin (unspent - (next RR + 15k)) 15,788 (15,157-21,401); permanent diamonds spent by d60 15,500.

**Normal** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 50 | 63 | 79 | 124 |
| M | 1 | 2 | 3 | 6 | 7.3 | 8.9 | 13.4 |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 3.9e8 (9.2e7-1.8e9) | 9.5e9 (9.4e9-1.2e10) | 4.6e10 (4.5e10-4.8e10) | 1.7e11 (1.7e11-1.8e11) | 2.6e11 (2.6e11-2.7e11) | 6.6e11 | 1.0e12 (1.0e12-1.0e12) |
| Peak unspent diamonds | 123 (117-128) | 1,716 (1,635-2,152) | 5,052 (4,195-6,799) | 8,978 (8,082-9,781) | 15,751 (13,114-18,147) | 16,645 (16,129-20,131) | 25,163 (24,722-25,827) |

First Waralaba day 5 (4.2-5); Waralaba by d90 9; longest run by d60 11 (11-11.5), by d90 14 (14-15); Rank 3/4/5/6 day 16.2 (16-16.5) / 36 (35.2-36) / 75 (74.2-77) / not reached; time after Surabaya stand 6 (runs starting after d15) 94 (83-98)%; A3 worst margin (unspent - (next RR + 15k)) 9,163 (8,722-9,827); permanent diamonds spent by d60 15,500.

**Casual** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 40 | 63 | 79 | 124 |
| M | 1 | 2 | 3 | 5 | 7.3 | 8.9 | 13.4 |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 2.5e9 (1.2e9-2.5e9) | 6.0e9 (6.0e9-6.3e9) | 3.2e10 (3.0e10-3.2e10) | 1.7e11 (1.6e11-1.7e11) | 2.5e11 (2.5e11-2.5e11) | 3.2e11 | 9.3e11 |
| Peak unspent diamonds | 55 (49-59) | 2,692 (2,562-3,271) | 6,383 (6,282-8,864) | 12,708 (11,663-14,959) | 19,097 (15,871-19,348) | 21,233 (20,950-28,072) | 33,366 (33,082-35,874) |

First Waralaba day 6 (6-6.5); Waralaba by d90 9; longest run by d60 13 (13-13.5), by d90 16.5 (16.5-17); Rank 3/4/5/6 day 19 (19-19.5) / 40.5 (40-40.5) / 85 (84.5-85) / not reached; time after Surabaya stand 6 (runs starting after d15) 89 (77-94)%; A3 worst margin (unspent - (next RR + 15k)) 17,366 (17,082-19,874); permanent diamonds spent by d60 15,500.

**Idle** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 0 | 10 | 43 (41-45) | 68 (67-73) | 85 (84-93) | 135 (132-148) |
| M | 1 | 1 | 2 | 5.3 (5.1-5.5) | 7.8 (7.7-8.3) | 9.5 (9.4-10.3) | 14.5 (14.2-15.8) |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 1.2e6 | 1.2e10 | 3.1e10 | 1.4e11 (1.3e11-1.4e11) | 2.3e11 (2.2e11-2.4e11) | 3.1e11 (2.9e11-3.1e11) | 9.7e11 (9.5e11-9.7e11) |
| Peak unspent diamonds | 8 (6-9) | 5,645 (5,620-5,780) | 9,648 (9,565-9,722) | 15,097 (15,031-15,183) | 22,815 (15,455-22,891) | 26,951 (24,963-31,407) | 28,166 (26,189-32,574) |

First Waralaba day 8; Waralaba by d90 9; longest run by d60 13 (13-15), by d90 15 (15-18); Rank 3/4/5/6 day 21 (20-21) / 43 (43-44) / 68 (68-71) / not reached; time after Surabaya stand 6 (runs starting after d15) 78 (67-89)%; A3 worst margin (unspent - (next RR + 15k)) 12,166 (10,189-16,574); permanent diamonds spent by d60 15,500.

**Normal no-ads** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 20 | 50 | 63 | 79 | 124 |
| M | 1 | 2 | 3 | 6 | 7.3 | 8.9 | 13.4 |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 9.2e7 (9.2e7-1.6e8) | 9.4e9 | 4.5e10 | 1.7e11 | 2.6e11 | 6.6e11 | 9.8e11 |
| Peak unspent diamonds | 110 (109-113) | 1,680 (1,650-1,707) | 6,619 (6,397-6,643) | 8,787 (8,504-8,817) | 15,301 (15,015-15,348) | 22,209 (21,939-22,275) | 27,113 (26,818-27,142) |

First Waralaba day 5; Waralaba by d90 9; longest run by d60 11.5 (11.2-11.5), by d90 15.5 (15.5-16); Rank 3/4/5/6 day 16.5 / 36 / 77.5 (77.5-78) / not reached; time after Surabaya stand 6 (runs starting after d15) 92 (86-97)%; A3 worst margin (unspent - (next RR + 15k)) 11,113 (10,818-11,142); permanent diamonds spent by d60 15,500.

#### Variant R: reset when Bintang per jam falls below 80% of its best this run

**Hardcore** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 10 | 41 (40-44) | 73 (44-75) | 131 (123-142) | 238 (123-254) |
| M | 1 | 2 | 2.95 | 8.31 (8.14-8.8) | 14.2 (9.7-14.54) | 25.86 (22.75-28.66) | 46.76 (26.33-52.27) |
| Resep Rahasia lvl | 0 | 0 | 8 | 10 | 11 (11-12) | 12 (11-13) | 14 (13-14) |
| Peak income/min | 3.3e6 (3.1e6-3.3e6) | 3.0e10 (3.0e10-3.1e10) | 5.0e10 | 3.0e11 (3.0e11-3.1e11) | 1.1e12 (7.6e11-1.1e12) | 3.7e12 (3.5e12-3.8e12) | 6.4e12 (4.4e12-7.0e12) |
| Peak unspent diamonds | 571 (567-662) | 2,552 (2,339-3,568) | 6,707 (6,595-9,592) | 14,034 (12,257-19,967) | 23,203 (16,153-27,070) | 27,869 (23,249-48,087) | 42,493 (40,410-60,174) |

Run facts: first Waralaba day 2.4 (2.3-2.4); Waralaba by d90 5 (4-7); longest run by d60 19.4 (17.3-34.7), by d90 31.4 (17.3-35.7); Rank 3/4/5/6 day 20.6 (19.6-21) / 33.6 (30.6-57) / 53.4 (47-57) / 88.4 (80-89.1) [3/5 seeds]; time after Surabaya stand 6 (runs starting after d15) 98 (-5-100)%; A3 worst margin (unspent - (next RR + 15k)) -9,775 (-11,108--9,293); permanent diamonds spent by d60 1.2e5 (90,197-1.5e5).

**Normal** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 (10-11) | 10 (10-11) | 43 (11-43) | 43 (42-76) | 43 (42-76) | 128 (121-134) |
| M | 1 | 2 (2-2.1) | 2.1 (2-2.32) | 8.63 (3.42-8.63) | 9.06 (8.89-14.01) | 9.99 (9.81-14.71) | 26.02 (24.7-27.15) |
| Resep Rahasia lvl | 0 | 0 | 0 (0-3) | 10 | 11 (10-11) | 13 (11-13) | 13 |
| Peak income/min | 3.9e8 (9.2e7-1.8e9) | 9.4e9 (6.0e9-1.2e10) | 3.4e10 (3.3e10-3.8e10) | 2.6e11 (6.2e10-2.7e11) | 6.8e11 (6.6e11-9.2e11) | 7.8e11 (7.7e11-1.1e12) | 4.1e12 (4.0e12-4.3e12) |
| Peak unspent diamonds | 123 (117-128) | 1,716 (1,635-2,152) | 6,196 (5,692-7,950) | 14,768 (12,380-17,379) | 21,758 (19,879-26,794) | 33,998 (24,110-36,844) | 40,904 (38,377-46,216) |

Run facts: first Waralaba day 5 (4.2-5); Waralaba by d90 3 (3-4); longest run by d60 23 (22-23.5), by d90 35.5 (23-43.5); Rank 3/4/5/6 day 27.5 (27-30) / 63.5 (42-71) / 63.5 (61.5-71) / not reached; time after Surabaya stand 6 (runs starting after d15) 99 (97-99)%; A3 worst margin (unspent - (next RR + 15k)) -9,804 (-10,308--8,050); permanent diamonds spent by d60 1.5e5 (90,197-1.5e5).

**Casual** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 10 | 10 | 59 (44-60) | 59 (44-60) | 119 (111-121) |
| M | 1 | 2 | 2 (2-2.21) | 3.42 | 12.39 (9.24-13.2) | 13.01 (10.18-13.2) | 25.54 (23.96-25.94) |
| Resep Rahasia lvl | 0 | 0 | 0 (0-2) | 11 | 12 (11-13) | 13 | 14 |
| Peak income/min | 2.5e9 (1.2e9-2.5e9) | 6.0e9 (6.0e9-6.3e9) | 3.4e10 (3.3e10-3.6e10) | 6.4e10 | 8.1e11 (7.1e11-8.9e11) | 1.0e12 (8.2e11-1.1e12) | 4.2e12 (3.9e12-4.3e12) |
| Peak unspent diamonds | 55 (49-59) | 2,692 (2,562-3,271) | 6,682 (6,600-11,145) | 17,775 (17,698-23,013) | 33,871 (27,341-37,642) | 38,276 (33,871-42,124) | 52,946 (49,427-53,541) |

Run facts: first Waralaba day 6 (6-6.5); Waralaba by d90 3; longest run by d60 36.5 (25-37), by d90 36.5 (32.5-37); Rank 3/4/5/6 day 43 (31-43) / 60 (43-64) / 62.5 (60-64) / not reached; time after Surabaya stand 6 (runs starting after d15) 97 (95-97)%; A3 worst margin (unspent - (next RR + 15k)) -9,318 (-9,400--4,855); permanent diamonds spent by d60 1.5e5.

**Idle** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 0 | 10 | 10 | 49 (46-49) | 49 (46-49) | 137 (137-148) |
| M | 1 | 1 | 2 | 3.1 | 9.61 (9.12-9.61) | 10.6 (10.06-10.6) | 26.4 (26.4-29.79) |
| Resep Rahasia lvl | 0 | 0 | 0 | 9 | 10 | 12 | 12 (12-13) |
| Peak income/min | 1.2e6 | 1.2e10 | 3.1e10 | 5.6e10 | 7.0e11 (6.8e11-7.0e11) | 8.3e11 (7.9e11-8.3e11) | 4.2e12 (4.2e12-4.6e12) |
| Peak unspent diamonds | 8 (6-9) | 5,645 (5,620-5,780) | 9,648 (9,565-9,722) | 18,110 (18,021-18,192) | 27,219 (23,092-27,369) | 35,118 (32,111-37,029) | 44,511 (44,397-50,022) |

Run facts: first Waralaba day 8; Waralaba by d90 3; longest run by d60 26 (23-26), by d90 32 (32-42); Rank 3/4/5/6 day 34 (31-34) / 66 (66-73) / 66 (66-73) / not reached; time after Surabaya stand 6 (runs starting after d15) 97 (97-98)%; A3 worst margin (unspent - (next RR + 15k)) -1,951 (-2,031--1,874); permanent diamonds spent by d60 1.2e5.

**Normal no-ads** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 10 | 43 | 43 | 43 | 128 |
| M | 1 | 2 | 2 | 8.63 | 9.06 | 9.52 | 26.02 |
| Resep Rahasia lvl | 0 | 0 | 0 | 10 | 11 | 12 | 13 |
| Peak income/min | 9.2e7 (9.2e7-1.6e8) | 9.4e9 | 3.4e10 | 2.5e11 | 6.8e11 | 7.6e11 | 4.1e12 |
| Peak unspent diamonds | 110 (109-113) | 1,680 (1,650-1,707) | 5,701 (5,670-5,751) | 12,323 (12,243-12,346) | 20,758 (20,644-20,787) | 36,486 (36,375-36,502) | 43,281 (43,180-43,337) |

Run facts: first Waralaba day 5; Waralaba by d90 3; longest run by d60 23.2, by d90 39.2; Rank 3/4/5/6 day 28.2 / 67.5 / 67.5 / not reached; time after Surabaya stand 6 (runs starting after d15) 98%; A3 worst margin (unspent - (next RR + 15k)) -10,299 (-10,330--10,249); permanent diamonds spent by d60 1.2e5.
#### Variant D: never buys Resep Rahasia (uses rule R)

**Hardcore** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 10 | 34 (33-34) | 66 (65-73) | 66 (65-73) | 106 (72-108) |
| M | 1 | 2 | 2 | 4.4 (4.3-4.4) | 7.6 (7.5-8.3) | 7.6 (7.5-8.3) | 11.6 (8.2-11.8) |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 3.3e6 (3.1e6-3.3e6) | 3.0e10 (3.0e10-3.1e10) | 3.5e10 | 1.6e11 (1.6e11-1.7e11) | 2.9e11 (2.8e11-2.9e11) | 3.1e11 (3.1e11-6.7e11) | 9.5e11 (7.2e11-9.7e11) |
| Peak unspent diamonds | 571 (567-662) | 2,552 (2,339-3,568) | 11,909 (11,615-13,180) | 19,594 (18,028-25,496) | 32,380 (24,034-38,570) | 40,097 (38,338-48,474) | 60,429 (58,937-88,149) |

Run facts: first Waralaba day 2.4 (2.3-2.4); Waralaba by d90 4; longest run by d60 17.9 (15.9-23.4), by d90 31 (22.8-33.9); Rank 3/4/5/6 day 16.3 (15.6-16.3) / 33.4 (32.1-40) / 65.6 (64-66) [3/5 seeds] / not reached; time after Surabaya stand 6 (runs starting after d15) 97 (3-100)%; A3 worst margin (unspent - (next RR + 15k)) 44,429 (42,937-72,149); permanent diamonds spent by d60 15,500.

**Normal** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 (10-11) | 10 (10-11) | 35 (35-36) | 67 (66-69) | 67 (66-69) | 109 (68-114) |
| M | 1 | 2 (2-2.1) | 2 (2-2.1) | 4.5 (4.5-4.6) | 7.7 (7.6-7.9) | 7.7 (7.6-7.9) | 11.9 (7.8-12.4) |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 3.9e8 (9.2e7-1.8e9) | 9.4e9 (6.0e9-1.2e10) | 3.4e10 (3.3e10-3.4e10) | 1.6e11 (1.6e11-1.6e11) | 2.5e11 (1.8e11-2.7e11) | 3.0e11 (2.9e11-3.1e11) | 9.0e11 (6.6e11-9.1e11) |
| Peak unspent diamonds | 123 (117-128) | 1,716 (1,635-2,152) | 6,196 (5,692-7,950) | 16,241 (14,688-18,325) | 30,032 (27,096-32,474) | 30,177 (27,096-40,832) | 65,031 (57,234-70,613) |

Run facts: first Waralaba day 5 (4.2-5); Waralaba by d90 4 (3-5); longest run by d60 19 (17.8-20.2), by d90 36.8 (19.4-44); Rank 3/4/5/6 day 22 (21.5-24) / 41 (39.2-43.5) / 82 (76-85) [3/5 seeds] / not reached; time after Surabaya stand 6 (runs starting after d15) 98 (4-99)%; A3 worst margin (unspent - (next RR + 15k)) 49,031 (41,234-54,613); permanent diamonds spent by d60 15,500.

**Casual** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 10 | 35 (34-35) | 35 (34-35) | 68 (68-71) | 68 (68-71) |
| M | 1 | 2 | 2 | 4.5 (4.4-4.5) | 4.5 (4.4-4.5) | 7.8 (7.8-8.1) | 7.8 (7.8-8.1) |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 2.5e9 (1.2e9-2.5e9) | 6.0e9 (6.0e9-6.3e9) | 3.4e10 (3.3e10-3.4e10) | 1.6e11 (1.5e11-1.6e11) | 1.8e11 (1.8e11-1.8e11) | 3.1e11 (2.9e11-3.1e11) | 6.8e11 (6.8e11-7.0e11) |
| Peak unspent diamonds | 55 (49-59) | 2,692 (2,562-3,271) | 6,682 (6,600-11,145) | 25,934 (19,420-29,725) | 41,821 (38,040-43,564) | 44,641 (44,557-51,153) | 97,151 (72,554-98,925) |

Run facts: first Waralaba day 6 (6-6.5); Waralaba by d90 3; longest run by d60 23 (22.5-25.5), by d90 23 (22.5-25.5); Rank 3/4/5/6 day 24.5 (24-25) / 47 (47-50) / not reached / not reached; time after Surabaya stand 6 (runs starting after d15) 96 (94-96)%; A3 worst margin (unspent - (next RR + 15k)) 81,151 (56,554-82,925); permanent diamonds spent by d60 15,500.

**Idle** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 0 | 10 | 40 (38-40) | 40 (38-40) | 87 | 87 |
| M | 1 | 1 | 2 | 5 (4.8-5) | 5 (4.8-5) | 9.7 | 9.7 |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 1.2e6 | 1.2e10 | 3.1e10 | 3.7e10 (3.7e10-1.5e11) | 1.9e11 (1.8e11-1.9e11) | 2.1e11 (2.0e11-2.1e11) | 8.0e11 |
| Peak unspent diamonds | 8 (6-9) | 5,645 (5,620-5,780) | 9,648 (9,565-9,722) | 30,073 (25,622-30,226) | 30,312 (30,207-30,406) | 48,517 (48,424-48,595) | 51,344 (51,249-51,434) |

Run facts: first Waralaba day 8; Waralaba by d90 3; longest run by d60 30 (30-32), by d90 30 (30-32); Rank 3/4/5/6 day 28 (26-28) / 58 / not reached / not reached; time after Surabaya stand 6 (runs starting after d15) 93 (93-94)%; A3 worst margin (unspent - (next RR + 15k)) 35,344 (35,249-35,434); permanent diamonds spent by d60 15,500.

**Normal no-ads** (5 seeds)

| | d1 | d7 | d14 | d30 | d45 | d60 | d90 |
|---|---|---|---|---|---|---|---|
| Bintang | 0 | 10 | 10 | 36 | 62 | 62 | 108 |
| M | 1 | 2 | 2 | 4.6 | 7.2 | 7.2 | 11.8 |
| Resep Rahasia lvl | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Peak income/min | 9.2e7 (9.2e7-1.6e8) | 9.4e9 | 3.4e10 | 1.6e11 | 2.6e11 (2.5e11-2.6e11) | 2.8e11 | 9.0e11 |
| Peak unspent diamonds | 110 (109-113) | 1,680 (1,650-1,707) | 5,701 (5,670-5,751) | 19,078 (18,996-19,091) | 21,650 (21,574-21,667) | 34,636 (34,564-34,697) | 62,696 (62,680-62,793) |

Run facts: first Waralaba day 5; Waralaba by d90 4; longest run by d60 18, by d90 41 (41-42); Rank 3/4/5/6 day 23 / 37 / 78 (78-79) / not reached; time after Surabaya stand 6 (runs starting after d15) 99 (98-99)%; A3 worst margin (unspent - (next RR + 15k)) 46,696 (46,680-46,793); permanent diamonds spent by d60 15,500.

### 13.6 Revision 4 runs (measured, 5 seeds, 90 days, same assumptions as 13.1)

**Normal without ads, rule Q.** Bintang d30 / d60 / d90 = 51 (50-51) / 126 (124-126) / 198 (194-199), within 2% of Normal with 30% of ads (50 / 124 / 194). First Waralaba day 5, Rank 3 day 16.5, longest run 11.5 play-days by day 60, peak unspent 21,416 by day 90. Ads do not change the pace in a meaningful way. Passes A1-A7.

**Never buys Resep Rahasia, rule Q (E) vs with Resep Rahasia (Q), medians:**

| Player | M d90 E / Q | Bintang d90 E / Q | Peak unspent by d90 E (min-max) | Rank 5 day E / Q | A3 worst margin E (min-max) |
|---|---|---|---|---|---|
| Hardcore | 16.5 / 43.27 | 155 / 243 | 31,788 (31,157-37,401) | 64.1 / 45.2 | +15,788 (+15,157 to +21,401) |
| Normal | 13.4 / 33.23 | 124 / 194 | 25,163 (24,722-25,827) | 75 / 56 | +9,163 (+8,722 to +9,827) |
| Casual | 13.4 / 36.26 | 124 / 202 | 33,366 (33,082-35,874) | 85 / 51 | +17,366 (+17,082 to +19,874) |
| Idle | 14.5 / 30.30 | 135 / 176 | 28,166 (26,189-32,574) | 68 / 55 | +12,166 (+10,189 to +16,574) |
| Normal no ads | 13.4 / 33.88 | 124 / 198 | 27,113 (26,818-27,142) | 77.5 / 47 | +11,113 (+10,818 to +11,142) |

- Under the approved reset rule the hoarding surplus is **25k-37k by day 90**, not 51k-99k (D). Most of D's surplus came from rule R's long runs (fewer Surabaya rebuilds).
- The surplus still breaks A3 on every seed (by 9k-21k) and A4 (15,500 permanent spend), as expected for a player who skips the main sink.
- The cost to the player is clear and large: M at day 90 is 2.3-2.7x lower, Rank 5 comes 13-34 days later, Rank 6 is not reached.
- With rule Q, A2, A6 and A7 pass even for this player (D failed A2 for Idle and A6 under rule R).
, exploits, edge cases

### 14.1 Clock (decisions 4 and 17: offline money unchanged)
The offline money code stays exactly as today: `away = min(24 h, now - save.t)`. Only the Bintang credit of that money uses the guarded start `max(save.t, seenT)`.

**Forward-clock limitation (documented, accepted):**

| What a forward jump gives | Limit |
|---|---|
| Offline money | up to 24 h per jump at 40-80% of income. Example, Normal at day 60 (rule Q): 1.3e12 x 0.8 x 1,440 = 1.5e15 |
| Bintang from that money | the money counts toward Bintang (it looks like real time away). 1.5e15 is about 6.5% of `wl.earn` at that point (2.3e16, measured), about +2% Bintang per jump (cube root) |
| Mine Gudang | fills to cap (max 8,000 diamonds) |
| Daily reward and missions | one set per fake day |

- Only a server time check can stop forward jumps; the game has none.
- **Back-then-forward hole:** set the clock back, play, then set it to real time. The return pays up to 24 h of offline money for time the player was online. That **money is still paid** (decision 17). Its Bintang credit is limited by the guarded start to the real time since the last real-clock save (in the example about the 1 h played, which is then counted a second time as offline), never the faked 24 h.
- Not possible: repeated reopening (away time runs from `save.t`, saved on every save and on hide); background income offline (none); clock set back (claims blocked, offline 0, mine does not grow).

### 14.2 Diamond surplus
See 5.3 and 5.4. With Resep Rahasia, unspent stays under the next level's price + 15k in 19 of 20 runs under rule Q (one Idle seed is 25 over; rechecked in 02E, decision 26). Without Resep Rahasia, the surplus is 25k-37k by day 90 under rule Q; the answer is the "!" indicator and the "Diamond menganggur" line.

### 14.3 Other risks
| # | Risk | Severity | Handling |
|---|---|---|---|
| 1 | Double tap / lag on confirm | Medium | gain recomputed on confirm; button disabled while running; one save write |
| 2 | App closed during the reset | Low | single synchronous reset + one `writeSave()` |
| 3 | Offline welcome not collected at reset | Low | Waralaba disabled while the welcome panel is open |
| 4 | Diamonds spent in Surabaya feel lost | Medium (feel) | confirm screen lists it; Rank 4 keeps Surabaya open |
| 5 | Players reset too early or too late | Medium | "+25%" suggestion (4.6); Bintang per jam shown; first gate 10 |
| 6 | Achievement progress that depends on current state drops after reset | Low | claimed tiers stay claimed |
| 7 | `life.earned` (Misi) counts top-ups and ad money, `wl.earn` does not | Info | intended; Misi unchanged |
| 8 | Old saves start at 0 Bintang earnings (decision 15) and may feel they "lost" progress | Low | they keep everything else; a late Phase 01 save reaches the first Waralaba in about 0.7-1.1 play-days (15) |
| 9 | City 4 / 5 slots visible but closed | Medium (content) | "Butuh N Bintang", then "Segera Hadir" |
| 10 | Number size | Low | `fmt()` suffixes to 1e30 |
| 11 | Downgrade to an old build | Low | `wl` ignored; M = 1 until the new build loads |
| 12 | "!" indicator always lit for players who ignore Resep Rahasia | Low (feel) | intended nudge (decision 28) |

---

## 15. Save migration (decision 15)
```
if (!save.wl || typeof save.wl !== "object")
  save.wl = { stars: 0, n: 0, earn: 0, rr: 0, modal: 0, rank: 1, best: 0, runAt: Date.now() };
```
- `earn` starts at **0** for every old save. Historical earnings are not counted, because `life.earned` may include free test top-ups and ad money.
- Runs after the Misi block that builds `save.life` for very old saves. No field is renamed or changes meaning. M = 1 for old saves (identical income).
- **Time to the first Waralaba for an old save (projection from measured rates):** a save at the Phase 01 plateau (Surabaya maxed, about 1.1e10/min) adds 0.9e13-1.4e13 Bintang earnings per play-day (baseline A, days 30-60). It needs 1e13, so the first Waralaba comes after about **0.7 (Hardcore) to 1.1 (Casual) play-days**. A save not yet at Surabaya stand 6 follows normal pacing.
- Tests: Phase 00, Phase 01 day-7 and day-30 save fixtures. Expect no errors, identical income, `wl.earn` = 0 after load, "+0 Bintang" preview, and no re-seed on a second load.

---

## 16. Design review

| Check | Finding | Result |
|---|---|---|
| Formulas vs code | sections 2-6 checked against the code | consistent |
| Multiplier vs income ratio | ratio explained exactly (13.4) | OK |
| Top-ups and ad money | both flagged, excluded from `wl.earn` | OK (decisions 5, 16) |
| Old-save seed | 0 (decision 15) | OK; first Waralaba within about 1 play-day for late saves |
| Offline exploits | Bintang credit guarded; money unchanged | accepted limit (14.1) |
| Reset-now suggestion | per-hour trigger measured worse than +25% | Q1 |
| Inflation | M x43 at day 90 (Hardcore, rule Q) | acceptable; `fmt()` suffixes; Tukar priced in income |
| Dead end | baseline flat from day 14; removed with Waralaba | OK to day 90 |
| Grind | 60-100% of late runs after stand 6 under every rule | open: reset suggestion shortens runs; Target Waralaba deferred (decision 24) |
| Diamond surplus | bounded with Resep Rahasia; 25k-37k without it (rule Q) | indicator and "Diamond menganggur" (4.6) |
| Ads | no gate needs an ad; ad money excluded; Idle (no ads) reaches Rank 3 by day 20-21 (rule Q) | OK |

---

## 17. Implementation plan (after approval)

| Step | Content | Depends on |
|---|---|---|
| 02A Foundations | `save.wl` default and migration (earn 0); M hook in `price()` / `perMinFor()`; `wl.earn` in 4 places with the no-Bintang flag (top-ups, ad money) and the offline clock guard (Bintang credit only); Tukar price; `fmt()` suffixes; stale Surabaya comment (issue 5); `bot_sim.js` gets the Waralaba mode and 90-day sets | - |
| 02B Waralaba | gate, panel (placeholder star), Bintang per jam, +25% suggestion, confirm, reset (4.5), Surabaya unlock rule | 02A |
| 02C Diamond upgrades | Resep Rahasia, Modal Awal, "!" indicator, "Diamond menganggur" line, Surabaya-first hint, one-time Resep Rahasia pointer | 02B |
| 02D Ranks and achievements | ranks with gifts and shortcuts, locked City 4/5 slots with "Butuh N Bintang" then "Segera Hadir", achievement tiers | 02B |
| 02E Balance audit | 90-day runs, 5 types, 5 seeds, standard assumptions (13.1); acceptance check incl. the A3 25-diamond recheck (decision 26); update all docs | all |
| Later | City 4 / City 5 content (names and art), weekly goals | user input |

Every step: syntax check, banned-word grep = 0, bot run, browser test of the new panel, republish the preview, short report, one commit.

---

## 18. Acceptance criteria (rechecked with 5 seeds)

### 18.1 Measured targets
A criterion passes only if all 5 seeds pass for every player type. **Q is the approved design.** Q no-ads and E are the revision 4 runs. P, R and D show other player habits (revision 3).

| ID | Criterion | Target | Q (+25%, 4 types) | Q, Normal no ads | E (Q, no Resep Rahasia) | P (+50%) | R (per hour) | D (R, no Resep Rahasia) |
|---|---|---|---|---|---|---|---|---|
| A1 | First Waralaba | Hardcore day 2-5; Normal, Casual 3-8; Idle 7-14 | pass (2.3-2.4 / 4.2-5 / 6-6.5 / 8) | pass (5) | pass | pass | pass | pass |
| A2 | No dead end | peak income/min at d60 >= 20x baseline d14 | pass (min 92x) | pass (155x) | pass (min 24x, Idle) | pass | pass | **fail: Idle 17x** |
| A3 | Diamond surplus (decisions 13, 26) | unspent <= next Resep Rahasia cost + 15k, days 7-90 | **fail: 1 of 20 runs by 25** | pass | **fail: all seeds, +8.7k to +21.4k** | pass | pass | **fail: +35k to +83k** |
| A4 | Sinks used | >= 30k diamonds into permanent upgrades by d60 | pass (min 36,164) | pass (47,196) | **fail: 15,500** (by definition) | pass | pass | **fail: 15,500** |
| A5 | Ads optional | a no-ads player reaches Rank 3 by d30 | pass (Idle 20-21) | **pass (16.5)** | pass (Idle 20-21, no-ads Normal 16.5) | pass | **fail: Idle 31-34** | pass |
| A6 | Run length | every run <= 16 play-days through d60 | pass (max 12.6) | pass (max 11.5) | pass (max 15) | **fail: Hardcore 19.4-19.6** | **fail: up to 37** | **fail: up to 32** |
| A7 | Player gap | Hardcore / Idle Bintang at d60 <= 2.5x | pass (1.44, worst 1.66) | n/a | pass (1.16) | pass | **fail: 2.67** | pass |
| A8 | Tukar | proposed new wording (20.5): exactly 500e9 before the first Waralaba; after it, <= 1 diamond per hour of current income | not measurable by the bot: regression test A8 in 02A (20.6) | | | | | |
| A9 | Phase 01 unchanged before the first Waralaba | `3h` and `week` bot output identical to today | not measurable yet: test in 02A | | | | | |

**Remaining failures for the approved design (Q):**
- **A3:** 1 of 20 runs, by 25 diamonds (one Idle seed, day 45: 21,078 unspent, limit 21,053). Kept as is; rechecked in 02E (decision 26).
- **A8, A9:** not yet tested (need the 02A build).

**Failures for a player who never buys Resep Rahasia (E, approved rule):**
- **A3** on every seed (+8.7k to +21.4k) and **A4** (15,500). Both are expected for a player who skips the main diamond sink. A1, A2, A5, A6 and A7 pass.

**Failures under other habits (revision 3, for reference):** P fails A6 (Hardcore); R fails A5, A6, A7; D fails A2 (Idle), A3, A4, A6. These are why rule Q was approved.

**Projection, not measured:** nothing in this section is a projection; every pass or fail above is from the 5-seed bot runs, except A8 and A9.

### 18.2 Functional tests
- T1: Gate. Disabled before Surabaya stand 6, while the welcome panel is open, while a first gain is under 10, and while a later gain is under 1.
- T2: Reset matches table 4.5 field by field.
- T3: Double tap on confirm gives Bintang once.
- T4: Reload right after a Waralaba gives the same state.
- T5: Migration of 3 old save fixtures: `wl.earn` = 0, set once, not re-seeded.
- T6: M applies to sales, offline, background, ad money size, Misi money and top-up size; not to diamonds or the mine.
- T7: `wl.earn`:
  - + sales (also during ad boosts), + offline, + Misi, + background;
  - **+0 for ad money ("Uang Instan")** and **+0 for top-ups** (native and free test path);
  - +0 for SETOR, AMBIL, Tukar and city switch;
  - clock back 1 day -> play 1 h -> clock to real time: offline money paid as today; offline Bintang credit <= real time since the last real-clock save (about 1 h), not 24 h;
  - no event counted twice.
- T8: Resep Rahasia cost/effect per level; Modal Awal max 5 and its start bank.
- T9: Rank gifts once; Yogyakarta / Surabaya keep rules; City 4 / 5 show the padlock and "Butuh 30 / 100 Bintang", then "Segera Hadir"; they cannot be opened.
- T10: Surabaya cannot be bought while Yogyakarta is closed.
- T11: Tukar price = max(500e9, 60 x income/min).
- T12: No page errors at 390x844 and 360x640; Indonesian text fits.
- T13: Reset suggestion shows exactly when the rules in 4.1 are met and the gain is >= max(10, 25% of the Bintang owned).
- T14: "!" indicator: on when diamonds >= next Resep Rahasia, Modal Awal or Untung Offline cost and Surabaya Kecepatan and Promosi are maxed this run (or Surabaya is closed this run); off otherwise.
- T15: Bintang per jam = unrounded Bintang gained this run / hours since `runAt`; it changes nothing else.
- T16: "Diamond menganggur: N" = diamonds minus the remaining Surabaya rebuild cost this run, floored at 0.

---

## 19. Known issues and open items

- **Late-run stagnation (decision 34):** 60-100% of late runs are after Surabaya stand 6. Accepted for Phase 02; reassessed in 02E. Target Waralaba stays deferred.
- **Non-buying players (decision 32):** fail A3 and A4; documented behavioral risk (5.4).
- **A3 main strategy:** 1 of 20 runs over by 25 diamonds; rechecked in 02E (decision 26).
- **City 4 / City 5:** locked "Segera Hadir" placeholders until the user gives names and art (decision 35).
- **02A plan:** section 20, waiting for approval.

---

## 20. Phase 02A Foundation: implementation plan (for review; nothing implemented)

### 20.1 Goal and principle
02A adds the data and hooks the later steps need. **It changes nothing the player can see or feel.** No Waralaba button exists yet, so `wl.stars` stays 0 and M = 1 for every save. Phase 01 gameplay is therefore unchanged before (and, in 02A, without) any Waralaba.

### 20.2 In scope
| # | Change | Function / line (today) | What exactly |
|---|---|---|---|
| 1 | Save default + migration | right after the save load (124), next to the `city` / `unlocked` / `cities` defaults (125-128), so `save.wl` exists before any code can call `price()` and before any load-time `writeSave()` (for example `rollAdKind`, 894/907) | `if (!save.wl \|\| typeof save.wl !== "object") save.wl = { stars: 0, n: 0, earn: 0, rr: 0, modal: 0, rank: 1, best: 0, runAt: Date.now(), tip: 0 };` then clean each number (`+x \|\| 0`, not negative, not NaN; `rank` at least 1). Old saves: `earn` = 0 (decision 15). |
| 2 | Clock-guard reference | same place (after 124) | `let seenRef = +save.seenT \|\| 0;` captured before line 1118 moves `seenT` to now and before any load-time `writeSave()` (otherwise the guard would always give 0). Updated to `save.seenT` in the hide handler after `writeSave()`. |
| 3 | Multiplier | new `const wlMult = () => (1 + 0.10 * save.wl.stars) * Math.pow(1.05, save.wl.rr);` defined before `price` (133) | `price` (133): `x wlMult()` **inside** `Math.round`. `perMinFor` (709-713): `pr x wlMult()`. A grep for `BASE_PRICE` shows these are the only 2 places that build a price (everything else, incl. the price pill at 683, calls `price()`). With M = 1 both give identical numbers. |
| 4 | Bintang earnings counter | new `function wlAdd(v) { if (v > 0 && isFinite(v)) save.wl.earn += v; }` | called in exactly 4 places (rows 5-8). |
| 5 | Sales coins (incl. ad-boost sales, decision 27) | coin landing (434) | `if (k.v) { ...existing...; if (!k.ns) wlAdd(k.v); }` Sale coins from `sell` (354) have no flag, so Harga x2 / Ketukan x3 / Pembeli Ramai sales count. |
| 6 | "No Bintang" flag for instant money | `earn(n, x, y, ns)` (340): the value coin gets `ns: !!ns` | `giveAd` money (971): `earn(adReward(), W/2, H/2, true)`. `buyTopup` native (1042) and `FREE_IAP` (1043): `earn(topupAmount(t), W/2, H/2, true)`. |
| 7 | Background cities | `update` (387) | after the existing `d.earned` line: `wlAdd(v)`. |
| 8 | Offline (clock-guarded credit) | `checkAway` (516-520), `collectWelcome` (522-525) | `checkAway` also stores `welcome.star = Math.round(perMin()/60 x starAway x offlineRate())` with `starAway = min(OFFLINE_MAX, (now - max(save.t, seenRef))/1000)`, floored at 0. `collectWelcome` adds `wlAdd(welcome.star)`. **Money paid is unchanged** (decision 17). |
| 9 | Misi money | `giveReward` (1123) | `wlAdd(v)` next to the existing `save.life.earned += v`. |
| 10 | Helpers for later steps (no UI) | new | `wlTotal() = floor(10 x cbrt(save.wl.earn / 1e13))`; `wlGain() = max(0, wlTotal() - save.wl.stars)`; `wlSuggest(gain) = gain >= Math.max(10, 0.25 x save.wl.stars)` (the approved +25% rule, decision 22). Used only by tests in 02A; 02B reads them. |
| 11 | Tukar price | `DIA_RATE` (1298), `tfTap` (1310-1312), Bank panel (1354-1358) | `const diaRate = () => save.wl.n > 0 ? Math.max(500e9, 60 x perMin()) : 500e9;` replaces the constant. In `tfTap` it is computed once per tap (`const rate = diaRate()`) and used for both `n` and the deduction. **Gated on `wl.n > 0`** so Phase 01 Tukar is unchanged (20.5). |
| 12 | Number display | `fmt` (143-151) | add `[1e30,"No"],[1e27,"Oc"],[1e24,"Sp"]` before `Sx`. Values below 1e24 display exactly as today. |
| 13 | Stale comment (KNOWN_ISSUES issue 5) | `CITY_CFG` Surabaya (110) | comment says "unlock paid from the World Bank (Rp 10Jt)"; correct to "unlock = 400 diamonds (CITIES)". Comment only. |
| 14 | Bot | `tools/bot_sim.js` | export `wl` and the helpers so the 02E audit can read `wl.earn`; existing sets `3h`, `week` unchanged. |

**Not changed:** `life.earned`, Misi, achievements, daily rewards, offline money, mine, ads, transfers, unlock rules, UI. `wl.rr`, `wl.modal`, `wl.rank`, `wl.tip` are stored but unused until 02C/02D.

### 20.3 Out of scope (02B and later)
Waralaba button/panel/reset, Bintang per jam display, the +25% suggestion line (02B); Resep Rahasia, Modal Awal, "!" indicator, "Diamond menganggur", Resep Rahasia pointer (02C); ranks, City 4/5 slots, achievements (02D). Surabaya unlock rule change (needs Yogyakarta and Tambang) moves to 02B, because it only matters once a reset exists.

### 20.4 Save migration
- New field `save.wl` (9 numbers). No field renamed, removed or reinterpreted.
- Old saves: `earn` 0, `stars` 0, `rr` 0 -> M = 1 -> income identical.
- Bad data (string, NaN, negative, missing keys) is repaired field by field, not reset as a whole.
- Downgrade: an old build copies `wl` with `Object.assign` and writes it back untouched (verified pattern, line 124), so going back and forward loses nothing.

### 20.5 Decision needed inside 02A (one combined decision)
**Tukar gate + A8 wording.** At the Phase 01 plateau income is about 1.1e10/min, so `60 x perMin` = 6.6e11 > 500e9. An ungated formula would make Phase 01 Tukar about 30% dearer, which breaks "preserve Phase 01 before the first Waralaba". The plan gates the new price on `wl.n > 0`.
With the gate, a Phase 01 save still pays 500e9 per diamond, which is **less** than 1 hour of its income. So A8 as written ("<= 1 diamond per hour of current income") would fail by design before the first Waralaba. A8 must change with the gate:
> **A8 (new):** before the first Waralaba (`wl.n = 0`) the Tukar price is exactly 500e9, as today; after it (`wl.n > 0`), at most 1 diamond per hour of current income.

Approve both together (approving only one leaves a contradiction).

### 20.6 Tests (all before the commit)
| ID | Test | Pass condition |
|---|---|---|
| R0 | Syntax check (`node -e new Function(...)`), banned-word grep | no error; 0 hits |
| **A9** | Baseline capture **before** any edit: `node tools/bot_sim.js web/index.html 3h` and `week` -> `a9_before.txt`; same after -> `a9_after.txt` | files byte-identical (the bot is seeded; the ad hotfix used the same check) |
| **A8** | Node/Playwright: (a) `wl.n = 0`: rate = 500e9 at low and at plateau income (Phase 01 unchanged); (b) `wl.n = 1`, `wl.stars = 50`: rate = max(500e9, 60 x perMin()), Tukar gives `floor(money / rate)` and deducts `n x rate` with the same rate; (c) **when `wl.n > 0`**: never more than 1 diamond per hour of current income | all three hold |
| T5 | Migration: Phase 00 save, Phase 01 day-7 and day-30 saves (made with the bot), and a broken `wl` (string / NaN / missing keys) | loads, no page error, `wl.earn` = 0, income identical, second load does not re-seed |
| T6 | Set `wl.stars = 10`: `price()` and `perMinFor()` exactly x2.0; `rr = 1`: x1.05; diamonds and mine output unchanged | exact |
| T7a | `wl.earn` + sale (also during Harga x2, Ketukan x3, Pembeli Ramai) | += coin value once |
| T7b | ad money "Uang Instan", top-up via `FREE_IAP`, top-up via a mocked `nativePurchase` | `wl.earn` +0; `money` and `life.earned` still += as today |
| T7c | background city 60 s, Misi money, offline collect | += exact amounts |
| T7d | SETOR, AMBIL, Tukar, city switch | `wl.earn` +0 |
| T7e | clock back 1 day -> play 1 h -> clock to real time | offline money paid as today (up to 24 h); `wl.earn` offline credit <= the real time elapsed since the last real-clock save (about 1 h here), **not** 24 h |
| T7f | double counting: one sale coin, one background tick, one Misi claim, one offline collect | each counted once |
| T10 | `wlTotal`, `wlGain`, `wlSuggest`: e.g. earn 1e13 -> 10; stars 40, gain 10 -> true; stars 100, gain 24 -> false, 25 -> true | exact |
| T12 | Browser at 390x844 and 360x640: load, play 60 s, open every panel | 0 page errors; screen unchanged |
| T17 | `fmt(1e24)` = "1Sp", `fmt(1e21)` and below unchanged | exact |

### 20.7 Acceptance criteria for 02A
- A9: `3h` and `week` bot outputs identical to before 02A.
- A8 (new wording, 20.5): Tukar regression test passes.
- All tests in 20.6 pass; 0 page errors; 0 banned words.
- No visible change on a Phase 00 / 01 save (manual check of the main screen, Bank, Dunia, Misi).
- Top-up and "Uang Instan" add 0 to `wl.earn`; sales (incl. ad-boost sales), background, offline (guarded) and Misi money add to it.
- `wlSuggest` implements gain >= max(10, 25% of owned Bintang).
- `FREE_IAP` stays true (test build); release still needs it set to false.

### 20.9 Result (implemented 2026-12-11, commit bb6676c; docs in a separate commit)
| Test | Result |
|---|---|
| R0 syntax, banned words | pass; 0 hits in `web/index.html` and `tools/bot_sim.js` |
| A9 `3h` and `week` | **byte-identical** before and after (1,593 and 1,138 bytes); re-run after the last code fix, still identical |
| A8 (new wording) | pass: 500e9 at low and plateau income before the first Waralaba (plateau 60 x perMin = 5.9e11); after it rate = max(500e9, 60 x perMin) (3.5e12 at 50 Bintang), one rate for count and deduction, 7 diamonds from 7.3 x rate; floor 500e9 at low income |
| T5 migration | pass: Phase 00, Phase 01 day-7 and day-30 saves (made with the scratch bot) load, `wl.earn` = 0, income identical to the old build (price and every city's perMinFor), no re-seed on a second load; broken `wl` (string, NaN/negative, missing keys, array) repaired and kept after a save |
| T6 multiplier | pass: 10 Bintang = exactly x2.0, rr 1 = x1.05, M = 1 identical |
| T7a-f Bintang earnings | pass: sales and ad-boost sales counted (= `life.earned` change); "Uang Instan", `FREE_IAP` top-up and native top-up +0; background and Misi exact; offline = paid amount on a normal clock; Tukar, SETOR, AMBIL, city switch +0; clock back 1 day + 1 h play + real time: money 24 h as today, Bintang credit = 1 h; mixed minute counted exactly once |
| T10 helpers | pass: 1e13 -> 10, 8e13 -> 20, 1e16 -> 100; +25% rule boundaries (40/10 yes, 40/9 no, 100/24 no, 100/25 yes, first 9 no, 10 yes) |
| T12 browser | pass: 390x844 and 360x640, fresh save and day-30 save, 60 s of taps, Upgrade, Dunia, Misi, Transfer, Tambang, Gamepass, Settings: **0 page errors**; Bank still shows "Rp 500M = 1 Diamond" |
| T17 fmt | pass: 1Sp / 1Oc / 1No; values below 1e24 identical to the old build |

Bug found by T5 and fixed before the commit: `save.wl` as an array passed the `typeof` check, so its repaired fields were dropped by `JSON.stringify` on every save. The check now replaces arrays.

### 20.8 Rollback
- 02A code is one commit on the session branch; docs go in a separate commit, so `git revert <02A commit>` restores the old game file without undoing the docs.
- Saves stay compatible both ways (20.4), so a rollback after players load the 02A build loses nothing: the old build keeps `wl` untouched; M was 1 anyway.
- If a test fails, the change is not committed; the working file is restored with `git checkout -- web/index.html`.
- The preview artifact is republished only after all tests pass.

## 21. Phase 02B Waralaba button, panel, reset: implementation plan (approved decisions D1-D7; nothing implemented)

### 21.1 Scope
In: Waralaba button on the Dunia map, panel, Bintang per jam (info), +25% suggestion line, two-step confirm, reset (table 4.5), Surabaya unlock rule (Yogyakarta AND Tambang), backup save. Out: everything in 02C (Resep Rahasia, Modal Awal, "!" indicator, Diamond menganggur, pointer) and 02D (ranks, City 4/5 slots, achievement tiers). No formula changes: `wlTotal`, `wlGain`, `wlSuggest`, `wlMult` from 02A are used as they are.

### 21.2 Decisions (user, 2026-12-11)
| # | Decision |
|---|---|
| D1 | `unlocked` and `bank` after the reset are coded against `wl.rank` and `wl.modal` (rank 1 and modal 0 in 02B, so today: balikpapan + tambang, bank 0). 02C/02D plug in without touching the reset. |
| D2 | Until ranks (02D), every run re-unlocks Yogyakarta (Rp 3Jt bank) and Surabaya (400 diamonds). Temporary. The player must never be stuck (21.6). Simulations in section 13 assumed rank shortcuts, so they do not fully represent repeated-run progression before 02D. |
| D3 | Backup key `indo-lemon-save-prev`, written before the reset, holding the complete pre-reset save. Never read or restored by the game. |
| D4 | Red confirm button arms after 1 s (fill bar). Disarmed (back to step 1) when the app returns from the background. |
| D5 | `wl.best` = fastest run in real time, recorded only for runs that STARTED at a completed Waralaba (i.e. `wl.n >= 1` before this reset). The first run is never recorded (its `runAt` may be the 02A migration time). The panel shows "Run tercepat" only when `wl.best > 0`. |
| D6 | Button visible as soon as Surabaya is unlocked (or `wl.n > 0`), greyed with the reason while the gate is not met. |
| D7 | Bintang per jam is info only. Known limitation: on the first run of a migrated save, `runAt` = time 02A first loaded, so the first value is understated. |
| D8 | Mine stock: whole diamonds collected, fraction < 1 kept in stock (21.13). |

### 21.3 Button and gate
- Shown when `save.wl.n > 0 || save.unlocked.includes("surabaya")`. Placeholder art drawn in code (gold star + "WARALABA"), named as a placeholder in code, in the bottom-right corner of the map (open sea at scroll 0 on 390x844 and 360x640; the first top-left placement covered the Tambang island at 360x640 and was moved during implementation).
- `wlSurStand()` = `save.city === "surabaya" ? save.stand : ((save.cities.surabaya || {}).stand || 0)`.
- `wlCanReset()` = `wlSurStand() >= 5 && wlGain() >= (save.wl.n ? 1 : 10) && !welcome && !adPanel && !adPend && !mine`.
- Tapping the greyed button still opens the panel, which shows the reason.

### 21.4 Panel (`wlPanel`)
Opening closes `world` and clears `world.ask`. Drawn after `world` in `draw()` with `panelFrame`. Lines: Bintang owned; "+N Bintang"; multiplier now -> after; Bintang per jam = (10 x cbrt(earn / 1e13) - stars) / max(0.01, hours since runAt); green "Saatnya Waralaba!" when `wlCanReset() && wlSuggest()`; red reason when the gate is not met ("Butuh Surabaya Stand 6" / "Butuh +10 Bintang" / "+1 Bintang"); "Direset:" and "Tetap:" lists; "Run tercepat" (only when `wl.best > 0`); buttons WARALABA / Tutup. Step 2: "Yakin? Semua kota mulai dari awal.", red "Ya, Waralaba!" (armed after 1 s) and "Batal".

### 21.5 Reset classification of every save field (verified against all `save.*` uses in the code)
| Field | Class | After Waralaba |
|---|---|---|
| money, earned, served, stand, recipe, speed, promo, double | reset | 0 (`double` = in-run "x2 Harga Jual" coin upgrade, not a paid item) |
| cities | reset | `{}` (includes Surabaya diamond upgrades, decision 3) |
| city | reset | "balikpapan" |
| unlocked | reset | balikpapan + tambang (+ yogyakarta if rank >= 2, + surabaya if rank >= 4) |
| bank | reset | `wl.modal` amount (0 in 02B) |
| mine.sh, mine.lift, mine.wh | kept | |
| mine.stock | changed | whole diamonds collected (21.7), fraction < 1 kept; `mine.at` = now |
| diamonds | changed | + collected stock + diamonds still flying |
| wl.stars / n / best / runAt | changed | += gain / += 1 / D5 / now |
| wl.earn, rr, modal, rank, tip | kept | |
| offline | kept | permanent diamond upgrade |
| boost, noAds | kept | paid/ad items |
| life, mis, daily, ach | kept | missions use `life` counters; achievement tiers only go up, so no tier is claimed twice ("city" value drops, claimed tiers stay) |
| mute, hint, adT, adKind, adKindV | kept | |
| t, seenT | changed | set by the one `writeSave()` |
| unknown keys from old saves | kept | untouched |

### 21.6 Interactions and "never stuck" check
- Mine: levels kept; stays open (tambang stays unlocked, `mineOpen()` true); keeps producing diamonds and is upgraded from the bank.
- Yogyakarta re-unlock: Rp 3Jt bank, filled from Balikpapan money via SETOR. Balikpapan income has no cap and now has the multiplier M > 1, so it is always reachable. Surabaya: 400 diamonds from the mine (kept) and rich buyers (every city). Diamonds are never reset, so a player who saved diamonds can re-unlock at once.
- Bank 0 cannot strand: nothing in Balikpapan needs the bank.
- Background city loop iterates `save.cities` (empty after reset): safe. Tambang has no `cities` entry (never had one).
- Offline: blocked while the welcome panel is open, so offline money cannot be collected after the reset.
- Ads: blocked while `adPanel` or `adPend` exists; "Uang Instan" is computed when granted (from current perMin), so a late grant can't pay old-run money.
- `diaRate` (Tukar gate) becomes active after the first Waralaba (A8, 02A).
- Surabaya unlock rule: special case in `prevOpen` and the map message: needs Yogyakarta AND Tambang. Before the first Waralaba this is identical (Tambang already needs Yogyakarta); A9 byte-identity proves it.

### 21.7 `doWaralaba()` order (synchronous, one save write)
1. `if (busy || !wlCanReset()) return;` set `busy`.
2. Backup: `localStorage.setItem("indo-lemon-save-prev", JSON.stringify(save))` of the in-memory save before any change. If it throws, abort the reset, toast "Gagal menyimpan cadangan", nothing changed. Skipped (and reset aborted) if `noSave`.
3. Settle coins once: for each coin with `!done`: if `v`, add to money and earned, `lifeAdd("earned", v)`, `wlAdd(v)` unless `ns`; mark done; then `coins = []`. Same code as the landing path at line 445.
4. Settle flying diamonds once: add `f.v ?? 1` for every entry (also staggered ones with t < 0); then `diaFly = []`. No `writeSave` here.
5. Mine once: `mineTick()`; n = floor(stock); stock -= n; diamonds += n; `lifeAdd("mineDia", n)`. No animation, no `diaFly`, no save.
6. gain = `wlGain()` (after 3-5). If gain < gate, restore nothing needed (3-5 only moved earned items into the save) and return.
7. wl: best (D5), stars += gain, n += 1, runAt = now.
8. Reset fields per 21.5 directly (NOT through `switchCity`, which parks fields and saves mid-reset); update `CC`, `STANDS`, `ASP`.
9. Clear screen state (customers, brew, coins, floats, bubbles, stars, spawnT, fever); `layout()`; close panels; toast.
10. One `writeSave()` (to `indo-lemon-save`, a different key, so the backup is never overwritten by it).
A failed main write (storage error) leaves the old save on disk and the backup intact; on reload the player is back before the reset with nothing lost. Crash safety (approved 2026-12-11): `saveLock` turns every save path off from step 1 to just before step 10; any error or a failed main write runs `wlFail()` (saving off until reload, message "Waralaba gagal. Memuat ulang...", reload from the untouched save on disk). Saving is back on only after the reset and its one successful write.

### 21.8 Protection
Two steps + 1 s arming (D4) + disarm on resume + `busy` flag + gate and gain rechecked inside `doWaralaba`. No reset path outside the confirm button.

### 21.9 Edge cases and exploits
| Risk | Handling |
|---|---|
| Double tap / double reset | `busy` + recheck |
| Coins or diamonds in flight lost or counted twice | settled once in 3-4, arrays emptied |
| Mine stock lost or counted twice | one `mineTick` + one collect, fraction kept |
| Offline money counted after reset | blocked while welcome open |
| Ad reward after reset | blocked while ad panel / pending ad |
| Clock moved back | Bintang per jam hours clamped; `best` only when > 0; `wlAdd` adds only positive |
| Surabaya bought without Yogyakarta | new rule |
| Paid items lost | none in reset fields |
| Pending two-tap city buy | `world.ask` cleared |
| Backup overwritten by reset | different key; backup written first |
| Settings "reset progress" (line 1456) | unchanged; it does not touch the backup |

### 21.10 Files and functions (`web/index.html` only; `tools/bot_sim.js` one export line only if tests need it)
| Function | Change |
|---|---|
| `wlSurStand`, `wlCanReset`, `doWaralaba`, `wlPanel` state, `openWl`, `wlTap`, `drawWl` | new |
| `drawWorld` + world pointerup | button draw and hit |
| `prevOpen` / world tap message | Surabaya rule |
| pointerdown routing (~471) | `if (wlPanel)` early; `!wlPanel` in misIcon/adIcon guards |
| `draw()` (~1603) | draw `wlPanel` after world |
| visibilitychange (539) | disarm confirm |

### 21.11 Tests
- New headless `test02b.js` (scratch harness like 02A):
  - Gate fixture (Surabaya stand 6, enough `earn`): full before/after save diff; every top-level key and every `wl` key must match 21.5; any key not classified fails.
  - `writeSave` call count during the reset = 1; backup key holds the exact pre-reset JSON and differs from the new save.
  - Backup write throws -> nothing changed.
  - Coins (with and without `ns`), staggered `diaFly`, mine stock: each counted exactly once; fraction kept.
  - Double tap -> gain once. Reload after reset -> save intact.
  - Gate: n=0 gain 9 blocked; stand 4 blocked; welcome / adPanel / adPend / mine open blocked; n>0 gain 1 allowed.
  - `best`: not set on the first reset; set on the second; panel hides it at 0.
  - Surabaya rule; re-unlock Yogyakarta and Surabaya after reset (no stuck state).
  - After reset: price uses M; `diaRate` active; garbage `wl` -> no crash.
- Regression: all 49 `test02a.js` tests; A9 `bot_sim` 3h and week byte-identical; Phase 01 day-7/day-30 fixtures load unchanged.
- Browser (Playwright, 390x844 and 360x640): open panel, confirm, play 60 s after reset, 0 page errors; Indonesian text fits; button does not overlap title, bank pill or close button.
- Syntax check; banned-word grep.

### 21.12 Acceptance criteria
1. Button visibility and gate exactly as 21.3.
2. Panel shows every line in 21.4; green line follows `wlSuggest`; "Run tercepat" hidden until valid.
3. Reset matches 21.5; diff test has 0 unclassified keys.
4. No loss of diamonds, mine progress, paid items or settled coins; each settled exactly once.
5. Backup holds the full pre-reset save, is never overwritten by the reset write, never read by the game.
6. One save write; no double reset.
7. Player can always re-unlock Yogyakarta and Surabaya.
8. All 02A tests pass; A9 byte-identical; 0 page errors at both sizes.
9. No 02C/02D features.

### 21.13 D8 (approved 2026-12-11): fractional mine stock
Table 4.5 said mine stock "then 0". Collect takes whole diamonds only, so the reset adds floor(stock) to diamonds and keeps the fraction (< 1) in `mine.stock`; nothing is discarded. The fraction is not counted twice: it was never added to diamonds, and the next collect takes it only once it grows into a whole diamond. `mine.at` = now, so production continues normally from the reset moment. Section 21 is approved for implementation (D1-D8).

### 21.14 Result (implemented 2026-12-11, commit 18a5183; final audit approved)
- Files: `web/index.html` only (`tools/bot_sim.js` unchanged).
- Headless `test02b.js`: 100 passed, 0 failed. Covers gate G1-G14, every save field R4 (0 unclassified; unknown old key kept), one main write + backup first R1-R3, ns coin excluded R6, double call R9, M / price / A8 after reset R10-R12, mine production and fraction R13, reload R14-R16, backup failure and main-write failure B1-B5, fastest run and multiple resets D1-D9 (incl. rank/modal hooks and clock behind `runAt`), panel flow U1-U11 (arming 999 ms ignored, triple tap = one reset, disarm on resume), Surabaya rule and re-unlock S1-S8, welcome O1-O2, garbage `wl` M1, static X1-X3.
- Mutation check: 10 deliberate breakages (fraction discarded, no backup, ns coin counted, no arming, no disarm, old Surabaya rule, diaFly not cleared, first run recorded, pending ad not gated, cities kept) each made tests fail.
- 02A regression `test02a.js`: 49 passed. A9 `bot_sim` 3h (1,593 bytes) and week (1,138 bytes) byte-identical.
- Browser 390x844 and 360x640 (day-30 save, gain 22): button opens panel, confirm before 1 s ignored, reset done, backup present, 60 s play + every panel opened, reload keeps state: 0 page errors. Indonesian text fits at 360 wide.
- Syntax check OK; banned-word grep 0.
- Layout fix during implementation: button moved to the bottom-right of the map (21.3).
- Known limits: the map button is a fixed overlay, so a scrolled island can pass under it (city nodes stay tappable outside it); the D2 temporary re-unlock each run; the D7 first-run Bintang per jam baseline.

### 21.15 Audit round 1 (2026-12-11): approved changes 1-5, crash safety, button on top
- Approved: bottom-right map button, "Saran: tunggu sampai +N Bintang" hint, extra gate reasons, Tutup/outside tap back to the map, bank after reset from the Modal Awal table (`WL_MODAL`).
- Crash safety added (21.7, KNOWN_ISSUES 13). `writeSave()` now returns true/false (callers unchanged).
- Map button drawn last in `drawWorld` (above islands and messages); hit area fixed to the panel, correct at any scroll.
- Tests: `test02b.js` 129 passed (100 earlier + F0-F7 failure injection at 19 points inside the reset, mid-reset save calls blocked, success writes once, autosave resumes, backup failure keeps saving on + U12-U13 scrolled-map button + X4). 17 deliberate breakages all caught. 02A 49 passed. A9 3h/week byte-identical. Browser 390x844 and 360x640: scrolled map with a message, button tap, reset, 60 s play, every panel, reload: 0 page errors.

### 21.16 Audit round 2 (2026-12-11): map messages above the button
- `worldMsgBox()`: when the Waralaba button shows, the map message pill sits 14 px above the button and shrinks its font to fit the map width; without the button it stays at the old place and size (pre-Surabaya players see no change). Button drawing order and hit area unchanged.
- Tests: `test02b.js` 131 passed (+U14 above the button, +U15 old place without the button). Browser `t_msg.js`: 4 messages (short to very long) x 3 scroll positions x 390x844 and 360x640 = 24 cases: all above the button, inside the map, text fits; 0 page errors. Full browser test 0 errors; 02A 49 passed; A9 3h/week byte-identical.


## 22. Phase 02C diamond upgrades: implementation plan (decisions D1-D10 approved 2026-12-11; nothing implemented)

### 22.1 Scope
In: Resep Rahasia and Modal Awal purchases, "Permanen" tab in the Waralaba panel (also shows Untung Offline), "!" indicator, "Diamond menganggur" pill, Surabaya-first hint line, one-time Resep Rahasia pointer, "Tetap:" text. Out: 02D (ranks, rank gifts and shortcuts, City 4/5 slots, achievement tiers), 02E (rebalance, Target Waralaba). No new formulas, costs or limits.

Already in place from 02A/02B (no change): `wl.rr`, `wl.modal`, `wl.tip` in the save, repaired on load and kept by Waralaba; `wlMult()` = (1 + 0.1 x stars) x 1.05^rr; reset bank = `WL_MODAL[min(5, modal)]`.

### 22.2 Decisions
| # | Decision |
|---|---|
| D1 | New "Permanen" tab in the Waralaba panel with Resep Rahasia, Modal Awal and Untung Offline. Untung Offline also stays in the Upgrade panel (same upgrade, two places). |
| D2 | Permanent upgrades are available when `wlShow()` is true (Surabaya unlocked or a Waralaba done). |
| D3 | No indicator before Surabaya on the first run (Phase 01 behavior kept: still no Untung Offline badge on the Upgrade tab). |
| D4 | "!" gate (option B): Surabaya not open -> diamonds must cover the 400 Surabaya unlock (see 22.9 R1 for the exact reading); Surabaya open -> Surabaya Kecepatan 16 and Promosi 21 in this run. In both cases an affordable, not-maxed permanent upgrade must exist. Buying never changes or bypasses the Surabaya unlock rules. |
| D5 | Diamond menganggur = max(0, diamonds - Surabaya rebuild still needed): 400 if Surabaya is locked, plus remaining Kecepatan to 16, Promosi to 21 and Surabaya Resep to Lv 25. |
| D6 | "Diamond menganggur" shown as a pill in the Upgrade panel header, only when `wlShow()`. |
| D7 | Permanen tab shows "Tips: maksimalkan Kecepatan & Promosi Surabaya dulu" while the Surabaya gate (D4) is closed. Never blocks buying. |
| D8 | One tap buys one level, like the Upgrade panel; affordability and max are checked again inside the buy function before diamonds are subtracted. |
| D9 | One-time pointer exactly as 22.6; waits for welcome, ad panel and mine screen; never buys anything. |
| D10 | Waralaba panel "Tetap:" line mentions permanent upgrades. |

### 22.3 Costs and formulas (rechecked against 5.2 by computing them, 2026-12-11)
| Item | Formula in code | Check |
|---|---|---|
| Resep Rahasia next level | `round(1000 x 1.35^rr)` (rr = levels owned; = design `1.35^(level-1)`) | L1 1,000; L5 3,322 (total 9,955, x1.28); L10 14,894 (total 54,590, x1.63); L15 66,784; L20 299,462 (total 1,152,211, x2.65): all match 5.2 |
| Resep Rahasia effect | x1.05 per level inside `wlMult()` (already, 02A) | immediate, all cities incl. background |
| Modal Awal next level | `500 x 2^modal`, max 5 | 500 / 1,000 / 2,000 / 4,000 / 8,000 = 15,500: match |
| Modal Awal effect | bank after each Waralaba = 1Jt / 3Jt / 10Jt / 30Jt / 100Jt (`WL_MODAL`, already, 02B) | current bank unchanged when bought |
| Untung Offline | existing `UPG.offline` (50 x 2^lvl, max 8) | total 12,750: match |
| Surabaya rebuild (D5) | sum of `round(base x grow^lvl)` over the missing levels with `CITY_CFG.surabaya.dia` (Kecepatan 16 x 1.22^n, Promosi 12 x 1.22^n, Resep 10 x 1.25^n) | from zero: 400 + 1,680 + 3,497 + 10,549 = 16,126 (design "about 16k") |

### 22.4 Diamond reserve (D5) in detail
- Surabaya data for this run: `save.city === "surabaya"` -> `save.speed/promo/recipe`; else `save.cities.surabaya` (missing -> all 0). Costs always use the Surabaya table, whatever city is being played.
- Locked: need = 400 + Kecepatan 0->16 + Promosi 0->21 + Resep 0->25 = 16,126.
- Partly rebuilt, e.g. Kecepatan 10, Promosi 15, Resep 20: need = 10,813 (only missing levels counted).
- Fully rebuilt or above target (Kecepatan 16, Promosi 21, Resep >= 25): need = 0.
- Shown value = max(0, floor(diamonds) - need). Never negative. Information only.

### 22.5 "!" indicator (D3, D4)
`wlDot()` is true only when all hold:
1. `wlShow()`.
2. Surabaya gate: locked -> diamonds cover the 400 unlock (22.9 R1); open -> Kecepatan 16 and Promosi 21 this run.
3. At least one of Resep Rahasia / Modal Awal (< 5) / Untung Offline (< 8) is affordable under the same reading.
Drawn: red "!" on the Waralaba map button, the Dunia tab (same style as the Upgrade tab badge), the "Permanen" tab, and each affordable Permanen row (row badge follows plain affordability). Upgrade-tab badge unchanged.

### 22.6 One-time pointer (D9)
- Box in the welcome style: title "Resep Rahasia", text "Diamond untuk penghasilan permanen x1,05 per level.", OK button.
- Due when `wl.n >= 1 && !wl.tip`: after the first successful Waralaba (after its save write), or at game start for saves already past it.
- Opens only when no welcome, ad panel, mine screen or other panel is open; checked each frame, so it waits.
- OK: `wl.tip = 1`, one `writeSave()`, box closes. Never shown again. Buys nothing; no shortcut button.

### 22.7 UI
- Waralaba panel: tab row "Waralaba" | "Permanen" under the header; height ~890 (fits 360x640 above the bottom bar). Tab "Waralaba" = 02B content; "Tetap:" second line becomes "Upgrade permanen, boost, misi, pencapaian" (D10).
- Permanen tab: "Diamond kamu: N"; three rows in the Upgrade-row style (placeholder icon drawn in code where no art exists, named as placeholder; Untung Offline uses its existing icon): name + Lv, effect line, buy button (diamond price; green affordable, red not, brown MAX).
  - Resep Rahasia: "Penghasilan x1,05 per level (sekarang xN)".
  - Modal Awal: "Bank awal setelah Waralaba: Rp A > Rp B" (MAX at 5).
  - Untung Offline: existing description.
  - D7 tip line under the rows while the gate is closed.
- Upgrade panel: pill "Diamond menganggur: N" in the header right of the title, only when `wlShow()`; panel height unchanged.

### 22.8 Persistence, reset, save
- Kept by Waralaba: `wl.rr`, `wl.modal`, `wl.tip`, `offline` (02B field table; R4 test keeps guarding it).
- No new save fields, no migration. Levels read with `Math.floor`; `modal > 5` = MAX.
- Buy = check `wlShow()`, not max, cost, diamonds >= cost -> subtract, level + 1, one `writeSave()`. Synchronous; cannot run during a reset (panel closed, reset synchronous, save lock untouched).

### 22.9 Remaining points
- R1 (approved 2026-12-11: reserve reading): while Surabaya is locked, an upgrade counts as affordable for the "!" indicator only if diamonds >= 400 + that upgrade's cost, so the 400 Surabaya unlock is still affordable after buying. While Surabaya is open, the Kecepatan 16 / Promosi 21 gate applies (no reserve). Purchases themselves only need diamonds >= cost (D8); the reserve is for the indicator only.
- R2 (info): the indicator gate (D4) and the menganggur reserve (D5) differ on purpose: with Surabaya open and Kecepatan/Promosi maxed, "!" can light while Surabaya Resep is still below Lv 25 and menganggur shows less than the diamonds owned.
- R3 (info): known issue 12 / decision 28: players who never buy Resep Rahasia keep the "!" lit; accepted.

### 22.10 Functions (all in `web/index.html`; `tools/bot_sim.js` unchanged)
| Function | Change |
|---|---|
| `rrCost`, `modalCost`, `permCost(k)`, `permMax(k)`, `wlBuyPerm(k)`, `sbyData`, `sbyNeed`, `wlSbyGate`, `wlDot`, `diaIdle` | new |
| `tipPanel`, `wlTipDue`, `drawTip`, `tipTap` | new (pointer) |
| `wlBox`, `drawWl`, `wlTap` | tab row, Permanen page, row taps, "Tetap:" text |
| `drawWlBtn`, `drawBar` | "!" badge (Waralaba button, Dunia tab) |
| `drawShop` | menganggur pill |
| `update` / `draw` / pointerdown routing | pointer check, draw, input |

### 22.11 Tests
- Costs: every value in 22.3 (RR L1-L20 sampled, Modal 1-5, Offline); `permCost` equals the table.
- Buy: exact subtraction, level +1, one save write; too few diamonds / MAX / `!wlShow()` -> no change and no write; triple tap buys at most what is affordable; reload keeps levels.
- Effect: price and `perMinFor` x1.05 per RR level; reset with Modal 0-5 -> bank 0 / 1Jt / 3Jt / 10Jt / 30Jt / 100Jt; buying Modal leaves the current bank unchanged.
- Reset: RR, Modal, tip, offline kept (02B R4 classification still passes).
- Indicator truth table: first run before Surabaya -> off (also with 10k diamonds); Surabaya locked after reset with 399 / 400 / 400+cost-1 / 400+cost diamonds (R1 reading); Surabaya open with Kecepatan 15 or Promosi 20 -> off; 16/21 and affordable -> on; each upgrade alone; all maxed except RR not affordable -> off.
- Menganggur: locked (diamonds - 16,126), partial example (10,813), complete (0 need), above target, never negative, hidden before Surabaya, correct while playing another city.
- Pointer: after the first reset only; waits for welcome / ad / mine; OK sets tip and writes once; not after the second reset or reload; at start for an `n >= 1, tip 0` save; never changes diamonds or levels.
- Regression: 02B 131, 02A 49, A9 3h/week byte-identical, 02B failure-injection tests.
- Browser 390x844 and 360x640: tabs, rows, tip line, pill and pointer fit; buy flow; reset with Modal Awal; 60 s play and every panel; 0 page errors. Syntax check; banned-word grep.

### 22.12 Acceptance criteria
1. Costs, limits and effects exactly as 22.3.
2. Permanent levels survive Waralaba and reload; no diamond loss or double charge.
3. Indicator follows 22.5; nothing new is visible before Surabaya on the first run.
4. Menganggur equals 22.4 and is never negative.
5. Pointer shows exactly once and never buys.
6. All 02A/02B tests pass; A9 byte-identical; 0 page errors at both sizes.
7. No 02D/02E features.

### 22.13 Result (implemented 2026-12-11, uncommitted, waiting for user audit)
- File: `web/index.html` only (`tools/bot_sim.js` unchanged).
- New headless `test02c.js`: 58 passed. Covers costs (RR rr 0-19 and the 5.2 table, Modal, Offline, fractional rr), purchases (exact deduction, one write, short by 1, triple tap, Modal stops at 5, current bank unchanged, Offline from Permanen, refused before Surabaya, damaged rr), effects (price and background city x1.05^n, reset bank per Modal 0-5), persistence (reset keeps rr/modal/offline, reload, damaged values repaired), indicator (first run hidden; locked reserve 1399/1400, 899/900, 449/450; gate 15/21, 16/20; open no reserve 1000/999; parked or current Surabaya; first run with Surabaya maxed), Diamond menganggur (16,126; never negative; partial 10,813 in and out of Surabaya; complete/above target; unlocked never entered), pointer (not before; after the first reset; outside tap ignored; OK sets tip with one write and buys nothing; not again, not after the second reset, not after reload; at start for n>=1 tip 0; waits for welcome, ad panel, mine, Waralaba panel), tabs and taps, static text checks.
- Mutation check: 11 deliberate breakages; 10 caught. Not caught: removing `!welcome` from `wlTipDue` (no effect, because `update()` already stops while the welcome box is open).
- Regression: 02B 131 passed, 02A 49 passed, A9 3h/week byte-identical.
- Browser 390x844 and 360x640: pointer shown and closed, Permanen tab, tip line, buy RR (30,000 -> 29,000), Upgrade pill, 60 s play, every panel, reload keeps rr 1 / tip 1: 0 page errors.
- Fixed during testing: "Diamond kamu" overlapped the tab row (rows moved down 22 px); an extra pointer line "Beli di Waralaba > Permanen" not in 22.6 was removed.
- Icons: Resep Rahasia = existing recipe icon + code-drawn star, Modal Awal = existing bank icon + "Rp" (named placeholders).
- Resolved in 22.14: Resep Rahasia and Modal Awal purchases now count toward the "Beli upgrade" mission (same counter as Untung Offline).

### 22.14 Review round (2026-12-11, Haiku session): mission counter and number format
- Each successful Resep Rahasia, Modal Awal or Untung Offline purchase adds 1 to `life.ups` (the "Beli upgrade" mission) once. Failed, unaffordable or MAX purchases add 0.
- Decimal commas on the Waralaba and Permanen tabs: multiplier "x3,53", Bintang per jam "0,9", Resep line "x1,05". Phase 01 number text (for example the fever timer) is unchanged.
- Pointer: the `!welcome` check in `wlTipDue` is kept (one term, no extra code). Redundant with the game loop, documented in 22.13.
- Tests: `test02c.js` 63 passed (58 + mission counts, failed buys 0, MAX 0, decimal format). 02B 131, 02A 49 passed, A9 3h/week byte-identical. Browser 390x844 and 360x640: 0 page errors; Waralaba tab screenshot checked.


## 23. Phase 02D ranks, City 4/5 slots, rank UI: status (2026-12-11)

Status by work package (uncommitted):
- 02D-1 Rank core: APPROVED
- 02D-2 City unlock: APPROVED
- 02D-3 Rank UI and tablet layout hotfix: APPROVED
- 02D-4 Achievements: APPROVED
- 02D-5 Documentation: NOT STARTED
- 02D interim documentation (02D-1 to 02D-3): DONE

### 23.1 Results
- 02D-1 rank core (`RANKS`, `rankOf()`, `rankGifts()`, gifts paid once per rank, load repair): 30 tests passed.
- 02D-2 City 4/5 slots ("Butuh N Bintang", then "Segera Hadir"; Surabaya rule unchanged): 26 tests passed.
- 02D-3 rank UI (badge, rank-up popup, Waralaba panel 974 design px): 25 tests passed.
- Tablet layout hotfix (`wlBox()` scale `k`, `wlToDesign()` for taps, transform inside `drawWl()` save/restore): 35 tests passed. Phones unchanged (k = 1).
- Final verification: reset test on a dedicated fixture at 768x1024, 800x1040 and 360x640 passed with 0 page errors; YAKIN? panel identical on phones.
- Regression: 02A 49, 02B 134, 02C 63 passed. A9 `3h` and `week` byte-identical.

### 23.2 Approved planning decisions
The user approved Phase 02D planning on 2026-12-11 (message at 09:59, "PHASE 02D — PLANNING ONLY"). Decisions C1-C9 below are copied exactly from that message:

```
APPROVED DECISIONS

1. Rank gifts

- Gifts are granted automatically when Rank increases.
- No claim button.
- Rank changes and gifts must be part of the same safe Waralaba reset transaction.
- One successful save write.

2. Skipped Ranks

- If one reset crosses multiple Rank thresholds, grant every skipped Rank gift.
- Example: moving from 9 to 35 Bintang grants Rank 2 and Rank 3 gifts, totaling 150 diamonds.
- Never grant the same gift twice.

3. Old-save migration

- Derive Rank from existing Bintang.
- Grant missing Rank gifts exactly once.
- Migration must be reload-safe and crash-safe.
- Do not reopen cities in the middle of an active run.
- Permanent city unlock shortcuts apply at the next Waralaba reset.

4. Rank display

- Dunia map: small Rank badge and title.
- Waralaba panel: current Rank, title, current Bintang, and next Rank target.

5. Rank-up feedback

- Show a dedicated Rank-up popup after a successful reset.
- If multiple Ranks are gained, show the highest achieved Rank and total gifts received.
- After closing the popup, the Resep Rahasia pointer may appear if eligible.
- Define safe persistence and popup ordering.

6. Rank 6 visual reward

- Gold frame around the Rank title.
- No player-name system.
- Use a code-drawn placeholder visual until profile features exist.

7. Rank titles

- Rank 1: Pedagang Kaki Lima
- Rank 2: Juragan Lemon
- Rank 3: Pengusaha
- Rank 4: Bos Waralaba
- Rank 5: Konglomerat
- Rank 6: Sultan Lemon
- Titles remain provisional.

8. Achievements

- Add the Waralaba category.
- Tiers: 1, 3, 5, 10, 20 Waralaba.
- Rewards: 5, 10, 15, 25, 40 diamonds.
- Include the previously approved extra tiers from PHASE_02_DESIGN.md section 10.4.
- Fix achievement layout for mobile.

9. City 4 and City 5

- City 4 requirement: "Butuh 30 Bintang".
- City 5 requirement: "Butuh 100 Bintang".
- Show requirements even before the first Waralaba.
- Once requirements are met, show "Segera Hadir".
- Both cities remain locked and unopenable.
- Do not invent city names, themes, or content.
```

Six additional open points: UNRECOVERED. The user confirmed in the 02D-1 implementation message (10:06) that "all six previously open points" are approved. Their answers are not in the project documents or the recorded messages, so they are not reproduced or reconstructed here. Add them from the user's record if needed.
