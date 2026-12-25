// Runs the rod lab (rod-lab.html) for the Wine test: the lab plays in a headless browser at
//   1920x1080; each frame goes to <dir>/frame.jpg (written then renamed, so it is never half
//   written) for the stand-in Roblox window (standin.ahk) to show, and the mouse button the
//   stand-in received (<dir>/in.txt: 1 held, 0 not) drives the lab's bar. <dir>/log.txt gets the
//   true positions and every fight's end, to check BlueFisch against.
//   node bridge.js <dir> <rod> [seconds] [settings JSON, e.g. {"bw":50,"sh":4}]
const {chromium}=require('playwright'),fs=require('fs'),path=require('path');
const [dir,rod,secs,setJ]=process.argv.slice(2);
(async()=>{
 const b=await chromium.launch();const p=await b.newPage({viewport:{width:1920,height:1080}});
 await p.goto('file://'+path.join(__dirname,'rod-lab.html'));await p.waitForTimeout(500);
 await p.evaluate(([r,s])=>{window.game.rod(r);if(s)window.game.set(JSON.parse(s));window.game.macro(true);window.game.reset()},[rod||'normal',setJ||'']);
 const log=fs.createWriteStream(path.join(dir,'log.txt'));const end=Date.now()+(+secs||120)*1000;
 let n=0,t0=Date.now(),lastC=0,lastL=0,lastLog=0,lastF=0,lastLive=0;const frames=[];
 while(Date.now()<end){
  let held='0';try{held=fs.readFileSync(path.join(dir,'in.txt'),'utf8').trim()}catch(e){}
  const st=await p.evaluate(h=>{window.game.hold(h==='1');return Object.assign(window.game.state(),{phase:window.game.phase(),img:document.getElementById('cv').toDataURL('image/jpeg',0.9)})},held);
  fs.writeFileSync(path.join(dir,'frame.tmp'),Buffer.from(st.img.split(',')[1],'base64'));fs.renameSync(path.join(dir,'frame.tmp'),path.join(dir,'frame.jpg'));
  n++;const now=Date.now();
  // the recording the lab plays back (10 a second): [s, bar left, bar right, fish, progress, held, in a fight]
  if(now-lastF>=100){lastF=now;frames.push([+((now-t0)/1000).toFixed(2),Math.round(st.barL),Math.round(st.barR),Math.round(st.fish),Math.round(st.prog),st.held?1:0,st.phase==='reel'?1:0])}
  if(st.catches>lastC){log.write(`${now-t0}\tcaught\n`);lastC=st.catches}
  if(st.losses>lastL){log.write(`${now-t0}\tgot away\n`);lastL=st.losses}
  // the run so far, once a second, for the lab's live view (live.json)
  if(now-lastLive>=1000){lastLive=now;fs.writeFileSync(path.join(dir,'live.tmp'),JSON.stringify({frames}));fs.renameSync(path.join(dir,'live.tmp'),path.join(dir,'live.json'))}
  if(n%100===0)log.write(`${now-t0}\tframes/s ${(n/((now-t0)/1000)).toFixed(1)}\n`);
  if(now-lastLog>=250){lastLog=now;log.write(`${now-t0}\t${st.phase}\tbar ${Math.round(st.barL)}-${Math.round(st.barR)}\tfish ${Math.round(st.fish)}\tprog ${Math.round(st.prog)}\theld ${st.held?1:0}\n`)}
 }
 const st=await p.evaluate(()=>window.game.state());

 fs.writeFileSync(path.join(dir,'run.json'),JSON.stringify({rod:rod||'normal',settings:setJ?JSON.parse(setJ):{},caught:st.catches,gotAway:st.losses,onFish:Math.round(st.on*100),frames}));
 log.write(`end\tcaught ${st.catches}\tgot away ${st.losses}\ton fish ${Math.round(st.on*100)}%\tframes/s ${(n/((Date.now()-t0)/1000)).toFixed(1)}\n`);log.end();
 await b.close();
})();
