# TSR - Test Subject Run

A round-based Roblox game: **1 sniper vs up to 19 runners** in an abandoned metal experiment lab.
Roblox Studio is connected to Claude Code through the `Roblox_Studio` MCP server.

## Working with the owner
- The owner is new to Roblox development. Explain things simply, step by step.
- Ask when something is unclear, and give suggestions for a better result. Don't guess on game design.
- Build **one phase at a time** (see "Build phases"). Finish, test in Studio (Play / multi-client test), and show the owner before moving on.
- Don't start the next phase until the owner says so.
- Remind the owner to save the place (File → Save to Roblox) after each finished step.

## Round flow
1. **Lobby:** players wait in a lab-themed waiting room. Max 20 players per server.
2. **Start:** when **at least 10 players** are in the lobby, a **20-second countdown** starts. It cancels if players drop below 10.
3. **Pick sniper:** 1 player is chosen at random, **weighted**: players who were sniper recently have a lower chance.
4. **Teleport:** the sniper goes to the sniper room at the top of the tower. Runners go to the start zone.
5. **Round:** lasts **3:00**. A timer and a "runners reached: X / needed" counter show on screen.
6. **End:** a win/lose screen for 10 seconds, then everyone returns to the lobby.

## Win conditions
- **Runners win** if **50% of the runners who started the round** (rounded up, e.g. 19 → 10) reach the building at the bottom of the sniper tower.
- **Bonus:** runners win **instantly** if any runner climbs the tower stairs and **touches the sniper**.
- **Sniper wins** if **all runners are knocked or dead**, **or** if **time runs out** before the runners win.

## Camera
- **Runners:** third person only (block first person, e.g. `CameraMinZoomDistance` around 8).
- **Sniper:** first person only (`CameraMode = LockFirstPerson`).
- Lobby: normal camera.

## Sniper
- Stays in the sniper room at the top of the tower and can't leave it.
- **Scope zoom** (right mouse / later a mobile button).
- **Unlimited bullets**, but each shot needs a **1.75-second windup/reload**.
- Hitting a standing runner → **knocked**. Hitting a knocked runner → **dead**. It costs a shot and a reload, so it's a choice.
- **Scope glint:** runners can see a small flash where the sniper is aiming from, so they have a chance to dodge.
- A visible bullet trail on each shot. **No blood.**
- **All hits are checked on the server** (raycast validated on the server, with a reload check) so exploiters can't cheat.

## Runners
- **Sprint with stamina** (Shift). Stamina drains while sprinting and refills while walking.
- **Knocked state:**
  - The runner crawls on the ground (very slow) and can't reach the goal while knocked.
  - **30-second bleed-out timer.** When it ends, the runner dies.
  - **Revive:** a teammate holds **E for 15 seconds** next to the knocked runner.
    - The bleed-out timer **pauses** while someone is reviving.
    - The revive cancels if the reviver moves away or gets knocked.
  - After a revive: slower for 3 seconds. **A second knock = dead.**
- **Dead:** spectate other players until the round ends.
- **Reaching the building:** entering the goal zone at the bottom of the tower counts the runner as "reached". Runners inside the building are safe from the sniper, but the stairs up to the sniper are exposed.

## Map: abandoned metal experiment lab
- **Look:** dark metal floors, rusty walls, flickering lights, yellow-black warning stripes, "KEEP OUT" and "DANGER" signs, broken glass tubes, steam from pipes.
- **Sliding walls:** move up and down on a timer (up 4 seconds, down 3 seconds). Runners can hide behind them while they're up. Each wall has a warning light: green = up and safe, red blinking = about to drop.
- **Obstacles:**
  - Laser gates that turn on and off and knock a runner who touches them.
  - Broken floor gaps to jump over.
  - Crusher pistons to time your run past.
  - Toxic puddles that slow runners down.
- **Route:** wide in some places, narrow in others, so runners sometimes have to group up.
- **Sniper tower:** tall, at the end of the route. Goal zone at the bottom, exposed stairs up to the sniper room.
- Build everything from **Roblox parts** for now. Nicer 3D models come later.

## Tech rules
- Language: Luau. **The server is in charge**: rounds, hits, knocks, revives and wins are all decided on the server. Clients only send requests through RemoteEvents, and the server validates them.
- Suggested structure:
  - `ReplicatedStorage/Config` (ModuleScript): **all the numbers** (player counts, timers, reload, bleed-out, revive time, wall timings), so they're easy to tweak.
  - `ReplicatedStorage/Remotes`: RemoteEvents.
  - `ServerScriptService`: RoundManager, SniperService, KnockReviveService, MapMechanics (walls, lasers, crushers).
  - `StarterPlayer/StarterPlayerScripts`: camera, input and UI controllers.
  - `StarterGui`: lobby countdown, round timer, reached counter, revive progress bar, win/lose screen, spectate UI.
- Handle input with **ContextActionService** so mobile/Android touch buttons can be added later without rewriting.
- PC first, mobile later.
- No blood or gore. Fill in Roblox's content maturity questionnaire before publishing (likely Mild or Moderate violence).

## Build phases
- [ ] **Phase 1: Lobby + round system.** Countdown, min 10 players (use a lower test value while testing alone), weighted sniper pick, teleports, cameras, 3:00 timer, win/lose checks, return to lobby.
- [ ] **Phase 2: Sniper gun.** First-person scope zoom, server-side hit check, knock and kill, 1.75 s reload, bullet trail, scope glint.
- [ ] **Phase 3: Knock and revive.** Crawling, 30 s bleed-out, hold-E 15 s revive with progress bar, second knock = dead, spectate.
- [ ] **Phase 4: Map.** Lab route, sliding walls, lasers, gaps, crushers, toxic puddles, sniper tower, goal zone.
- [ ] **Phase 5: Runner sprint + polish.** Stamina, sounds, lights, UI polish.
- [ ] **Phase 6 (later):** coins and rewards, sniper skins and runner trails, small runner items (smoke bomb, dash), mobile/Android buttons, nicer 3D models, the limited monthly item and trading idea.
