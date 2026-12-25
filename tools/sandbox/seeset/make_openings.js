// 64 fight openings (2.5 s each, normal and Astraeus, four bar widths) as BlueFisch captures them,
//   with the true bar and fish: does the reader learn the right width?   node make_openings.js <out dir>
//   then node eval_openings.js <out dir>
const {chromium}=require('playwright'),fs=require('fs'),path=require('path');
(async()=>{const b=await chromium.launch();
const jobs=[];for(const rod of ['normal','astraeus'])for(const bw of [22,30,45,60])jobs.push([rod,bw]);
const out=process.argv[2];fs.mkdirSync(out,{recursive:true});
await Promise.all([0,1,2,3].map(async w=>{const p=await b.newPage({viewport:{width:1920,height:1080}});
 await p.goto('file://'+path.resolve(__dirname,'..','rod-lab.html'));await p.waitForTimeout(600);
 await p.evaluate(()=>game.pause(true));
 for(let j=w;j<jobs.length;j+=4){const[rod,bw]=jobs[j];
  await p.evaluate(([r,bw])=>{game.rod(r);game.set({bw,fs:4})},[rod,bw]);
  for(let f=0;f<8;f++){const r=await p.evaluate(()=>{const cv=document.getElementById('cv').getContext('2d');game.reset();for(let i=0;i<20;i++)step(1/60);let o='',m=[];const G=[];
    for(let k=0;k<75;k++){const s0=game.state();const c=(s0.barL+s0.barR)/2;game.hold(Math.random()<0.15?!s0.held:c<s0.fish);step(1/60);step(1/60);draw();const s=game.state();m.push([s.barL-579,s.barR-579,s.fish-579]);G.push(cv.getImageData(579,910,762,29).data)}
    const all=new Uint8Array(75*762*29*4);G.forEach((d,i)=>all.set(d,i*762*29*4));for(let i=0;i<all.length;i+=32768)o+=String.fromCharCode.apply(null,all.subarray(i,i+32768));return{m,o:btoa(o)}});
   const buf=Buffer.from(r.o,'base64');for(let i=0;i<buf.length;i+=4){const t=buf[i];buf[i]=buf[i+2];buf[i+2]=t}
   fs.writeFileSync(`${out}/${rod}_${bw}_${f}.bin`,buf);fs.writeFileSync(`${out}/${rod}_${bw}_${f}.json`,JSON.stringify(r.m))}}}));
await b.close()})();
