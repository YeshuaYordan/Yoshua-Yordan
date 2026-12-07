// PREVIEW ONLY: a fake Nexora API that runs in the browser, so the design can be
// tried without a server. Nothing here charges money or delivers anything.
// Published in place of api.js for the preview link; the real site uses api.js.
window.NX_API = (function () {
  const C = window.NX_CATALOG;
  const KEY = 'nx-preview-orders';
  const mem = {};
  const load = () => { try { return JSON.parse(localStorage.getItem(KEY) || '{}'); } catch { return mem; } };
  const save = (o) => { try { localStorage.setItem(KEY, JSON.stringify(o)); } catch { Object.assign(mem, o); } };
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const fail = (msg, field) => { const e = new Error(msg); e.field = field; throw e; };
  const games = Object.fromEntries(C.games.map((g) => [g.slug, g]));
  const pk = (slug) => (C.packages[slug] || []).map(([u, a, , price], i) => ({
    id: C.games.findIndex((g) => g.slug === slug) * 100 + i + 1, name: a > 1 ? `${a} ${u}` : u, price,
  }));
  const A = ['Shadow', 'Crimson', 'Silent', 'Lunar', 'Iron', 'Storm', 'Frost', 'Blaze'];
  const B = ['Hunter', 'Fang', 'Knight', 'Ranger', 'Mage', 'Tiger', 'Viper', 'Wolf'];
  function fields(g, f) {
    const out = { userId: '', zoneId: '' };
    for (const d of g.fields) {
      const v = String((f || {})[d.key] || '').trim();
      if (d.kind === 'digits' && !new RegExp(`^\\d{${d.min},${d.max}}$`).test(v)) fail(`${d.label} must be ${d.min}-${d.max} digits.`, 'player');
      if (d.kind === 'select' && !d.options.includes(v)) fail(`Choose a ${d.label}.`, 'player');
      out[d.key] = v;
    }
    return out;
  }
  const nick = (u, z) => {
    if (u.endsWith('404')) return null;
    const n = Number(u.slice(-6)) + (Number(z) || 0);
    return A[n % 8] + B[(n >> 3) % 8] + u.slice(-2);
  };
  // Delivery finishes ~4 s after "payment"; IDs starting with 9999 fail (to show the failed state).
  function advance(o) {
    if (o.status === 'processing' && Date.now() - o.paidAt > 4000) {
      if (o.userId.startsWith('9999')) o.status = 'failed';
      else { o.status = 'success'; o.sn = 'DEMO-' + o.id.slice(-6); }
    }
    if (o.status === 'pending' && Date.now() - o.createdAt > 60 * 60000) o.status = 'expired';
    return o;
  }
  return {
    mode: 'preview',
    async config() { return { siteName: 'Nexora', games: C.games, methods: C.demoMethods, demo: true }; },
    async packages(slug) { await wait(250); return pk(slug); },
    async checkNickname(game, f) {
      await wait(500);
      const g = games[game]; if (!g || !g.nick) fail('This game has no account check.');
      const p = fields(g, f); const n = nick(p.userId, p.zoneId);
      return n ? { found: true, nickname: n } : { found: false };
    },
    async createOrder(b) {
      await wait(600);
      const g = games[b.game]; if (!g) fail('Unknown game.');
      const p = fields(g, b.fields);
      const c = String(b.contact || '').trim();
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(c) && !/^\+?\d{9,15}$/.test(c.replace(/[\s-]/g, ''))) fail('Enter a valid email or WhatsApp number.', 'contact');
      const m = C.demoMethods.find((x) => x.code === b.method); if (!m) fail('Choose a payment method.', 'method');
      const item = pk(g.slug).find((x) => x.id === Number(b.packageId)); if (!item) fail('Choose a product.', 'product');
      let nickname = null;
      if (g.nick) { nickname = nick(p.userId, p.zoneId); if (!nickname) fail('Account not found. Check your player information.', 'player'); }
      const d = new Date(); const z = (n) => String(n).padStart(2, '0');
      const id = `INV${d.getFullYear() % 100}${z(d.getMonth() + 1)}${z(d.getDate())}${Math.random().toString(16).slice(2, 10).toUpperCase().padEnd(8, '0')}`;
      const all = load();
      all[id] = { id, game: g.slug, gameName: g.name, item: item.name, userId: p.userId, zoneId: p.zoneId,
        player: g.fields.map((f) => ({ label: f.label, value: f.key === 'userId' ? p.userId : p.zoneId })),
        nickname, price: item.price, fee: m.fee, amount: item.price + m.fee, method: m.name, status: 'pending', createdAt: Date.now() };
      save(all);
      return { orderId: id, payUrl: `pay-demo.html?order=${id}&amount=${item.price + m.fee}&t=preview` };
    },
    async order(id) {
      await wait(200);
      const all = load(); const o = all[id]; if (!o) { const e = new Error('Order not found.'); e.status = 404; throw e; }
      advance(o); save(all);
      return { ...o, payUrl: o.status === 'pending' ? `pay-demo.html?order=${o.id}&amount=${o.amount}&t=preview` : null, sn: o.status === 'success' ? o.sn : null };
    },
    async mockPay({ orderId, status }) {
      await wait(500);
      const all = load(); const o = all[orderId]; if (!o) fail('Order not found.');
      if (o.status === 'pending' || o.status === 'expired') {
        if (status === 'paid') { o.status = 'processing'; o.paidAt = Date.now(); } else o.status = 'expired';
      }
      save(all); return { ok: true };
    },
    async support(b) {
      await wait(500);
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(String(b.email || '').trim())) fail('Enter a valid email.', 'email');
      if (!['order', 'payment', 'refund', 'account', 'other'].includes(b.category)) fail('Choose a category.', 'category');
      if (String(b.message || '').trim().length < 10) fail('Write at least 10 characters.', 'message');
      return { ok: true, ticket: Math.floor(1000 + Math.random() * 9000) };
    },
  };
})();
