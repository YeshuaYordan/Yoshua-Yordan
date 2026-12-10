# Projects (short index; details live in the notes files)

Two games in this repo. Before working on one, read its notes file (search it for the system you need instead of reading all of it). After a change, update that notes file, not this one; only add a line here if it is a rule or a key fact needed in every session.

| Game | Code | Full notes | Preview artifact |
|---|---|---|---|
| Arcane Fusion: Merge & Defend (live, Play closed test) | `web/index.html` + `web/assets`, `web/sprites`; Android wrapper `app-android/` | `notes/arcane-fusion.md` | https://claude.ai/artifact/Hdh3dPfxfE5bTdbZwXqT9X (republish `web/index.html`) |
| Indo Lemon (idle lemonade stand, Indonesian UI, Rupiah) | `indo-lemon/web/index.html` + `indo-lemon/web/assets`; cleaned source art `indo-lemon/src-art` | `indo-lemon/NOTES.md` | https://claude.ai/artifact/7KMcDKj4PVYZ9x1hTDjGjw (republish `indo-lemon/web/index.html`) |

Never republish one game's artifact with the other game's file. New asset files need a `files` map, e.g. `{"assets/img/x.webp": "indo-lemon/web/assets/img/x.webp"}`.

## User rules (always follow)
- Never put "claude" or "anthropic" in game files (grep before committing).
- Do NOT send .apk/.aab files or make Android builds unless the user asks.
- Don't make the public itch build unless asked; give the tester zip only when asked.
- Don't weaken enemies. Ads always optional. Keep graphics unchanged when optimizing.
- After every game change, republish the web preview artifact and send the user the link.
- ElevenLabs: generate only 2 takes per sound/music (save credits).
- Screenshots: don't show progress screenshots; only send a screenshot of the final product/work (2026-12-08).
- Ask before unexpected changes. Keep replies short; skip browser tests and screenshots for simple changes (save the user's credits).
- Cheaper model hint (2026-12-08): at the start of a task, if it is simple (a price/number/text change, a small one-line fix, a notes update), say in one line that it is simple and the user can switch to a cheaper model with `/model` (Sonnet or Haiku) before you continue. Say nothing for bigger tasks (new features, art cutting, bot tests, debugging) when already on Opus. If the session runs on a cheaper model (Sonnet/Haiku) and the task is big, say in one line that the user should switch to Opus with `/model` before you continue.
- Arcane Fusion art rules: all Legend cards use the gold frame; Myth cards use the Phoenix Myth frame. Kitsune and Fenrir keep their original shots (`foxfire`, `fenrir`); the other 7 Myths use `MYTHFX` (`mx_<card>`) shots; Myth medals are `assets/img/<card>_medal.webp`.

## Key facts for every session
- Arcane Fusion branch: `claude/game-project-mzv2uw`. Indo Lemon work has been pushed to the session's own branch (`ccr-...`); push to the branch the session names.
- Arcane Fusion Android: version 1.1.0, last upload versionCode 10 (bump for every upload). Upload key `app-android/upload-keystore.jks` + `UPLOAD_KEY_README.txt` + `keystore.properties` are git-ignored; if missing, ask the user to attach the .jks and README. Release copies go in `play-release/` (git-ignored). Android SDK in `/opt/android-sdk`; build with `gradle --no-daemon -q --max-workers=1 bundleRelease assembleRelease` (retry on Maven 429).
- Testing: serve the game folder with `python3 -m http.server <port> --bind 127.0.0.1` (file:// can't load audio) and kill it after; Playwright + Chromium are installed. Arcane Fusion tests must tap once after loading to pass "TAP TO START". Syntax check for a one-file game: `node -e "new Function(require('fs').readFileSync('index.html','utf8').match(/<script>([\s\S]*)<\/script>/)[1])"`.
- Indo Lemon before any release: set `FREE_IAP` to false (free test purchases are on).
- Sound workflow (both games): ElevenLabs MCP, 2 takes, pick the take, level with `tools/sfx/proc.sh`; details in the notes files.

# Work Style

- **Talk**: Caveman style. Important and short only. No fluff.
- **Output**: Final products/work only. Never send progress screenshots or intermediate checks.
- **Focus**: Deliver done work, not updates.
- **Checks**: Never open check images (crops, contact sheets, test screenshots) with the Read tool; the app shows them to the user. Check by numbers instead. No progress status lines either.
