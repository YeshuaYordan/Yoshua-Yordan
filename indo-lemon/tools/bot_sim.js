// Indo Lemon balance bots: runs the real game code headless (Node vm, stubbed canvas/audio).
// node indo-lemon/tools/bot_sim.js [index.html] [set]
//   set "3h"   (default): continuous 3 h play, several tap / ad profiles, 5 seeds each (median + range)
//   set "week": 7 days of short sessions (3 a day + a night away), offline earnings and Gudang matter
// Ads: an offer is taken with chance adP; watching takes AD_LEN seconds (no taps meanwhile).
const fs = require('fs'), vm = require('vm'), path = require('path');
const FILE = process.argv[2] || path.join(__dirname, '../web/index.html');
const SET = process.argv[3] || '3h';
const AD_LEN = 25; // a real rewarded ad is 15-30 s (the web placeholder is 3 s)
const html = fs.readFileSync(FILE, 'utf8');
let src = html.match(/<script>([\s\S]*)<\/script>/)[1];
const cut = src.lastIndexOf('}');
src = src.slice(0, cut) + `
globalThis.__t={get save(){return save},update,tapBrew,buy,upCost,isMax,canPay,perMin,perMinFor,switchCity,CITIES,giveAd:()=>giveAd(typeof adSeq==="undefined"?undefined:(adPend=++adSeq)),closeAd,AD,adKind,
mineBuy,mineCost,mineTick,mineRate,digRate,liftV,shV,mineCap,get diaFly(){return diaFly},set diaFly(v){diaFly=v},start,
get welcome(){return welcome},collectWelcome,get CC(){return CC},get STANDS(){return STANDS},DIA_RATE,TRANSFER_TAX,UP_KEYS,
CITY_CFG,MINE,cityCost,get fever(){return fever},
wl:typeof wlTotal==='function'?{wlTotal,wlGain,wlSuggest,wlMult,get data(){return save.wl}}:null,
rt:typeof claimDaily==='function'?{claimDaily,dailyReady,claimMis,claimMisBonus,claimAch,achReady,ACH,misRoll,get mis(){return save.mis}}:null};
` + src.slice(cut);

function run(p) {
  let T = 1.7e12; // fake clock (ms) for Date.now and performance.now
  let rs = p.seed; const rnd = () => { rs = (rs * 1103515245 + 12345) % 2147483648; return rs / 2147483648; };
  let bs = p.seed * 7 + 3; const brnd = () => { bs = (bs * 1103515245 + 12345) % 2147483648; return bs / 2147483648; }; // bot's own dice
  const noop = new Proxy(function () {}, { get: (t, k) => k === 'measureText' ? () => ({ width: 10 }) : noop, apply: () => noop, set: () => true });
  const cv = { getContext: () => noop, addEventListener() {}, width: 0, height: 0 };
  const store = {};
  const M = Object.create(Math); M.random = rnd;
  const ctx = { Math: M, console, JSON, Object, Array, String, Number, Boolean, isFinite, parseFloat, parseInt, Promise, Proxy, Infinity, NaN,
    Date: Object.assign(function (...a) { return a.length ? new Date(...a) : new Date(T); }, { now: () => T }), performance: { now: () => T }, innerWidth: 390, innerHeight: 844, devicePixelRatio: 2,
    document: { getElementById: () => cv, fonts: null, hidden: false }, getComputedStyle: () => ({ paddingTop: '0', paddingBottom: '0' }),
    Image: function () {}, localStorage: { getItem: k => store[k] || null, setItem: (k, v) => store[k] = v }, addEventListener() {}, setTimeout() {}, requestAnimationFrame() {} };
  ctx.window = ctx; ctx.globalThis = ctx; vm.createContext(ctx);
  vm.runInContext(src, ctx);
  const g = ctx.__t; g.start();
  const S = () => g.save, dt = 0.05;
  let t = 0, online = 0, tapAcc = 0, adWatch = 0, adN = 0, adSkip = 0, lastCol = -1e9, offline = 0;
  const dia = { buyer: 0, ad: 0, mine: 0, tukar: 0, spent: 0, reward: 0 }, ads = {};
  const ev = {}; const mark = k => { if (ev[k] == null) ev[k] = t; };
  const has = k => S().unlocked.includes(k);
  const gain = k => { const s = S(), b = g.perMin(); s[k]++; const a = g.perMin(); s[k]--; return a - b; };
  function shopCity() {
    for (let n = 0; n < 60; n++) {
      const s = S(); let best = null, bv = 0;
      if (!g.isMax('stand')) { const c = g.upCost('stand'); if (c != null && g.canPay('stand', c)) { g.buy('stand'); continue; } }
      for (const k of ['recipe', 'speed', 'promo', 'double']) {
        if (g.isMax(k)) continue; const c = g.upCost(k); if (!g.canPay(k, c)) continue;
        let gn = gain(k);
        if ((k === 'speed' || k === 'promo') && gn <= 0) { const o = k === 'speed' ? 'promo' : 'speed'; if (!g.isMax(o)) { s[o]++; gn = gain(k) / 2; s[o]--; } }
        if (gn <= 0) continue;
        const isDia = g.CC.dia && g.CC.dia[k];
        const v = isDia ? gn / c / 1e9 : gn / c; // coins first; diamond upgrades whenever affordable
        if (!isDia && c / gn > 8) continue; // pays back in 8 min of income
        if (v > bv || (isDia && !best)) { best = k; bv = v; }
      }
      if (best && !g.isMax('stand') && !(g.CC.dia && g.CC.dia[best]) && g.upCost(best) > 0.2 * g.upCost('stand')) best = null; // save for the stand
      if (!best) break; g.buy(best);
    }
  }
  function deposit() { // SETOR all money of the current city and of the parked cities (a player travels to each)
    const s = S();
    if (s.money > 0) { s.bank += Math.floor(s.money * g.TRANSFER_TAX); s.money = 0; }
    for (const k in s.cities) { const d = s.cities[k]; if (d.money > 0) { s.bank += Math.floor(d.money * g.TRANSFER_TAX); d.money = 0; } }
  }
  function mineShop() { // best diamonds/min per Rp; lift kept >= dig; Gudang big enough for the longest gap away
    const need = p.sessions ? p.sessions.gapMin : p.collect / 60;
    for (let n = 0; n < 300; n++) {
      const s = S(), m = s.mine, rate = g.mineRate(), dig = g.digRate(), lift = g.liftV(m.lift);
      let pick = null;
      const cw = g.mineCost('wh'); if (cw != null && g.mineCap() < rate * need) pick = ['wh', cw];
      const cl = g.mineCost('lift'); if (!pick && cl != null && lift < dig) pick = ['lift', cl];
      if (!pick) {
        let b = null, bv = 0;
        for (const k of ['sh0', 'sh1', 'sh2']) {
          const i = +k[2], lv = m.sh[i]; let c = g.mineCost(k); if (c == null) continue;
          if (i > 0 && !m.sh[i - 1]) continue;
          // a closed Lantai is judged as "open + 10 levels" (one bundle), not one level
          let d;
          if (!lv) { let cc = c; for (let j = 1; j <= 10; j++) cc += g.MINE.shafts[i].up * Math.pow(g.MINE.grow, j - 1); d = g.shV(i, 11) / cc; }
          else d = (g.shV(i, lv + 1) - g.shV(i, lv)) / c;
          if (d > bv) { bv = d; b = [k, c]; }
        }
        pick = b;
      }
      if (!pick || s.bank < pick[1]) break; g.mineBuy(pick[0]);
    }
  }
  function collectMine() { g.mineTick(); const s = S(), n = Math.floor(s.mine.stock); s.mine.stock -= n; s.diamonds = (s.diamonds || 0) + n; dia.mine += n; }
  const rw = { daily: 0, mis: 0, ach: 0 };
  function claimAll() { // a player opens Misi and claims what is ready (counts diamonds paid out)
    const r = g.rt; if (!r || !p.claim) return; const d0 = S().diamonds || 0;
    r.misRoll(); if (r.dailyReady()) { r.claimDaily(); rw.daily++; }
    if (r.mis) r.mis.list.forEach((m, i) => { if (!m.done && m.got >= m.need) { r.claimMis(i); rw.mis++; } });
    r.claimMisBonus(); for (const a of r.ACH) while (r.achReady(a)) { r.claimAch(a); rw.ach++; }
    dia.reward = (dia.reward || 0) + (S().diamonds || 0) - d0;
  }
  function decide() {
    const s = S();
    if (Math.round(online) % 60 === 0) claimAll();
    shopCity();
    if (s.city === 'balikpapan' && g.isMax('stand')) mark('bpnMax');
    if (s.city === 'yogyakarta' && g.isMax('stand')) mark('yogMax');
    if (s.city === 'surabaya') { if (s.stand >= 1) mark('sbyStand2'); if (s.stand >= 3) mark('sbyStand4'); if (s.stand >= 5) mark('sbyMax'); }
    const yc = g.cityCost(g.CITIES[1]).money, tc = g.cityCost(g.CITIES[2]).money, sc = g.cityCost(g.CITIES[3]).dia;
    if (!has('yogyakarta')) { if (g.isMax('stand')) { deposit(); if (s.bank >= yc) { s.bank -= yc; s.unlocked.push('yogyakarta'); g.switchCity('yogyakarta'); mark('yog'); } } }
    else if (!has('tambang')) { if (g.isMax('stand') || s.city !== 'yogyakarta') { deposit(); if (s.bank >= tc) { s.bank -= tc; s.unlocked.push('tambang'); s.mine.at = T; mark('tambang'); } } }
    else {
      if (g.isMax('stand') || s.city === 'surabaya') deposit(); else { const s2 = s; for (const k in s2.cities) { const d = s2.cities[k]; if (d.money > 0) { s2.bank += Math.floor(d.money * g.TRANSFER_TAX); d.money = 0; } } }
      mineShop();
      if (t - lastCol >= p.collect) { lastCol = t; collectMine(); }
      if (!has('surabaya') && (s.diamonds || 0) >= sc) { s.diamonds -= sc; dia.spent += sc; s.unlocked.push('surabaya'); g.switchCity('surabaya'); mark('surabaya'); }
    }
    if (has('surabaya')) for (let n = 0; n < 9 && !g.isMax('offline') && g.canPay('offline', g.upCost('offline')); n++) { dia.spent += g.upCost('offline'); g.buy('offline'); }
    if (s.mine && s.mine.sh[1]) mark('lantai2'); if (s.mine && s.mine.sh[2]) mark('lantai3');
  }
  function step() {
    t += dt; online += dt; T += dt * 1000;
    if (g.AD.offer && adWatch <= 0) { if (brnd() < p.adP) adWatch = AD_LEN; else { adSkip++; g.closeAd(); } }
    if (adWatch > 0) { adWatch -= dt; if (adWatch <= 0) { const a = g.adKind(); ads[a.k] = (ads[a.k] || 0) + 1; adN++; if (a.dia) dia.ad += a.dia; g.giveAd(); } }
    else { tapAcc += p.tap * dt; while (tapAcc >= 1) { tapAcc--; g.tapBrew(360, 900); } }
    const d0 = S().diamonds || 0;
    g.update(dt);
    if (g.diaFly.length) { for (const f of g.diaFly) { S().diamonds = (S().diamonds || 0) + (f.v ?? 1); dia.buyer += (f.v ?? 1); } g.diaFly = []; }
    if (Math.round(online / dt) % 20 === 0) decide();
  }
  const snaps = [];
  function snap(label) {
    const s = S(), m = s.mine;
    snaps.push({ at: label, city: s.city, stand: s.stand, lantai: m.sh.join('/'), lift: m.lift, gudang: m.wh, minePerMin: +g.mineRate().toFixed(2), dia: s.diamonds | 0, ads: adN });
  }
  if (!p.sessions) {
    const END = p.hours * 3600 + 2; let nh = 1;
    while (t < END) { step(); if (t >= nh * 3600) { snap(nh + 'h'); nh++; } }
  } else { // days of sessions: online len min, then away gap min; the night gap is longer
    const { perDay, len, gapMin, nightMin, days } = p.sessions;
    for (let d = 0; d < days; d++) {
      for (let k = 0; k < perDay; k++) {
        const end = t + len * 60; while (t < end) step();
        const away = (k === perDay - 1 ? nightMin : gapMin) * 60;
        T += away * 1000; t += away; AD_RESET();
        const w0 = S().money; g.start(); if (g.welcome) { offline += g.welcome.amount; g.collectWelcome(); }
        collectMine(); lastCol = t;
      }
      snap('day' + (d + 1));
    }
  }
  function AD_RESET() { g.AD.last = 0; }
  const fm = x => x == null ? '-' : x < 36000 ? (x / 60).toFixed(0) + 'm' : (x / 3600).toFixed(1) + 'h';
  const evOut = {}; for (const k of ['bpnMax', 'yog', 'yogMax', 'tambang', 'lantai2', 'lantai3', 'surabaya', 'sbyStand2', 'sbyStand4', 'sbyMax']) evOut[k] = ev[k];
  return { name: p.name, ev: evOut, fm, ads: adN, adKinds: ads, adSkip, dia, offline, snaps, onlineMin: online / 60, end: { sby: S().unlocked.includes('surabaya') } };
}

function median(a) { const b = a.filter(x => x != null).sort((x, y) => x - y); if (b.length < a.length / 2) return null; return b[Math.floor((b.length - 1) / 2)]; }
const fmt = x => x == null ? '-' : x < 36000 ? (x / 60).toFixed(0) + 'm' : (x / 3600).toFixed(1) + 'h';
function table(profiles, seeds) {
  const keys = ['bpnMax', 'yog', 'yogMax', 'tambang', 'lantai2', 'surabaya', 'sbyStand2', 'sbyStand4'];
  console.log('| Bot | ' + keys.join(' | ') + ' | ads | dia buyer/ad/mine/misi | last snap |');
  console.log('|' + '---|'.repeat(keys.length + 4));
  for (const p of profiles) {
    const rs = seeds.map(sd => run(Object.assign({ claim: true }, p, { seed: sd })));
    const cell = k => { const v = rs.map(r => r.ev[k]); const m = median(v); const got = v.filter(x => x != null); return m == null ? (got.length ? `(${got.length}/${v.length})` : '-') : fmt(m) + (got.length > 1 ? ` (${fmt(Math.min(...got))}-${fmt(Math.max(...got))})` : ''); };
    const md = k => Math.round(median(rs.map(r => r.dia[k])));
    const last = rs[0].snaps[rs[0].snaps.length - 1];
    console.log(`| ${p.name} | ${keys.map(cell).join(' | ')} | ${Math.round(median(rs.map(r => r.ads)))} | ${md('buyer')}/${md('ad')}/${md('mine')}/${md('reward')} | ${last ? `${last.at}: ${last.city} stand ${last.stand + 1}, Lantai ${last.lantai}, Lift ${last.lift}, Gudang ${last.gudang}, ${last.minePerMin} dia/min, ${last.dia} dia` : ''} |`);
  }
}
const SEEDS = [7, 11, 23, 5, 31];
if (SET === '3h') table([
  { name: 'Hardcore 6 tap/s, all ads', tap: 6, adP: 1, collect: 120, hours: 3 },
  { name: 'Normal 3 tap/s, all ads', tap: 3, adP: 1, collect: 300, hours: 3 },
  { name: 'Normal 3 tap/s, 30% ads', tap: 3, adP: 0.3, collect: 300, hours: 3 },
  { name: 'Normal 3 tap/s, no ads', tap: 3, adP: 0, collect: 300, hours: 3 },
  { name: 'Santai 1.5 tap/s, 30% ads', tap: 1.5, adP: 0.3, collect: 600, hours: 3 },
  { name: 'Idle 0 tap/s, 30% ads', tap: 0, adP: 0.3, collect: 1800, hours: 3 },
], SEEDS);
else if (SET === '3h-noclaim') table([ // balance changes only: nobody claims Misi rewards
  { name: 'Normal 3 tap/s, all ads, no Misi', tap: 3, adP: 1, collect: 300, hours: 3, claim: false },
  { name: 'Normal 3 tap/s, 30% ads, no Misi', tap: 3, adP: 0.3, collect: 300, hours: 3, claim: false },
  { name: 'Normal 3 tap/s, no ads, no Misi', tap: 3, adP: 0, collect: 300, hours: 3, claim: false },
], SEEDS);
else if (SET === 'week') table([
  { name: 'Week: 3x15 min/day, 3 tap/s, 30% ads', tap: 3, adP: 0.3, collect: 300, sessions: { perDay: 3, len: 15, gapMin: 240, nightMin: 600, days: 7 } },
  { name: 'Week: 3x15 min/day, 3 tap/s, no ads', tap: 3, adP: 0, collect: 300, sessions: { perDay: 3, len: 15, gapMin: 240, nightMin: 600, days: 7 } },
  { name: 'Week: 2x10 min/day, idle, 30% ads', tap: 0, adP: 0.3, collect: 300, sessions: { perDay: 2, len: 10, gapMin: 480, nightMin: 480, days: 7 } },
], SEEDS.slice(0, 3));
