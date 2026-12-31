// Typt's real page, letter by letter, see-through: node typt7.js [set...]
const {chromium}=require('playwright'); const fs=require('fs'); const D=__dirname+'/',O=D+'out/'; fs.mkdirSync(O,{recursive:true}); const SITE=process.env.SITE;
const LK=n=>JSON.parse(fs.readFileSync(`${D}st-${n}.json`,'utf8')); const b64=f=>fs.readFileSync(f).toString('base64');
const SETS={file:{t:'poster a2',hide:1},sum:{t:'1250*1.15',hide:1},inch:{t:'25 cm',hide:1},col:{t:'#C4623A',hide:1},ico:{t:'coffee',hide:2},emo:{t:'party',scope:'Emoji'},keys:{t:'حخسفثق',hide:1},text:{t:'thanks',hide:1},qr:{t:'qr code',hide:1},ar:{t:'قهوة',ar:1,hide:2},arui:{t:'قهوة',ar:1,ui:1,hide:2},app:{t:'kept',hide:1},clip:{view:'clip',t:''},
 ...Object.fromEntries(['windows','mac','liquid-glass','aero','clear','linux','kashkool','frosted'].map(l=>['look-'+l,{t:'coffee',look:l,last:1,hide:2}]))};
(async()=>{ const b=await chromium.launch({channel:'msedge'}); let out={}; try{out=JSON.parse(fs.readFileSync(O+'sizes.json'))}catch(e){} const want=process.argv.slice(2); const q=await b.newPage({viewport:{width:400,height:400},deviceScaleFactor:1}); for(const [n,c] of [['party-a','🎉'],['party-b','🥳']]){await q.setContent(`<body style="margin:0;background:transparent"><div id=e style="display:inline-block;font:200px 'Segoe UI Emoji';line-height:1.3">${c}</div>`);await q.waitForTimeout(200);await q.locator('#e').screenshot({path:O+n+'.png',omitBackground:true});} await q.close();
 for(const [set,c] of Object.entries(SETS)){ if(want.length&&!want.includes(set)) continue; out[set]=[];
  const p=await b.newPage({viewport:{width:1000,height:1100},deviceScaleFactor:2}); p.on('pageerror',e=>console.log('ERR',e.message));
  await p.addInitScript(ar=>{window.__out=[];window.chrome={webview:{postMessage(m){window.__out.push(m);window.__onpost&&window.__onpost(m)},addEventListener(t,f){window.__in=f},removeEventListener(){}}}; try{localStorage.setItem('kk-bar-texts',JSON.stringify([{w:'thanks',t:'Thank you for your order! It is roasted this Thursday and at your door by Sunday.'}])); if(ar)localStorage.setItem('kk-lang','"ar"');}catch(e){}},c.ar);
  await p.goto(SITE+'/'+(c.ui?'ar/':'')+'bar.html'+(c.ar?'?lang=ar':''),{waitUntil:'load'}); await p.waitForTimeout(900);
  const icons={kept:b64(D+'ick.png')}, th={10:b64(D+'th10.png'),11:b64(D+'th11.png'),12:b64(D+'th12.png')}, now=Date.now(),S=1000;
  const list=[[10,'i','1720 × 524',now-3*S,0],[20,'t','#C4623A',now-600*S,0],[11,'i','800 × 800',now-900*S,0],[21,'t','orders@example.com',now-1500*S,0],[12,'i','1200 × 1700',now-2400*S,0],[22,'t','قهوة محمّصة على مهل',now-3000*S,0]];
  await p.evaluate(({icons,ar,LG,list,th})=>{ const send=m=>window.__in({data:m}); window.__send=send;
    const F=[['C:\\DUNE\\Posters\\Poster A2.png','Poster A2.png',0],['C:\\DUNE\\Posters\\Print\\Poster A2 proof.pdf','Poster A2 proof.pdf',0],['C:\\DUNE\\Archive\\Poster A2 first idea.png','Poster A2 first idea.png',0]];
    window.__onpost=m=>{const a=m.split('\t');
      if(a[0]==='clips')setTimeout(()=>send({type:'clips',seq:+a[1],list:a[2]?[]:list}),5); if(a[0]==='thumb'&&th[a[1]])setTimeout(()=>send({type:'thumb',id:+a[1],png:th[a[1]]}),5);
      if(a[0]==='files'){const w=a[2].toLowerCase().split(' ');const l=F.filter(f=>w.every(x=>f[1].toLowerCase().includes(x)));setTimeout(()=>send({type:'files',seq:+a[1],total:l.length,list:l.slice(0,+a[3])}),5);}
      if(a[0]==='icon'&&icons[a[1]])setTimeout(()=>send({type:'icon',id:a[1],png:icons[a[1]]}),5);};
    send({type:'state',can:13,keys:1,clip:true,version:'1.1.4',ok:true,snipt:true,lang:ar?'ar':'en'}); send({type:'glass',on:LG.glass?1:0,round:1}); send(LG); send({type:'apps',list:[['kept','Kept'],['calc','Calculator'],['settings','Settings']]}); send({type:'show'}); document.documentElement.dataset.theme='dark'; },{icons,ar:c.ar,LG:LK(c.look||'liquid-glass'),list,th});
  await p.waitForTimeout(700);
  if(c.view){await p.evaluate(v=>window.__send({type:'show',view:v}),c.view);await p.waitForTimeout(1300);}
  if(c.scope){await p.evaluate(s=>{const t=[...document.querySelectorAll('#bar button')].find(b=>b.textContent.trim()==s);t&&t.click();},c.scope);await p.waitForTimeout(700);}
  const hide=k=>k?p.evaluate(k=>{for(const el of document.querySelectorAll('#bar h2')) if((k==1?/logos|icons|emoji|flags|شعارات|أيقونات/i:/logos|emoji|flags|شعارات|إيموجي/i).test(el.textContent.trim())){el.style.display='none'; if(el.nextElementSibling) el.nextElementSibling.style.display='none';}},k):0;
  let i=0; const snap=async()=>{const h=Math.ceil(await p.evaluate(()=>document.querySelector('#bar').getBoundingClientRect().height)); await p.screenshot({path:`${O}${set}-${i++}.png`,omitBackground:true,clip:{x:0,y:0,width:993,height:h}}); out[set].push(h);};
  if(!c.last) await snap();
  const L=[...c.t]; for(let k=0;k<L.length;k++){ await p.type('#bar input',L[k]); const last=k==L.length-1; if(c.last&&!last) continue; await p.waitForTimeout(last?1500:450); await hide(c.hide); if(last&&(set=='ico'||set.startsWith('look')||set.startsWith('ar'))){const r=await p.evaluate(()=>{const h=[...document.querySelectorAll('#bar h2')].find(e=>/icons|أيقونات/i.test(e.textContent)&&e.style.display!='none');const b=h.nextElementSibling.children[1].getBoundingClientRect();return [b.x+b.width/2,b.y+b.height/2]});await p.evaluate(r=>{const e=document.elementFromPoint(r[0],r[1]);e&&e.dispatchEvent(new PointerEvent('pointermove',{bubbles:true,clientX:r[0],clientY:r[1],movementX:1,movementY:1,pointerType:'mouse'}))},r);await p.waitForTimeout(500);} await snap(); }
  if(set=='file'){await p.keyboard.press('Control+k');await p.waitForTimeout(700);await snap();}
  if(set=='clip'){for(let k=0;k<4;k++){await p.keyboard.press('ArrowDown');await p.waitForTimeout(500);await snap();}}
  console.log(set,out[set].join(' ')); await p.close(); }
 fs.writeFileSync(O+'sizes.json',JSON.stringify(out)); await b.close(); })();
