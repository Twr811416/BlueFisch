// The reader and filter (bfcore.js) on make_openings.js's fights. Fails if any ends on a wrong width.
//   node eval_openings.js <dir>
const fs=require('fs'),path=require('path'),C=require('../bfcore.js'),D=process.argv[2];
let tot=0,good=0,fishOk=0,bad=[];
for(const f of fs.readdirSync(D).filter(f=>f.endsWith('.json'))){
 const m=JSON.parse(fs.readFileSync(path.join(D,f))),b=fs.readFileSync(path.join(D,f.replace('.json','.bin')));
 const px=new Uint32Array(b.buffer.slice(b.byteOffset,b.byteOffset+b.length)),T=C.makeTrk(),N=762*29;let lf=-1,wrong=0;
 m.forEach((q,k)=>{const w=q[1]-q[0],mid=(q[0]+q[1])/2;T('update',C.see(px.subarray(k*N,(k+1)*N),762,29,T('get').barW,lf),1+k/30,762);
  const g=T('get');lf=g.fishOk?g.fish:-1;tot++;const wOk=Math.abs(g.barW-w)<.1*w;
  if(g.ok&&wOk&&Math.abs(g.barMid-mid)<23)good++;if(g.fishOk&&Math.abs(g.fish-q[2])<15)fishOk++;if(k>=37&&!wOk)wrong++});
 if(wrong>10)bad.push(f)}
if(!tot){console.log('FAIL no fights in',D);process.exit(1)}
console.log((bad.length?'FAIL ':'ok   ')+`bar right ${(100*good/tot).toFixed(1)}%, fish ${(100*fishOk/tot).toFixed(1)}%, wrong width in ${bad.length} fights`,bad.join(' '));
process.exit(bad.length?1:0)
