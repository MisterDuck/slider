// Layered Jungle art experiment. Original template art, Node.js, no dependencies.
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
function blocker(w,h,seed,kind){
 let a=raster(w,h);
 if(kind%3===0)banana(a,w*.50,h*.85,22,seed%2===0);
 else if(kind%3===1)monstera(a,w*.52,h*.86,21);
 else palm(a,w*.50,h*.83,23);
 return a;
}
function panel(w,h,seed,ambient=false){
 let a=raster(w,h),R=rng(seed),horizontal=w>=h,along=horizontal?w:h;
 if(ambient)rect(a,0,0,w,h,1);
 let spacing=ambient?27:25,count=Math.ceil(along/spacing)+1;
 // Deep canopy fill: irregular dark green silhouettes first, not stripes of
 // flowers or vines. Then layer distinct plant silhouettes at two scales.
 for(let i=0;i<count;i++){
   let q=i*spacing+(R()-.5)*18;
   let x=horizontal?q:w*(.35+R()*.42),y=horizontal?h*(.60+R()*.31):q+12;
   if(ambient){ellipse(a,x,y,17+R()*5,15+R()*7,2);ellipse(a,x+5,y+8,18,13,3);}
   let s=ambient?25+R()*9:19+R()*8;
   if(i%3===0)monstera(a,x,y,s);
   else if(i%3===1)banana(a,x,y,s,i%2===0);
   else palm(a,x,y,s);
 }
 if(ambient){for(let i=0;i<3;i++){let x=R()*w,y=R()*h;leaf(a,x,y,-1.9+R()*1.6,20+R()*12,11,0,1);}}
 return a;
}
const foliage=raster(512,384);function pair(a,x,y){copy(a,foliage,x,y,true);copy(a,foliage,x,y+32)}
for(let i=0;i<8;i++)pair(blocker(32,32,73+i*11,i%4),i*32,0);
for(let i=0;i<4;i++){let h=panel(64,32,100+i*17),v=panel(32,64,211+i*13);for(let j=0;j<2;j++){pair(sub(h,j*32,0,32,32),(i*2+j)*32,64);pair(sub(v,0,j*32,32,32),(i*2+j)*32,128)}}
for(let i=0;i<4;i++){let h=panel(128,32,501+i*37),v=panel(32,128,601+i*27);for(let j=0;j<4;j++){pair(sub(h,j*32,0,32,32),(i*4+j)*32,192);pair(sub(v,0,j*32,32,32),(i*4+j)*32,256)}pair(blocker(32,32,71+i,0),i*32,320)}
const materials=raster(480,384);
const grassPal=[[41,42,43,44,45],[56,57,58,59,60],[41,42,43,44,45],[56,57,58,59,60],[41,42,43,44,45]];
const shape=[[-1,-.23],[-.75,-.65],[-.35,-.63],[-.09,-.92],[.29,-.79],[.40,-.53],[.76,-.55],[.95,-.17],[.83,.18],[.58,.24],[.46,.61],[.08,.78],[-.28,.65],[-.52,.82],[-.79,.41]];
function wrappedPatch(a,x,y,rx,ry,c){for(let dx of [-96,0,96])for(let dy of [-96,0,96])poly(a,shape.map(([u,v])=>[x+dx+u*rx,y+dy+v*ry]),c)}
function dotWrap(a,x,y,c){put(a,((x%96)+96)%96,((y%96)+96)%96,c)}
for(let c=0;c<5;c++)for(let phase=0;phase<2;phase++){
 let R=rng(17000+c*977+phase*19),tile=raster(96,96),gray=raster(96,96),p=grassPal[c];tile.p.fill(p[1]);gray.p.fill(50);
 // Underlay only: short broken low-contrast grass clusters and flat
 // mineral/moss patches. No flowers, stones, vines or other objects.
 for(let i=0;i<38;i++){
  let x=R()*96,y=R()*96,rx=4+R()*9,ry=3+R()*6;
  wrappedPatch(tile,x,y,rx,ry,p[i%3===0?0:2]);
  wrappedPatch(gray,x,y,rx,ry,i%3===0?49:51);
 }
 for(let i=0;i<155;i++){
  let x=Math.floor(R()*96),y=Math.floor(R()*96),shade=p[i%5===0?0:3];
  for(let [dx,dy] of [[0,0],[1,-1],[1,-2],[-2,-1],[-1,0],[2,1]])dotWrap(tile,x+dx,y+dy,shade);
  if(i%3===0){dotWrap(gray,x,y,49);dotWrap(gray,x+1,y,49);}
 }
 for(let i=0;i<65;i++){let x=Math.floor(R()*96),y=Math.floor(R()*96);dotWrap(tile,x,y,p[2]);dotWrap(gray,x,y,51);}
 // Thin, flush irregular mineral seams, not raised rocks or a grid.
 if(c===1||c===3)for(let i=0;i<10;i++){
  let x=R()*90+3,y=R()*90+3;
  wrappedPatch(tile,x,y,3+R()*5,2+R()*3,63);
  wrappedPatch(gray,x,y,4+R()*5,2+R()*3,49);
  line(gray,x-2,y-1,x+1,y,54);line(gray,x+1,y,x+3,y-1,54);
 }
 copy(gray,materials,c*96,phase*96);copy(tile,materials,c*96,phase*96+192);
}
// Flat, readable floral clusters and rounded mineral marks. Each motif
// is contained in the central 16px crop used by the runtime stamp.
function flatBloom(a,x,y,petal,light,center,r=2){
 for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){
  if((Math.abs(i)<=1&&Math.abs(j)<=r)||(Math.abs(j)<=1&&Math.abs(i)<=r))put(a,x+i,y+j,petal);
 }
 put(a,x-1,y-r,light);put(a,x-r,y-1,light);put(a,x,y,center);
}
const decor=raster(448,64);
for(let i=0;i<14;i++){
 let a=raster(32,32);
 if(i<3){ // Flat bloom motifs only: no shadows, raised silhouettes or large leaves.
   let cs=i===0?[29,30,31,36]:i===1?[34,35,36,37]:[38,39,40,36];
   const clusters=[[[12,12],[19,15],[14,21]],[[12,17],[19,11],[20,21]],[[13,11],[11,19],[20,17]]];
   for(let [x,y] of clusters[i])flatBloom(a,x,y,cs[1],cs[2],cs[3]);
 }else if(i===3){for(let [x,y] of [[12,12],[19,17],[13,21]]){poly(a,[[x-3,y+1],[x-1,y-2],[x+3,y-2],[x+1,y+1]],75);line(a,x-2,y,x+2,y-1,77);}}
 else if(i===4){rock(a,16,17,29,24);}
 else if(i===5){rock(a,11,19,19,18);rock(a,22,12,16,20);}
 else if(i===6){vine(a,[[4,2],[11,8],[7,16],[18,21],[16,30]]);leaf(a,8,13,-.7,12,8,1,0);leaf(a,18,21,-2.8,10,6,0,1);}
 else if(i===7){vine(a,[[1,24],[10,16],[19,19],[29,8]]);leaf(a,10,16,-2.0,12,8,0,0);leaf(a,20,18,-.7,10,7,1,1);}
 else if(i<=10){
   // Flush rounded gravel: small, low contrast, no black rim, cast shadow,
   // bevel, highlight or perspective. Remain clearly part of the floor.
   const patterns=[[[12,12,2.7],[19,18,3.0],[12,21,1.6]],[[13,16,3.5],[20,12,2.0],[20,21,1.6]],[[11.5,18,2.1],[15,11.5,2.4],[20,19,3.1]]];
   // Warm gray/tan mineral colors distinguish these from grass. Solid
   // fills deliberately omit a dark rim or directional highlight.
   for(const [x,y,r] of patterns[i-8])ellipse(a,x,y,r,r*.9,i===9?87:88);
 }else if(i===11||i===12){
   // Small flat white and pink flowers, contrasting but no tall stems.
   for(const [x,y] of [[12,12],[19,16],[13,21]])flatBloom(a,x,y,i===11?32:31,i===11?36:32,35);
 }else{
   // Flush clover/leaf carpet detail, distinct from tall wall foliage.
   for(const [x,y] of [[12,14],[19,19],[14,21]]){
     ellipse(a,x-1,y,1.8,1.5,8);ellipse(a,x+1,y-1,1.8,1.5,9);ellipse(a,x+1,y+1,1.6,1.3,7);put(a,x,y+2,5);
   }
 }
 copy(a,decor,i*32,0,true);copy(a,decor,i*32,32);
}
// Five types of coherent native patch, four sizes/variants each.
// All are transparent overlays with irregular density and flat colors.
// 96px slots, 5 columns by 4 rows. No tile-local motif positions.
const patchAtlas=raster(480,384);
const patchSizes=[[64,64],[64,64],[96,64],[64,96]];
function makePatch(kind,variant){
 const [w,h]=patchSizes[variant],a=raster(w,h),R=rng(8119+kind*503+variant*179);
 const cx=w/2,cy=h/2,rx=w*.43,ry=h*.42,phase=R()*6.28;
 function field(x,y){
   const u=(x-cx)/rx,v=(y-cy)/ry,t=Math.atan2(v,u);
   return Math.hypot(u,v)/(1+.16*Math.cos(3*t+phase)+.12*Math.sin(5*t+phase));
 }
 // Small overlapping moss/leaf groups create one organic footprint,
 // instead of an opaque ellipse or regularly spaced tile stamps.
 const centers=[];
 for(let i=0;i<350&&centers.length<35;i++){
   const x=4+R()*(w-8),y=4+R()*(h-8);
   if(field(x,y)>.95||centers.some(p=>Math.hypot(x-p[0],y-p[1])<5))continue;
   centers.push([x,y]);
 }
 for(const [x,y] of centers){
   const r=2+R()*3;
   ellipse(a,x,y,r,r*.66,kind===1?62:56);
   if(R()<.65)ellipse(a,x+2,y-1,r*.75,r*.6,kind===1?64:59);
   if(kind===2||kind===4||kind===0){
     for(let j=0;j<2;j++){let q=x+(R()-.5)*5,z=y+(R()-.5)*5;
       ellipse(a,q-1,z,1.6,1.4,7);ellipse(a,q+1,z-1,1.6,1.4,8);ellipse(a,q+1,z+1,1.3,1.2,6);
     }
   }
 }
 const placed=[];
 const target=[19,25,36,22,24][kind]+(variant>=2?8:0);
 for(let attempt=0;attempt<900&&placed.length<target;attempt++){
   let x=Math.floor(5+R()*(w-10)),y=Math.floor(5+R()*(h-10));
   const f=field(x,y);
   if(f>.98||R()<Math.max(0,f-.60)*1.1||placed.some(p=>Math.hypot(x-p[0],y-p[1])<5.2))continue;
   placed.push([x,y]);
   let type=kind===4?(R()<.46?0:R()<.55?1:2):kind;
   if(type===0){
     const flowers=[[30,31,36],[35,36,33],[39,40,36],[32,36,35],[31,32,35]];
     const cs=flowers[(variant+(R()<.23?1:0))%flowers.length];
     flatBloom(a,x,y,cs[0],cs[1],cs[2],R()<.25?3:2);
   }else if(type===1){
     let r=1.5+R()*2.3;ellipse(a,x,y,r,r*(.85+R()*.15),[87,88,89,63][Math.floor(R()*4)]);
   }else if(type===2){
     ellipse(a,x-1,y,2.1,1.7,8);ellipse(a,x+1,y-1,2,1.7,9);ellipse(a,x+1,y+1,1.8,1.5,7);put(a,x,y+2,5);
   }else{
     poly(a,[[x-3,y+1],[x-1,y-2],[x+3,y-2],[x+1,y+2]],75);line(a,x-2,y,x+2,y-1,77);
   }
 }
 return a;
}
for(let kind=0;kind<5;kind++)for(let variant=0;variant<4;variant++)copy(makePatch(kind,variant),patchAtlas,kind*96,variant*96);
// Each length/variant is drawn as ONE continuous native panel, then sliced
// at runtime; no tile-local restart. Rows store muted/full paired artwork.
// Horizontal panels are rotated clockwise by the renderer for vertical runs.
const vineRuns=raster(128,384);
for(let len=2;len<=4;len++)for(let variant=0;variant<2;variant++){
 const a=raster(len*32,32),w=a.w;
 const pts=[];
 for(let x=3;x<w-3;x+=4){
   const y=16+5*Math.sin(x*.095+variant*1.8)+3*Math.sin(x*.21+variant);
   pts.push([x,y]);
 }
 pts.push([w-4,16+5*Math.sin((w-4)*.095+variant*1.8)+3*Math.sin((w-4)*.21+variant)]);
 // Continuous ochre-green vine, two-tone stem, sparse varied leaves. Avoid
 // tree-trunk-sized brown bands, and keep all art within blocked cells.
 for(let k=1;k<pts.length;k++){
   line(a,...pts[k-1],...pts[k],16,3);
   line(a,pts[k-1][0],pts[k-1][1]-1,pts[k][0],pts[k][1]-1,18,2);
   line(a,pts[k-1][0],pts[k-1][1]-2,pts[k][0],pts[k][1]-2,20,0);
 }
 for(let x=10;x<w-8;x+=13){
   const y=16+5*Math.sin(x*.095+variant*1.8)+3*Math.sin(x*.21+variant);
   leaf(a,x,y,(Math.floor(x/13)+variant)%2?-1.05:1.1,10+(x%3),7,1,0);
   if((x+variant)%3===0){
     const end=[x+6,y-7];line(a,x,y,...end,16,1);line(a,x,y-1,end[0],end[1]-1,19);
     leaf(a,...end,-2.4,8,5,0,1);
     if(variant===1)flatBloom(a,end[0],end[1],30,31,36,2);
   }
 }
 const row=((len-2)*2+variant)*64;
 copy(a,vineRuns,0,row,true);copy(a,vineRuns,0,row+32);
}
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
const preview=raster(384,256);rect(preview,0,0,384,256,1);
for(let y=0;y<8;y++)for(let x=0;x<12;x++){
 let wall=x===0||x===11||y===0||y===7||(x===4&&y===2)||(x===7&&y===5);
 let live=x<6;let col=(x%2===0?0:1);let mat=sub(materials,col*96+(x%3)*32,(live?192:0)+(y%3)*32,32,32);copy(mat,preview,x*32,y*32);
 if(wall){rect(preview,x*32,y*32,32,32,2);let z=sub(foliage,((x+y*3)%8)*32,0,32,32);copy(z,preview,x*32,y*32,false,true);if((x+y*7)%5===0)copy(sub(decor,((x+y)%2+6)*32,0,32,32),preview,x*32,y*32,false,true);if(x===4&&y===2||x===7&&y===5)copy(sub(decor,4*32,0,32,32),preview,x*32,y*32,false,true);}
}
for(const [cx,cy,kind,variant] of [[62,65,0,2],[145,69,1,1],[82,150,2,3],[152,185,4,0]]){
 const [w,h]=patchSizes[variant],motif=sub(patchAtlas,kind*96,variant*96,w,h);
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   const px=cx-w/2+x,py=cy-h/2+y,tx=Math.floor(px/32),ty=Math.floor(py/32);
   const wall=tx===0||tx===11||ty===0||ty===7||(tx===4&&ty===2)||(tx===7&&ty===5);
   const c=motif.p[y*w+x];
   if(c&&!wall&&tx<6&&tx>0&&ty>0&&ty<7)put(preview,px,py,c);
 }
}
copy(sub(vineRuns,0,0,64,32),preview,32,0,false,true);
copy(sub(vineRuns,0,128,96,32),preview,160,0,false,true);
copy(sub(vineRuns,0,256,128,32),preview,96,224,false,true);
return {"materials.png":png(materials),"foliage.png":png(foliage),"backdrop.png":png(backdrop),"decorations.png":png(decor),"vine_runs.png":png(vineRuns),"floor_patches.png":png(patchAtlas),"preview.png":png(preview)};
}
for (const [name, bytes] of Object.entries(buildPack())) fs.writeFileSync(path.join(__dirname,name),bytes);
