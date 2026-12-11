# Indo Lemon: workflow (read this first)

Short index is in the root `CLAUDE.md`. Full game facts are in `indo-lemon/NOTES.md` (search it, do not read all of it).

## Files
- Game: `indo-lemon/web/index.html` (one file, canvas 2D, script wrapped in `{ ... }`, so internals are not global).
- Pictures: `indo-lemon/web/assets/img/*.webp`. Full-size cleaned sources: `indo-lemon/src-art/*.png`.
- Sounds: `indo-lemon/web/assets/audio/*.mp3`. Sound tool: `tools/sfx/proc.sh` (env CAP / FO / TGT).
- Bot test: `indo-lemon/tools/bot_sim.js` (`node indo-lemon/tools/bot_sim.js`, about 10 s, real game code, headless).
- Branch: push only to `ccr-804f5c6d-1c9c56`.

## Rules (user)
- Never write "claude" or "anthropic" in game files. Grep before each commit: `grep -ic "claude\|anthropic" indo-lemon/web/index.html` must print 0.
- No .apk/.aab and no Android build unless the user asks. No public itch build unless asked. Tester zip only when asked.
- Do not weaken enemies. Ads always optional. Keep graphics unchanged when optimizing.
- Ask before unexpected changes. Keep replies short. Skip browser tests and screenshots for simple changes.
- Show progress screenshots only if the user asks; send screenshots of final work only.
- ElevenLabs: 2 takes per sound or music, pick the best, level it.
- Before any release: `FREE_IAP` must be `false` (currently `true`, test purchases are free).

## Economy (current numbers, balance v2 2026-12-11; full audit + reasons: `BALANCE_AUDIT.md`)
- `price = 1000 * CC.price * stand.mult * (1 + 0.2*recipe) * 2^double`.
- `brewTime = max(0.6, 3*0.9^speed)`, `spawnTime = max(0.6, 5*0.9^promo)`, `perMin = 60*price/max(brew, spawn)`.
- Upgrades (coins): recipe 5e3 x1.6; speed 8e3 x1.7 (max 16 = brew floor); promo 6e3 x1.65 (max 21 = spawn floor); double 1e4 x5. All x `CC.cost`. Untung Offline (global, diamonds): 50 x2, max 8, offline +5%/level.
- Surabaya diamond upgrades (`CITY_CFG.surabaya.dia`, doubled 2026-12-10): recipe 10 x1.25; speed 16 x1.22; promo 12 x1.22. Toko and x2 cost coins there.
- Cities: Balikpapan (price 1, cost 1); Yogyakarta (price 5, cost 10, unlock Rp 3Jt bank); Tambang (unlock Rp 1Jt bank); Surabaya (price 3, cost 20, unlock 400 diamonds).
- Bank: deposit tax 0.0001 (SETOR gives 0.01%), AMBIL 100%. Tukar: 500e9 money = 1 diamond.
- Offline: 40% of rate (+5% per Untung Offline level, max 80%), max 24 h, last city only. Background cities earn 80% while open.
- Ads: an offer every 120 s real time. Kinds: money (10 min), tap x3, sell x2, rush (120 s each), dia +5. Placeholder ad is 3 s then `giveAd`.
- Buyer diamond: 1 in 50 buyers pays 1 diamond through `diaFly` (drawn in `drawDiaFly`, so a sim must drain `diaFly`).
- Fever: 200 taps = 6 s instant brews.
- Tambang (`MINE`): levels 1-50, values grow by `mineCurve`; costs x1.15 per level; paid from bank. Robots Lv1-50: Lantai 1 0.2-1.5, Lantai 2 0.5-3 (opens 2Jt), Lantai 3 1.2-6 (opens 15Jt) per min; Lift 0.25-10.5/min; Gudang 60-8000.
- Misi panel (`drawMisi`, `misTap`, button `misIconBox` under the diamond pill): daily reward `DAILY` (7-day cycle, `save.daily`), daily missions `MIS_POOL` (3/day by date, `save.mis`), achievements `ACH` (`save.ach`, stats in `save.life` via `lifeAdd`). Clock guard `save.seenT` / `clockBack`.

## Art pipeline
- Stand cut from black background: pixels with max channel <= 1 touching the border or enclosed (>40 px) become transparent; edge alpha from brightness (/28). Outlines are 2+ so they stay (threshold 10 ate them, gaps appeared).
- Stand cut from glow background: flood-fill smooth pixels (Sobel < 30-40) from corners and edges, `binary_fill_holes`, opening to remove specks. Tools: python with scipy and PIL.
- Stand picture width is 760 (Surabaya) or as in `STANDS_*`. `show` = share of seller above counter; tune it if the seller's face is cut.
- Pictures are loaded as `<file>?v=ASSET_V`. When you replace a picture under the same name, bump `const ASSET_V` in `index.html` (now 108 or higher).

## Sound pipeline
- ElevenLabs flow `8SWUeKzfoWxvus7Gslzc`: sfx model `eleven_text_to_sound_v3`, music `eleven_music_v2_5`, `generations_count: 2`. Never resend a generation to retry (it charges again). Poll with `creative_get_flow_run_status`.
- Download the content with curl from the returned URL (keep the signed query string).
- Level sfx with `tools/sfx/proc.sh`. Music: numpy 2 s equal-power crossfade into a 48 s loop, then ffmpeg loudnorm I=-16, 96k.
- Music per place: `MUSIC.bufs` = city (`music.mp3`) and mine (`mine_music.mp3`). `musicSync()` runs every frame.
- City sounds (`pour`, `serve`, `angry`, `v*`) are silent in the mine (`CITY_SND`).

## Testing
- Serve the folder: `python3 -m http.server <port> --bind 127.0.0.1` (file:// breaks audio). Kill it after.
- Syntax check: `node -e "new Function(require('fs').readFileSync('indo-lemon/web/index.html','utf8').match(/<script>([\s\S]*)<\/script>/)[1])"`.
- Playwright (Chromium is preinstalled, `require('playwright')`, no install): pre-seed localStorage `indo-lemon-save`. To reach internals, route `index.html` and inject `window.__t = {...}` before the final `}` of the script (as `bot_sim.js` does).
- Balance check: `node indo-lemon/tools/bot_sim.js [index.html] [3h|week]` (5 seeds, 25 s ads, ad takers 100/30/0%, week = 3 sessions a day with offline). Results in `indo-lemon/BALANCE_AUDIT.md`.

## Publish the preview
- Artifact URL: https://claude.ai/artifact/7KMcDKj4PVYZ9x1hTDjGjw. Publish `indo-lemon/web/index.html` (run from the repo root so `files` paths resolve). New asset files need a `files` map, e.g. `{"assets/img/x.webp": "indo-lemon/web/assets/img/x.webp"}`.
- Never publish the Arcane Fusion file to this URL. After each game change: publish, then send the link.
- Last published: version 110.

## Git
- `git push -u origin ccr-804f5c6d-1c9c56`. Retry network errors up to 4 times.
- Commit message: short title, body if needed, `Claude-Session: https://claude.ai/code/session_01CyjzuyZkkyavDSNCweM7D4`.
- Do not create a PR unless the user asks.

## Open items
- Stand 1 (glow cut) has a few tiny specks. Fix only if the user asks.
- `/tmp/cmdtools.zip` and `/opt/android-sdk` are leftovers from an earlier Android attempt. Not in the repo; delete only if asked.
- Economy: results in `BALANCE_AUDIT.md` section 9. Surabaya opens at 9 h (all-ads Hardcore) to ~23 h (3-session Normal).
- Known issues (diamond surplus, forward clock, ad countdown grant, FREE_IAP): `KNOWN_ISSUES.md`. Plan and Phase 02 handoff: `ROADMAP.md`. History: `DEVELOPMENT_LOG.md`.
- Misi button has no own icon art yet (uses `diamond_x10`).
