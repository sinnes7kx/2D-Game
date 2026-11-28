// Weaponless backstep variants from the original clean walk cells.
// This is procedural pose deformation, not newly hand-painted art.
// Hair, dress and face remain original pixels in source space. A modest
// whole-body lean and compression follow the retreat's anticipation/recovery.
// The same forward transform is used for every attached wrist guide.
const samples=[0,1,2,3,4,5,6,7];
const compress=[1.0,0.96,0.88,0.80,0.83,0.91,0.98,1.0];
const lean=[0,0.015,0.045,0.068,0.060,0.035,0.014,0];
const pivot=208;
function dodgeTransform(x,y,face,f){
  const side=face==="left"?-1:face==="right"?1:0;
  const dy=y-pivot;
  return [x+side*lean[f]*dy,pivot+dy*compress[f]];
}
function dodgePixels(p,w,h,face,f){
  if(w!==256||h!==220||!Number.isInteger(f)||f<0||f>7||!["front","back","left","right"].includes(face))throw Error("Invalid source cell");
  const side=face==="left"?-1:face==="right"?1:0;
  const out=new Uint8Array(p.length);
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
    let sy=pivot+(y-pivot)/compress[f],sx=x-side*lean[f]*(sy-pivot);
    let x0=Math.floor(sx),y0=Math.floor(sy),fx=sx-x0,fy=sy-y0;
    let a=0,channels=[0,0,0];
    for(let j=0;j<2;j++)for(let i=0;i<2;i++){
      let xx=x0+i,yy=y0+j;if(xx<0||xx>=w||yy<0||yy>=h)continue;
      let weight=(i?fx:1-fx)*(j?fy:1-fy),k=(yy*w+xx)*4;
      let aa=p[k+3]*weight;a+=aa;
      for(let c=0;c<3;c++)channels[c]+=p[k+c]*aa;
    }
    let k=(y*w+x)*4;out[k+3]=Math.round(a);
    for(let c=0;c<3;c++)out[k+c]=a>0?Math.round(channels[c]/a):0;
  }
  if(f===0||f===7)return p.slice();
  return out;
}
if(typeof module!=="undefined")module.exports={dodgePixels,dodgeTransform,samples,compress,lean,pivot};
if(typeof require!=="undefined"&&typeof module!=="undefined"&&require.main===module){
  const fs=require("fs"),path=require("path");
  const codec=fs.readFileSync(path.join(__dirname,"cardinal_png_polish_v295.js"),"utf8");
  const {unpack,pack}=new Function(codec+"\nreturn {unpack,pack};")();
  const root=path.join(__dirname,"../assets/ghost"),dest=path.join(root,"cardinal_actions_v299");
  fs.mkdirSync(dest,{recursive:true});
  for(const face of ["front","back","left","right"])for(let i=0;i<8;i++){
    const suffix=face+"_"+String(i).padStart(2,"0")+".png";
    const {w,h,p}=unpack(new Uint8Array(fs.readFileSync(path.join(root,"weapon_body_v110","walk_"+face+"_"+String(samples[i]).padStart(2,"0")+".png"))));
    const out=dodgePixels(p,w,h,face,i),png=pack(w,h,out),round=unpack(png).p;
    if(out.some((v,j)=>v!==round[j]))throw Error("PNG roundtrip");
    fs.writeFileSync(path.join(dest,"dodge_"+suffix),png);
  }
}