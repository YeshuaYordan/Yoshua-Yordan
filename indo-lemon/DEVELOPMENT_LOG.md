# Indo Lemon: development log

Newest first. Commit hashes are on branch `ccr-804f5c6d-1c9c56`. Balance numbers and evidence: `BALANCE_AUDIT.md`.

## 2026-12-11: Phase 02D-4 achievements (uncommitted, APPROVED by user after final audit)
- Scope: `web/index.html` only. Not committed, not pushed, not published. The six UNRECOVERED planning points stay unresolved.
- Categories: new last category Waralaba (key `wl`, number of Waralaba done: 1/3/5/10/20, +5/10/15/25/40 diamonds). Tiers appended, old tiers unchanged: Pembeli + 1e6 (+50), Juragan + 1e18 / 1e21 (+25 / +50), Diamond keeps counting diamonds collected from the Tambang (`life.mineDia`, not diamonds owned), + 1e5 / 1e6 (+25 / +50).
- Claim (`claimAch`): tier and diamonds change together and are saved in one write; effects only after the save. A failed write turns saving off (`noSave`, `saveLock`), shows "Gagal menyimpan. Memuat ulang..." and reloads (same protection as the 02B reset). Refused while saving is off or locked. `claimDaily()`, `claimMis()` and `giveReward()` unchanged.
- Save repair (`achRepair`, once after loading): valid counts kept (capped at the tier count); a damaged value or container becomes the tiers already reached, with no payout and no save; unreadable progress counts the category as done.
- Prestasi tab: fixed 104 px rows, 182x88 claim buttons, vertical scroll list with scrollbar, momentum and mouse wheel; a claim happens on finger-up only for a tap (12 px). Fixes the existing row overlap on tablets.
- Review corrections: (1) a damaged `save.ach` stays unchanged until `achRepair()` (future-proof protection: on the current load order the only load-time save, `rollAdKind()`, runs before the old reset line, so the previous code was already safe and no duplicate payout existed on the actual load path); (2) a touch on a sliding list only stops it and never claims; (3) `pointercancel` clears the drag and speed.
- Tests: 67/67 new headless tests (data, claim, repair, list, corrections). Regression: 02A 49, 02B 134, 02C 63, 02D-1 30, 02D-2 26, 02D-3 25, tablet 35, all passed. Browser at 360x640, 390x844, 412x915, 768x1024, 800x1040: claim buttons 44-97.8 CSS px, list scrolls to the end, drag and stop-only touches never claim, a tap claims once (disk = memory), 0 page errors. A9 `3h` and `week` byte-identical to the 02D baseline (new tiers not reached in these runs). Banned words: 0.
- Mutation checks: 6 of 7 caught. The one not caught restores the old line for correction 1; it behaves the same on the current load order (see above). A probe with a save added between that line and `achRepair()` showed the corrected code keeps `null` on disk while the old code writes `{}`.
- Open: `claimDaily()` has the older save-order weakness (out of scope). On desktop a mouse release outside the canvas keeps the drag until the next press; a second finger replaces the first one's drag (same as the world and mine lists). `FREE_IAP` still true (release blocker).
- Approval: user approved Testing and the Final Audit of Phase 02D-4. Phase 02D-5 (documentation package) not started.

## 2026-12-11: Phase 02D ranks, City 4/5 slots, rank UI, tablet hotfix (uncommitted, APPROVED by user)
- Plan: approved 2026-12-11 (decisions C1-C9 in `PHASE_02_DESIGN.md` section 23.2; six additional open points approved, answers UNRECOVERED (not in project docs)). File: `web/index.html` only. Not committed, not pushed, not published.
- 02D-1 rank core: `RANKS` table (R1 0 Bintang Pedagang Kaki Lima; R2 10 Juragan Lemon; R3 30 Pengusaha; R4 60 Bos Waralaba; R5 100 Konglomerat; R6 200 Sultan Lemon; titles provisional), `rankOf()`, `rankGifts()`. Rank gifts (diamonds) paid once per rank on reset; `wl.gift` never decreases. Load repair for `wl.rank`, `wl.gift`, `wl.pr`, `wl.pd`. Tests: 30 passed.
- 02D-2 city unlock: City 4 and 5 need 30 and 100 Bintang (from `RANKS`). Locked slots show "Butuh N Bintang", then "Segera Hadir", name "???", never openable yet. Surabaya rule unchanged (Yogyakarta and Tambang first; 400 diamonds before Rank 4; Rank 4 keeps it open). Tests: 26 passed.
- 02D-3 rank UI: rank badge on the Dunia map, rank-up popup (`rkPanel`) with the diamond gift, Waralaba panel grew to 974 design px with rows shifted. Tests: 25 passed. Test edits: 02B X4 regex accepts the badge line; 02C C7 closes the popup first (C7b).
- Tablet hotfix: at 768x1024 and 800x1040 the panel was cut off (bottom 1014 > H 960). `wlBox()` now scales the whole panel uniformly about its top when the screen is too short (`k`); `wlToDesign()` inverts it for taps; `drawWl()` applies the transform inside its existing `ctx.save()` / `ctx.restore()`. Phones (360x640, 390x844): k = 1, unchanged. Tests: 35 passed.
- Final verification (no code changes): screenshots at 768x1024, 800x1040 and 360x640, main and YAKIN?. Browser reset test on a dedicated fixture at all three sizes: reset runs, Bintang 20 -> 35, rank 3, gift paid once (+100 diamonds), popup pending, backup equals pre-reset save, disk equals memory, 0 page errors. Phone comparison (pre-hotfix vs current): YAKIN? panel identical; main screen differs by 42 px, all in background scenery outside the panel.
- Regression: 02A 49, 02B 134, 02C 63, 02D-1 30, 02D-2 26, 02D-3 25, tablet 35, all passed. A9 `3h` and `week` byte-identical. Banned words: 0.
- Approval: user approved Phase 02D-3 and the tablet hotfix. Phase 02D-4: APPROVED, see the 02D-4 entry above.
- Open: `FREE_IAP` still true (release blocker). 42 px buttons on 360-wide phones (existing, not changed).

## 2026-12-11: Phase 02C diamond upgrades (uncommitted, waiting for user audit)
- Plan: `PHASE_02_DESIGN.md` section 22 (D1-D10, R1 reserve); results 22.13. File: `web/index.html` only.
- Added: "Permanen" tab in the Waralaba panel (Resep Rahasia, Modal Awal, Untung Offline), red "!" (Waralaba button, Dunia tab, Permanen tab, rows) with the Surabaya-first gate and 400 reserve, "Diamond menganggur" pill in the Upgrade panel, D7 tip line, one-time Resep Rahasia pointer, "Tetap:" text.
- Review round: Resep Rahasia and Modal Awal count toward "Beli upgrade"; decimal commas on the Waralaba and Permanen tabs. Tests: 63 02C, 131 02B, 49 02A, A9 identical, browser 0 errors.
- Tests: 58 new headless tests, 11 mutation checks (10 caught; one redundant guard), 02B 131, 02A 49, A9 byte-identical, browser both sizes 0 errors.

## 2026-12-11: Phase 02B Waralaba button, panel, reset (commit 18a5183, final audit approved)
- Plan: `PHASE_02_DESIGN.md` section 21 (D1-D8 approved; results in 21.14). File: `web/index.html` only.
- Added: Waralaba button on the Dunia map (code-drawn placeholder star), panel (Bintang, +gain, multiplier now > after, Bintang per jam, +25% suggestion line, reset/keep lists, fastest run), two-step confirm with 1 s arming, reset `doWaralaba()` (backup `indo-lemon-save-prev`, coins/diamonds in flight and whole mine diamonds settled once, one save write), Surabaya unlock now needs Yogyakarta AND Tambang.
- Changed during implementation: map button moved from top-left to bottom-right (top-left covered the Tambang island at 360x640).
- Tests: 100 new headless tests + 10 mutation checks; 49 02A tests; A9 3h/week byte-identical; browser 390x844 and 360x640 with 0 page errors.
- Audit round 1: user approved the 5 changes and the crash-safety fix. Added `saveLock` + `wlFail()` (no save during the reset; any error or failed write = saving off and reload from the untouched save). Map button drawn on top. Tests now 129 (failure injection at 19 points), 17 mutation checks, 02A 49, A9 identical, browser 0 errors.
- Audit round 2: map messages moved above the Waralaba button and shrink to fit (only when the button shows). Tests 131, 24 browser message cases OK.

## 2026-12-11: Phase 02A foundation (commit bb6676c)
- Design: `PHASE_02_DESIGN.md` revision 5 (approved plan, section 20; results in 20.9). Files: `web/index.html`, `tools/bot_sim.js`.
- Added `save.wl` (repaired field by field; old saves start Bintang earnings at 0), income multiplier `wlMult()` in `price()` / `perMinFor()`, Bintang earnings `wlAdd()` (sales incl. ad-boost sales, background cities, Misi money, clock-guarded offline credit), "no Bintang" flag on top-ups and instant ad money, helpers `wlTotal` / `wlGain` / `wlSuggest` (+25% rule, no UI), Tukar price `diaRate()` gated on the first Waralaba, `fmt` suffixes to 1e30, Surabaya comment (issue 5).
- No visible change: Bintang stay 0 until 02B, so M = 1.
- Tests: A9 bot `3h` and `week` byte-identical to before; 49 headless tests (migration, multiplier, Bintang earnings paths, clock, A8 Tukar, helpers, fmt) all passed; browser 390x844 and 360x640, fresh and day-30 save, 60 s play + every panel: 0 page errors.
- Bug found and fixed during testing: a save with `wl` as an array kept its repaired fields only in memory (lost on save). Arrays are now replaced.
- Not started: 02B.

## 2026-12-11: Ad reward hotfix (KNOWN_ISSUES issue 3)
- File: `web/index.html` (ad block only). No balance, reward or timer values changed.
- One reward per ad attempt id; native reward only on SDK answer `true`; fail / reject / throw / 90 s timeout close with no reward; late and duplicate callbacks ignored. No Ads and web placeholder unchanged.
- Tests: 12 Playwright cases (success, fail, reject, throw, non-true answers, timeout, late callback, late old callback during a new ad, duplicate callbacks, stray grant, No Ads, reward types): all passed, no page errors. Details in KNOWN_ISSUES.md "Resolved after Phase 01".
- Bot sim (`tools/bot_sim.js`): it called `giveAd()` with no id, which now grants nothing. Changed to grant with a fresh id (models a completed ad). Check: `3h` set on the fixed game and on the pre-fix game gives identical output, so balance is unchanged.
- Not started: Phase 02.

## 2026-12-11: Phase 01 final documentation
- Commits: this documentation set (`ROADMAP.md`, `DEVELOPMENT_LOG.md`, `KNOWN_ISSUES.md`, `BALANCE_AUDIT.md` section 9), no game code changed.
- Corrected earlier claims (see BALANCE_AUDIT.md 9.7): Misi diamonds per day, Misi 3 h figures, Lantai 2 and 3 old timings, Surabaya stand timing, ad reward rule (not true for the no-callback case), Resep effect in Surabaya (formula, not measured), mine share of diamonds.
- Verdict: Phase 01 APPROVED WITH ISSUES.

## 2026-12-11: Phase 01 final audit (no code changes)
- Verified all constants in `web/index.html` against `BALANCE_AUDIT.md` (all match).
- Browser test (390x844 and 360x640): Upgrade (including Untung Offline), Dunia, city switching, mine (open Lantai, level, collect), Transfer, Gamepass, Settings, Misi tabs, ad paths (placeholder, native false, native true, native never answers, No Ads). No page errors.
- Clock test (vm): forward +3 days gives 24 h offline money and daily claims; backward blocks daily claims.
- Long runs (scratch copy of the bot, not committed): 7 days (3 seeds) and 30 days (1 seed), 4 player types, old (`fb5bb67`) vs new.
- Found: diamond surplus after day 7, forward-clock exploit, ad countdown grant without callback, possible double reward, coin surplus with Tukar. See KNOWN_ISSUES.md.

## 2026-12-11: Balance v2 + Misi (commit 25e88ca) and publish version 110
- Ads every 120 s, boosts 120 s (was 50 s / 60 s).
- Kecepatan max 16, Promosi max 21 (levels past the 0.6 s floor did nothing).
- Upgrade rows show "+Rp/mnt" next level and a hint when Kecepatan or Promosi would add nothing.
- Yogyakarta: cups x5 (was x3), unlock 3Jt bank (was 10Jt).
- Surabaya coin prices (stand, x2 Harga): x20 (was x100). Cups x3 and diamond upgrades unchanged.
- Tambang mine: Lantai 1 / 2 / 3 at 0.2-1.5 / 0.5-3 / 1.2-6 per min (was 0.2-10 / 0.1-10 / 0.1-10). Level cost x1.15 (was x1.1). Lantai 2 opens 2Jt, Lantai 3 opens 15Jt (was 10Jt). Lift 10.5/min (was 30). Gudang 8000 (was 18000).
- New upgrade Untung Offline (diamonds, global): offline 40% + 5% per level, max 8 levels, 50 x2 diamonds per level.
- Misi panel (button under the diamond pill): daily reward (7-day cycle, one claim per calendar day, missed days keep the cycle), 3 missions a day, 9 achievement categories with tiers (diamond rewards). Clock-back guard (`save.seenT`).
- Save: new fields `offline`, `life`, `daily`, `ach`, `mis`, `seenT` with defaults.
- Tested: old-format save loads; Misi and Upgrade fit at 390x844 and 360x640; daily claim once a day; clock-back blocks claims.

## 2026-12-11: Economy audit and bot sim v2 (commit 962cb46)
- `BALANCE_AUDIT.md` written (baseline audit).
- `tools/bot_sim.js` rebuilt: 25 s ads (real ad length), ad takers at 100/30/0%, 5 seeds (median and range), week mode with sessions and offline, bots deposit from all cities.
- Found: ads mandatory-feeling, boosts weaker than money ad, dead Kecepatan/Promosi levels, Lantai 2/3 never bought, Surabaya stand stuck (coin price x100), mine flooding diamonds.

## 2026-12-10: Surabaya and Tambang sounds
- Surabaya playable with the user's background and 6 stands. Stands recut, seller visible in cafes.
- Surabaya diamond upgrades (Resep 10, Kecepatan 16, Promosi 12), doubled the same day.
- Tambang sounds (7 mine sfx), Tambang music, city sounds silent in the mine.
- Old placeholder art removed (loading screen now only shows the user's art). `ASSET_V` = 108.
- 3-bot balance sim (first version, 3 h, every ad at 3 s). Results in NOTES.md (now superseded by BALANCE_AUDIT.md).

## 2026-12-08: Economy and buyers
- World Bank: transfers, 0.01% deposit tax, withdrawals free. Tukar 500M = 1 diamond. Diamonds as second currency.
- City unlock rules (order, money or diamonds). Dunia map. Tambang (diamond mine) with its first balance (later re-tuned).
- Buyer voices (girl and boy, 2 takes each, one voice at a time).
- Free test purchases (`FREE_IAP` = true). Gamepass screen (No Ads, top-ups) in test mode.

## 2026-12-07: Base game
- Lemonade stand idle game in Balikpapan; stands 1-6 (user art), buyers, fever bar, ad bonus (every 50 s then), Settings, Dunia map, HUD art, buttons, logo, icons, sounds.
- Art cutting pipeline (black and glow backgrounds), sound pipeline (ElevenLabs flow, `tools/sfx/proc.sh`).
- Fixed: Pembeli Ramai (boost) ignores the queue limit; Super Cepat skips the pouring time.
