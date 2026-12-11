# Indo Lemon: known issues (end of Phase 01, 2026-12-11)

Phase 01 verdict: APPROVED WITH ISSUES. Evidence for each item: `BALANCE_AUDIT.md` section 9. Line numbers are for `web/index.html` at commit `8b18e28`; they move when code changes.

Severity: **High** = breaks a stated rule or blocks release. **Medium** = economy or fairness problem that grows with play time. **Low** = polish.

## Open issues

### 1. Diamond surplus (High, economy)
- The mine makes 96-99.6% of all diamonds. Its output rises to its cap (10.5/min) and stays there.
- Measured (30-day runs, new balance): unspent diamonds 9k-17k at day 30 and growing about 520-620 a day after day 7. Old balance: 24k-141k at day 30.
- Only diamond sinks: Untung Offline (12,750, one-time, max 8 levels), Surabaya unlock (400, one-time), Surabaya Resep (open-ended: cost 10 x 1.25^level, about 5 days of diamond income per level by level 36-38), Surabaya speed and promo (capped).
- The sim does not buy diamonds from Tukar (bots never use it). See issue 6.
- Fix in Phase 02 (decision needed): add a diamond sink that scales with the surplus, or slow the mine near its cap, or prestige (recommended in the audit, not started).

### 2. Forward clock exploit (High, fairness; Medium for single-player)
- Code: `checkAway` (line 516) uses `Date.now()` and `save.t`. Offline money is capped at 24 h, but each fake day gives a fresh 24 h.
- Moving the clock forward 1 day gives: 24 h of offline money at 40-80% rate, a full mine Gudang (`mineTick`, line 1767), a new daily reward and new missions (`claimDaily` line 1116, `misRoll` line 1131).
- Test result (vm, `Date` controlled): +3 days -> 576 min of income and daily claim allowed; +4 days -> claim allowed again.
- Partly guarded: moving the clock BACK is blocked (`save.seenT`, `clockBack`; daily claims refused, offline 0, mine does not grow). Forward moves are not guarded.
- Fix: server time for daily rewards and offline claims (only option that stops it), or cap offline time per real-day.

### 3. Ad reward without success callback: FIXED (ad hotfix, 2026-12-11)
- Moved to "Resolved" below. Number kept so other docs still point to it.

### 4. Test purchases are free (High, release blocker)
- `FREE_IAP = true` (line 1026). Top-ups and No Ads cost nothing. Top-ups also count toward the money mission and money achievements.
- Fix: set to false before any release, and connect `window.nativePurchase`.

### 5. Stale comment about the Surabaya unlock: FIXED (Phase 02A, commit bb6676c)
- Line 110, on the Surabaya `CITY_CFG` entry: "unlock paid from the World Bank (Rp 10Jt)". Wrong. Surabaya is unlocked with 400 diamonds (`CITIES`, `unlockDia: 400`, line 696).
- Not changed in Phase 01 (no code changes allowed in the final audit). Fixed in Phase 02A: the comment now says "unlock = 400 diamonds (CITIES)".

### 6. Coin surplus; Tukar is a fixed price (Low today, Medium once income multipliers exist)
- Coins pile up with no sink once cities and upgrades are maxed: unspent coins 1.9e12-5.6e12 at day 30 in the sim (`money` of the city being played).
- Tukar (`DIA_RATE = 500e9`, line ~1298; `tfTap`: `n = floor(save.money / DIA_RATE)`, money of the current city only) converts money into diamonds at a fixed price of Rp 500M (500 miliar) per diamond.
- **Correction (2026-12-11, verified against the code):** at 1.9e12-5.6e12 coins Tukar gives **3-11 diamonds** (1.9e12 / 5e11 = 3.8, floored to 3), not "about 3,800" as written before. Tukar is not a diamond-surplus source today; the mine is (issue 1).
- Risk: the price is fixed while income can grow (x2 Harga, and Phase 02's planned income multiplier). At much higher income per minute it would become cheap.
- Fix (Phase 02A, commit bb6676c): `diaRate()` = `max(500e9, 60 x perMin())` **after the first Waralaba** (`save.wl.n > 0`); before it the price stays exactly 500e9, so Phase 01 Tukar is unchanged. Active once Waralaba exists (02B).

### 7. Misi icon uses a placeholder picture (Low, art)
- The Misi button and panel header use `diamond_x10.webp` (`drawMisIcon` and `drawMisi`). Needs the user's own icon.

### 8. Kecepatan / Promosi hint text uses the idle formula (Low, UI)
- The hint "naikkan Promosi dulu!" is shown when `brewTime() <= spawnTime()` (`UP_INFO.speed`, line ~1640). It is based on the idle formula. Taps also scale with brew time, so for a tapping player Kecepatan still helps and the hint can mislead. Harmless.

### 9. Daily and mission money pays by the current city (Low, economy)
- `giveReward` (line 1108) pays `perMin()` minutes of the city being played. Switching to the richest city before claiming pays more. Small amounts (5-45 min of income).

### 10. Stand 1 glow-cut art has specks (Low, art)
- `stand1` (Balikpapan first stand, glow background) has a few tiny specks. Fix only if the user asks (see `WORKFLOW.md` open items).

### 11. Old save levels above the new caps (Info)
- Kecepatan above 16 and Promosi above 21 (old saves) show MAX. No refund. Those levels had no effect, so nothing is lost.

### 12. Bot simulation limits (Info, for the next audit)
- Taps, ads and purchases are modelled. Not modelled: real ad length variance, real play rhythm, rich buyer timing, Tukar, top-ups (free test mode), No Ads, and real phone clocks.
- 30-day runs use 1 seed; 7-day runs use 3 seeds. Medians shown with ranges in `BALANCE_AUDIT.md`.

### 13. Error in the middle of the Waralaba reset could autosave a half reset: FIXED (Phase 02B crash-safety, approved 2026-12-11)
- `doWaralaba()` changes the save in memory and then writes once. If a code error were thrown between the first change and the write, the 5 s autosave or the hide handler could later store the half-reset state. No such error is known; storage failures are handled (tests B1-B5).
- Fix: `saveLock` blocks every `writeSave()` (autosave, hide, pagehide, helpers) for the whole reset. Any error, or a failed main write, runs `wlFail()`: saving off for good (`noSave`), message "Waralaba gagal. Memuat ulang...", reload after 1.5 s from the untouched pre-reset save. Saving is back on only for the one final write of a successful reset. Tested at 19 points inside the reset (F1) plus F2-F7.

### 14. Waralaba re-unlock each run until ranks (Info, Phase 02B, D2)
- Until 02D, every run re-unlocks Yogyakarta (Rp 3Jt bank) and Surabaya (400 diamonds). Section 13 simulations assumed rank shortcuts, so they do not fully show repeated runs before 02D.

### 15. First-run Bintang per jam baseline (Info, Phase 02B, D7)
- Saves migrated in 02A start their first run at the time 02A first loaded, so the first Bintang per jam value is understated. Information only.

### 16. Waralaba map button is a fixed overlay (Low, UI)
- Bottom-right of the Dunia map, drawn last (above islands and map messages). When the map is scrolled, an island can pass under it; the button takes taps in its own box (the city stays tappable outside it). Map messages sit above the button (and shrink to fit the map width), so they are never covered (fixed 2026-12-11).

## Resolved after Phase 01

### Issue 3: ad reward without success callback, double reward (ad hotfix, 2026-12-11)
- Was: native path set a 9999 s countdown that granted `giveAd()` at 0 with no callback; a late SDK answer could grant again.
- Fix (`web/index.html`, ad block around lines 940-981):
  - Each ad attempt gets an id (`adSeq`); only the pending id (`adPend`) can grant, once. `giveAd(id)` and `finishAd(id, ok)` ignore any other id.
  - Native SDK: reward only when the promise resolves to exactly `true`. `false`, any other value, reject, or a throw closes the ad with no reward.
  - Native timeout `AD_WAIT` = 90 s (game time): closes with NO reward and drops the id, so a late answer is ignored. Screen shows "Memuat..." while waiting.
  - `closeAd()` also drops the id. Web placeholder (no SDK) unchanged: 3 s screen then reward. No Ads unchanged: reward at once, one per offer.
  - Reward types and amounts unchanged (money, Ketukan x3 / Harga x2 / Pembeli Ramai 120 s, Diamond x5). Ad offer timer (120 s) unchanged.
- Tests (Playwright, game started, `Diamond x5` offer unless noted), all passed, no page errors:
  - Web placeholder: +0 at 1 s, +5 after 3 s, panel closed, offer cleared.
  - Native success: +0 before callback (5 s waited), +5 after `true`, panel closed.
  - Native fail: `false` +0, reject +0, throw +0; panel closed each time.
  - Non-`true` answers (`1`, `"true"`, `undefined`, `{}`): +0 each.
  - Timeout: panel still open at 89 s with +0; closed at 91 s with +0, offer cleared.
  - Late callback after timeout: +0.
  - Late old callback while a new ad is pending: old +0, new +5 (only the new one counts).
  - Duplicate callbacks (`finishAd` x3 + `giveAd` with the same id): +5 once.
  - Stray `giveAd()` with no id / 0 / unknown id: +0.
  - No Ads: tap button gives +5 once, panel closed, SDK not called.
  - Reward types: money offer adds money (+120,000 in test save); Harga x2 offer adds 120 s boost.
- Not tested: a real Android ad SDK (none is connected yet). The 90 s timeout runs on game time, so it pauses if the page is paused during a full-screen ad.

## Resolved in Phase 01 (for reference)
- Lantai 2 and 3 never bought (fixed: Lantai 2 opens with the mine; Lantai 3 0-24 h after).
- Surabaya stand stuck at level 1 for 3 h (fixed: coin prices x20; stand 2 in 3-4 h after opening).
- Kecepatan/Promosi levels with no effect (fixed: caps 16 and 21).
- Mine flooding diamonds at 30/min (fixed: 10.5/min max, richer deep Lantai, steeper prices).
- Ads mandatory-feeling (fixed: every 120 s; no-ads player now reaches Yogyakarta).
- Old saves (fixed: all new fields have defaults; old-format save tested).
