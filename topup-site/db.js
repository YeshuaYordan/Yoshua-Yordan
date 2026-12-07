// SQLite database (built into Node 22+, no install needed).
const { DatabaseSync } = require('node:sqlite');
const path = require('node:path');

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
  zone_id TEXT NOT NULL,
  nickname TEXT,
  contact TEXT NOT NULL,
  method TEXT NOT NULL,
  amount INTEGER NOT NULL,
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
`);

// Sample Mobile Legends packages. PLACEHOLDER prices: change them in /admin.html
// once you know your supplier's real prices.
if (db.prepare('SELECT COUNT(*) AS n FROM packages').get().n === 0) {
  const seed = [
    [5, 1450, 1600], [12, 3400, 3700], [19, 5300, 5800], [28, 7800, 8500],
    [44, 12100, 13200], [59, 16200, 17600], [85, 23300, 25300], [170, 46500, 50500],
    [240, 65700, 71400], [296, 81000, 88000], [408, 111700, 121400], [568, 155400, 168900],
    [875, 239400, 260000], [2010, 545000, 592000],
  ];
  const ins = db.prepare('INSERT INTO packages (game, name, sku, cost, price, sort) VALUES (?, ?, ?, ?, ?, ?)');
  seed.forEach(([dm, cost, price], i) => ins.run('mlbb', `${dm} Diamonds`, `ML${dm}`, cost, price, i));
}

module.exports = db;
