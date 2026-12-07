// Game top-up shop server. No dependencies: run with `npm start` (Node 22+).
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const db = require('./db');
const { supplier, payment, nickname } = require('./adapters');

const PORT = Number(process.env.PORT || 3000);
const SITE_NAME = process.env.SITE_NAME || 'Nexora';
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || '';
const PAY_EXPIRE_MIN = Number(process.env.PAY_EXPIRE_MIN || 60);
const PUBLIC = path.join(__dirname, 'public');
const CATALOG = require('./public/catalog.js');
const GAMES = Object.fromEntries(CATALOG.games.map((g) => [g.slug, g]));

// Checks the player fields a game needs. Returns { userId, zoneId } or { error }.
function playerFields(game, f) {
  if (!game || !f || typeof f !== 'object') return { error: 'Missing player information.' };
  const out = { userId: '', zoneId: '' };
  for (const d of game.fields) {
    const v = typeof f[d.key] === 'string' ? f[d.key].trim() : '';
    if (d.kind === 'digits' && !digits(v, d.min, d.max)) return { error: `${d.label} must be ${d.min}-${d.max} digits.` };
    if (d.kind === 'select' && !d.options.includes(v)) return { error: `Choose a ${d.label}.` };
    out[d.key] = v;
  }
  return out;
}

// ---------- helpers ----------
const now = () => Date.now();
function send(res, code, data) {
  res.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(data));
}
function readBody(req, limit = 32 * 1024) {
  return new Promise((resolve, reject) => {
    let size = 0; const chunks = [];
    req.on('data', (c) => { size += c.length; if (size > limit) { reject(new Error('too large')); req.destroy(); } else chunks.push(c); });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}
function json(raw) { try { return JSON.parse(raw || '{}'); } catch { return {}; } }
const digits = (s, min, max) => typeof s === 'string' && new RegExp(`^\\d{${min},${max}}$`).test(s);
function newOrderId() {
  const d = new Date(); const p = (n) => String(n).padStart(2, '0');
  return `INV${d.getFullYear() % 100}${p(d.getMonth() + 1)}${p(d.getDate())}${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
}

// Simple per-IP rate limit (in memory).
const hits = new Map();
function limited(ip, key, max, perMs) {
  const k = key + ip; const t = now();
  const arr = (hits.get(k) || []).filter((x) => t - x < perMs);
  arr.push(t); hits.set(k, arr);
  return arr.length > max;
}
setInterval(() => { const t = now(); for (const [k, a] of hits) if (!a.some((x) => t - x < 600000)) hits.delete(k); }, 600000).unref();

function isAdmin(req) {
  const key = String(req.headers['x-admin-key'] || '');
  if (!ADMIN_PASSWORD || !key) return false;
  const a = crypto.createHash('sha256').update(key).digest();
  const b = crypto.createHash('sha256').update(ADMIN_PASSWORD).digest();
  return crypto.timingSafeEqual(a, b);
}

// ---------- order flow ----------
// pending --(verified payment callback)--> paid --> processing --> success | failed
// Each step is an atomic "UPDATE ... WHERE status = <old>", so duplicate callbacks do nothing.
function move(id, from, to, extra = {}) {
  const cols = Object.keys(extra);
  const sql = `UPDATE orders SET status = ?${cols.map((c) => `, ${c} = ?`).join('')} WHERE id = ? AND status = ?`;
  return db.prepare(sql).run(to, ...cols.map((c) => extra[c]), id, from).changes === 1;
}

async function deliver(orderId) {
  const o = db.prepare('SELECT * FROM orders WHERE id = ?').get(orderId);
  if (!o) return;
  const ref = `${o.id}-${o.attempts + 1}`; // new ref only for a new attempt (admin retry)
  if (!move(o.id, 'paid', 'processing', { supplier_ref: ref, attempts: o.attempts + 1 })) return; // someone else took it
  try {
    const r = await supplier.topup({ ref, sku: o.sku, userId: o.user_id, zoneId: o.zone_id, game: o.game });
    applySupplierResult(o.id, ref, r);
  } catch (e) {
    // Unknown outcome (network error etc.): stay "processing"; the poller asks the supplier with the SAME ref.
    db.prepare('UPDATE orders SET note = ? WHERE id = ?').run('Supplier error: ' + e.message, o.id);
  }
}

function applySupplierResult(orderId, ref, r) {
  if (!r) return;
  const o = db.prepare('SELECT supplier_ref FROM orders WHERE id = ?').get(orderId);
  if (!o || o.supplier_ref !== ref) return; // result for an old attempt
  if (r.status === 'success') move(orderId, 'processing', 'success', { sn: r.sn || null, note: r.message || null, done_at: now() });
  else if (r.status === 'failed') move(orderId, 'processing', 'failed', { note: r.message || 'Failed at supplier', done_at: now() });
  else if (r.message) db.prepare('UPDATE orders SET note = ? WHERE id = ?').run(r.message, orderId);
}

function handlePaymentCallback(headers, rawBody) {
  const p = payment.verifyCallback({ headers, rawBody });
  if (!p) return { code: 401, body: { ok: false, error: 'bad signature' } };
  const o = db.prepare('SELECT * FROM orders WHERE id = ?').get(String(p.orderId));
  if (!o) return { code: 404, body: { ok: false, error: 'order not found' } };
  if (p.status === 'paid') {
    if (Number(p.amount) !== o.amount) {
      db.prepare('UPDATE orders SET note = ? WHERE id = ?').run(`Amount mismatch: paid ${p.amount}, expected ${o.amount}`, o.id);
      return { code: 200, body: { ok: false, error: 'amount mismatch' } };
    }
    // Accept a late payment on an order we already marked expired, too.
    if (move(o.id, 'pending', 'paid', { paid_at: now() }) || move(o.id, 'expired', 'paid', { paid_at: now() })) {
      deliver(o.id);
    }
  } else if (p.status === 'expired' || p.status === 'failed') {
    move(o.id, 'pending', 'expired');
  }
  return { code: 200, body: { ok: true } };
}

// Background jobs: check orders stuck in processing, expire unpaid ones.
let polling = false;
setInterval(async () => {
  if (polling) return; polling = true;
  try {
    const stuck = db.prepare("SELECT id, supplier_ref FROM orders WHERE status = 'processing' AND supplier_ref IS NOT NULL").all();
    for (const o of stuck) {
      try { applySupplierResult(o.id, o.supplier_ref, await supplier.checkStatus(o.supplier_ref)); } catch { /* try next time */ }
    }
    db.prepare("UPDATE orders SET status = 'expired' WHERE status = 'pending' AND created_at < ?").run(now() - PAY_EXPIRE_MIN * 60000);
  } finally { polling = false; }
}, Number(process.env.POLL_MS || 5000)).unref();

// ---------- routes ----------
async function api(req, res, url) {
  const ip = req.socket.remoteAddress || '';
  const m = req.method; const p = url.pathname;

  if (m === 'GET' && p === '/api/config') {
    return send(res, 200, { siteName: SITE_NAME, games: CATALOG.games, methods: payment.methods, demo: payment.name === 'mock' || supplier.name === 'mock' });
  }

  if (m === 'GET' && p === '/api/packages') {
    const game = url.searchParams.get('game') || 'mlbb';
    return send(res, 200, db.prepare('SELECT id, name, price FROM packages WHERE game = ? AND active = 1 ORDER BY sort, price').all(game));
  }

  if (m === 'POST' && p === '/api/check-nickname') {
    if (limited(ip, 'nick', 15, 60000)) return send(res, 429, { error: 'Too many checks. Try again in a minute.' });
    const b = json(await readBody(req));
    const game = GAMES[b.game];
    if (!game || !game.nick) return send(res, 400, { error: 'This game has no account check.' });
    const pf = playerFields(game, b.fields);
    if (pf.error) return send(res, 400, { error: pf.error });
    try {
      const r = await nickname.check({ game: game.slug, userId: pf.userId, zoneId: pf.zoneId });
      return send(res, 200, r.found ? { found: true, nickname: r.nickname } : { found: false });
    } catch (e) { return send(res, 502, { error: 'Account check is unavailable right now.' }); }
  }

  if (m === 'POST' && p === '/api/orders') {
    if (limited(ip, 'order', 10, 600000)) return send(res, 429, { error: 'Too many orders. Try again later.' });
    const b = json(await readBody(req));
    const game = GAMES[b.game];
    if (!game) return send(res, 400, { error: 'Unknown game.' });
    const pf = playerFields(game, b.fields);
    if (pf.error) return send(res, 400, { error: pf.error, field: 'player' });
    const contact = String(b.contact || '').trim().slice(0, 120);
    const isMail = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(contact);
    const isPhone = /^\+?\d{9,15}$/.test(contact.replace(/[\s-]/g, ''));
    if (!isMail && !isPhone) return send(res, 400, { error: 'Enter a valid email or WhatsApp number.', field: 'contact' });
    const method = payment.methods.find((x) => x.code === b.method);
    if (!method) return send(res, 400, { error: 'Choose a payment method.', field: 'method' });
    const pkg = db.prepare('SELECT * FROM packages WHERE id = ? AND game = ? AND active = 1').get(Number(b.packageId), game.slug);
    if (!pkg) return send(res, 400, { error: 'Choose a product.', field: 'product' });
    // Check the account again on the server; never trust the browser.
    let nick = null;
    if (game.nick) {
      try {
        const r = await nickname.check({ game: game.slug, userId: pf.userId, zoneId: pf.zoneId });
        if (!r.found) return send(res, 400, { error: 'Account not found. Check your player information.', field: 'player' });
        nick = r.nickname;
      } catch { return send(res, 502, { error: 'Account check is unavailable right now.' }); }
    }

    const fee = method.fee || 0;
    const amount = pkg.price + fee; // price always from the database
    const id = newOrderId();
    db.prepare(`INSERT INTO orders (id, game, package_id, package_name, sku, user_id, zone_id, nickname, contact, method, amount, fee, cost, status, created_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?)`)
      .run(id, game.slug, pkg.id, pkg.name, pkg.sku, pf.userId, pf.zoneId, nick, isMail ? contact : contact.replace(/[\s-]/g, ''), method.code, amount, fee, pkg.cost, now());
    try {
      const pay = await payment.createPayment({ orderId: id, amount, method: method.code, contact, itemName: `${game.name} ${pkg.name}` });
      db.prepare('UPDATE orders SET pay_ref = ?, pay_url = ? WHERE id = ?').run(pay.payRef, pay.payUrl, id);
      return send(res, 200, { orderId: id, payUrl: pay.payUrl });
    } catch (e) {
      move(id, 'pending', 'expired', { note: 'Payment create failed: ' + e.message });
      return send(res, 502, { error: 'Payment is unavailable right now. Please try again.' });
    }
  }

  let mm;
  if (m === 'GET' && (mm = p.match(/^\/api\/orders\/([A-Z0-9]{8,20})$/))) {
    const o = db.prepare('SELECT * FROM orders WHERE id = ?').get(mm[1]);
    if (!o) return send(res, 404, { error: 'Order not found.' });
    const g = GAMES[o.game];
    const m = payment.methods.find((x) => x.code === o.method);
    return send(res, 200, {
      id: o.id, game: o.game, gameName: g?.name, item: o.package_name,
      player: (g?.fields || []).map((d) => ({ label: d.label, value: d.key === 'userId' ? o.user_id : o.zone_id })),
      nickname: o.nickname, price: o.amount - o.fee, fee: o.fee, amount: o.amount, method: m ? m.name : o.method, status: o.status,
      payUrl: o.status === 'pending' ? o.pay_url : null, sn: o.status === 'success' ? o.sn : null,
      createdAt: o.created_at,
    });
  }

  // Payment gateway webhook: set this URL in the gateway dashboard.
  if (m === 'POST' && p === '/api/callback/payment') {
    const raw = await readBody(req, 64 * 1024);
    const r = handlePaymentCallback(req.headers, raw);
    return send(res, r.code, r.body);
  }

  // Supplier webhook (optional; the poller also checks status).
  if (m === 'POST' && p === '/api/callback/supplier') {
    const raw = await readBody(req, 64 * 1024);
    const r = supplier.verifyCallback({ headers: req.headers, rawBody: raw });
    if (!r) return send(res, 401, { ok: false });
    const o = db.prepare('SELECT id FROM orders WHERE supplier_ref = ?').get(String(r.ref));
    if (o) applySupplierResult(o.id, r.ref, r);
    return send(res, 200, { ok: true });
  }

  // Demo only: the fake pay page. Builds a signed callback and runs it through the real handler.
  if (m === 'POST' && p === '/api/mock-pay' && payment.name === 'mock') {
    const b = json(await readBody(req));
    const body = JSON.stringify({ orderId: String(b.orderId), status: b.status === 'paid' ? 'paid' : 'expired', amount: Number(b.amount) });
    const sig = payment._signForMockPage(String(b.orderId), String(b.amount), String(b.t), body);
    if (!sig) return send(res, 401, { error: 'bad token' });
    const r = handlePaymentCallback({ 'x-signature': sig }, body);
    return send(res, r.code, r.body);
  }

  // Support form: saved as a ticket, shown in /admin.
  if (m === 'POST' && p === '/api/support') {
    if (limited(ip, 'ticket', 5, 600000)) return send(res, 429, { error: 'Too many messages. Try again later.' });
    const b = json(await readBody(req));
    const email = String(b.email || '').trim().slice(0, 120);
    const cats = ['order', 'payment', 'refund', 'account', 'other'];
    const msg = String(b.message || '').trim().slice(0, 2000);
    const orderId = String(b.orderId || '').trim().toUpperCase().slice(0, 24);
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return send(res, 400, { error: 'Enter a valid email.', field: 'email' });
    if (!cats.includes(b.category)) return send(res, 400, { error: 'Choose a category.', field: 'category' });
    if (msg.length < 10) return send(res, 400, { error: 'Write at least 10 characters.', field: 'message' });
    if (orderId && !/^[A-Z0-9]{8,24}$/.test(orderId)) return send(res, 400, { error: 'Order number looks wrong.', field: 'orderId' });
    const r = db.prepare('INSERT INTO tickets (order_id, email, category, message, created_at) VALUES (?, ?, ?, ?, ?)').run(orderId || null, email, b.category, msg, now());
    return send(res, 200, { ok: true, ticket: Number(r.lastInsertRowid) });
  }

  // ---------- admin ----------
  if (p.startsWith('/api/admin/')) {
    if (limited(ip, 'admin', 60, 60000)) return send(res, 429, { error: 'slow down' });
    if (!isAdmin(req)) return send(res, 401, { error: ADMIN_PASSWORD ? 'Wrong password' : 'Set ADMIN_PASSWORD in .env first' });

    if (m === 'GET' && p === '/api/admin/stats') {
      const day = new Date(); day.setHours(0, 0, 0, 0);
      const q = (since) => db.prepare("SELECT COUNT(*) AS orders, COALESCE(SUM(amount),0) AS revenue, COALESCE(SUM(amount - cost),0) AS profit FROM orders WHERE status = 'success' AND done_at >= ?").get(since);
      const counts = db.prepare('SELECT status, COUNT(*) AS n FROM orders GROUP BY status').all();
      return send(res, 200, { today: q(day.getTime()), all: q(0), counts, supplier: supplier.name, payment: payment.name, nickname: nickname.name });
    }
    if (m === 'GET' && p === '/api/admin/orders') {
      const st = url.searchParams.get('status');
      const rows = st
        ? db.prepare('SELECT * FROM orders WHERE status = ? ORDER BY created_at DESC LIMIT 200').all(st)
        : db.prepare('SELECT * FROM orders ORDER BY created_at DESC LIMIT 200').all();
      return send(res, 200, rows);
    }
    if (m === 'GET' && p === '/api/admin/tickets') {
      return send(res, 200, db.prepare('SELECT * FROM tickets ORDER BY created_at DESC LIMIT 200').all());
    }
    if (m === 'POST' && (mm = p.match(/^\/api\/admin\/tickets\/(\d+)\/close$/))) {
      db.prepare("UPDATE tickets SET status = 'closed' WHERE id = ?").run(Number(mm[1]));
      return send(res, 200, { ok: true });
    }
    if (m === 'GET' && p === '/api/admin/packages') {
      return send(res, 200, db.prepare('SELECT * FROM packages ORDER BY game, sort, price').all());
    }
    if (m === 'PUT' && (mm = p.match(/^\/api\/admin\/packages\/(\d+)$/))) {
      const b = json(await readBody(req));
      const price = Math.round(Number(b.price)); const cost = Math.round(Number(b.cost));
      if (!(price > 0) || !(cost >= 0) || !String(b.sku || '').trim()) return send(res, 400, { error: 'Invalid values' });
      db.prepare('UPDATE packages SET name = ?, sku = ?, cost = ?, price = ?, active = ? WHERE id = ?')
        .run(String(b.name || '').slice(0, 60), String(b.sku).trim().slice(0, 60), cost, price, b.active ? 1 : 0, Number(mm[1]));
      return send(res, 200, { ok: true });
    }
    if (m === 'POST' && p === '/api/admin/packages') {
      const b = json(await readBody(req));
      const price = Math.round(Number(b.price)); const cost = Math.round(Number(b.cost));
      if (!GAMES[b.game] || !String(b.name || '').trim() || !String(b.sku || '').trim() || !(price > 0) || !(cost >= 0)) return send(res, 400, { error: 'Invalid values' });
      db.prepare('INSERT INTO packages (game, name, sku, cost, price, sort) VALUES (?, ?, ?, ?, ?, 999)')
        .run(b.game, String(b.name).slice(0, 60), String(b.sku).slice(0, 60), cost, price);
      return send(res, 200, { ok: true });
    }
    // Retry a FAILED order (new supplier ref). Only for failed ones, so it can't double-deliver.
    if (m === 'POST' && (mm = p.match(/^\/api\/admin\/orders\/([A-Z0-9]+)\/retry$/))) {
      if (!move(mm[1], 'failed', 'paid', { done_at: null })) return send(res, 400, { error: 'Only failed orders can be retried' });
      deliver(mm[1]);
      return send(res, 200, { ok: true });
    }
    // Mark a failed order as refunded after you sent the money back to the buyer.
    if (m === 'POST' && (mm = p.match(/^\/api\/admin\/orders\/([A-Z0-9]+)\/refunded$/))) {
      if (!move(mm[1], 'failed', 'refunded', { done_at: now() })) return send(res, 400, { error: 'Only failed orders can be refunded' });
      return send(res, 200, { ok: true });
    }
  }
  return send(res, 404, { error: 'not found' });
}

const TYPES = { '.html': 'text/html; charset=utf-8', '.css': 'text/css', '.js': 'text/javascript', '.svg': 'image/svg+xml', '.png': 'image/png', '.webp': 'image/webp', '.ico': 'image/x-icon' };
function serveStatic(req, res, url) {
  let p = decodeURIComponent(url.pathname);
  if (p === '/') p = '/index.html';
  if (p === '/admin') p = '/admin.html';
  if (p === '/pay-demo.html' && payment.name !== 'mock') return send(res, 404, { error: 'not found' });
  const file = path.normalize(path.join(PUBLIC, p));
  if (!file.startsWith(PUBLIC + path.sep)) return send(res, 403, { error: 'forbidden' });
  fs.readFile(file, (err, data) => {
    if (err) return send(res, 404, { error: 'not found' });
    res.writeHead(200, { 'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream' });
    res.end(data);
  });
}

const server = http.createServer(async (req, res) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'same-origin');
  try {
    const url = new URL(req.url, 'http://x');
    if (url.pathname.startsWith('/api/')) return await api(req, res, url);
    if (req.method !== 'GET') return send(res, 405, { error: 'method not allowed' });
    return serveStatic(req, res, url);
  } catch (e) {
    console.error(e);
    if (!res.headersSent) send(res, 500, { error: 'server error' });
  }
});
server.listen(PORT, () => {
  console.log(`${SITE_NAME} running on http://localhost:${PORT}  (supplier=${supplier.name}, payment=${payment.name}, nickname=${nickname.name})`);
  if (!ADMIN_PASSWORD) console.log('Admin page disabled: set ADMIN_PASSWORD in .env');
});
