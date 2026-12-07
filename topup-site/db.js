// SQLite database (built into Node 22+, no install needed).
const { DatabaseSync } = require('node:sqlite');
const path = require('node:path');
const CATALOG = require('./public/catalog.js');

const db = new DatabaseSync(process.env.DB_FILE || path.join(__dirname, 'data.db'));
db.exec(`
PRAGMA journal_mode = WAL;
CREATE TABLE IF NOT EXISTS packages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  game TEXT NOT NULL,
  name TEXT NOT NULL,
  sku TEXT NOT NULL,          -- supplier product code (fill in when you pick a supplier)
  cost INTEGER NOT NULL,      -- what the supplier charges you (Rp)
  price INTEGER NOT NULL,     -- what the buyer pays (Rp)
  active INTEGER NOT NULL DEFAULT 1,
  sort INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS orders (
  id TEXT PRIMARY KEY,
  game TEXT NOT NULL,
  package_id INTEGER NOT NULL,
  package_name TEXT NOT NULL,
  sku TEXT NOT NULL,
  user_id TEXT NOT NULL,
  zone_id TEXT NOT NULL,      -- second player field (zone / server), '' if the game has none
  nickname TEXT,
  contact TEXT NOT NULL,
  method TEXT NOT NULL,
  amount INTEGER NOT NULL,    -- total the buyer pays (price + fee)
  cost INTEGER NOT NULL,
  status TEXT NOT NULL,       -- pending | paid | processing | success | failed | expired | refunded
  pay_ref TEXT,
  pay_url TEXT,
  supplier_ref TEXT,          -- unique per delivery attempt, so a retry never buys twice
  attempts INTEGER NOT NULL DEFAULT 0,
  sn TEXT,
  note TEXT,
  created_at INTEGER NOT NULL,
  paid_at INTEGER,
  done_at INTEGER
);
CREATE INDEX IF NOT EXISTS orders_status ON orders(status);
CREATE TABLE IF NOT EXISTS tickets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  order_id TEXT,
  email TEXT NOT NULL,
  category TEXT NOT NULL,
  message TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'open',
  created_at INTEGER NOT NULL
);
`);
try { db.exec('ALTER TABLE orders ADD COLUMN fee INTEGER NOT NULL DEFAULT 0'); } catch { /* already there */ }

// Seed demo packages for any game that has none. PLACEHOLDER prices: change them in /admin.
const ins = db.prepare('INSERT INTO packages (game, name, sku, cost, price, sort) VALUES (?, ?, ?, ?, ?, ?)');
for (const g of CATALOG.games) {
  if (db.prepare('SELECT COUNT(*) AS n FROM packages WHERE game = ?').get(g.slug).n) continue;
  (CATALOG.packages[g.slug] || []).forEach(([unit, amount, cost, price], i) => {
    const name = amount > 1 ? `${amount} ${unit}` : unit;
    ins.run(g.slug, name, `${g.slug.toUpperCase()}-${amount}`, cost, price, i);
  });
}

module.exports = db;
