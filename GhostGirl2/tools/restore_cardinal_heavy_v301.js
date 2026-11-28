// Restore missing crown pixels of the existing clean heavy body poses from
// the original light-attack artwork. No new character art or baked weapons.
// Fixed per-cell registration selected against overlapping original hair.
// Preserve original heavy arms, torso and skirt below the blend band exactly
// (integer translation only). All output frames are 256x220 RGBA.
const REG={
 front:[[0,0,0],[0,0,0],[0,0,0],[0,0,0],[0,0,0],[0,0,0],[0,0,0],[0,0,0]],
 back:[[7,-4,22],[6,-6,26],[2,-2,22],[5,-10,28],[2,-4,20],[2,-4,20],[6,-4,26],[6,-4,26]],
 left:[[7,-2,36],[2,-4,30],[2,-6,34],[6,2,30],[2,0,34],[2,0,34],[2,-4,32],[7,-4,32]],
 right:[[7,0,24],[6,2,22],[5,0,18],[5,2,22],[5,-8,18],[5,-8,18],[1,0,24],[6,4,20]]
};
const SHIFT={front:16,back:24,left:36,right:20};
function restoreHeavy(t,d,face,f){
 const [donor,dx,dy]=REG[face][f],shift=SHIFT[face],out=new Uint8Array(t.length);
 for(let y=0;y<220;y++)for(let x=0;x<256;x++){
   let ty=y-shift,xx=x+dx,yy=ty+dy,k=(y*256+x)*4,i=(ty*256+x)*4,j=(yy*256+xx)*4;
   // At y>=30 in the original heavy frame all RGBA bytes are copied.
   if(ty>=30&&ty<220){out.set(t.subarray(i,i+4),k);continue;}
   let w=face==="front"?0:ty<8?1:ty<30?(30-ty)/22:0;
   let a=ty>=0&&ty<220?t[i+3]/255:0,b=xx>=0&&xx<256&&yy>=0&&yy<220?d[j+3]/255:0;
   let aa=a*(1-w)+b*w;out[k+3]=Math.round(aa*255);
   for(let q=0;q<3;q++)out[k+q]=aa>0?Math.round(((a?t[i+q]:0)*a*(1-w)+(b?d[j+q]:0)*b*w)/aa):0;
 }
 return out;
}
if(typeof module!=="undefined")module.exports={REG,SHIFT,restoreHeavy};
if(typeof require!=="undefined"&&typeof module!=="undefined"&&require.main===module){
 const fs=require("fs"),path=require("path"),codec=fs.readFileSync(path.join(__dirname,"cardinal_png_polish_v295.js"),"utf8");
 const {unpack,pack}=new Function(codec+"\nreturn {unpack,pack};")();
 const root=path.join(__dirname,"../assets/ghost"),dest=path.join(root,"cardinal_actions_v299");
 fs.mkdirSync(dest,{recursive:true});
 for(const face of Object.keys(REG))for(let i=0;i<8;i++){
   const suffix=face+"_"+String(i).padStart(2,"0")+".png",donor=REG[face][i][0];
   const t=unpack(new Uint8Array(fs.readFileSync(path.join(root,"weapon_combat_body_v110","heavy_"+suffix)))).p;
   const d=unpack(new Uint8Array(fs.readFileSync(path.join(root,"combat_v14","attack_unarmed_light_"+face+"_"+String(donor).padStart(2,"0")+".png")))).p;
   const out=restoreHeavy(t,d,face,i),png=pack(256,220,out),round=unpack(png).p;
   if(out.some((v,j)=>v!==round[j]))throw Error("PNG roundtrip");
   fs.writeFileSync(path.join(dest,"heavy_"+suffix),png);
 }
}
