// Recover the original hair crowns split across adjacent exported atlas rows.
// Input: clean v110 heavy bodies and original v14 heavy cells.
// Original body pixels are translated, not redrawn. The old 4th impact sample
// already reuses source 5 to avoid baked crescent paint; recover that same cap.
// A crown is accepted only when its bottom silhouette aligns with the next
// row's top silhouette. No synthesized faces or mirrored source art.
const FACES=["front","back","left","right"];
function bounds(p,y,t=32){
  let x0=256,x1=-1;
  for(let x=0;x<256;x++)if(p[(y*256+x)*4+3]>t){x0=Math.min(x0,x);x1=x}
  return [x0,x1];
}
function recover(p,prev){
  if(p.length!==256*220*4||prev&&prev.length!==p.length)throw Error("bad cell");
  let bot=219;while(bot>=0&&bounds(p,bot)[1]<0)bot--;
  let top=0;while(top<220&&bounds(p,top)[1]<0)top++;
  if(bot<top)throw Error("empty body");
  let capStart=213;
  if(prev)while(capStart>185&&bounds(prev,capStart-1,5)[1]>=0)capStart--;
  let cap=213-capStart,shift=200-bot;
  let fit=null;
  if(cap){
    let a=bounds(prev,212),b=bounds(p,top);
    if(a[1]<0||Math.abs(a[0]-b[0])>20||Math.abs(a[1]-b[1])>20)
      throw Error("nonmatching crown seam: "+a+" / "+b);
    if(Math.abs(a[0]-b[0])>12||Math.abs(a[1]-b[1])>12){
      const scale=(b[1]-b[0])/(a[1]-a[0]);
      if(scale<0.8||scale>1.3)throw Error("crown scale exceeds safe limit");
      fit={source:a[0],target:b[0],scale};
    }
  }
  if(top+shift-cap<3)throw Error("cap exceeds canvas");
  let out=new Uint8Array(p.length);
  for(let y=0;y<220;y++){
    let dest=y+shift;
    if(dest>=0&&dest<220)out.set(p.slice(y*1024,y*1024+1024),dest*1024);
    else if(bounds(p,y,5)[1]>=0)throw Error("clipped source row");
  }
  if(cap)for(let y=0;y<cap;y++){
    let dest=top+shift-cap+y;
    if(!fit)out.set(prev.slice((capStart+y)*1024,(capStart+y+1)*1024),dest*1024);
    else for(let x=0;x<256;x++){
      const sx=fit.source+(x-fit.target)/fit.scale,ix=Math.floor(sx),t=sx-ix;
      const i=(capStart+y)*1024+ix*4,j=i+4,k=dest*1024+x*4;
      const a=ix>=0&&ix<256?prev[i+3]:0,b=ix+1>=0&&ix+1<256?prev[j+3]:0,alpha=a*(1-t)+b*t;
      out[k+3]=Math.round(alpha);
      for(let c=0;c<3;c++)out[k+c]=alpha>0?Math.round(((a?prev[i+c]*a*(1-t):0)+(b?prev[j+c]*b*t:0))/alpha):0;
    }
  }
  // Body core must remain byte-identical after translation.
  for(let y=top;y<=bot;y++)for(let x=0;x<1024;x++)
    if(out[(y+shift)*1024+x]!==p[y*1024+x])throw Error("body changed");
  return {out,shift,cap,top,bot,capStart,fit};
}
if(typeof module!=="undefined")module.exports={recover,bounds,FACES};
if(typeof require!=="undefined"&&typeof module!=="undefined"&&require.main===module){
  const fs=require("fs"),path=require("path");
  const codec=fs.readFileSync(path.join(__dirname,"cardinal_png_polish_v295.js"),"utf8");
  const {unpack,pack}=new Function(codec+"\nreturn {unpack,pack};")();
  const root=path.join(__dirname,"../assets/ghost"),dest=path.join(root,"cardinal_actions_v299");
  fs.mkdirSync(dest,{recursive:true});
  const read=p=>unpack(new Uint8Array(fs.readFileSync(path.join(root,p)))).p;
  for(let n=0;n<FACES.length;n++)for(let i=0;i<8;i++){
    let face=FACES[n],sample=i===4?5:i;
    const p=read("weapon_combat_body_v110/heavy_"+face+"_0"+i+".png");
    const prev=n?read("combat_v14/attack_unarmed_heavy_"+FACES[n-1]+"_0"+sample+".png"):null;
    const {out}=recover(p,prev),png=pack(256,220,out),round=unpack(png).p;
    if(out.some((v,j)=>v!==round[j]))throw Error("PNG roundtrip");
    fs.writeFileSync(path.join(dest,"heavy_"+face+"_0"+i+".png"),png);
  }
}