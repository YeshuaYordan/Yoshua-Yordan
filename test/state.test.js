import { test } from "node:test";
import assert from "node:assert/strict";
import {
  newState, clearDebris, plant, advance, applyOffline, grantBoost,
  canStabilize, stabilize, serialize, deserialize,
} from "../src/state.js";
import { createGrid, DEBRIS, OFFLINE_CAP_SECONDS, BOOST_SECONDS } from "../src/rules.js";

function emptyState(now = 0) {
  const s = newState(now, () => 0.5);
  s.grid = createGrid(() => 0.5, 0);
  s.sunstones = 100;
  return s;
}

test("clearing debris grants Sunstones and empties the tile", () => {
  const s = emptyState();
  s.grid[1][1] = DEBRIS;
  assert.equal(clearDebris(s, 1, 1), true);
  assert.equal(s.grid[1][1], "");
  assert.equal(s.sunstones, 102);
  assert.equal(clearDebris(s, 1, 1), false);
});

test("planting costs Sunstones and grants a shard on first discovery", () => {
  const s = emptyState();
  assert.deepEqual(plant(s, 0, 0, "moss"), { ok: true });
  assert.equal(s.sunstones, 95);
  assert.equal(s.shards, 1);
  plant(s, 1, 0, "moss");
  assert.equal(s.shards, 1); // not a new discovery
});

test("planting fails on occupied tiles or insufficient Sunstones", () => {
  const s = emptyState();
  plant(s, 0, 0, "moss");
  assert.equal(plant(s, 0, 0, "moss").reason, "tile");
  s.sunstones = 0;
  assert.equal(plant(s, 2, 2, "moss").reason, "cost");
  assert.equal(plant(s, 2, 2, "nope").reason, "unknown");
});

test("synergy grants a shard once", () => {
  const s = emptyState();
  s.sunstones = 1000;
  plant(s, 2, 2, "mistFern");
  plant(s, 2, 3, "crystalPool");
  assert.equal(s.synergiesSeen.length, 1);
  const shardsAfterSynergy = s.shards;
  plant(s, 3, 2, "crystalPool"); // second pool, same synergy name: no new shard
  assert.equal(s.shards, shardsAfterSynergy + 0);
});

test("advance produces Sunstones and boost doubles them for its duration", () => {
  const s = emptyState();
  plant(s, 0, 0, "moss");
  const before = s.sunstones;
  advance(s, 10);
  assert.equal(s.sunstones - before, 10);
  grantBoost(s);
  const mid = s.sunstones;
  advance(s, 1);
  assert.equal(s.sunstones - mid, 2);
  assert.equal(s.boostSeconds, BOOST_SECONDS - 1);
});

test("offline growth is capped and boosts do not carry over", () => {
  const s = emptyState(0);
  plant(s, 0, 0, "moss");
  grantBoost(s);
  const before = s.sunstones;
  const gained = applyOffline(s, (OFFLINE_CAP_SECONDS + 9999) * 1000);
  assert.equal(gained, OFFLINE_CAP_SECONDS); // 1/s for capped seconds
  assert.equal(s.sunstones - before, OFFLINE_CAP_SECONDS);
});

test("stabilize needs no debris and enough harmony", () => {
  const s = emptyState();
  s.sunstones = 1000;
  assert.equal(canStabilize(s), false);

  // One fern with three crystal pools touching it = harmony 3.
  plant(s, 2, 2, "mistFern");
  plant(s, 2, 1, "crystalPool");
  plant(s, 2, 3, "crystalPool");
  plant(s, 1, 2, "crystalPool");
  assert.equal(canStabilize(s), true);

  s.grid[0][0] = DEBRIS; // leftover debris blocks stabilizing
  assert.equal(canStabilize(s), false);
  assert.equal(stabilize(s), false);
  s.grid[0][0] = "";

  const shards = s.shards;
  assert.equal(stabilize(s), true);
  assert.equal(s.biome, 2);
  assert.equal(s.shards, shards + 10);
  assert.equal(canStabilize(s), false); // biome 2 is the last one for now
});

test("save round-trips and rejects malformed data", () => {
  const s = emptyState();
  plant(s, 0, 0, "moss");
  const back = deserialize(serialize(s, 1234));
  assert.deepEqual(back.grid, s.grid);
  assert.equal(back.savedAt, 1234);
  assert.equal(deserialize("not json"), null);
  assert.equal(deserialize("{}"), null);
});
