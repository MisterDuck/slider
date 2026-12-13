// Original SNES-inspired Jungle v2. Node.js, no dependencies.
const fs = require("node:fs");
const path = require("node:path");
function buildPack(){
const palette=["#00000000","#102c24","#163e2a","#20512f","#2f7037","#469035","#69ad38","#8bc640","#b6df54","#d7ed83","#12443c","#1e654b","#328754","#54a660","#80c76a","#b8df90","#51392f","#7d5137","#a56c42","#d59a58","#f0c67e","#45434b","#68636a","#8b8589","#aaa2a0","#d4c8b5","#e6dcc4","#713044","#a5354d","#d94b58","#f4716d","#ffab8b","#ffe5b3","#987033","#d9a12b","#ffd34b","#fff2a1","#523c76","#8759ad","#c48add","#eed1f3","#5f9c35","#66a538","#70ad3b","#7ab53f","#85be47","#91c64e","#9acb56","#838087","#89858b","#908b91","#979298","#9e999e","#a4a0a5","#77737b","#8b888e","#5b913a","#629c3e","#6fa641","#7baf4a","#88b952","#95c35b","#6c9a48","#80aa54","#a9c06c","#c2cf8b","#566f45","#617c4a","#709052","#85a15d","#8eaa64","#9db970","#305c37","#3d7440","#50964a","#72b45b","#96cc70","#c0df8b","#e8f3b4","#283c32","#416047","#567346","#72864c","#9bab65","#b9c481","#efca5f","#f3e2a1","#a69c8b","#b8ad99","#c8bda7","#ded2b8"];
const rgba=palette.map(s=>{let v=s.slice(1);return [parseInt(v.slice(0,2),16),parseInt(v.slice(2,4),16),parseInt(v.slice(4,6),16),v.length===8?parseInt(v.slice(6,8),16):255]});
function raster(w,h){return {w,h,p:new Uint8Array(w*h)}}
function put(a,x,y,c){x=Math.floor(x);y=Math.floor(y);if(x>=0&&y>=0&&x<a.w&&y<a.h)a.p[y*a.w+x]=c}
function rect(a,x,y,w,h,c){for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++)put(a,i,j,c)}
function poly(a,points,c){let xs=points.map(p=>p[0]),ys=points.map(p=>p[1]);for(let y=Math.max(0,Math.floor(Math.min(...ys)));y<=Math.min(a.h-1,Math.ceil(Math.max(...ys)));y++)for(let x=Math.max(0,Math.floor(Math.min(...xs)));x<=Math.min(a.w-1,Math.ceil(Math.max(...xs)));x++){let inside=false;for(let i=0,j=points.length-1;i<points.length;j=i++){const [xi,yi]=points[i],[xj,yj]=points[j];if((yi>y+.5)!==(yj>y+.5)&&(x+.5<(xj-xi)*(y+.5-yi)/(yj-yi)+xi))inside=!inside;}if(inside)put(a,x,y,c)}}
function ellipse(a,x,y,rx,ry,c){for(let j=Math.floor(y-ry);j<=Math.ceil(y+ry);j++)for(let i=Math.floor(x-rx);i<=Math.ceil(x+rx);i++)if(((i+.5-x)/rx)**2+((j+.5-y)/ry)**2<=1)put(a,i,j,c)}
function line(a,x0,y0,x1,y1,c,r=0){let n=Math.ceil(Math.max(Math.abs(x1-x0),Math.abs(y1-y0)));for(let i=0;i<=n;i++){let t=n?i/n:0;let x=Math.round(x0+(x1-x0)*t),y=Math.round(y0+(y1-y0)*t);if(r)ellipse(a,x+.5,y+.5,r+.5,r+.5,c);else put(a,x,y,c)}}
function rng(seed){return ()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}}
function nearestMuted(idx){if(!idx)return 0;let [r,g,b]=rgba[idx],l=.299*r+.587*g+.114*b;let target=[l*.13+r*.76,l*.13+g*.76,l*.13+b*.76];let best=1,d=1e9;for(let k=1;k<rgba.length;k++){let v=rgba[k],q=(v[0]-target[0])**2+(v[1]-target[1])**2+(v[2]-target[2])**2;if(q<d){d=q;best=k}}return best}
function copy(a,b,x,y,muted=false,transparent=false){for(let j=0;j<a.h;j++)for(let i=0;i<a.w;i++){let c=a.p[j*a.w+i];if(c||!transparent)put(b,x+i,y+j,muted?nearestMuted(c):c)}}
function sub(a,x,y,w,h){let b=raster(w,h);for(let j=0;j<h;j++)for(let i=0;i<w;i++)put(b,i,j,a.p[(y+j)*a.w+x+i]);return b}
// Three leaf silhouettes: broad banana, split monstera, curved palm.
// Carefully drawn contours and interior color masses, no random polygon clouds.
function leaf(a,x,y,angle,len,width,type=0,shade=0){
 let u=[Math.cos(angle),Math.sin(angle)],v=[-u[1],u[0]];
 const pt=([t,s])=>[x+u[0]*len*t+v[0]*width*s,y+u[1]*len*t+v[1]*width*s];
 const draw=(p,c)=>poly(a,p.map(pt),c);
 const c=shade===1?[10,11,12,13,14]:shade===2?[2,3,4,5,7]:[2,4,5,7,8];
 const contour=type===1?[[0,0],[.10,-.36],[.24,-.54],[.36,-.51],[.39,-.27],[.46,-.53],[.60,-.47],[.60,-.23],[.69,-.41],[.82,-.27],[.94,-.10],[1,0],[.83,.21],[.73,.37],[.64,.14],[.58,.45],[.45,.51],[.40,.23],[.32,.50],[.15,.31]]:type===2?[[0,0],[.22,-.16],[.48,-.42],[.72,-.46],[.88,-.32],[1,.06],[.83,-.02],[.71,.12],[.55,.28],[.35,.27],[.13,.12]]:[[0,0],[.12,-.26],[.29,-.46],[.49,-.52],[.68,-.45],[.84,-.27],[.95,-.1],[1,0],[.88,.18],[.68,.39],[.47,.47],[.29,.37],[.11,.17]];
 draw(contour,c[0]);draw(contour.map(([t,s])=>[.04+t*.90,s*.86]),c[1]);
 // Highlight face of leaf follows the broad shape, underside stays darker.
 const top=contour.filter(p=>p[1]<=0);
 draw([...top.map(([t,s])=>[.055+t*.865,s*.74]),[.88,-.01],[.65,.045],[.35,.09],[.12,.025]],c[3]);
 draw([[.14,-.17],[.31,-.32],[.49,-.36],[.68,-.30],[.85,-.09],[.61,-.16],[.37,-.14]],c[4]);
 let q=[pt([.06,0]),pt([.45,-.02]),pt([.87,-.03])];line(a,...q[0],...q[1],c[4]);line(a,...q[1],...q[2],c[4]);
 for(let t of [.31,.54,.73]){let q=[pt([t,0]),pt([t+.11,-.23])];line(a,...q[0],...q[1],c[2]);let r=[pt([t,0]),pt([t+.09,.18])];line(a,...r[0],...r[1],c[2])}
}
function banana(a,x,y,s,flip=false){let f=flip?-1:1;for(const [ang,len,w,shade] of [[-2.86,1,.53,1],[-.34,1,.56,2],[-2.24,1.19,.54,0],[-.93,1.10,.62,0],[-1.58,1.22,.58,2]]){let theta=flip?Math.PI-ang:ang;leaf(a,x,y,theta,s*len,s*w,0,shade)}line(a,x,y,x+f*2,y+5,5,1)}
function monstera(a,x,y,s){leaf(a,x,y,-2.78,s*.98,s*.80,1,1);leaf(a,x,y,-.36,s*1.05,s*.85,1,0);leaf(a,x,y,-1.55,s*1.08,s*.95,1,0)}
function palm(a,x,y,s){for(let [ang,m,shade] of [[-3.02,.95,1],[-.08,.95,1],[-2.55,1.12,0],[-.59,1.12,0],[-1.98,1.1,2],[-1.19,1.07,0]])leaf(a,x,y,ang,s*m,s*.56,2,shade)}
function hibiscus(a,x,y,r){const shapes=[[-.2,-.7],[-.78,-.12],[-.42,.61],[.45,.62],[.75,-.20]];for(let [dx,dy] of shapes){let px=x+dx*r,py=y+dy*r;ellipse(a,px,py,r*.66,r*.62,27);ellipse(a,px,py-.4,r*.56,r*.51,29);ellipse(a,px-.5,py-.9,r*.43,r*.35,30);ellipse(a,px-.8,py-1.4,r*.26,r*.17,31)}ellipse(a,x,y,r*.35,r*.38,28);line(a,x,y,x+2,y-5,35,1);put(a,x+2,y-6,36);put(a,x+4,y-5,36)}
function blossom(a,x,y,r,kind){let colors=kind===0?[33,34,35,36]:[37,38,39,40];for(let i=0;i<5;i++){let t=i*Math.PI*2/5;let px=x+Math.cos(t)*r*.62,py=y+Math.sin(t)*r*.62;ellipse(a,px,py,r*.55,r*.55,colors[0]);ellipse(a,px-.25,py-.4,r*.45,r*.4,colors[2]);}ellipse(a,x,y,r*.35,r*.35,colors[3]);put(a,x,y,34)}
function vine(a,points){for(let i=1;i<points.length;i++){let [x,y]=points[i-1],[u,v]=points[i];line(a,x,y,u,v,16,3);line(a,x-1,y-1,u-1,v-1,18,2);line(a,x-2,y-1,u-2,v-1,19,0)}}
function rock(a,x,y,w,h){let pt=(p)=>p.map(([u,v])=>[x+u*w,y+v*h]);poly(a,pt([[-.48,.23],[-.5,-.03],[-.34,-.37],[-.09,-.48],[.23,-.45],[.44,-.22],[.49,.14],[.27,.39],[-.16,.42]]),21);poly(a,pt([[-.42,.19],[-.43,-.06],[-.28,-.33],[-.08,-.43],[.23,-.40],[.39,-.19],[.42,.09],[.25,.26],[-.14,.31]]),23);poly(a,pt([[-.41,-.08],[-.28,-.33],[-.08,-.43],[.23,-.40],[.38,-.19],[.15,.02],[-.12,.06]]),25);poly(a,pt([[-.29,-.3],[-.08,-.39],[.17,-.37],[.22,-.25],[.08,-.15],[-.18,-.2]]),7);line(a,x-3,y+2,x-1,y+7,22)}
function ruin(a,x,y){poly(a,[[x-13,y-9],[x-8,y-14],[x+11,y-12],[x+13,y+10],[x+8,y+13],[x-12,y+10]],21);rect(a,x-11,y-11,21,20,23);rect(a,x-10,y-11,20,4,25);rect(a,x-7,y-6,13,12,24);rect(a,x-5,y-4,9,8,21);rect(a,x-3,y-2,5,4,25);rect(a,x-10,y-12,6,3,7);rect(a,x+7,y+6,4,4,5)}
function blocker(w,h,seed,kind){let a=raster(w,h);if(kind===1){rock(a,w*.5,h*.53,Math.min(w-2,30),Math.min(h-1,29));leaf(a,6,h-4,-2.2,9,6,0,1);leaf(a,w-5,h-3,-.7,10,6,1,0)}else if(kind===2){monstera(a,w*.52,h*.8,22);hibiscus(a,w*.48,h*.55,7)}else if(kind===3){ruin(a,w*.5,h*.5);leaf(a,8,h-3,-2.2,11,6,1,1);leaf(a,w-6,h-4,-.7,12,7,0,0)}else{banana(a,w*.50,h*.82,22,seed%2===0)}return a}
function panel(w,h,seed,ambient=false){let a=raster(w,h),R=rng(seed);if(ambient)rect(a,0,0,w,h,1);
 // Layer different silhouettes with larger irregular spacing; stems and vines
 // connect entire panel rather than stamping a rosette at every 32px boundary.
 let horizontal=w>=h;let along=horizontal?w:h;
 if(ambient||seed%3===1){let pts=[];for(let i=0;i<=6;i++){let t=i/6;pts.push(horizontal?[t*w, h*(.64+.21*Math.sin(t*6.8+seed))]:[w*(.60+.20*Math.sin(t*7.3+seed)),t*h])}vine(a,pts)}
 let spacing=ambient?36:30;let count=Math.ceil(along/spacing)+1;
 for(let i=0;i<count;i++){
 let q=i*spacing+5+(R()-.5)*14;
 let x=horizontal?q:w*(.38+R()*.43),y=horizontal?h*(.74+R()*.24):q+14;
 let s=ambient?26+R()*12:19+R()*7;
 if(i%3===0)monstera(a,x,y,s);
 else if(i%3===1)banana(a,x,y,s,i%2===0);
 else palm(a,x,y,s);
 }
 // Foreground oversized leaf and sparse distinct blooms.
 let blooms=ambient?1:Math.max(1,Math.floor(along/62));
 for(let i=0;i<blooms;i++){let q=(i+.45+R()*.25)*along/blooms;let x=horizontal?q:w*.54,y=horizontal?h*.65:q;if((seed+i)%3===0){hibiscus(a,x,y,ambient?9:6)}else{blossom(a,x,y,ambient?6:4,(seed+i)%2);blossom(a,x+5,y+6,ambient?4:3,(seed+i)%2)}}
 return a}
const foliage=raster(512,384);function pair(a,x,y){copy(a,foliage,x,y,true);copy(a,foliage,x,y+32)}
for(let i=0;i<8;i++)pair(blocker(32,32,73+i*11,i%4),i*32,0);
for(let i=0;i<4;i++){let h=panel(64,32,100+i*17),v=panel(32,64,211+i*13);for(let j=0;j<2;j++){pair(sub(h,j*32,0,32,32),(i*2+j)*32,64);pair(sub(v,0,j*32,32,32),(i*2+j)*32,128)}}
for(let i=0;i<4;i++){let h=panel(128,32,501+i*37),v=panel(32,128,601+i*27);for(let j=0;j<4;j++){pair(sub(h,j*32,0,32,32),(i*4+j)*32,192);pair(sub(v,0,j*32,32,32),(i*4+j)*32,256)}pair(blocker(32,32,71+i,0),i*32,320)}
const materials=raster(480,384);
const livePal=[[41,42,43,44,45],[56,57,58,59,60],[41,42,43,44,45],[56,57,58,59,60],[41,42,43,44,45]];
// Torus-wrapped irregular patches are hand-shaped and stamped, not generated
// from waves, diagonal gradients or mirrored coordinates.
const patch=[[-1,-.23],[-.75,-.65],[-.35,-.63],[-.09,-.92],[.29,-.79],[.40,-.53],[.76,-.55],[.95,-.17],[.83,.18],[.58,.24],[.46,.61],[.08,.78],[-.28,.65],[-.52,.82],[-.79,.41]];
function wrappedPatch(a,x,y,rx,ry,c){for(let dx of [-96,0,96])for(let dy of [-96,0,96])poly(a,patch.map(([u,v])=>[x+dx+u*rx,y+dy+v*ry]),c)}
function dotWrap(a,x,y,c){put(a,((x%96)+96)%96,((y%96)+96)%96,c)}
function grass(a,x,y,c){for(const [dx,dy] of [[-3,0],[-2,0],[-1,1],[0,0],[1,1],[2,0],[3,-1],[-2,-2],[0,-3],[1,-2]])dotWrap(a,x+dx,y+dy,c)}
for(let c=0;c<5;c++)for(let phase=0;phase<2;phase++){let R=rng(6000+c*977+phase*19),tile=raster(96,96),gray=raster(96,96),p=livePal[c];tile.p.fill(p[1]);gray.p.fill(50);
for(let i=0;i<12;i++){let x=R()*96,y=R()*96,rx=8+R()*18,ry=6+R()*14;wrappedPatch(tile,x,y,rx,ry,p[i%3===0?0:2]);wrappedPatch(gray,x,y,rx,ry,i%3===0?49:51)}
for(let i=0;i<35;i++){let x=Math.floor(R()*96),y=Math.floor(R()*96);grass(tile,x,y,p[3+i%2]);if(i%2===0)grass(gray,x,y,49);}
for(let i=0;i<80;i++){let x=Math.floor(R()*96),y=Math.floor(R()*96);dotWrap(tile,x,y,p[2+i%2]);if(i%3===0)dotWrap(gray,x,y,51)}
// Embedded mossy patches and flush cracks, no pebble shapes or object shadows.
if(c===1||c===3)for(let i=0;i<6;i++){let x=R()*90+3,y=R()*90+3;let rx=4+R()*6,ry=3+R()*4;wrappedPatch(tile,x,y,rx,ry,63);wrappedPatch(gray,x,y,rx,ry,49);line(tile,x-3,y-2,x+1,y+1,66);line(tile,x+1,y+1,x+4,y+1,66);line(gray,x-3,y-2,x+1,y+1,54);line(gray,x+1,y+1,x+4,y+1,54)}
if(c===4)for(let i=0;i<10;i++){let x=Math.floor(R()*94)+1,y=Math.floor(R()*94)+1;for(let [dx,dy] of [[-1,0],[1,0],[0,-1],[0,1]])dotWrap(tile,x+dx,y+dy,i%2?30:35);dotWrap(tile,x,y,36)}
copy(gray,materials,c*96,phase*96);copy(tile,materials,c*96,phase*96+192)}
const backdrop=raster(256,128);for(let i=0;i<4;i++){let a=panel(64,64,900+i*47,true);copy(a,backdrop,i*64,0,true);copy(a,backdrop,i*64,64)}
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
const preview=raster(448,320);rect(preview,0,0,448,320,1);
// Native art assembled using real atlas pieces, not the generated concept.
for(let y=0;y<5;y++)for(let x=0;x<7;x++)copy(sub(backdrop,((x+y*3)%4)*64,0,64,64),preview,x*64,y*64);
for(let y=0;y<8;y++)for(let x=0;x<12;x++){let live=x<6+(y%3===0?1:0);let col=x<4?0:x<7?4:1;let m=sub(materials,col*96+(x%3)*32,(live?192:0)+(y%3)*32,32,32);copy(m,preview,32+x*32,32+y*32);if(!live){for(let k=0;k<32;k++){put(preview,32+x*32+k,32+y*32,49);put(preview,32+x*32,32+y*32+k,49)}}}
for(let x=0;x<12;x++){let z=sub(foliage,(x%8)*32,192,32,32);copy(z,preview,32+x*32,32,false,true);copy(z,preview,32+x*32,256,false,true)}
for(let y=1;y<7;y++){let z=sub(foliage,(y%8)*32,256,32,32);copy(z,preview,32,32+y*32,false,true);copy(z,preview,384,32+y*32,false,true)}
for(const [x,y,i] of [[4,2,1],[2,5,2],[7,4,3],[8,4,0]])copy(sub(foliage,i*32,0,32,32),preview,32+x*32,32+y*32,false,true);
return {"materials.png":png(materials),"foliage.png":png(foliage),"backdrop.png":png(backdrop),"preview.png":png(preview)};
}
for (const [name, bytes] of Object.entries(buildPack())) fs.writeFileSync(path.join(__dirname,name),bytes);
