const fs=require('fs'),vm=require('vm');
const html=fs.readFileSync(require('path').join(__dirname,'../web/index.html'),'utf8');
let src=html.match(/<script>([\s\S]*)<\/script>/)[1];
const i=src.lastIndexOf('}');
src=src.slice(0,i)+`
globalThis.__t={get save(){return save},update,tapBrew,buy,upCost,isMax,canPay,perMin,switchCity,CITIES,giveAd,AD,adKind,
mineBuy,mineCost,mineTick,mineRate,digRate,liftV,shV,mineCap,get diaFly(){return diaFly},set diaFly(v){diaFly=v},start,
get CC(){return CC},get STANDS(){return STANDS},DIA_RATE,TRANSFER_TAX,UP_KEYS,get fever(){return fever}};
`+src.slice(i);
function run(name,tapRate,collectEvery,seed){
  let T=1.7e12; let rs=seed; const rnd=()=>{rs=(rs*1103515245+12345)%2147483648;return rs/2147483648};
  const noop=new Proxy(function(){},{get:(t,k)=>k==='measureText'?()=>({width:10}):noop,apply:()=>noop,set:()=>true});
  const cv={getContext:()=>noop,addEventListener(){},width:0,height:0};
  const store={};
  const M=Object.create(Math); M.random=rnd;
  const ctx={Math:M,console,JSON,Object,Array,String,Number,Boolean,isFinite,parseFloat,Promise,Proxy,Infinity,NaN,
    Date:{now:()=>T},performance:{now:()=>T},innerWidth:390,innerHeight:844,devicePixelRatio:2,
    document:{getElementById:()=>cv,fonts:null,hidden:false},getComputedStyle:()=>({paddingTop:'0',paddingBottom:'0'}),
    Image:function(){},localStorage:{getItem:k=>store[k]||null,setItem:(k,v)=>store[k]=v},
    addEventListener(){},setTimeout(){},requestAnimationFrame(){},};
  ctx.window=ctx; ctx.globalThis=ctx; vm.createContext(ctx);
  vm.runInContext(src,ctx);
  const g=ctx.__t; g.start();
  const S=()=>g.save; const dt=0.05; let t=0, tapAcc=0, adWatch=0, ads={}, adN=0, log=[], lastCol=0, dep=0, tukar=0, mineDia=0, buyerDia=0;
  const P=8; // buy an upgrade if it pays back within P minutes of income
  const gain=(k)=>{const s=S();const b=g.perMin();s[k]++;const a=g.perMin();s[k]--;return a-b;};
  function shopCity(){
    for(let n=0;n<50;n++){const s=S(); let best=null,bs=0;
      // stand: always wanted until max
      if(!g.isMax('stand')){const c=g.upCost('stand'); if(g.canPay('stand',c)){g.buy('stand');continue;}}
      for(const k of ['recipe','speed','promo','double']){ if(g.isMax(k))continue; const c=g.upCost(k); if(!g.canPay(k,c))continue;
        let gn=gain(k); if((k==='speed'||k==='promo')&&gn<=0){const o=k==='speed'?'promo':'speed'; if(!g.isMax(o)){s[o]++;gn=gain(k)/2;s[o]--;}}
        const dia=g.CC.dia&&g.CC.dia[k]; const pay= dia? 0 : c/Math.max(1e-9,gn); // diamonds: Surabaya only
        if(dia){ if(gn>0&&(!best||1>bs)){best=k;bs=1;} continue;}
        if(gn>0&&pay<P&&(!best||gn/c>bs)){best=k;bs=gn/c;} }
      // stand not max: keep money for stand (only buy cheap stuff: < 20% of stand cost)
      if(best&&!g.isMax('stand')&&!(g.CC.dia&&g.CC.dia[best])&&g.upCost(best)>0.2*g.upCost('stand'))best=null;
      if(!best)break; g.buy(best);}
  }
  const has=k=>S().unlocked.includes(k);
  function deposit(){const s=S(); if(s.money>0){s.bank+=Math.floor(s.money*g.TRANSFER_TAX); dep+=s.money; s.money=0;}}
  function mineShop(){ // spend bank: best diamonds/min per Rp, keep lift >= dig, gudang >= 2 collect intervals
    for(let n=0;n<200;n++){const s=S(),m=s.mine; const opts=[];
      const rate=g.mineRate(), dig=g.digRate(), lift=g.liftV(m.lift);
      for(const k of ['sh0','sh1','sh2']){const c=g.mineCost(k); if(c==null)continue; const i=+k[2]; const d=g.shV(i,m.sh[i]+1)-g.shV(i,m.sh[i]); opts.push([k,c,Math.min(dig+d,lift)-rate,d]);}
      const cl=g.mineCost('lift'); if(cl!=null) opts.push(['lift',cl,Math.min(dig,g.liftV(m.lift+1))-rate, 0]);
      let pick=null;
      const cw=g.mineCost('wh'); if(cw!=null&&g.mineCap()<rate*collectEvery/60*1.5) pick=['wh',cw];
      if(!pick&&cl!=null&&lift<dig) pick=['lift',cl];
      if(!pick){ let b=null,bv=0; for(const o of opts){const v=(o[0]==='lift'?o[2]:o[3])/o[1]; if(v>bv){bv=v;b=o;}} if(b)pick=b; }
      if(!pick||s.bank<pick[1])break; g.mineBuy(pick[0]); }
  }
  const snaps={};
  const END=3*3600+2; let sbyAt=null, yogAt=null, tamAt=null, bpnMaxAt=null, yogMaxAt=null;
  while(t<END){
    t+=dt; T+=dt*1000;
    // ads: take every offer, 3 s watching (no taps)
    if(g.AD.offer&&adWatch<=0){adWatch=3;}
    if(adWatch>0){adWatch-=dt; if(adWatch<=0){const k=g.adKind().k; ads[k]=(ads[k]||0)+1; adN++; g.giveAd();}}
    else { tapAcc+=tapRate*dt; while(tapAcc>=1){tapAcc--; g.tapBrew(360,900);} }
    g.update(dt);
    if(g.diaFly.length){for(const f of g.diaFly){S().diamonds=(S().diamonds||0)+(f.v??1); buyerDia+=(f.v??1);} g.diaFly=[];}
    if(Math.round(t/dt)%20!==0) continue; // decisions once a second
    const s=S();
    shopCity();
    if(!bpnMaxAt&&s.city==='balikpapan'&&g.isMax('stand'))bpnMaxAt=t;
    if(!yogMaxAt&&s.city==='yogyakarta'&&g.isMax('stand'))yogMaxAt=t;
    if(!has('yogyakarta')){ if(g.isMax('stand')){deposit(); if(s.bank>=10e6){s.bank-=10e6;s.unlocked.push('yogyakarta');g.switchCity('yogyakarta');yogAt=t;}} }
    else if(!has('tambang')){ if(g.isMax('stand')||s.city!=='yogyakarta'){deposit(); if(s.bank>=1e6){s.bank-=1e6;s.unlocked.push('tambang');s.mine.at=T;tamAt=t;}} }
    else { if(g.isMax('stand')){deposit();} mineShop();
      if(t-lastCol>=collectEvery){lastCol=t; g.mineTick(); const n=Math.floor(s.mine.stock); s.mine.stock-=n; s.diamonds=(s.diamonds||0)+n; mineDia+=n;}
      if(!has('surabaya')&&(s.diamonds||0)>=400){s.diamonds-=400;s.unlocked.push('surabaya');g.switchCity('surabaya');sbyAt=t;}
    }
    for(const h of [1,2,3]) if(!snaps[h]&&t>=h*3600){const m=s.mine; snaps[h]={city:s.city,stand:s.stand,lantai:m.sh.slice(),lift:m.lift,gudang:m.wh,rate:+g.mineRate().toFixed(2),dig:+g.digRate().toFixed(2),cap:g.mineCap(),dia:s.diamonds|0,bank:Math.round(s.bank),ads:adN};}
  }
  const fm=x=>x==null?'-':(x/60).toFixed(1)+'m';
  return {name,tapRate,bpnMax:fm(bpnMaxAt),yog:fm(yogAt),yogMax:fm(yogMaxAt),tambang:fm(tamAt),surabaya:fm(sbyAt),adsTotal:adN,ads,mineDia,buyerDia,snaps};
}
const bots=[['Hardcore',6,120,7],['Normal',3,300,11],['Santai',1.5,600,23]];
for(const b of bots) console.log(JSON.stringify(run(...b)));
