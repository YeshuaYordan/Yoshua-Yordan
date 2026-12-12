// Pure game rules: grid, flora, synergies, production. No DOM, so it is easy to test.

export const COLS = 8;
export const ROWS = 5;
export const DEBRIS_COUNT = 12;

export const EMPTY = "";
export const DEBRIS = "debris";

export const DEBRIS_REWARD = 2; // Sunstones per cleared debris tile
export const OFFLINE_CAP_SECONDS = 8 * 60 * 60; // offline growth stops accruing after 8h
export const STABILIZE_HARMONY = 3; // synergies needed to stabilize an island
export const STABILIZE_SHARDS = 10; // Discovery Shards granted on stabilizing
export const BOOST_SECONDS = 60; // rewarded-ad harvest boost duration
export const BOOST_MULTIPLIER = 2;

// rate = Sunstones per second produced by one tile before synergies.
export const FLORA = {
  moss: { name: "Moss", cost: 5, rate: 1, color: "#6fbf73" },
  mistFern: { name: "Mist Fern", cost: 12, rate: 0, color: "#7fd1d9" },
  crystalPool: { name: "Crystal Pool", cost: 20, rate: 1, color: "#8aa8ff" },
};

// A synergy fires when a `host` tile has a `partner` tile next to it.
export const SYNERGIES = [
  { host: "crystalPool", partner: "mistFern", multiplier: 2, name: "Mist-fed pool" },
];

export function inBounds(grid, x, y) {
  return y >= 0 && y < grid.length && x >= 0 && x < grid[0].length;
}

export function neighbors(grid, x, y) {
  return [[1, 0], [-1, 0], [0, 1], [0, -1]]
    .map(([dx, dy]) => [x + dx, y + dy])
    .filter(([nx, ny]) => inBounds(grid, nx, ny));
}

// rng must return a number in [0, 1). Pass a seeded one in tests.
export function createGrid(rng = Math.random, debrisCount = DEBRIS_COUNT, cols = COLS, rows = ROWS) {
  const grid = Array.from({ length: rows }, () => Array(cols).fill(EMPTY));
  const cells = [];
  for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) cells.push([x, y]);
  for (let i = cells.length - 1; i > 0; i--) {
    const j = Math.floor(rng() * (i + 1));
    [cells[i], cells[j]] = [cells[j], cells[i]];
  }
  for (const [x, y] of cells.slice(0, debrisCount)) grid[y][x] = DEBRIS;
  return grid;
}

// Returns total Sunstones/second, the active synergy tiles, and harmony (their count).
export function analyze(grid) {
  let rate = 0;
  const synergies = [];
  for (let y = 0; y < grid.length; y++) {
    for (let x = 0; x < grid[0].length; x++) {
      const type = grid[y][x];
      const def = FLORA[type];
      if (!def) continue;
      let mult = 1;
      let synergy = null;
      for (const syn of SYNERGIES) {
        if (type !== syn.host) continue;
        const touching = neighbors(grid, x, y).some(([nx, ny]) => grid[ny][nx] === syn.partner);
        if (touching) {
          mult = syn.multiplier;
          synergy = syn;
          break;
        }
      }
      if (synergy) synergies.push({ x, y, name: synergy.name });
      rate += def.rate * mult;
    }
  }
  return { rate, synergies, harmony: synergies.length };
}
