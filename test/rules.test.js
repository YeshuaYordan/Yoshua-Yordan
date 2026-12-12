import { test } from "node:test";
import assert from "node:assert/strict";
import { createGrid, analyze, neighbors, DEBRIS, EMPTY, COLS, ROWS } from "../src/rules.js";

test("createGrid places the requested number of debris tiles", () => {
  const grid = createGrid(() => 0.5, 12);
  assert.equal(grid.length, ROWS);
  assert.equal(grid[0].length, COLS);
  assert.equal(grid.flat().filter((t) => t === DEBRIS).length, 12);
});

test("createGrid is deterministic for a seeded rng", () => {
  const a = createGrid(() => 0.25, 5);
  const b = createGrid(() => 0.25, 5);
  assert.deepEqual(a, b);
});

test("neighbors stays inside the grid", () => {
  const grid = createGrid(() => 0.5, 0);
  assert.equal(neighbors(grid, 0, 0).length, 2);
  assert.equal(neighbors(grid, 3, 2).length, 4);
});

test("a lone moss tile produces its base rate with no synergy", () => {
  const grid = createGrid(() => 0.5, 0);
  grid[2][2] = "moss";
  const r = analyze(grid);
  assert.equal(r.rate, 1);
  assert.equal(r.harmony, 0);
});

test("a crystal pool next to a mist fern doubles and counts as harmony", () => {
  const grid = createGrid(() => 0.5, 0);
  grid[2][2] = "crystalPool";
  grid[2][3] = "mistFern";
  const r = analyze(grid);
  assert.equal(r.rate, 2);
  assert.equal(r.harmony, 1);
  assert.equal(r.synergies[0].name, "Mist-fed pool");
});

test("a crystal pool with no fern stays at base rate", () => {
  const grid = createGrid(() => 0.5, 0);
  grid[0][0] = "crystalPool";
  grid[4][7] = "mistFern"; // not adjacent
  assert.equal(analyze(grid).rate, 1);
  assert.equal(analyze(grid).harmony, 0);
});

test("empty grid has no production", () => {
  const grid = createGrid(() => 0.5, 0);
  assert.equal(analyze(grid).rate, 0);
  assert.equal(grid.flat().filter((t) => t === EMPTY).length, COLS * ROWS);
});
