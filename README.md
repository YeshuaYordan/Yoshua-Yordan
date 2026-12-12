# Pocket Sanctuary

A cozy sky-island restorer. Clear debris, plant flora, trigger synergies, and stabilize islands to unlock new biomes. See [DESIGN.md](DESIGN.md) for the full plan and current build status.

## Run it

The page uses ES modules, so serve it over HTTP instead of opening the file directly. From the project folder:

```sh
python3 -m http.server 8000
```

Then open http://localhost:8000.

## Test

No install is needed. Requires Node 18 or newer:

```sh
node --test
```

## Layout

- `index.html` — page, HUD, and buttons
- `src/rules.js` — grid, flora, synergies, production (pure logic)
- `src/state.js` — state changes, offline growth, save/load (pure logic)
- `src/monetization.js` — ad and purchase hooks (stubs for now)
- `src/main.js` — canvas drawing, input, autosave, game loop
- `test/` — unit tests for the rules and state modules
- `DESIGN.md` — game design
