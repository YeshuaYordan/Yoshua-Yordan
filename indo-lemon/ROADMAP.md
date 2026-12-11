# Indo Lemon: roadmap

Status as of 2026-12-11.

## Phase 00: base game (done, before 2026-12-10)
Idle lemonade stand in Balikpapan, upgrades (Resep, Kecepatan, Promosi, x2 Harga, Toko), buyers and voices, fever bar, ads, Settings, Dunia map, Yogyakarta, World Bank transfers, Tukar, Gamepass screen (test mode), Tambang mine, Surabaya city, all sounds and art.

## Phase 01: economy balance and retention (COMPLETED WITH ISSUES, verdict APPROVED WITH ISSUES)
Done:
- Economy balance v2: ads every 120 s, boosts 120 s; Kecepatan max 16, Promosi max 21; Yogyakarta cups x5 and unlock 3Jt; Surabaya coin prices x20; mine re-tuned (richer deep Lantai, steeper prices, Lantai 3 opens at 15Jt, Lift 10.5/min, Gudang 8000); Untung Offline (diamonds, offline 40% -> 80%); upgrade rows show "+Rp/mnt" and hints.
- Misi panel: 7-day daily reward (missed days do not reset), 3 missions a day, 9 achievement categories, clock-back guard.
- Save compatibility: all new fields have defaults; old-format save tested.
- Bot simulation v2 (`tools/bot_sim.js`: 25 s ads, ad takers at 100/30/0%, 5 seeds, week mode with sessions and offline).
- Final audit (`BALANCE_AUDIT.md` section 9): values match the code, features tested in browser, long runs (7 and 30 days) compared with baseline.

Not finished (carried into Phase 02, see KNOWN_ISSUES.md):
- Diamond surplus after day 7 (issue 1). This is the main reason for "with issues".
- Forward clock exploit (issue 2).
- Ad reward granted by the 9999 s countdown without a callback, and possible double reward (issue 3). High severity, rule break.
- FREE_IAP still true (issue 4). Release blocker.
- Tukar and coin surplus (issue 6).
- Stale Surabaya comment in code (issue 5): fixed in 02A.
- Misi uses a placeholder icon (issue 7).

## Phase 02: IN PROGRESS (design: `PHASE_02_DESIGN.md`)
- 02A Foundation: DONE (commit bb6676c, 2026-12-11). 02B Waralaba: DONE (commit 18a5183, 2026-12-11; section 21). 02C diamond upgrades: APPROVED (uncommitted, section 22).
- 02D Ranks, City 4/5 slots, rank UI (uncommitted, section 23):
  - 02D-1 Rank core: APPROVED
  - 02D-2 City unlock: APPROVED
  - 02D-3 Rank UI and tablet layout hotfix: APPROVED
  - 02D-4 Achievements: APPROVED
  - 02D-5 Documentation: NOT STARTED
  - 02D interim documentation (02D-1 to 02D-3): DONE
  - Six open planning points: approved (user, 2026-12-11), answers not recorded in the project docs. See `PHASE_02_DESIGN.md` section 23.2.

### Original Phase 01 recommendations
Decision for the user first: how to remove the diamond surplus (issue 1). Options from the audit: a scaling diamond sink, a slower mine near its cap, or prestige (the audit's recommendation for weeks-long play). Phase 02 should not start until this is chosen.

Recommended priorities, in order:
1. **DONE (ad hotfix 2026-12-11). Fix ad rewards (issue 3).** Remove the countdown grant on the native path. Timeout closes with no reward. One grant per offer id. Test all three paths (answer true, false, never).
2. **Clock and offline (issue 2).** Decide on server time (needs a backend, out of scope so far) or accept the risk and document it. At minimum cap forward offline time per real day.
3. **Diamond balance (issue 1) and Tukar (issue 6).** Pick one sink or cap; tie Tukar to income. Re-run `long30` for all four player types and check the surplus stays flat.
4. **Code comment and small fixes (issues 5, 8, 9).**
5. **Art (issues 7, 10).** Needs the user's icon for Misi; stand 1 specks only if asked.
6. **Release checklist:** `FREE_IAP = false` and real purchase bridge (issue 4).
7. Later (recommended in the audit, not started): events (weekend Harga x2, festival buyer), collections (buyer album, city souvenirs).

## Phase 02 technical handoff
Read these first: `WORKFLOW.md` (how to work in this repo), `BALANCE_AUDIT.md` (all formulas and numbers), `KNOWN_ISSUES.md` (what is broken).

### Architecture
- One file: `web/index.html`, canvas 2D, one `<script>` block wrapped in `{ ... }` (internals are not global). Pictures in `web/assets/img`, audio in `web/assets/audio`, cleaned source art in `src-art`.
- Game loop: `frame(now)` -> `update(dt)` (logic) -> `draw()` (render). Mine has its own update path (`mineTick` runs every frame; `drawMine` only when the mine is open).
- Input: one `pointerdown` handler (line 460) routes to the open panel first (ad, mine, Misi, settings, shop, gamepass, transfer, world, then the bar and the brew tap).
- Panels are drawn last in `draw()` in this order: settings, world, gamepass, transfer, Misi, ad, toast, welcome.
- Save: `save` object (line 123), key `indo-lemon-save`, loaded with `Object.assign` onto defaults. Written by `writeSave()` (every 5 s and on purchases). Per-city progress is parked in `save.cities` (fields in `CITY_FIELDS`, line 715); the active city's fields are the top-level `save` fields.
- Tests: `tools/bot_sim.js` (Node vm with stubs, runs the real code; `3h`, `3h-noclaim`, `week`), Playwright in the browser (Chromium preinstalled).

### Important formulas (current)
- Cup price: `1000 x city.price x stand.mult x (1 + 0.2 x recipe) x 2^double` (`price()`).
- Brew time: `max(0.6, 3 x 0.9^speed)`; spawn time: `max(0.6, 5 x 0.9^promo)`.
- Income per minute: `60 x price / max(brew, spawn)` (`perMin()`). Used for offline, ads, top-ups, Misi money.
- Coin cost (x city cost): Resep `5e3 x 1.6^n`, Kecepatan `8e3 x 1.7^n` (max 16), Promosi `6e3 x 1.65^n` (max 21), x2 Harga `1e4 x 5^n`. Stand: next stand cost x city cost.
- Diamond costs (Surabaya): Resep `10 x 1.25^n`, Kecepatan `16 x 1.22^n`, Promosi `12 x 1.22^n`. Untung Offline `50 x 2^n` (max 8, global).
- Offline: `min(24 h, away) x income/min x (0.4 + 0.05 x offline level)`, last city only (`checkAway`).
- Background cities: 80% of their income while open (`BG_RATE`).
- Mine (`MINE`, line ~1748): level value `a x (b/a)^((lv-1)/49)`; Lantai rates 0.2->1.5, 0.5->3, 1.2->6 per min; Lift 0.25->10.5; Gudang 60->8000; costs x1.15 per level. Output = `min(sum Lantai, Lift)` per minute.
- Rich buyer: 1 in 50 (`DIA_BUYER`). Fever: 200 taps.
- Ads: offer every 120 s of real play (`AD.every`); rewards: 10 min income, boosts 120 s, +5 diamonds.
- Tukar: 500M money = 1 diamond (`DIA_RATE`). Bank: SETOR taxed 0.01% (`TRANSFER_TAX`), AMBIL free.

### Save compatibility (keep this working)
- Any new save field MUST have a default in the `save` literal or a `if (!save.x)` block after loading (see the Misi block starting at line 1093 for the pattern: `save.life`, `save.daily`, `save.ach`, `save.seenT`).
- Old saves must load: test with an old-format save (no new fields) in Playwright. The Phase 01 test script was in the session scratch folder and is not in the repo; re-create it (seed `localStorage["indo-lemon-save"]` before the page loads, then check the new fields).
- Do not rename existing save fields. Levels above a new cap stay in the save (they show MAX).
- Mine levels, city progress and the bank are stored as numbers; changing their meaning needs a migration.

### Constraints
- No changes to the Arcane Fusion game or its artifact. The Indo Lemon artifact is `https://claude.ai/artifact/7KMcDKj4PVYZ9x1hTDjGjw` (publish `indo-lemon/web/index.html`, last version 110).
- Do not write "claude" or "anthropic" in game files (check with grep before committing).
- Do not make Android builds or APK/AAB files unless asked.
- Keep the Indonesian UI text and the existing art. New UI uses existing art or placeholders that are named as such.
- `FREE_IAP` stays true until release.
- ElevenLabs: 2 takes per sound. Never resend a generation to retry.
- Asset cache: bump `ASSET_V` (line 61) when a picture is replaced under the same name.
- Commit with the `Claude-Session:` trailer. Push only to `ccr-804f5c6d-1c9c56`.

### Quick checks before any commit
- Syntax: `node -e "new Function(require('fs').readFileSync('indo-lemon/web/index.html','utf8').match(/<script>([\s\S]*)<\/script>/)[1])"`
- Balance: `node indo-lemon/tools/bot_sim.js` (3h), `... week` (7 days). Long 30-day runs use the scratch copy (see BALANCE_AUDIT.md section 9 method).
- Clean: `grep -ci 'claude\|anthropic' indo-lemon/web/index.html` must be 0.
