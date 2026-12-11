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

### 3. Ad reward can be granted without the ad's success callback (High, rule break)
- Code: `showRewardedAd` (line 951): when `window.nativeShowRewardedAd` exists, it sets `adPanel.play = 9999` and then calls `giveAd()` on the promise. `updateAd` (line 940) grants `giveAd()` when `play` reaches 0.
- Result: if the SDK never answers, the reward is granted after 9999 s (about 2.8 hours of game time) with no callback. Tested in browser: `play` = 9999 and the countdown is set (the reward path was not run to the end in the test).
- Second path: if the SDK answers after the countdown, `giveAd()` runs again (double reward). Not tested in the browser; found from code reading.
- Correction: the earlier audit said this was "low risk" and that rewards come only from the callback. Both were wrong.
- Fix: remove the countdown on the native path. On timeout, close the ad with NO reward. Give each offer an id and grant only once per id.

### 4. Test purchases are free (High, release blocker)
- `FREE_IAP = true` (line 1026). Top-ups and No Ads cost nothing. Top-ups also count toward the money mission and money achievements.
- Fix: set to false before any release, and connect `window.nativePurchase`.

### 5. Stale comment about the Surabaya unlock (Low, documentation)
- Line 110, on the Surabaya `CITY_CFG` entry: "unlock paid from the World Bank (Rp 10Jt)". Wrong. Surabaya is unlocked with 400 diamonds (`CITIES`, `unlockDia: 400`, line 696).
- Not changed in Phase 01 (no code changes allowed in the final audit). Fix in the next code commit.

### 6. Coin surplus, and Tukar turns it into diamonds (Medium, economy)
- Coins pile up with no sink once cities and upgrades are maxed: unspent coins 1.9e12-5.6e12 at day 30 in the sim (`money` of the city being played).
- Tukar (`DIA_RATE` 500e9, line 1284; panel `tfTap`) converts money into diamonds at a fixed rate. At 1.9e12 coins it would give about 3,800 diamonds, roughly the size of the diamond surplus. Not in the sim; a calculation from the numbers above.
- Fix: tie the Tukar rate to income (not a fixed price), or cap it, or remove it late.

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

## Resolved in Phase 01 (for reference)
- Lantai 2 and 3 never bought (fixed: Lantai 2 opens with the mine; Lantai 3 0-24 h after).
- Surabaya stand stuck at level 1 for 3 h (fixed: coin prices x20; stand 2 in 3-4 h after opening).
- Kecepatan/Promosi levels with no effect (fixed: caps 16 and 21).
- Mine flooding diamonds at 30/min (fixed: 10.5/min max, richer deep Lantai, steeper prices).
- Ads mandatory-feeling (fixed: every 120 s; no-ads player now reaches Yogyakarta).
- Old saves (fixed: all new fields have defaults; old-format save tested).
