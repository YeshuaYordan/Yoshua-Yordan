# Ideas and Advice (discussion notes)

Notes from planning talks. The main game plan is in [`../zombie-game/PLAN.md`](../zombie-game/PLAN.md).

## 1. Current projects
- **Arcane Fusion** — card/merge game on Google Play, currently in the **14-day closed test**.
  - New personal developer accounts need **12+ testers opted in for 14 days in a row** before applying for production.
  - Keep testers active, ship 2–3 updates during the test, and write down feedback (Google asks about it).
  - Earning ideas: starter bundle + rewarded ads + cosmetics first; season pass later; card packs need visible drop odds.
- **ViceTopia** (2D sandbox world game) — Android, Godot 4, build/farm in 100×100 player worlds, strong anti-bot design. Plan: [`../sandbox-game/PLAN.md`](../sandbox-game/PLAN.md).

## 2. App / game ideas for Google Play
**Games**
- Daily puzzle game (paid archive, hints)
- Tower defense (heroes, skins, level packs)
- Roguelike survivor / runner (characters, cosmetics, rewarded "second life")
- Cooking / shop management (decorations, upgrades)

**Apps**
- AI app for one specific job (subscription): caption writer for online sellers, homework explainer, verse finder, English chat practice
- WhatsApp sticker maker (premium packs, remove watermark)
- Habit tracker with a pet (Pro features, pet cosmetics)
- Simple budget tracker, offline tools (ads + "remove ads")

### How an AI app works
1. **App** on the phone (e.g. Flutter)
2. **Small server** that keeps the AI key secret (never put the key in the app)
3. **AI service** — costs a little per use, so use a free daily limit + subscription

### No-code builders
FlutterFlow (best option, can export code), Adalo, Thunkable, Glide/Bubble.
Faster to start, but monthly fees, limits on complex features, and harder to move away later.

## 3. Roblox vs Google Play

| | Roblox | Google Play |
|---|---|---|
| Multiplayer | Built in, easy | Hard (own servers) |
| Finding players | Players already there | Must market yourself |
| Server cost | Free | You pay |
| Money kept | Low (roughly ~25% of what players spend after cuts + DevEx rate) | High (85%) |
| Cash out | DevEx, minimum earned Robux | Monthly to bank |
| Ownership | Inside Roblox only | Fully yours |

- Multiplayer game → **Roblox**. Single-player / card / async game → **Google Play**. Doing both is fine.
- Never sell Robux for real money to other players — against Roblox rules (ban risk, scams).

## 4. Multiplayer difficulty (easiest → hardest)
1. Leaderboards / shared events
2. Async (play against saved data of offline players)
3. Turn-based
4. Small real-time co-op
5. Fast real-time PvP

## 5. Anti-cheat basics (for any online game)

**Golden rule: never trust the phone/client — trust the server.**

| Cheat | Prevention |
|---|---|
| Memory editing (coins, stats) | Keep important values on the server; obfuscate local values |
| Save file editing | Server saves; encrypt + checksum local saves |
| Modded APK | Play Integrity API, code obfuscation, server checks |
| Fake purchases | Verify every purchase on the server; handle refunds |
| Changing phone time | Use server time for rewards/timers |
| Editing network requests | Server decides rewards; sanity checks; rate limits; HTTPS |
| Speed hacks / bots | Server timing checks, daily caps |

### Item duplication (dupes) and prevention
- **Disconnect during save** → all-or-nothing **transactions**, do actions on the server.
- **Same request sent twice (race condition)** → transactions/locks, unique action IDs, rate limits.
- **Trade bugs** → server runs the whole trade in one transaction, lock items after confirm.
- **Repeatable reward claims** → give item and mark claimed in the same transaction.
- **Restoring old saves** → server-side items, save version numbers.
- **Purchase bugs** → reward once per purchase token; take items back on refund.
- **Detect:** item logs, total counts, unique IDs for rare items, test by disconnecting and spamming buttons.

## 6. Porting and copying
- Your own game → Roblox: must **rebuild** (assets imported, code rewritten in Luau, DataStores + game passes instead of Firebase/Play Billing).
- Copying someone else's game (name, art, characters, music, levels) is copyright infringement. Similar gameplay is fine; copied content is not.
- Protect your own game: keep proof (dates, project files, Git history), use copyright report forms if copied.
