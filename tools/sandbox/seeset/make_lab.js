// Builds the base reader's lab test set: N moments per rod, each saved as exactly what BlueFisch
//   captures at 1920x1080 (762 x 29 px from (579, 910), top-down BGRA) plus the true bar and fish.
//   node make_lab.js <out dir> [per rod]
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const out=process.argv[2],N=+(process.argv[3]||50);
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1920,height:1080}});
await p.goto('file://'+path.resolve(__dirname,'..','rod-lab.html'));await p.waitForTimeout(800);
fs.mkdirSync(out,{recursive:true});const meta=[];let k=0;
for(const rod of ['normal','astraeus','apollo','lullaby']){await p.evaluate(r=>game.rod(r),rod);
 for(let i=0;i<N;i++){
  const bw=[30,45,60,80][i%4],fs_=[3,5,8][i%3];
  await p.evaluate(([bw,fs])=>{game.set({bw,fs});game.hold(Math.random()<0.5)},[bw,fs_]);
  await p.waitForTimeout(250+Math.random()*600);
  const r=await p.evaluate(()=>{game.pause(true);const st=game.state();const d=Array.from(document.getElementById('cv').getContext('2d').getImageData(579,910,762,29).data);game.pause(false);return{st,d}});
  const buf=Buffer.alloc(762*29*4);for(let j=0;j<762*29;j++){buf[j*4]=r.d[j*4+2];buf[j*4+1]=r.d[j*4+1];buf[j*4+2]=r.d[j*4];buf[j*4+3]=255}
  fs.writeFileSync(path.join(out,`${k}.bin`),buf);
  meta.push({k,src:'lab',rod,bw,barL:r.st.barL-579,barR:r.st.barR-579,fish:r.st.fish-579});k++}}
fs.writeFileSync(path.join(out,'meta.json'),JSON.stringify(meta));await b.close()})();
