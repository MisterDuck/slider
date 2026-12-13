// Original SNES-inspired jungle pixel art. Node.js, no dependencies.
const fs = require("node:fs");
const path = require("node:path");
function buildPack(){
const palette=["#00000000","#142d26","#204330","#2e5733","#396b36","#4b8139","#619b3b","#7fb747","#a2cf58","#c5df74","#d9ec96","#173c36","#286049","#3a8054","#5ca965","#8fc97b","#adce83","#d7e19e","#6b4940","#956c4b","#c39760","#e0bc77","#f4d69b","#504a51","#706c72","#969099","#b8b1ac","#d8cdbd","#573347","#913a52","#c94d62","#ef7675","#ffb293","#ffe4a5","#a78a44","#d0aa42","#f7d55b","#fff19b","#524564","#805f99","#ad83bc","#dfb5e0","#47783f","#528642","#5c9046","#65994b","#719f50","#7ba755","#82ac5b","#8bb363","#686d67","#71766f","#7b7f75","#84887d","#8e9186","#999b91","#a2a599","#afb0a3","#59785e","#668668","#739271","#80a07d","#8bad86","#9dbd96","#455a50","#54685b","#617467","#708171","#7e8d7c","#8e9b88","#b6c79c","#8ca86f","#adc276","#c9d28a","#84914f","#9ca260","#afb878","#667e56","#788d60","#899b6b","#b6bc84","#d2d29a","#214c42","#34715a","#50a075","#8cbd7f","#b3d191","#d0e3b1"];
const rgba=palette.map(s=>{let v=s.slice(1);return [parseInt(v.slice(0,2),16),parseInt(v.slice(2,4),16),parseInt(v.slice(4,6),16),v.length===8?parseInt(v.slice(6,8),16):255]});
function raster(w,h){return {w,h,p:new Uint8Array(w*h)}}
function put(a,x,y,c){x=Math.round(x);y=Math.round(y);if(x>=0&&y>=0&&x<a.w&&y<a.h)a.p[y*a.w+x]=c}
function rect(a,x,y,w,h,c){for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++)put(a,i,j,c)}
function poly(a,points,c){let xs=points.map(p=>p[0]),ys=points.map(p=>p[1]);for(let y=Math.max(0,Math.floor(Math.min(...ys)));y<=Math.min(a.h-1,Math.ceil(Math.max(...ys)));y++)for(let x=Math.max(0,Math.floor(Math.min(...xs)));x<=Math.min(a.w-1,Math.ceil(Math.max(...xs)));x++){let inside=false;for(let i=0,j=points.length-1;i<points.length;j=i++){const [xi,yi]=points[i],[xj,yj]=points[j];if((yi>y+.5)!==(yj>y+.5)&&(x+.5<(xj-xi)*(y+.5-yi)/(yj-yi)+xi))inside=!inside;}if(inside)put(a,x,y,c)}}
function ellipse(a,x,y,rx,ry,c){for(let j=Math.floor(y-ry);j<=Math.ceil(y+ry);j++)for(let i=Math.floor(x-rx);i<=Math.ceil(x+rx);i++)if(((i+.5-x)/rx)**2+((j+.5-y)/ry)**2<=1)put(a,i,j,c)}
function line(a,x0,y0,x1,y1,c,r=0){let n=Math.ceil(Math.max(Math.abs(x1-x0),Math.abs(y1-y0)));for(let i=0;i<=n;i++){let t=n?i/n:0;let x=Math.round(x0+(x1-x0)*t),y=Math.round(y0+(y1-y0)*t);if(r)ellipse(a,x+.5,y+.5,r+.5,r+.5,c);else put(a,x,y,c)}}
function rng(seed){return ()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}}
function nearestMuted(idx){if(!idx)return 0;let [r,g,b]=rgba[idx],l=.299*r+.587*g+.114*b;let target=[l*.46+r*.42,l*.46+g*.42,l*.46+b*.42];let best=1,d=1e9;for(let k=1;k<rgba.length;k++){let v=rgba[k],q=(v[0]-target[0])**2+(v[1]-target[1])**2+(v[2]-target[2])**2;if(q<d){d=q;best=k}}return best}
function copy(a,b,x,y,muted=false){for(let j=0;j<a.h;j++)for(let i=0;i<a.w;i++){let c=a.p[j*a.w+i];put(b,x+i,y+j,muted?nearestMuted(c):c)}}
function sub(a,x,y,w,h){let b=raster(w,h);for(let j=0;j<h;j++)for(let i=0;i<w;i++)put(b,i,j,a.p[(y+j)*a.w+x+i]);return b}
function leaf(a,x,y,angle,len,width,style){let u=[Math.cos(angle),Math.sin(angle)],v=[-u[1],u[0]],pts=(p)=>p.map(([t,s])=>[x+u[0]*len*t+v[0]*width*s,y+u[1]*len*t+v[1]*width*s]);const dark=style?11:2,mid=style?13:5,light=style?14:7,hi=style?15:9;poly(a,pts([[0,0],[.16,-.36],[.43,-.53],[.72,-.42],[.9,-.23],[1,0],[.83,.22],[.58,.5],[.33,.43],[.12,.22]]),dark);poly(a,pts([[.06,0],[.2,-.31],[.43,-.43],[.71,-.33],[.93,-.06],[.8,.16],[.57,.39],[.33,.32]]),mid);poly(a,pts([[.1,-.02],[.25,-.31],[.48,-.38],[.72,-.29],[.92,-.04],[.55,.04],[.28,.08]]),light);let q=pts([[.13,0],[.87,-.025]]);line(a,...q[0],...q[1],hi);for(const t of [.38,.62]){let q=pts([[t,0],[t+.13,-.25]]);line(a,...q[0],...q[1],mid)}}
function plant(a,x,y,size,seed){let R=rng(seed);let angles=[-2.8,-2.15,-1.5,-.85,-.23,.47,2.55];for(let i=0;i<angles.length;i++){let len=size*(.78+R()*.3);leaf(a,x,y,angles[i]+(R()-.5)*.23,len,len*(.54+R()*.10),i%3===0)}}
function flower(a,x,y,r,style=0){let cs=style===0?[28,30,31,32]:style===1?[34,35,36,37]:[38,39,40,41];for(let k=0;k<5;k++){let t=k*Math.PI*2/5-.6;let px=x+Math.cos(t)*r*.65,py=y+Math.sin(t)*r*.65;ellipse(a,px,py,r*.64,r*.62,cs[0]);ellipse(a,px-.3,py-.6,r*.49,r*.44,cs[1]);ellipse(a,px-.5,py-1,r*.33,r*.24,cs[2]);}ellipse(a,x,y,r*.36,r*.36,36);put(a,x-1,y-1,37)}
function rock(a,x,y,w,h){ellipse(a,x,y+2,w*.49,h*.45,1);poly(a,[[x-w*.45,y+h*.21],[x-w*.5,y-h*.1],[x-w*.28,y-h*.43],[x+w*.17,y-h*.52],[x+w*.43,y-h*.27],[x+w*.5,y+h*.1],[x+w*.3,y+h*.37],[x-w*.15,y+h*.43]],23);poly(a,[[x-w*.44,y-h*.11],[x-w*.25,y-h*.39],[x+w*.17,y-h*.46],[x+w*.39,y-h*.23],[x+w*.24,y+h*.04],[x-w*.17,y+h*.12]],26);poly(a,[[x-w*.38,y-h*.1],[x-w*.16,y-h*.38],[x+w*.14,y-h*.4],[x+w*.24,y-h*.22],[x-w*.13,y-h*.12]],27);poly(a,[[x-w*.27,y-h*.32],[x-w*.09,y-h*.39],[x+w*.16,y-h*.36],[x+w*.25,y-h*.22],[x+w*.06,y-h*.15],[x-w*.16,y-h*.19]],7);line(a,x-w*.15,y+h*.12,x+w*.02,y+h*.39,24)}
function ruin(a,x,y){rect(a,x-11,y-11,22,22,23);rect(a,x-10,y-12,20,19,25);rect(a,x-9,y-11,18,4,27);rect(a,x-7,y-7,14,12,24);rect(a,x-5,y-5,10,8,26);rect(a,x-3,y-3,6,5,23);rect(a,x-1,y-1,3,2,27);rect(a,x-10,y-12,5,3,7);rect(a,x+6,y+2,4,4,6)}
function blocker(w,h,seed,kind){let a=raster(w,h),R=rng(seed);if(kind===1){rock(a,w*.5,h*.5,Math.min(w-4,29),Math.min(h-4,27));plant(a,w*.20,h*.8,8,seed+1);plant(a,w*.82,h*.78,9,seed+2)}else if(kind===2){plant(a,w*.5,h*.57,Math.min(w,h)*.46,seed);flower(a,w*.53,h*.47,7,seed%3)}else if(kind===3){ruin(a,w*.5,h*.5);plant(a,w*.18,h*.80,8,seed+1);plant(a,w*.84,h*.73,8,seed+2)}else{let n=Math.max(1,Math.round(w*h/920));for(let i=0;i<n;i++){let x=w<=32?w*.5:(i+.5)*w/n;let y=h*.58+(R()-.5)*h*.2;plant(a,x,y,Math.min(17,h*.49),seed+i*13);if(i%3===1)flower(a,x+4,y-3,5,i%3)}}return a}
function foliagePanel(w,h,seed){let a=raster(w,h),R=rng(seed);let n=Math.ceil(Math.max(w,h)/19);for(let i=0;i<n;i++){let horizontal=w>=h;let x=horizontal?(i+.5)*w/n:(w*(.38+R()*.24));let y=horizontal?h*(.50+R()*.22):(i+.5)*h/n;plant(a,x,y,Math.min(17,Math.min(w,h)*.52),seed+17*i);if(i%3===1)flower(a,x+3,y-4,5,(i+seed)%3)}return a}
const foliage=raster(512,384);function pair(a,x,y){copy(a,foliage,x,y,true);copy(a,foliage,x,y+32,false)}
for(let i=0;i<8;i++)pair(blocker(32,32,73+i*11,i%4),i*32,0);
for(let i=0;i<4;i++){let h=foliagePanel(64,32,100+i*17),v=foliagePanel(32,64,211+i*13);for(let j=0;j<2;j++){pair(sub(h,j*32,0,32,32),(i*2+j)*32,64);pair(sub(v,0,j*32,32,32),(i*2+j)*32,128)}}
for(let i=0;i<4;i++){let h=foliagePanel(128,32,501+i*37),v=foliagePanel(32,128,601+i*27);for(let j=0;j<4;j++){pair(sub(h,j*32,0,32,32),(i*4+j)*32,192);pair(sub(v,0,j*32,32,32),(i*4+j)*32,256)}pair(blocker(32,32,71+i,0),i*32,320)}
const materials=raster(480,384);
const lmap=[[42,43,44,45,46,47,48,49],[58,59,60,61,62,63,70,71],[42,43,44,45,46,47,48,49],[77,78,79,71,72,73,74,80],[42,43,44,45,46,47,48,49]];
for(let c=0;c<5;c++)for(let phase=0;phase<2;phase++){
 let R=rng(6000+c*977+phase*19),tile=raster(96,96),gray=raster(96,96);let ox=R()*20,oy=R()*20;
 for(let y=0;y<96;y++)for(let x=0;x<96;x++){let v=Math.sin((x+ox)*.096+Math.sin(y*.1)*.7)+.8*Math.cos((y+oy)*.12+Math.sin(x*.08))+.45*Math.sin((x+y)*.23)+.18*Math.sin(x*.7+y*.56);let j=Math.max(0,Math.min(7,Math.floor(3.6+v*1.4)));put(tile,x,y,lmap[c][j]);put(gray,x,y,50+j);}
 // Flat, low contrast flecks: no outlines, shadows, loose stones or raised objects.
 for(let i=0;i<120;i++){let x=Math.floor(R()*96),y=Math.floor(R()*96);let color=lmap[c][4+Math.floor(R()*3)],g=54+Math.floor(R()*2);for(const [dx,dy] of [[0,0],[1,0],[-1,-1],[1,-1]]){put(tile,x+dx,y+dy,color);put(gray,x+dx,y+dy,g)}}
 if(c===1){for(let i=0;i<7;i++){let x=R()*90+3,y=R()*90+3;let x2=x+R()*10-5,y2=y+R()*7;line(tile,x,y,x2,y2,59);line(gray,x,y,x2,y2,51);line(tile,x2,y2,x2+5,y2+3,59);line(gray,x2,y2,x2+5,y2+3,51)}}
 if(c===4){for(let i=0;i<14;i++){let x=Math.floor(R()*92)+2,y=Math.floor(R()*92)+2;for(const [dx,dy] of [[-1,0],[0,-1],[1,0],[0,1]])put(tile,x+dx,y+dy,i%2?81:73);put(tile,x,y,36);}}
 copy(gray,materials,c*96,phase*96);copy(tile,materials,c*96,phase*96+192);
}
const backdrop=raster(256,128);
for(let i=0;i<4;i++){let a=raster(64,64);rect(a,0,0,64,64,1);for(let y=0;y<3;y++)for(let x=0;x<3;x++)plant(a,8+x*25+(y%2)*4,13+y*24,18,1001+i*43+x*11+y*29);flower(a,18+i*8,37,6,i%3);copy(a,backdrop,i*64,0,true);copy(a,backdrop,i*64,64)}
function png(a){
const bytes=[];function u32(n){return [(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255]}function crc(arr){let c=0xffffffff;for(let b of arr){c^=b;for(let i=0;i<8;i++)c=(c>>>1)^((c&1)?0xedb88320:0)}return (c^0xffffffff)>>>0}
function chunk(name,data){const n=[...name].map(c=>c.charCodeAt(0)),v=n.concat(Array.from(data));bytes.push(...u32(data.length));for(let b of v)bytes.push(b);bytes.push(...u32(crc(v)))}
let raw=[];for(let y=0;y<a.h;y++){raw.push(0);for(let x=0;x<a.w;x++)raw.push(a.p[y*a.w+x])}
let out=[0x78,0x01],bits=0,nbit=0;function write(v,n){bits|=v<<nbit;nbit+=n;while(nbit>=8){out.push(bits&255);bits>>>=8;nbit-=8}}
function rev(v,n){let r=0;for(let i=0;i<n;i++){r=(r<<1)|(v&1);v>>>=1}return r}
function lit(c){if(c<=143)write(rev(0x30+c,8),8);else if(c<=255)write(rev(0x190+c-144,9),9);else if(c<=279)write(rev(c-256,7),7);else write(rev(0xc0+c-280,8),8)}
const lb=[3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258],le=[0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0],db=[1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577],de=[0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13];
write(3,3);let last=new Map();function hash(i){return (raw[i]<<16)|(raw[i+1]<<8)|raw[i+2]}
for(let i=0;i<raw.length;){let p=last.get(hash(i)),len=0,d=0;if(p!==undefined&&i-p<=32768){let cap=Math.min(258,raw.length-i);while(len<cap&&raw[p+len]===raw[i+len])len++;d=i-p}
if(len>=3){let k=lb.length-1;while(lb[k]>len)k--;lit(257+k);write(len-lb[k],le[k]);let j=db.length-1;while(db[j]>d)j--;write(rev(j,5),5);write(d-db[j],de[j]);for(let q=0;q<len;q++)if(i+q+2<raw.length)last.set(hash(i+q),i+q);i+=len}else{lit(raw[i]);if(i+2<raw.length)last.set(hash(i),i);i++}}
lit(256);if(nbit)out.push(bits&255);let s1=1,s2=0;for(let b of raw){s1=(s1+b)%65521;s2=(s2+s1)%65521}out.push(...u32((s2<<16)|s1));bytes.push(137,80,78,71,13,10,26,10);chunk("IHDR",[...u32(a.w),...u32(a.h),8,3,0,0,0]);chunk("PLTE",rgba.flatMap(p=>p.slice(0,3)));chunk("tRNS",[0]);chunk("IDAT",out);chunk("IEND",[]);return Uint8Array.from(bytes)}
const preview=raster(320,224);rect(preview,0,0,320,224,1);
for(let j=0;j<7;j++)for(let i=0;i<10;i++){let wall=i===0||i===9||j===0||j===6||(i===3&&j===2)||(i===6&&j===4);let live=i+j<8;let originX=((i+j*2)%4)*96,originY=live?192:0;if(wall){rect(preview,i*32,j*32,32,32,2);let z=sub(foliage,((i+j*3)%8)*32,32,32,32);for(let y=0;y<32;y++)for(let x=0;x<32;x++){let c=z.p[y*32+x];if(c)put(preview,i*32+x,j*32+y,c)}}else{copy(sub(materials,originX+(i%3)*32,originY+(j%3)*32,32,32),preview,i*32,j*32)}}
return {"materials.png":png(materials),"foliage.png":png(foliage),"backdrop.png":png(backdrop),"preview.png":png(preview)};
}
for (const [name, bytes] of Object.entries(buildPack())) fs.writeFileSync(path.join(__dirname,name),bytes);
