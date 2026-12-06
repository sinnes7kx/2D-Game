// Offline pose compositor for the 8x7 hare atlas. Original cropped painted source palette and rows.
// This is an offline authoring helper, not a game-time dependency.
const PALETTE="AAAAAG9YS/5OODD+j3Zq/lhEOP16Y1P+Y0g7/oNoWP9lS0b9iGll/1tIQv2agnL9o4d3/LCYi/9FLCb/PCcj/y0aEv9sVDz/fWZi/GNVTUNjODf/jHVc/62Ue/9WRzOJWUtJSDQhGv9XRTbLU0lFkGlXTWtxVk+Lb2VSK21gVVV7ZlbRlIWD/zcrKc9HPDVHSzgpa0U5M5VMOiyqVkQxa1FLRitYSUXPWlZLFGdaVBRrZVIUd2JoQINbWP+Rd25HkH1vx5CJhpWqioX/wqWN/zkxMddNPDIUVEU3SlNINqpaVUyLWFNJy11TTfVgS0tVdl1Ty3JkVWuReGhrl32A/5KHgUCck4MrrZuTFLOjof8eDAv/Iw8AFDMaHGs7KSlANyonazowMf9ELhj/QyIma0A0GlVIMxxrSTk4K0o1LMBKQywUVE9Da19QPCtcUElAZUk+qm1HVBRjT09rYU9M13RMY6p5SmHsalI/qmNZUStuWlOqdG9TlXlpXqp3bm0rcmVhlXhxVqp3eHNVfXRz/4JLTv+Oal0rg2paqoJkZ5WKfHoUgnJzqpmAchSPgG4rlYFhQJOEYoGSgWnAl42HFJqRfxSZkY2BoWJp/6Nyd/+ufYX/oId5lb2gg/+7sK3/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
const ROWS=[[2,21,"IzQlQgAAAAAlIkg="],[3,21,"IhBJNBMAAEdECgIk"],[4,21,"GzoEDwJWAEYPCAgCTg=="],[5,21,"KGMBAgIIZ0sOAQkIGw=="],[6,22,"MCEBAgIJCAIJPwEKaA=="],[7,22,"MSEyFA4BAwgJAwkBHg=="],[8,22,"YgN0CQgUDBQBAwkBEw=="],[9,22,"LANzcmQUCQkGAwUIEw=="],[10,23,"YAkJLhQIMgIBAQQT"],[11,23,"bzwDCRQGDQYCEQRS"],[12,24,"QAUJCQIFAw4CAiM="],[13,25,"QV4BBAUDAgICNg=="],[14,27,"HwgFAwYEBBc="],[15,28,"HS4DCAQKBBws"],[16,28,"VVkJAQEBEQQFFx4="],[17,29,"WC4BAQMWFgEEAT0="],[18,29,"GwECBAULFQEFAQYr"],[19,29,"NwQCBgERShAVAwUd"],[20,28,"ZQEEBAEFAQcGBQsFFR4="],[21,17,"WxMTHB8fHioAAAAdAQEBBQwFAQUHCwUFYQ=="],[22,14,"KFE5OgEBAQEBARIaWiACBgcLBxUNAwEBAwcDBR8="],[23,12,"KjgKCgQKCgQEBAQEBAQEBQECBgMLAwsDBAYDCw0FJw=="],[24,11,"GFcICAoBAQEKBAQCAgYCAgQDAQgCAwwyCxISAwMDICw="],[25,10,"OwgICgQEBAQEBAQCAgICAgIEBgIBBQQGARISPwkBVDVw"],[26,9,"OwgKBAICAgQEAQEBAQYGBggIBgQOBgEFEQICKS8tLQ=="],[27,8,"GAgKBAICAgIFCQMMCwMDAwEHBwEBAgYGAQUFAVw="],[28,7,"KykCAgICAgkFAQEEAgMDAwcJAwUGBgUBAQEFBQMg"],[29,7,"GwIPDwIKAQEEBAQEBAEEDAMDBwEGAQcBAQEBBQNu"],[30,6,"KjkCAg4CBQECCggIAQEBAQEDAwUIBgEDBQUBAQUDbQ=="],[31,6,"OAQKCggBBAQKAQEFBwMHAwYBAwUGBgUDBQcSAQEDbA=="],[32,6,"KQQCBAICDwQBAQMJBwcDAwsDCQYEAQUDAQEIAwww"],[33,5,"KAICAgICAgoEAQMDBwEBAQcDDAcEBAEBBwEHAwwMLw=="],[34,5,"GAICAgICBAgBAwMJBQEGAQcLDQECAgEBBwEDCws+"],[35,5,"IwICDw4EAQESAwMBAQEGAQMMMwECAgYHBwUDAz4="],[36,5,"GAICDgICAQESAwMGBAgFCQMNDQYBAQEBByBmLw=="],[37,5,"GAIPAgICAQEJBQQCAQUFBQsNDAYGAQUBHEI="],[38,5,"NSIZAgQCCgEBCAIEAQUFBQ0NBQQEAQcM"],[39,4,"Xx0CEA8CDgIEAgIKAwEBAQsNAwYEAgEHA3Vq"],[40,4,"MQ0CEBkCAg8CAgEFAQQJAwMBBBkQEAIGAww8RQ=="],[41,4,"cXchDhkQDgoKCAEIAgEBAgICAgEDBwECBAsFMGs="],[42,4,"QA1DAwIQDwgIBgIOAQEGAQcMFg0NMzMWEREMFgtB"],[43,5,"MUMNCQgCDgIGAgEBAwcMCwMVBwMVDBZ2AQcFA10="],[44,5,"K2khAwEBTxoEBAQBAQEBARERBgcHBwcHASRNTFA="],[45,7,"LRw9UwA2BAQEGho3FxcnJyQlJiYmFxM="]];
function build(PALETTE,ROWS){

const B64="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
function decode(s){let a=[],v=0,n=0;for(const c of s){const k=B64.indexOf(c);if(k<0)continue;v=(v<<6)|k;n+=6;if(n>=8){n-=8;a.push((v>>n)&255)}}return Uint8Array.from(a)}
function encode(a){let s="";for(let i=0;i<a.length;i+=3){let v=(a[i]<<16)|((a[i+1]||0)<<8)|(a[i+2]||0);s+=B64[v>>18]+B64[(v>>12)&63]+(i+1<a.length?B64[(v>>6)&63]:"=")+(i+2<a.length?B64[v&63]:"=")}return s}
const pal=decode(PALETTE),pix=new Uint8Array(48*48);
for(const [y,x,s] of ROWS)pix.set(decode(s),y*48+x);
const parts={
body:[[4,29],[8,25],[13,22],[19,20],[26,21],[30,24],[36,27],[35,34],[30,40],[31,45],[8,46],[4,40]],
head:[[26,15],[31,15],[37,17],[42,21],[43,25],[37,28],[32,28],[27,25],[25,21]],
ear_far:[[26,16],[23,11],[20,6],[20,2],[24,3],[29,9],[31,15],[30,18]],
ear_near:[[29,17],[29,8],[29,2],[33,2],[35,8],[34,15],[32,18]],
tail:[[4,39],[9,40],[12,44],[10,46],[5,45],[3,43]]};
function inside(x,y,p){let c=false;for(let i=0,j=p.length-1;i<p.length;j=i++){const [xi,yi]=p[i],[xj,yj]=p[j];if((yi>y)!=(yj>y)&&x<(xj-xi)*(y-yi)/(yj-yi)+xi)c=!c}return c}
const pieces={};for(const [name,poly] of Object.entries(parts)){let l=48,t=48,r=0,b=0;let samples=new Uint8Array(48*48*4);for(let y=0;y<48;y++)for(let x=0;x<48;x++){if(!inside(x+.5,y+.5,poly))continue;let off=pix[y*48+x]*4;if(!pal[off+3])continue;samples.set(pal.subarray(off,off+4),(y*48+x)*4);l=Math.min(l,x);r=Math.max(r,x+1);t=Math.min(t,y);b=Math.max(b,y+1)}pieces[name]={samples,l,t,w:r-l,h:b-t}}
const C=64,W=512,H=448,atlas=new Uint8Array(W*H*4);
function blend(buf,x,y,r,g,b,a){if(a<=0||x<0||y<0||x>=C||y>=C)return;let k=(y*C+x)*4,da=buf[k+3]/255,oa=a+da*(1-a);if(!oa)return;buf[k]=Math.round((r*a+buf[k]*da*(1-a))/oa);buf[k+1]=Math.round((g*a+buf[k+1]*da*(1-a))/oa);buf[k+2]=Math.round((b*a+buf[k+2]*da*(1-a))/oa);buf[k+3]=Math.round(oa*255)}
function stamp(buf,name,cx,cy,w,h,ang=0){const p=pieces[name],a=ang*Math.PI/180,cs=Math.cos(a),sn=Math.sin(a),rad=Math.ceil(Math.hypot(w,h)/2+1);for(let y=Math.max(0,Math.floor(cy-rad));y<Math.min(C,Math.ceil(cy+rad));y++)for(let x=Math.max(0,Math.floor(cx-rad));x<Math.min(C,Math.ceil(cx+rad));x++){
let dx=x+.5-cx,dy=y+.5-cy, u=(dx*cs-dy*sn)/w+.5,v=(dx*sn+dy*cs)/h+.5;if(u<0||v<0||u>=1||v>=1)continue;let sx=p.l+u*p.w-.5,sy=p.t+v*p.h-.5,ix=Math.floor(sx),iy=Math.floor(sy),fx=sx-ix,fy=sy-iy,A=0,R=0,G=0,B=0;
for(let j=0;j<2;j++)for(let i=0;i<2;i++){let xx=ix+i,yy=iy+j;if(xx<0||yy<0||xx>=48||yy>=48)continue;let k=(yy*48+xx)*4,q=(i?fx:1-fx)*(j?fy:1-fy)*p.samples[k+3]/255;A+=q;R+=p.samples[k]*q;G+=p.samples[k+1]*q;B+=p.samples[k+2]*q}if(A>0)blend(buf,x,y,R/A,G/A,B/A,A)
}}
function dist(x,y,a,b){let dx=b[0]-a[0],dy=b[1]-a[1],t=Math.max(0,Math.min(1,((x-a[0])*dx+(y-a[1])*dy)/Math.max(.0001,dx*dx+dy*dy)));return Math.hypot(x-a[0]-t*dx,y-a[1]-t*dy)}
function limb(buf,points,width,dark=false){const color=dark?[69,50,45]:[111,83,65],hi=dark?[96,70,56]:[165,132,100];const tail=points[points.length-1],pts=[...points,[tail[0]+width*.75,tail[1]]];let loX=Math.max(0,Math.floor(Math.min(...pts.map(p=>p[0]))-width)),hiX=Math.min(C,Math.ceil(Math.max(...pts.map(p=>p[0]))+width)),loY=Math.max(0,Math.floor(Math.min(...pts.map(p=>p[1]))-width)),hiY=Math.min(C,Math.ceil(Math.max(...pts.map(p=>p[1]))+width));for(let y=loY;y<hiY;y++)for(let x=loX;x<hiX;x++){let d=Infinity,dh=Infinity;for(let i=1;i<pts.length;i++){d=Math.min(d,dist(x+.5,y+.5,pts[i-1],pts[i]));dh=Math.min(dh,dist(x+.5,y+1.1,pts[i-1],pts[i]))}let a=Math.max(0,Math.min(1,width*.5+.5-d));if(a<=0)continue;let q=Math.max(0,Math.min(1,width*.2+.2-dh));blend(buf,x,y,...color.map((c,i)=>c+(hi[i]-c)*q),a)}}
const breath=[0,.4,.7,.9,.7,.2,-.25,-.2],ears=[[-12,1],[-9,3],[-5,7],[0,11],[4,7],[1,3],[-4,-2],[-9,-1]],alert=[[-18,-5],[-12,-1],[-6,4],[1,10],[8,15],[5,8],[-1,4],[-10,0]];
const run=[
[28,39,34,19,8,43,30,0,-28,17,45,12,56,44,43,52,55],
[29,37,37,18,1,45,30,-4,-34,13,42,4,51,45,39,58,47],
[30,34,39,17,-4,46,29,-5,-42,15,39,3,42,43,34,59,39],
[31,35,37,18,-8,46,31,-8,-38,19,42,10,49,45,40,52,56],
[30,39,34,20,-7,44,33,-7,-24,23,45,24,54,43,47,45,57],
[28,41,31,22,3,43,30,5,-15,27,47,35,56,40,43,35,52],
[27,39,30,23,10,41,28,7,-13,23,47,33,56,41,38,46,46],
[28,38,33,20,10,43,28,3,-21,19,45,19,56,44,39,52,50]];
const hop=[
[28,42,31,23,4,42,30,0,-8,18,48,13,57,42,46,46,57],
[27,39,30,23,9,41,27,4,-10,20,46,25,55,42,40,48,48],
[28,35,33,21,5,43,24,3,-16,18,42,24,50,43,34,50,44],
[30,34,34,19,-2,44,25,-2,-18,16,40,10,48,44,36,53,49],
[30,37,34,20,-7,44,29,-4,-16,15,44,10,53,43,42,49,57],
[29,41,31,22,-5,42,32,-3,-9,21,48,22,56,41,47,43,57],
[28,43,30,22,0,41,31,0,-5,24,49,30,57,41,47,41,56],
[27,42,30,23,3,41,30,1,-7,21,48,25,57,41,45,44,56]];
function frame(row,i){let b=new Uint8Array(C*C*4);if(row===3||row===4){let [cx,cy,w,h,ang,hx,hy,ha,ea,kx,ky,fx,fy,lx,ly,px,py]=(row===3?hop:run)[i];
limb(b,[[cx-8,cy+4],[kx+4,ky-3],[fx+6,fy-3]],4,true);limb(b,[[cx+10,cy+3],[lx-4,ly-3],[px-6,py-4]],3.3,true);stamp(b,"tail",cx-w*.45,cy+2,8,7,ang);stamp(b,"body",cx,cy,w,h,ang);limb(b,[[cx-8,cy+5],[kx,ky],[fx,fy]],4.5);limb(b,[[cx+10,cy+4],[lx,ly],[px,py]],3.1);stamp(b,"ear_far",hx-9,hy-8,10,18,ea-7);stamp(b,"ear_near",hx-5,hy-10,8,19,ea);stamp(b,"head",hx,hy,18,14,ha)
}else{let v=breath[i],[ea,eb]=ears[i],cx=27,cy=43-v,w=32,h=25+v,hx=41,hy=28-v,ha=0;if(row===1){[ea,eb]=alert[i];hy=25-v;cy=42-v;h=27+v}else if(row===2){let d=[0,3,6,9,10,8,5,2][i];hx=41+d*.25;hy=29+d;ha=-d*2;ea-=d*2;eb-=d;cx=28;cy=43;w=33}else if(row===5){cy=42-v;cx=29;w=29;h=23;hx=42;hy=32-v;ea-=12;eb-=6}else if(row===6){cy=39+v;cx=29;w=33;h=22;hx=43;hy=27+v;ea-=24;eb-=18}
stamp(b,"tail",12,51-v,9,8);stamp(b,"body",cx,cy,w,h,row>=5?6:0);
if(row===5){limb(b,[[cx-5,cy+5],[cx-1,cy+9],[cx+5,cy+8]],4);limb(b,[[cx+9,cy+1],[cx+12,cy+6],[cx+9,cy+10]],3)}else if(row===6){limb(b,[[cx-6,cy+4],[cx-11,cy+10],[cx-3,cy+13]],4);limb(b,[[cx+10,cy+2],[cx+12,cy+9],[cx+7,cy+13]],3)}else{limb(b,[[cx-4,cy+6],[cx+2,cy+10],[cx+8,56]],4.5);limb(b,[[cx+8,cy+1],[cx+11,cy+8],[cx+12,56]],3.4)}
stamp(b,"ear_far",hx-9,hy-10,10,19,ea);stamp(b,"ear_near",hx-5,hy-11,8,21,eb);stamp(b,"head",hx,hy,18,14,ha)}
return b}
for(let row=0;row<7;row++)for(let i=0;i<8;i++){const f=frame(row,i);for(let y=0;y<C;y++)atlas.set(f.subarray(y*C*4,(y+1)*C*4),((row*C+y)*W+i*C)*4)}
function zlib(a){let out=[0x78,0x01],bits=0,n=0;function put(v,k){bits|=v<<n;n+=k;while(n>=8){out.push(bits&255);bits>>>=8;n-=8}}function rev(v,k){let r=0;for(let j=0;j<k;j++){r=(r<<1)|(v&1);v>>>=1}return r}function lit(c){let v,k;if(c<144){v=c+48;k=8}else if(c<256){v=c-144+400;k=9}else if(c<280){v=c-256;k=7}else{v=c-280+192;k=8}put(rev(v,k),k)}
const lb=[3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258],le=[0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0],db=[1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577],de=[0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13];let last=new Map();const key=i=>(a[i]<<16)|(a[i+1]<<8)|a[i+2];put(1,1);put(1,2);for(let i=0;i<a.length;){let prev=last.get(key(i)),len=0,d=0;if(prev!==undefined&&(d=i-prev)<=32768&&i+2<a.length){let max=Math.min(258,a.length-i);while(len<max&&a[i+len]===a[prev+len])len++}if(len>=3){let l=lb.length-1;while(lb[l]>len)l--;lit(257+l);if(le[l])put(len-lb[l],le[l]);let j=db.length-1;while(db[j]>d)j--;put(rev(j,5),5);if(de[j])put(d-db[j],de[j]);for(let k=0;k<len;k++)if(i+k+2<a.length)last.set(key(i+k),i+k);i+=len}else{lit(a[i]);if(i+2<a.length)last.set(key(i),i);i++}}lit(256);if(n)out.push(bits&255);let s1=1,s2=0;for(let v of a){s1=(s1+v)%65521;s2=(s2+s1)%65521}out.push(s2>>8,s2&255,s1>>8,s1&255);return Uint8Array.from(out)}
function u32(x){return [(x>>>24)&255,(x>>>16)&255,(x>>>8)&255,x&255]}
function chunk(name,data){const head=[...name].map(x=>x.charCodeAt(0)),body=new Uint8Array(4+data.length);body.set(head);body.set(data,4);let crc=0xffffffff;for(let x of body){crc^=x;for(let j=0;j<8;j++)crc=(crc>>>1)^((crc&1)?0xedb88320:0)}const result=new Uint8Array(12+data.length);result.set(u32(data.length));result.set(body,4);result.set(u32((crc^0xffffffff)>>>0),8+data.length);return result}
const scan=new Uint8Array(H*(W*4+1));for(let y=0;y<H;y++)scan.set(atlas.subarray(y*W*4,(y+1)*W*4),y*(W*4+1)+1);
const chunks=[Uint8Array.from([137,80,78,71,13,10,26,10]),chunk("IHDR",Uint8Array.from([...u32(W),...u32(H),8,6,0,0,0])),chunk("IDAT",zlib(scan)),chunk("IEND",new Uint8Array())];let png=new Uint8Array(chunks.reduce((s,x)=>s+x.length,0)),off=0;for(let c of chunks){png.set(c,off);off+=c.length}
return {png,encoded:encode(png)};

}
import fs from 'node:fs';
const out=build(PALETTE,ROWS); fs.writeFileSync(process.argv[2] || 'assets/world/wildlife/hare_motion.png',out.png);
