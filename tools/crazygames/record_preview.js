// Records ~33 s of gameplay (battle with Legend/Divine cards, Tychor jackpot, Doom) for the CrazyGames preview videos.
// Serve web/ on 127.0.0.1:8765, run from a scratch folder: node record_preview.js -> rec1/*.webm; cut the last ~20 s with ffmpeg
// (portrait: scale 1080x1920; landscape 1920x1080: blurred copy behind, game centred, title PNG on the left). Max 20 s, MP4.
const { chromium } = require('playwright');
(async () => { const b = await chromium.launch(); const ctxv = await b.newContext({ viewport: { width: 720, height: 1280 }, recordVideo: { dir: 'rec1/', size: { width: 720, height: 1280 } } });
  const p = await ctxv.newPage(); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.addInitScript(() => { window.AndroidBilling = { buy() {} }; });
  await p.goto('http://127.0.0.1:8765/index.html'); await p.waitForFunction(() => LOAD.ready && loadShown >= 1, null, { timeout: 90000 });
  await p.evaluate(() => { save.trained = true; save.tut = { lobby: 1, train: 1, run1: 1, merge: 1, spells: 1, chamber: 1, wild: 1, elite: 1, combo: 1, boss: 1 }; save.altarIntro = true; save.guide = 1; const pr = profile(); pr.name = 'Archmage'; pr.named = true; pr.waves = 120; for (const k in EL) save.discovered[k] = true; writeSave(); startLazy(); });
  await p.waitForFunction(() => Object.values(CARD_ILLUS).every(s => s.ready) && SPRITES[EPIC_ELS[0]].ready && loadSheet('assets/img/divine_frame.webp').ready && loadSheet('assets/img/elyndor_frame.webp').ready, null, { timeout: 60000 }).catch(() => {});
  await p.mouse.click(360, 900); await p.waitForTimeout(1500);
  const t0 = Date.now();
  await p.evaluate(() => { nameOpen = false; nameBoxEl().style.display = 'none'; dailyOpen = false; tut = null; guide = null; starterOpen = false;
    startRun(); bringPick = null; tut = null; showInfo(''); castleMax = 3200; castleHp = 2900; gold = 1840; wave = 44; wavesCleared = 44; state = 'break'; callCd = 0;
    ['zeus', 'nyxarion', 'tychor', 'elyndor', 'phoenix'].forEach((el, i) => { const c = new Card(el, testRarity(el, 2)); rows.active[i] = c; c.setHome(slotPos('active', i).x, ACTIVE_Y, true); });
    ['fire', 'water', 'steam', 'lava'].forEach((el, i) => { const c = new Card(el, 1 + (i % 2)); rows.storage[i] = c; c.setHome(slotPos('storage', i).x, slotPos('storage', i).y, true); });
    beginWave(); });
  await p.waitForTimeout(1500); await p.evaluate(() => { callCd = 0; beginWave(); });
  await p.waitForTimeout(2500);
  await p.evaluate(() => { const c = rows.active[2]; slotRoll = () => ({ digits: [7, 7, 7], kind: 'sevens' }); c.slot = { t: SLOT.every - 0.05, phase: 'idle', digits: [7, 7, 7], kind: 'none', pt: 0 }; callCd = 0; beginWave(); });
  await p.waitForTimeout(8500);
  await p.evaluate(() => { callCd = 0; beginWave(); castDoom(); });
  await p.waitForTimeout(7500);
  console.log('battle part seconds:', (Date.now() - t0) / 1000);
  await p.close(); await ctxv.close(); console.log(errs.length ? errs.join('\n') : 'no errors'); await b.close(); })();
