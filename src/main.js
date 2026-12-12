// Browser entry: canvas rendering, input, HUD, autosave, and the game loop.
import { FLORA, COLS, ROWS, analyze, DEBRIS, EMPTY, STABILIZE_HARMONY } from "./rules.js";
import {
  SAVE_KEY, newState, advance, applyOffline, clearDebris, plant, grantBoost,
  canStabilize, stabilize, serialize, deserialize, currentRate,
} from "./state.js";
import { monetization } from "./monetization.js";

const TILE = 80;
const W = 800;
const H = 520;
const OX = (W - COLS * TILE) / 2;
const OY = 70;

const canvas = document.getElementById("game");
const ctx = canvas.getContext("2d");
const hud = {
  sunstones: document.getElementById("sunstones"),
  shards: document.getElementById("shards"),
  rate: document.getElementById("rate"),
  message: document.getElementById("message"),
  stabilize: document.getElementById("stabilize"),
  boost: document.getElementById("boost"),
  palette: document.getElementById("palette"),
};

let selected = null; // flora type chosen in the palette
let hover = null; // [x, y] of the hovered tile
let messageTimer = 0;

// ---- Setup -------------------------------------------------------------

function loadState() {
  const now = Date.now();
  const saved = deserialize(localStorage.getItem(SAVE_KEY) || "");
  if (!saved) return newState(now);
  const gained = applyOffline(saved, now);
  if (gained >= 1) showMessage(`While you were away: +${Math.floor(gained)} Sunstones`);
  return saved;
}

const state = loadState();

function save() {
  try {
    localStorage.setItem(SAVE_KEY, serialize(state, Date.now()));
  } catch {
    // Storage full or blocked: keep playing without saving.
  }
}

// ---- Palette -----------------------------------------------------------

for (const [type, def] of Object.entries(FLORA)) {
  const btn = document.createElement("button");
  btn.dataset.flora = type;
  btn.textContent = `${def.name} (${def.cost})`;
  btn.style.borderColor = def.color;
  btn.addEventListener("click", () => {
    selected = selected === type ? null : type;
    refreshPalette();
  });
  hud.palette.appendChild(btn);
}

function refreshPalette() {
  for (const btn of hud.palette.children) {
    btn.classList.toggle("selected", btn.dataset.flora === selected);
  }
}

// ---- Input -------------------------------------------------------------

function tileAt(clientX, clientY) {
  const rect = canvas.getBoundingClientRect();
  const sx = (clientX - rect.left) * (canvas.width / rect.width);
  const sy = (clientY - rect.top) * (canvas.height / rect.height);
  const x = Math.floor((sx - OX) / TILE);
  const y = Math.floor((sy - OY) / TILE);
  return x >= 0 && x < COLS && y >= 0 && y < ROWS ? [x, y] : null;
}

canvas.addEventListener("mousemove", (e) => {
  hover = tileAt(e.clientX, e.clientY);
});
canvas.addEventListener("mouseleave", () => {
  hover = null;
});
canvas.addEventListener("click", (e) => {
  const t = tileAt(e.clientX, e.clientY);
  if (!t) return;
  const [x, y] = t;
  const tile = state.grid[y][x];
  if (tile === DEBRIS) {
    clearDebris(state, x, y);
    showMessage("Cleared debris: +2 Sunstones");
  } else if (tile === EMPTY && selected) {
    const res = plant(state, x, y, selected);
    if (res.ok) showMessage(`Planted ${FLORA[selected].name}`);
    else if (res.reason === "cost") showMessage("Not enough Sunstones");
  } else if (tile === EMPTY) {
    showMessage("Pick a flora from the palette first");
  }
  refreshHud();
});
window.addEventListener("keydown", (e) => {
  if (e.key === "Escape") {
    selected = null;
    refreshPalette();
  }
});

// ---- HUD buttons -------------------------------------------------------

hud.boost.addEventListener("click", async () => {
  const res = await monetization.showRewarded("harvest_boost");
  if (res.granted) {
    grantBoost(state);
    showMessage("Harvest boost active");
  }
  refreshHud();
});

hud.stabilize.addEventListener("click", () => {
  if (stabilize(state)) showMessage("Island stabilized. Biome 2 unlocked (coming soon)");
  refreshHud();
});

function showMessage(text) {
  hud.message.textContent = text;
  messageTimer = 3;
}

function refreshHud() {
  hud.sunstones.textContent = Math.floor(state.sunstones);
  hud.shards.textContent = state.shards;
  const { harmony } = analyze(state.grid);
  const boost = state.boostSeconds > 0 ? " (boosted)" : "";
  hud.rate.textContent = `${currentRate(state).toFixed(1)}/s${boost} · harmony ${harmony}/${STABILIZE_HARMONY}`;
  hud.stabilize.disabled = !canStabilize(state);
  hud.boost.textContent = state.boostSeconds > 0
    ? `Boost ${Math.ceil(state.boostSeconds)}s`
    : "Watch ad: 2x harvest";
  hud.boost.disabled = state.boostSeconds > 0;
  refreshPalette();
}

// ---- Drawing -----------------------------------------------------------

function draw() {
  ctx.clearRect(0, 0, W, H);
  const sky = ctx.createLinearGradient(0, 0, 0, H);
  sky.addColorStop(0, "#2a2f57");
  sky.addColorStop(1, "#0f1226");
  ctx.fillStyle = sky;
  ctx.fillRect(0, 0, W, H);

  // Island base
  ctx.fillStyle = "#3b5a3a";
  ctx.fillRect(OX - 12, OY - 12, COLS * TILE + 24, ROWS * TILE + 24);

  // Tiles
  for (let y = 0; y < ROWS; y++) {
    for (let x = 0; x < COLS; x++) {
      const px = OX + x * TILE;
      const py = OY + y * TILE;
      const isHover = hover && hover[0] === x && hover[1] === y;
      ctx.fillStyle = (x + y) % 2 ? "#4d7a4a" : "#557f52";
      ctx.fillRect(px, py, TILE, TILE);
      if (isHover) {
        ctx.strokeStyle = "#ffffff";
        ctx.lineWidth = 3;
        ctx.strokeRect(px + 2, py + 2, TILE - 4, TILE - 4);
      }
    }
  }

  // Synergy links (drawn under flora)
  const { synergies } = analyze(state.grid);
  ctx.strokeStyle = "#ffd76a";
  ctx.lineWidth = 3;
  for (const s of synergies) {
    const cx = OX + s.x * TILE + TILE / 2;
    const cy = OY + s.y * TILE + TILE / 2;
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = s.x + dx;
      const ny = s.y + dy;
      if (nx < 0 || ny < 0 || nx >= COLS || ny >= ROWS) continue;
      if (state.grid[ny][nx] === "mistFern") {
        ctx.beginPath();
        ctx.moveTo(cx, cy);
        ctx.lineTo(OX + nx * TILE + TILE / 2, OY + ny * TILE + TILE / 2);
        ctx.stroke();
      }
    }
  }

  // Debris and flora
  for (let y = 0; y < ROWS; y++) {
    for (let x = 0; x < COLS; x++) {
      const tile = state.grid[y][x];
      const cx = OX + x * TILE + TILE / 2;
      const cy = OY + y * TILE + TILE / 2;
      if (tile === DEBRIS) {
        ctx.fillStyle = "#8a8f9a";
        ctx.beginPath();
        ctx.arc(cx, cy, 22, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = "#5a5f6a";
        ctx.lineWidth = 3;
        ctx.stroke();
      } else if (FLORA[tile]) {
        const def = FLORA[tile];
        ctx.fillStyle = def.color;
        ctx.beginPath();
        ctx.arc(cx, cy, 24, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = "#101418";
        ctx.font = "bold 16px system-ui, sans-serif";
        ctx.textAlign = "center";
        ctx.textBaseline = "middle";
        ctx.fillText(def.name[0], cx, cy);
      }
    }
  }

  // Title
  ctx.fillStyle = "#eee";
  ctx.font = "bold 22px system-ui, sans-serif";
  ctx.textAlign = "left";
  ctx.textBaseline = "top";
  ctx.fillText(`Sky-Island ${state.biome}`, OX - 12, 20);
}

// ---- Loop --------------------------------------------------------------

const STEP = 1 / 30;
let last = performance.now();
let acc = 0;
let hudTimer = 0;
let saveTimer = 0;

function frame(now) {
  const elapsed = Math.min((now - last) / 1000, 0.25);
  last = now;
  acc += elapsed;
  while (acc >= STEP) {
    advance(state, STEP);
    acc -= STEP;
  }
  hudTimer += elapsed;
  if (hudTimer > 0.2) {
    hudTimer = 0;
    refreshHud();
  }
  if (messageTimer > 0) {
    messageTimer -= elapsed;
    if (messageTimer <= 0) hud.message.textContent = "";
  }
  saveTimer += elapsed;
  if (saveTimer > 5) {
    saveTimer = 0;
    save();
  }
  draw();
  requestAnimationFrame(frame);
}

window.addEventListener("pagehide", save);
document.addEventListener("visibilitychange", () => {
  if (document.visibilityState === "hidden") save();
});

refreshHud();
requestAnimationFrame(frame);
