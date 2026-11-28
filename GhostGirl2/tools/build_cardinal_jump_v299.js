// Original clean cardinal jump variant builder (not a painted animation).
// Uses the eight original weaponless walk cells. Preserve the upper 151 rows
// pixel-exact, gently tuck the lower dress/feet at the apex. No weapons, halo,
// mirrored artwork, or generated face. Premultiplied-alpha resampling avoids
// pulling RGB from transparent pixels into the silhouette.
// Run from the repository with Node; output lives in cardinal_actions_v299.
const scales=[0.92,1.0,0.87,0.72,0.68,0.78,0.96,0.90];
const pivot=150;
function jumpPixels(p,w,h,f){
  if(w!==256||h!==220||!Number.isInteger(f)||f<0||f>7)throw Error("Invalid source cell");
  const s=scales[f],out=p.slice();
  for(let y=pivot+1;y<h;y++){
    let src=pivot+(y-pivot)/s,y0=Math.floor(src),t=src-y0;
    for(let x=0;x<w;x++){
      let q=(y*w+x)*4,i=(y0*w+x)*4,j=i+w*4;
      let a=y0<h?p[i+3]:0,b=y0+1<h?p[j+3]:0,alpha=a*(1-t)+b*t;
      out[q+3]=Math.round(alpha);
      for(let k=0;k<3;k++)out[q+k]=alpha>0?Math.round(((y0<h?p[i+k]:0)*a*(1-t)+(y0+1<h?p[j+k]:0)*b*t)/alpha):0;
    }
  }
  for(let i=0;i<(pivot+1)*w*4;i++)if(out[i]!==p[i])throw Error("Upper pose changed");
  return out;
}
if(typeof module!=="undefined")module.exports={jumpPixels,scales,pivot};
if(typeof require!=="undefined"&&typeof module!=="undefined"&&require.main===module){
  const fs=require("fs"),path=require("path");
  const codec=fs.readFileSync(path.join(__dirname,"cardinal_png_polish_v295.js"),"utf8");
  const {unpack,pack}=new Function(codec+"\nreturn {unpack,pack};")();
  const root=path.join(__dirname,"../assets/ghost"),dest=path.join(root,"cardinal_actions_v299");
  fs.mkdirSync(dest,{recursive:true});
  for(const face of ["front","back","left","right"])for(let i=0;i<8;i++){
    const suffix=face+"_"+String(i).padStart(2,"0")+".png";
    const {w,h,p}=unpack(new Uint8Array(fs.readFileSync(path.join(root,"weapon_body_v110","walk_"+suffix))));
    const out=jumpPixels(p,w,h,i),png=pack(w,h,out),round=unpack(png).p;
    if(out.some((v,j)=>v!==round[j]))throw Error("PNG roundtrip");
    fs.writeFileSync(path.join(dest,"jump_"+suffix),png);
  }
}
