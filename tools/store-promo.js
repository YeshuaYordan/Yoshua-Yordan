const { chromium } = require('playwright'); const fs = require('fs');
const S = process.argv[2] /* folder holding fonts.css.html (the <style id="game-fonts"> block of web/index.html) */, R = '/home/user/Yoshua-Yordan/store-listing/', OUT = '/home/user/Yoshua-Yordan/store-listing/promo/';
fs.mkdirSync(OUT, { recursive: true });
const fonts = fs.readFileSync(S + '/fonts.css.html', 'utf8');
const SHOTS = [
  ['1_boss', '3_boss', 1.08, 40, 0, 'SLAY', 'EPIC BOSSES', ['#ff5a3c', '#a3121c', '#4a0710']],
  ['2_unleash', '1_battle', 1.08, 40, 0, 'UNLEASH', 'MYTHIC POWERS', ['#3aa0ff', '#1450b8', '#0a2258']],
  ['3_doom', '4_doom', 1.08, 40, 0, 'CAST', 'DOOM SPELLS', ['#ff9a2a', '#c4400e', '#5a1404']],
  ['4_altar', '5_altar', 1.12, 60, 60, 'ASCEND', 'DIVINE CARDS', ['#b46bff', '#5a1fb0', '#260a58']],
  ['5_summon', '7_summon', 1.2, 90, 110, 'SUMMON', 'RARE CARDS', ['#2fd6c0', '#0f7f86', '#06363f']],
  ['6_collect', '6_library', 1.0, 0, 0, 'COLLECT', 'LEGENDS & MYTHS', ['#ffc23a', '#b86a0c', '#4f2604']],
  ['7_defend', '2_lobby', 1.0, 0, 0, 'DEFEND', 'YOUR CASTLE', ['#5ad65a', '#1d8a35', '#0a3a18']],
];
const html = ([, src, z, ox, oy, big, sub, [c1, c2, c3]]) => `<!doctype html><html><head><meta charset="utf-8">${fonts}<style>
*{margin:0;padding:0;box-sizing:border-box} body{width:1080px;height:1920px;overflow:hidden;background:${c3};position:relative;font-family:Fredoka,sans-serif}
.shot{position:absolute;left:0;top:0;width:1080px;height:1500px;overflow:hidden}
.shot img{position:absolute;width:${1080 * z}px;left:${-ox * z}px;top:${-oy * z}px}
.fade{position:absolute;left:0;top:1180px;width:1080px;height:320px;background:linear-gradient(to bottom,rgba(0,0,0,0),${c3}cc)}
svg.band{position:absolute;left:0;top:1380px}
.stripes{position:absolute;left:0;top:1460px;width:1080px;height:460px;background:repeating-linear-gradient(-35deg,rgba(255,255,255,0.07) 0 26px,rgba(255,255,255,0) 26px 62px)}
.words{position:absolute;left:0;top:1440px;width:1080px;text-align:center}
.big{position:relative;font-weight:700;font-size:${big.length > 6 ? 196 : 222}px;line-height:1;letter-spacing:2px}
.big span{position:absolute;left:0;right:0;top:0}
.big .b{-webkit-text-stroke:34px #1d0828;color:#1d0828;transform:translateY(12px)}
.big .o{-webkit-text-stroke:22px #2a0c3a;color:#2a0c3a}
.big .f{background:linear-gradient(to bottom,#fffbe0 0%,#ffe45c 38%,#ffb21f 70%,#ff7a12 100%);-webkit-background-clip:text;background-clip:text;color:transparent}
.big .g{background:linear-gradient(to bottom,rgba(255,255,255,0.85),rgba(255,255,255,0) 45%);-webkit-background-clip:text;background-clip:text;color:transparent;clip-path:inset(0 0 55% 0)}
.sub{position:absolute;left:0;right:0;top:${big.length > 6 ? 226 : 250}px;font-weight:700;font-size:76px;letter-spacing:3px}
.sub span{position:absolute;left:0;right:0;top:0}
.sub .o{-webkit-text-stroke:16px #1d0828;color:#1d0828}
.sub .f{color:#fff4d6}
.spark{position:absolute;width:var(--s);height:var(--s);background:radial-gradient(circle,#fff 0,#fff6 30%,#fff0 70%);border-radius:50%}
.star{position:absolute;width:var(--s);height:var(--s);background:#fff;clip-path:polygon(50% 0,60% 40%,100% 50%,60% 60%,50% 100%,40% 60%,0 50%,40% 40%);filter:drop-shadow(0 0 8px #fff)}
</style></head><body>
<div class="shot"><img src="file://${R}${src}.png"><div class="fade"></div></div>
<svg class="band" width="1080" height="540" viewBox="0 0 1080 540">
 <defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${c1}"/><stop offset="0.45" stop-color="${c2}"/><stop offset="1" stop-color="${c3}"/></linearGradient></defs>
 <path d="M0 70 C 180 10, 330 110, 540 55 S 900 0, 1080 60 L1080 540 L0 540 Z" fill="#1d0828"/>
 <path d="M0 86 C 180 26, 330 126, 540 71 S 900 16, 1080 76 L1080 540 L0 540 Z" fill="url(#g)"/>
 <path d="M0 86 C 180 26, 330 126, 540 71 S 900 16, 1080 76" fill="none" stroke="rgba(255,255,255,0.55)" stroke-width="6"/>
</svg>
<div class="stripes"></div>
<div class="words"><div class="big"><span class="b">${big}</span><span class="o">${big}</span><span class="f">${big}</span><span class="g">${big}</span></div>
<div class="sub"><span class="o">${sub}</span><span class="f">${sub}</span></div></div>
<div class="star" style="--s:70px;left:70px;top:1500px"></div><div class="star" style="--s:46px;left:960px;top:1530px"></div>
<div class="star" style="--s:38px;left:150px;top:1790px"></div><div class="star" style="--s:56px;left:900px;top:1800px"></div>
<div class="spark" style="--s:90px;left:40px;top:1740px"></div><div class="spark" style="--s:70px;left:990px;top:1680px"></div>
</body></html>`;
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1080, height: 1920 } });
  for (const s of SHOTS) { const f = S + '/promo_' + s[0] + '.html'; fs.writeFileSync(f, html(s)); await p.goto('file://' + f); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(300); await p.screenshot({ path: OUT + s[0] + '.png' }); }
  await b.close(); })();
