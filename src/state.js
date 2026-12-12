// Game state transitions and save/load. Times are in milliseconds, rates in seconds.
import {
  FLORA, DEBRIS, EMPTY, DEBRIS_REWARD, OFFLINE_CAP_SECONDS, STABILIZE_HARMONY,
  STABILIZE_SHARDS, BOOST_SECONDS, BOOST_MULTIPLIER, createGrid, analyze, inBounds,
} from "./rules.js";

export const SAVE_KEY = "pocket-sanctuary-v1";

export function newState(now, rng = Math.random) {
  return {
    grid: createGrid(rng),
    sunstones: 10,
    shards: 0,
    discovered: [], // flora types already placed once (each grants a shard)
    synergiesSeen: [], // synergy names already triggered (each grants a shard)
    biome: 1,
    boostSeconds: 0,
    savedAt: now,
  };
}

export function clearDebris(state, x, y) {
  if (!inBounds(state.grid, x, y) || state.grid[y][x] !== DEBRIS) return false;
  state.grid[y][x] = EMPTY;
  state.sunstones += DEBRIS_REWARD;
  return true;
}

// Returns { ok: true } or { ok: false, reason: "tile" | "cost" | "unknown" }.
export function plant(state, x, y, type) {
  const def = FLORA[type];
  if (!def) return { ok: false, reason: "unknown" };
  if (!inBounds(state.grid, x, y) || state.grid[y][x] !== EMPTY) return { ok: false, reason: "tile" };
  if (state.sunstones < def.cost) return { ok: false, reason: "cost" };

  state.sunstones -= def.cost;
  state.grid[y][x] = type;
  if (!state.discovered.includes(type)) {
    state.discovered.push(type);
    state.shards += 1;
  }
  for (const s of analyze(state.grid).synergies) {
    if (!state.synergiesSeen.includes(s.name)) {
      state.synergiesSeen.push(s.name);
      state.shards += 1;
    }
  }
  return { ok: true };
}

export function currentRate(state) {
  const mult = state.boostSeconds > 0 ? BOOST_MULTIPLIER : 1;
  return analyze(state.grid).rate * mult;
}

// Advances live play by dt seconds.
export function advance(state, dt) {
  state.sunstones += currentRate(state) * dt;
  state.boostSeconds = Math.max(0, state.boostSeconds - dt);
}

// Credits growth that happened while the game was closed. Boosts do not carry over.
export function applyOffline(state, now) {
  const elapsed = Math.min(Math.max(0, (now - state.savedAt) / 1000), OFFLINE_CAP_SECONDS);
  const gained = analyze(state.grid).rate * elapsed;
  state.sunstones += gained;
  state.savedAt = now;
  return gained;
}

export function grantBoost(state) {
  state.boostSeconds = BOOST_SECONDS;
}

export function canStabilize(state) {
  const hasDebris = state.grid.some((row) => row.includes(DEBRIS));
  return !hasDebris && analyze(state.grid).harmony >= STABILIZE_HARMONY && state.biome < 2;
}

export function stabilize(state) {
  if (!canStabilize(state)) return false;
  state.biome += 1; // biome 2 (Crystal Caverns) is not built yet
  state.shards += STABILIZE_SHARDS;
  return true;
}

export function serialize(state, now) {
  return JSON.stringify({ ...state, savedAt: now });
}

// Returns a state object, or null if the saved data is missing or malformed.
export function deserialize(text) {
  try {
    const s = JSON.parse(text);
    if (!Array.isArray(s.grid) || typeof s.sunstones !== "number") return null;
    return s;
  } catch {
    return null;
  }
}
