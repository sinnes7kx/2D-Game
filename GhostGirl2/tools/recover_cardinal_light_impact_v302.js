// Recover the actual v14 light impact (sample 4) for modular weapons.
// Four independently measured masks remove the painted crescent while
// retaining the original head, hair and visible hands. Front/right have
// paint across the dress: blend only the lower region with original sample 5.
// This is an original-art composite, not an exact recovery of hidden pixels.
// The unarmed attack's original painted crescent is never overwritten.
const FACES=["front","back","left","right"];
const curves={
front:[[0,255],[35,195],[48,185],[65,187],[82,191],[92,187],[98,201],[105,202],[112,194],[120,180],[128,175],[133,173],[145,176],[220,256]],
back:[[0,256],[22,100],[29,148],[35,165],[45,174],[60,181],[75,183],[85,187],[92,205],[98,213],[106,211],[114,202],[122,190],[130,191],[140,256],[220,256]],
left:[[0,0],[24,72],[35,74],[50,70],[65,70],[80,74],[89,70],[96,60],[103,60],[109,79],[116,94],[124,105],[132,105],[139,85],[148,0],[220,0]],
right:[[0,255],[25,184],[40,185],[55,185],[70,184],[85,185],[92,185],[99,199],[106,204],[113,194],[120,177],[128,174],[220,256]]
};
function interp(a,y){
  for(let i=1;i<a.length;i++)if(y<=a[i][0])
    return a[i-1][1]+(a[i][1]-a[i-1][1])*(y-a[i-1][0])/(a[i][0]-a[i-1][0]);
  return a.at(-1)[1];
}
function mix(p,q,t){
  if(t===0)return p;
  if(t===1)return q;
  let a=p[3]*(1-t),b=q[3]*t,s=a+b;
  return s>0?[...p.slice(0,3).map((v,i)=>Math.round((v*a+q[i]*b)/s)),Math.round(s)]:[0,0,0,0];
}
// Only remove tiny disconnected remnants; never trim attached hair/dress.
function clearSpecks(p){
  let seen=new Uint8Array(256*220),groups=[];
  for(let i=0;i<seen.length;i++){
    if(seen[i]||p[i*4+3]===0)continue;
    let q=[i];seen[i]=1;
    for(let k=0;k<q.length;k++){
      let j=q[k],x=j%256,y=Math.floor(j/256);
      for(let dy=-1;dy<=1;dy++)for(let dx=-1;dx<=1;dx++){
        let xx=x+dx,yy=y+dy,n=yy*256+xx;
        if(xx>=0&&xx<256&&yy>=0&&yy<220&&!seen[n]&&p[n*4+3]>0){seen[n]=1;q.push(n)}
      }
    }
    groups.push(q);
  }
  let largest=Math.max(...groups.map(q=>q.length));
  if(largest<1000)throw Error("missing body");
  for(let q of groups)if(q.length<100)for(let i of q)p.fill(0,i*4,i*4+4);
}
function clean(p,d,face){
  if(!FACES.includes(face)||p.length!==256*220*4||d.length!==p.length)throw Error("bad input");
  let out=p.slice(),cut=curves[face],dx=face==="front"?-8:face==="right"?-4:0;
  for(let y=0;y<220;y++){
    let edge=interp(cut,y);
    for(let x=0;x<256;x++){
      let k=(y*256+x)*4;
      let a=Math.min(1,Math.max(0,face==="left"?x-edge:edge-x));
      if(face==="back"&&y<29)a=0;
      let px=Array.from(p.slice(k,k+4));
      px[3]=Math.round(px[3]*a);
      if(px[3]===0)px=[0,0,0,0];
      if(face==="front"||face==="right"){
        let y0=face==="front"?137:116,y1=y0+8;
        let t=Math.max(0,Math.min(1,(y-y0)/(y1-y0)));
        let sx=x-dx;
        let donor=sx>=0&&sx<256?Array.from(d.slice((y*256+sx)*4,(y*256+sx)*4+4)):[0,0,0,0];
        px=mix(px,donor,t);
      }
      out.set(px,k);
    }
  }
  clearSpecks(out);
  // A central head region stays exactly original for all opaque pixels.
  const box={front:[105,45,165,84],back:[105,48,160,79],left:[94,40,130,79],right:[125,30,166,77]}[face];
  let protectedPixels=0;
  for(let y=box[1];y<=box[3];y++)for(let x=box[0];x<=box[2];x++){
    let k=(y*256+x)*4;
    if(p[k+3]<249)continue;
    for(let j=0;j<4;j++)if(p[k+j]!==out[k+j])throw Error("protected head pixel changed");
    protectedPixels++;
  }
  if(protectedPixels<100)throw Error("head protection box empty");
  return {out,protectedPixels};
}
if(typeof module!=="undefined")module.exports={clean,FACES};
if(typeof require!=="undefined"&&typeof module!=="undefined"&&require.main===module){
  const fs=require("fs"),path=require("path");
  const codec=fs.readFileSync(path.join(__dirname,"cardinal_png_polish_v295.js"),"utf8");
  const {unpack,pack}=new Function(codec+"\nreturn {unpack,pack};")();
  const root=path.join(__dirname,"../assets/ghost"),dest=path.join(root,"cardinal_actions_v299");
  fs.mkdirSync(dest,{recursive:true});
  const read=(face,i)=>unpack(new Uint8Array(fs.readFileSync(path.join(root,"combat_v14","attack_unarmed_light_"+face+"_0"+i+".png")))).p;
  for(let face of FACES){
    const {out}=clean(read(face,4),read(face,5),face),png=pack(256,220,out),round=unpack(png).p;
    if(out.some((v,i)=>v!==round[i]))throw Error("roundtrip");
    fs.writeFileSync(path.join(dest,"light_impact_"+face+"_04.png"),png);
  }
}