// Sequences of consecutive lab frames (as BlueFisch captures them) with the truth, for testing
//   anything that carries information from one frame to the next (search windows, the filter).
//   node make_seq.js <out dir> [frames per rod]   - the game is stepped 50 ms between frames
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const out=process.argv[2],N=+(process.argv[3]||150);
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1920,height:1080}});
await p.goto('file://'+path.resolve(__dirname,'..','rod-lab.html'));await p.waitForTimeout(800);
fs.mkdirSync(out,{recursive:true});const meta=[];let k=0;
for(const [rod,bw] of [['normal',39],['astraeus',80],['astraeus',45],['apollo',40],['lullaby',68]]){
 await p.evaluate(([r,bw])=>{game.rod(r);game.set({bw,fs:6});game.reset()},[rod,bw]);
 let held=false;
 for(let i=0;i<N;i++){
  // a crude player: hold when the fish is right of the bar's middle (so the bar moves like in a fight)
  const r=await p.evaluate(h=>{game.hold(h);const st=game.state();const d=Array.from(document.getElementById('cv').getContext('2d').getImageData(579,910,762,29).data);return{st,d}},held);
  held=r.st.fish>(r.st.barL+r.st.barR)/2;
  const buf=Buffer.alloc(762*29*4);for(let j=0;j<762*29;j++){buf[j*4]=r.d[j*4+2];buf[j*4+1]=r.d[j*4+1];buf[j*4+2]=r.d[j*4];buf[j*4+3]=255}
  fs.writeFileSync(path.join(out,`${k}.bin`),buf);
  meta.push({k,seq:rod+bw,i,t:i*0.05,rod,bw,barL:r.st.barL-579,barR:r.st.barR-579,fish:r.st.fish-579});k++;
  await p.waitForTimeout(50)}}
fs.writeFileSync(path.join(out,'meta.json'),JSON.stringify(meta));await b.close()})();
