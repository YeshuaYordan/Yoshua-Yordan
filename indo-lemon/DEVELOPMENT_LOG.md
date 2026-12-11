# Indo Lemon: development log

Newest first. Commit hashes are on branch `ccr-804f5c6d-1c9c56`. Balance numbers and evidence: `BALANCE_AUDIT.md`.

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
