'use strict';
/* ===== Welt: Themen, Materialien, Höhenmodell, statische Ebene, Objekt-Sprites ===== */
const THEMES={
  hangar:{floor:'concrete',wall:'metal',ramp:'wood',tint:[0.95,0.97,1.04],night:false,amb:'dust',side:'#2a2540',music:{seed:7,bpm:112,mood:'dorian'}},
  school:{floor:'asphalt',wall:'brick',ramp:'wood',tint:[1,1,1.02],night:false,amb:'leaves',side:'#6a4034',music:{seed:21,bpm:124,mood:'major'}},
  docks:{floor:'concrete',wall:'warehouse',ramp:'wood',tint:[1.04,0.96,0.94],night:false,amb:'none',side:'#2c3e50',music:{seed:33,bpm:100,mood:'mixo'}},
  mall:{floor:'tiles',wall:'glass',ramp:'metal',tint:[0.98,1,1.04],night:false,amb:'none',side:'#3a3f5a',music:{seed:45,bpm:118,mood:'major'}},
  park:{floor:'smooth',wall:'fence',ramp:'concrete',tint:[0.98,1,1.03],night:false,amb:'leaves',side:'#4a5a3a',music:{seed:52,bpm:128,mood:'dorian'}},
  plaza:{floor:'pavers',wall:'building',ramp:'concrete',tint:[0.9,0.86,1.05],night:true,amb:'none',side:'#1c1830',music:{seed:68,bpm:96,mood:'minor'}},
  canal:{floor:'smooth',wall:'concrete',ramp:'concrete',tint:[0.92,0.96,1.05],night:false,amb:'none',side:'#4a4e5a',music:{seed:74,bpm:132,mood:'minor'}},
  roof:{floor:'gravel',wall:'parapet',ramp:'wood',tint:[1.02,0.92,0.98],night:false,amb:'none',side:'#3a2e40',music:{seed:81,bpm:108,mood:'dorian'}},
  winter:{floor:'snow',wall:'cabin',ramp:'wood',tint:[0.97,1,1.05],night:false,amb:'snow',side:'#5a4636',music:{seed:93,bpm:116,mood:'major'}},
  foundry:{floor:'metal',wall:'furnace',ramp:'metal',tint:[0.86,0.72,0.66],night:true,amb:'sparks',side:'#24181a',music:{seed:107,bpm:140,mood:'minor'}}
};
const HAZ={water:1,lava:1,void:1};
const FRIC={grass:3.2,snow:1.4,ice:0.12,gravel:1.3};
const add=(c,v)=>[c[0]+v,c[1]+v,c[2]+v];
function slab(x,y,S,base,n,seam){const lx=x%S,ly=y%S,v=hash2(Math.floor(x/S),Math.floor(y/S))*10-5;let c=[base[0]+v+n*5,base[1]+v+n*5,base[2]+v+n*6];
  if(lx===0||ly===0)c=add(c,-(seam||34));else if(lx===1||ly===1)c=add(c,16);else if(lx===S-1||ly===S-1)c=add(c,-12);
  else if(((lx+ly)%S===Math.floor(S/2))&&hash2(Math.floor(x/S),Math.floor(y/S)+7)>0.7)c=add(c,-7);return c;}
const MATS={
  concrete:(x,y,n)=>slab(x,y,32,[88,96,120],n),
  smooth:(x,y,n)=>slab(x,y,48,[132,140,160],n,24),
  asphalt:(x,y,n)=>{let c=[64,70,88];const h=hash2(x*3+1,y*7+2);if(h>0.965)c=add(c,20);else if(h<0.04)c=add(c,-12);return add(c,n*5);},
  tiles:(x,y,n)=>{const S=24,tx=Math.floor(x/S),ty=Math.floor(y/S);return slab(x,y,S,(tx+ty)&1?[176,178,196]:[156,160,182],n,30);},
  planks:(x,y,n)=>{const row=Math.floor(y/8),v=hash2(row,Math.floor((x+row*37)/64));let c=[120+v*22,84+v*14,62+v*8];if(y%8===0)c=add(c,-30);else if(y%8===1)c=add(c,12);if((x+row*37)%64===0)c=add(c,-24);return add(c,n*6);},
  wood:(x,y,n)=>{const col=Math.floor(x/8),v=hash2(col,Math.floor((y+col*29)/72));let c=[146+v*20,100+v*14,72+v*8];if(x%8===0)c=add(c,-30);else if(x%8===1)c=add(c,12);if((y+col*29)%72===0)c=add(c,-22);return add(c,n*6);},
  grass:(x,y,n)=>{const h=hash2(x,y*3);let c=[58,112,74];if(h>0.72)c=[76,136,84];else if(h<0.2)c=[44,92,62];if(hash2(x>>2,y>>2)>0.86)c=add(c,10);if(hash2(x,y)>0.996)c=[220,230,140];return c;},
  pavers:(x,y,n)=>slab(x,y,20,[116,112,140],n,30),
  gravel:(x,y,n)=>{const h=hash2(x,y);let c=[110,108,116];if(h>0.8)c=[132,130,140];else if(h<0.25)c=[88,86,96];if(hash2(x+7,y)>0.975)c=[160,158,166];return c;},
  snow:(x,y,n)=>{let c=[214+n*8,226+n*7,244];const h=hash2(x>>3,y>>3);if(h>0.8)c=add(c,-8);if(hash2(x,y)>0.988)c=[255,255,255];if(hash2(x>>1,y)>0.995)c=[180,196,226];return c;},
  ice:(x,y,n)=>{let c=[150+n*10,204+n*8,232];if(((x*2+y)%53)<1)c=[226,246,255];if(((x+y*3)%71)<1)c=[120,176,214];return c;},
  metal:(x,y,n)=>{let c=slab(x,y,32,[84,90,106],n,30);const px=x%8,py=y%8;if((px===2&&py===2)||(px===6&&py===6))c=add(c,26);else if((px===3&&py===3)||(px===7&&py===7))c=add(c,-16);return c;},
  water:(x,y,n)=>{let c=[30,86,150];const w=Math.sin(x*0.15+y*0.05)+Math.sin(y*0.21-x*0.07);if(w>1.45)c=[110,186,232];else if(w>1.1)c=[60,134,196];else if(w<-1.2)c=[22,66,124];return c;},
  lava:(x,y,n)=>{const w=Math.sin(x*0.08+y*0.04)*Math.sin(y*0.11-x*0.03);let c=[232,92,30];if(w>0.4)c=[255,196,70];else if(w<-0.3)c=[130,32,20];if(hash2(x>>2,y>>2)>0.92)c=[60,22,20];return c;},
  void:(x,y,n)=>{let c=[14,16,34];if(hash2(x,y)>0.996)c=[255,220,120];else if(hash2(x>>1,y)>0.998)c=[255,90,90];if(x%40===0)c=[22,24,46];return c;},
  court:(x,y,n)=>slab(x,y,64,[58,96,140],n,12),
  carpet:(x,y,n)=>(((x>>2)+(y>>2))&1)?[120,46,74]:[108,40,66],
  convE:(x,y,n)=>{let c=[54,56,66];if(((x>>2)+(y>>3))%4===0)c=[90,92,104];if(y%16===0||y%16===15)c=[230,190,60];return c;}
};
const MATNAMES=Object.keys(MATS);

/* ===== Level-Laufzeit ===== */
let LV=null;
function TCOL(th,c){const n=th.night?0.62:1;return [c[0]*th.tint[0]*n,c[1]*th.tint[1]*n,c[2]*th.tint[2]*n];}
function tcs(th,c){return rgbs(TCOL(th,c));}
function rampDirV(r){return r.dir==='W'?[-1,0]:r.dir==='E'?[1,0]:[0,-1];}
function rampDepth(r){return r.dir==='N'?r.h:r.w;}
function rampT(r,x,y){return r.dir==='W'?(r.x+r.w-x)/r.w:r.dir==='E'?(x-r.x)/r.w:(r.y+r.h-y)/r.h;}
function inLat(r,x,y){return r.dir==='N'?(x>=r.x&&x<r.x+r.w):(y>=r.y&&y<r.y+r.h);}
function rampH(r,t){return r.curve==='qp'?r.H*t*t:r.H*t;}
function rampSlope(r,t){return (r.curve==='qp'?2*r.H*t:r.H)/rampDepth(r);}
const GA_WALL={h:WALL,ramp:null,box:null};
function groundAt(x,y){
  const L=LV;
  if(x<16||x>=L.W-16||y<16||y>=L.H-16)return GA_WALL;
  let h=0,ramp=null,box=null;
  for(const r of L.ramps)if(x>=r.x&&x<r.x+r.w&&y>=r.y&&y<r.y+r.h){const rh=rampH(r,rampT(r,x,y));if(rh>h){h=rh;ramp=r;}}
  for(const b of L.boxes)if(x>=b.x&&x<b.x+b.w&&y>=b.y&&y<b.y+b.h&&b.H>=h){h=b.H;box=b;ramp=null;}
  return {h,ramp,box};
}
function matAt(x,y){const L=LV;for(let i=L.zones.length-1;i>=0;i--){const z=L.zones[i];if(x>=z.x&&x<z.x+z.w&&y>=z.y&&y<z.y+z.h)return z.mat;}return L.th.floor;}
function slopeAlong(r,x,y,ang){const t=clamp(rampT(r,x,y),0,1),[ux,uy]=rampDirV(r);return rampSlope(r,t)*(ux*Math.cos(ang)+uy*Math.sin(ang));}

/* ===== Baukasten ===== */
const DECOR_SOLID={barrel:[12,8,14],bin:[10,7,14],bollard:[6,4,10],tree:[8,6,90],pine:[8,6,90],palm:[6,5,90],lamp:[4,3,90],hoop:[6,4,90],snowman:[14,8,22],mannequin:[8,6,90],plant:[12,8,18],hydrant:[6,4,10],forklift:[26,18,22],furnace:[34,20,90],dish:[14,10,16],bush:[18,10,12],crane:[18,18,99]};
const DECOR_LIGHT={lamp:[150,[255,214,140]],neon:[110,null],furnace:[160,[255,120,40]]};
function makeBuilder(L){
  const B={
    qp(x,y,w,h,dir,H,o){L.ramps.push(Object.assign({x,y,w,h,dir,H:H||40,vert:true,curve:'qp',mat:null},o||{}));return B;},
    bank(x,y,w,h,dir,H,o){L.ramps.push(Object.assign({x,y,w,h,dir,H:H||40,vert:false,curve:'qp',mat:null},o||{}));return B;},
    kicker(x,y,w,h,dir,H,o){L.ramps.push(Object.assign({x,y,w,h,dir,H:H||16,vert:false,curve:'lin',mat:'steel'},o||{}));return B;},
    stairs(x,y,w,h,dir,H){L.ramps.push({x,y,w,h,dir,H,vert:false,curve:'lin',mat:'stairs'});return B;},
    box(x,y,w,h,H,kind,o){L.boxes.push(Object.assign({x,y,w,h,H,kind:kind||'ledge'},o||{}));return B;},
    rail(x1,y1,x2,y2,h,o){L.rails.push(Object.assign({x1,y1,x2,y2,h,kind:'rail'},o||{}));return B;},
    zone(x,y,w,h,mat){L.zones.push({x,y,w,h,mat});return B;},
    decor(kind,x,y,o){const d=Object.assign({kind,x,y},o||{});L.decor.push(d);const s=DECOR_SOLID[kind];
      if(s)L.boxes.push({x:x-s[0]/2,y:y-s[1],w:s[0],h:s[1],H:s[2],kind:'none',ledge:false});
      const li=DECOR_LIGHT[kind];if(li)L.lights.push({x,y:y-(kind==='lamp'?6:0),r:li[0],col:li[1]||hex2rgb(d.col||'#ff4fd8')});return B;},
    light(x,y,r,col){L.lights.push({x,y,r:r||130,col:col||[255,220,150]});return B;},
    paint(x,y,w,h,col,dash){L.paints.push({x,y,w,h,col,dash});return B;},
    rectLine(x,y,w,h,col,t,dash){t=t||2;B.paint(x,y,w,t,col,dash).paint(x,y+h-t,w,t,col,dash).paint(x,y,t,h,col,dash).paint(x+w-t,y,t,h,col,dash);return B;},
    text(str,x,y,col,s){L.texts.push({str,x,y,col,s:s||2});return B;},
    decal(kind,x,y,o){L.decals.push(Object.assign({kind,x,y},o||{}));return B;},
    halfpipe(x,y,len,wid,H,deck,o){H=H||40;const d=H+4;deck=deck==null?48:deck;o=o||{};
      B.qp(x,y,d,wid,'W',H,{tag:o.tag}).qp(x+len-d,y,d,wid,'E',H,{tag:o.tag});
      if(deck){B.box(x-deck,y,deck,wid,H,'deck');B.box(x+len,y,deck,wid,H,'deck');}
      B.zone(x+d,y,len-2*d,wid,o.floor||'wood');return B;},
    funbox(x,y,w,h,H,sides,o){B.box(x,y,w,h,H,'funbox',o);const k=40;
      if(sides.includes('w'))B.kicker(x-k,y+8,k,h-16,'E',H);
      if(sides.includes('e'))B.kicker(x+w,y+8,k,h-16,'W',H);
      if(sides.includes('s'))B.kicker(x+8,y+h,w-16,k,'N',H);return B;},
    bowl(x,y,w,h,H,o){const d=H+4;o=o||{};B.qp(x,y,w,d,'N',H,{tag:o.tag}).qp(x,y,d,h,'W',H,{tag:o.tag}).qp(x+w-d,y,d,h,'E',H,{tag:o.tag});B.zone(x,y,w,h,o.floor||'smooth');return B;}
  };
  return B;
}
function addGrind(L,x1,y1,x2,y2,h,tag,kind){const dx=x2-x1,dy=y2-y1,len=Math.hypot(dx,dy);if(len<4)return;L.grinds.push({x1,y1,x2,y2,h,tag,kind,len,ux:dx/len,uy:dy/len});}
function compileLevel(def,idx){
  const L={def,idx,W:def.w,H:def.h,th:THEMES[def.theme],ramps:[],boxes:[],rails:[],grinds:[],decor:[],zones:[],paints:[],lights:[],texts:[],decals:[]};
  LV=L;
  def.build(makeBuilder(L));
  for(const r of L.rails)addGrind(L,r.x1,r.y1,r.x2,r.y2,r.h,r.tag||'rail','rail');
  for(const b of L.boxes)if(b.ledge!==false&&b.kind!=='none'&&b.kind!=='building'&&b.H<80){const t=b.tag||b.kind;
    addGrind(L,b.x,b.y,b.x+b.w,b.y,b.H,t,'ledge');addGrind(L,b.x,b.y+b.h,b.x+b.w,b.y+b.h,b.H,t,'ledge');
    addGrind(L,b.x,b.y,b.x,b.y+b.h,b.H,t,'ledge');addGrind(L,b.x+b.w,b.y,b.x+b.w,b.y+b.h,b.H,t,'ledge');}
  for(const r of L.ramps)if(r.vert){const t=r.tag||'coping';
    if(r.dir==='W')addGrind(L,r.x,r.y,r.x,r.y+r.h,r.H,t,'coping');
    else if(r.dir==='E')addGrind(L,r.x+r.w,r.y,r.x+r.w,r.y+r.h,r.H,t,'coping');
    else addGrind(L,r.x,r.y,r.x+r.w,r.y,r.H,t,'coping');}
  for(const b of L.boxes)if(b.kind!=='none')b.spr=paintBox(b,L.th);
  for(const d of L.decor)d.spr=decorSprite(d,L.th);
  L.layer=renderLayer(L);
  return L;
}

/* ===== Statische Ebene ===== */
function renderLayer(L){
  const W=L.W,H=L.H+TOP,th=L.th;
  const [c,x]=mk(W,H);
  const img=x.createImageData(W,H),d=img.data;
  const mi=new Uint8Array(W*L.H).fill(MATNAMES.indexOf(th.floor));
  for(const z of L.zones){const k=MATNAMES.indexOf(z.mat);for(let yy=Math.max(0,z.y);yy<Math.min(L.H,z.y+z.h);yy++)mi.fill(k,yy*W+Math.max(0,z.x),yy*W+Math.min(W,z.x+z.w));}
  const sh=new Uint8Array(W*L.H);
  for(const b of L.boxes){if(b.H<6)continue;const o=Math.min(18,Math.round(b.H*0.4));
    for(let yy=Math.max(0,b.y+3);yy<Math.min(L.H,b.y+b.h+o);yy++)sh.fill(1,yy*W+Math.max(0,b.x+3),yy*W+Math.min(W,b.x+b.w+o));}
  for(const r of L.rails){if(r.y1===r.y2){for(let xx=r.x1+3;xx<r.x2+3;xx++)for(let k=2;k<4;k++)sh[(r.y1+k)*W+xx]=1;}else{for(let yy=r.y1+3;yy<r.y2+3;yy++)for(let k=2;k<4;k++)sh[yy*W+r.x1+k]=1;}}
  const lr=new Float32Array(W*L.H),lg=new Float32Array(W*L.H),lb=new Float32Array(W*L.H);
  const lscale=th.night?1.7:0.9;
  for(const l of L.lights){const R=l.r,col=l.col;for(let yy=Math.max(0,l.y-R);yy<Math.min(L.H,l.y+R);yy++)for(let xx=Math.max(0,l.x-R);xx<Math.min(W,l.x+R);xx++){const dx=xx-l.x,dy=(yy-l.y)*1.15,dd=dx*dx+dy*dy;if(dd>R*R)continue;const k=Math.exp(-dd/(R*R*0.28))*lscale,i=yy*W+xx;lr[i]+=col[0]/255*k;lg[i]+=col[1]/255*k;lb[i]+=col[2]/255*k;}}
  for(const z of L.zones)if(z.mat==='lava'){for(let yy=Math.max(0,z.y-50);yy<Math.min(L.H,z.y+z.h+50);yy++)for(let xx=Math.max(0,z.x-50);xx<Math.min(W,z.x+z.w+50);xx++){const dx=xx<z.x?z.x-xx:xx>=z.x+z.w?xx-z.x-z.w:0,dy=yy<z.y?z.y-yy:yy>=z.y+z.h?yy-z.y-z.h:0,dd=Math.hypot(dx,dy);if(dd<50){const k=(1-dd/50)*0.9,i=yy*W+xx;lr[i]+=k;lg[i]+=k*0.35;lb[i]+=k*0.08;}}}
  const gs=4,gw=Math.ceil(W/gs),gh=Math.ceil(L.H/gs),dist=new Uint8Array(gw*gh).fill(9),q=[];
  const solid=(px,py)=>{if(px<16||px>=W-16||py<16||py>=L.H-16)return true;for(const b of L.boxes)if(b.H>=10&&px>=b.x&&px<b.x+b.w&&py>=b.y&&py<b.y+b.h)return true;return false;};
  for(let gy=0;gy<gh;gy++)for(let gx=0;gx<gw;gx++)if(solid(gx*gs+2,gy*gs+2)){dist[gy*gw+gx]=0;q.push(gy*gw+gx);}
  for(let qi=0;qi<q.length;qi++){const i=q[qi],dv=dist[i];if(dv>=5)continue;const gx=i%gw,gy=(i/gw)|0;for(const [ax,ay] of [[1,0],[-1,0],[0,1],[0,-1]]){const nx=gx+ax,ny=gy+ay;if(nx<0||ny<0||nx>=gw||ny>=gh)continue;const j=ny*gw+nx;if(dist[j]>dv+1){dist[j]=dv+1;q.push(j);}}}
  const tint=th.tint,nf=th.night?0.66:1;
  for(let py=0;py<H;py++){
    const y=py-TOP,bq=(py&3)*4;
    for(let px=0;px<W;px++){
      const i4=(py*W+px)<<2;
      if(y<16||y>=L.H-16||px<16||px>=W-16){d[i4]=20;d[i4+1]=16;d[i4+2]=32;d[i4+3]=255;continue;}
      const i=y*W+px,mat=MATNAMES[mi[i]];
      let cc=MATS[mat](px,y,hash2(px,y));
      let k=1;
      const dv=dist[(y>>2)*gw+(px>>2)];
      if(dv<5){const a=Math.floor((5-dv)/5*3+BAYER[bq+(px&3)])/3;k*=1-a*0.26;}
      if(sh[i])k*=0.74;
      let r=cc[0]*tint[0]*k*nf,g2=cc[1]*tint[1]*k*nf,b=cc[2]*tint[2]*k*nf;
      if(lr[i]>0.01){const qq=(v)=>Math.floor(Math.min(1.4,v)*4+BAYER[bq+(px&3)])/4;r+=qq(lr[i])*60;g2+=qq(lg[i])*60;b+=qq(lb[i])*60;}
      if(HAZ[mat]&&mat!=='void'){if(mat==='lava'){r=cc[0];g2=cc[1];b=cc[2];}}
      d[i4]=r;d[i4+1]=g2;d[i4+2]=b;d[i4+3]=255;
    }
  }
  x.putImageData(img,0,0);
  for(const p of L.paints){x.fillStyle=tcs(th,hex2rgb(p.col));if(p.dash){const hor=p.w>=p.h;for(let t=0;t<(hor?p.w:p.h);t+=12){if(hor)x.fillRect(p.x+t,p.y+TOP,Math.min(7,p.w-t),p.h);else x.fillRect(p.x,p.y+TOP+t,p.w,Math.min(7,p.h-t));}}else x.fillRect(p.x,p.y+TOP,p.w,p.h);}
  for(const dc of L.decals)drawDecal(x,dc,th);
  for(const t of L.texts)ptext(x,t.str,t.x,t.y+TOP,t.col,t.s);
  drawWalls(x,L);
  const rs=L.ramps.slice().sort((a,b)=>(a.dir==='N'?0:1)-(b.dir==='N'?0:1)||a.y-b.y);
  for(const r of rs)drawRamp(x,r,th);
  return c;
}
function drawDecal(x,dc,th){
  const X=dc.x,Y=dc.y+TOP;
  if(dc.kind==='grate'){x.fillStyle=tcs(th,[50,52,60]);x.fillRect(X,Y,20,12);x.fillStyle=tcs(th,[90,94,104]);for(let i=2;i<20;i+=3)x.fillRect(X+i,Y+1,1,10);}
  else if(dc.kind==='manhole'){x.fillStyle=tcs(th,[58,58,66]);for(let dy=-6;dy<=6;dy++){const w=Math.round(Math.sqrt(36-dy*dy)*1.2);x.fillRect(X-w,Y+dy,w*2,1);}x.fillStyle=tcs(th,[86,86,96]);x.fillRect(X-5,Y-1,10,1);x.fillRect(X-5,Y+2,10,1);}
  else if(dc.kind==='puddle'){x.fillStyle=tcs(th,[70,110,150]);for(let dy=-4;dy<=4;dy++){const w=Math.round(Math.sqrt(16-dy*dy)*3);x.fillRect(X-w,Y+dy,w*2,1);}x.fillStyle=tcs(th,[150,190,220]);x.fillRect(X-6,Y-2,5,1);}
  else if(dc.kind==='graffiti'){const cols=['#ff6b81','#7cf3ff','#ffd166','#3ddc97','#b28dff'];ptext(x,dc.text||'SK8',X+1,Y+1,'rgba(0,0,0,.35)',dc.s||3);ptext(x,dc.text||'SK8',X,Y,cols[(dc.c||0)%5],dc.s||3);}
  else if(dc.kind==='flowers'){const cols=['#ff6b81','#ffd166','#ffffff','#b28dff'];for(let i=0;i<14;i++){x.fillStyle=cols[i%4];x.fillRect(X+Math.floor(hash2(i,X)*30)-15,Y+Math.floor(hash2(Y,i)*14)-7,2,2);}}
  else if(dc.kind==='tracks'){x.fillStyle='rgba(20,20,30,.18)';for(let i=0;i<(dc.len||80);i++)x.fillRect(X+i,Y+Math.round(Math.sin(i*0.05)*4),1,2);}
}
function wallBack(x,L,top,col1,col2){const g=x.createLinearGradient(0,0,0,top);g.addColorStop(0,col1);g.addColorStop(1,col2);x.fillStyle=g;x.fillRect(0,0,L.W,top);}
function drawWalls(x,L){
  const th=L.th,W=L.W,st=th.wall,F=(c,X,Y,w,h)=>{x.fillStyle=c;x.fillRect(X,Y,w,h);},T=(c)=>tcs(th,c);
  const face0=TOP+16;let wh=56;
  if(st==='metal'){
    F('#17132a',0,0,W,TOP-56);F(T([56,51,79]),0,TOP-56,W,16);
    for(let X=0;X<W;X++)F(X%4<2?T([86,96,126]):T([75,84,114]),X,TOP-40,1,56);
    F(T([107,90,82]),0,TOP-31,W,3);F(T([138,116,102]),0,TOP-31,W,1);
    for(let wx=36;wx<W-60;wx+=120){F('#2b2f48',wx-1,TOP-27,52,16);F('#8fc6e4',wx,TOP-26,50,14);F('#bfe6fa',wx,TOP-26,50,5);for(let k=1;k<4;k++)F('#2b2f48',wx+k*12+1,TOP-26,1,14);F('#2b2f48',wx,TOP-19,50,1);F('#eaf8ff',wx+3,TOP-24,2,1);}
  }else if(st==='brick'){
    wallBack(x,L,TOP-56,'#8fd3ff','#cdeeff');F(T([150,80,62]),0,TOP-56,W,4);
    for(let yy=TOP-52;yy<face0;yy++)for(let X=0;X<W;X++){const row=Math.floor((yy-TOP+52)/4),ox=(row&1)*6;let cc=(yy%4===0||((X+ox)%12===0))?[120,72,60]:[178,94,70];if(hash2(X>>2,row)>0.85)cc=[160,84,64];F(T(cc),X,yy,1,1);}
    for(let wx=40;wx<W-60;wx+=96){F('#4a3a3a',wx-2,TOP-46,36,24);F('#9fd6f0',wx,TOP-44,32,20);F('#d6f2ff',wx,TOP-44,32,6);F('#4a3a3a',wx+15,TOP-44,2,20);F('#4a3a3a',wx,TOP-35,32,2);F(T([210,200,190]),wx-3,TOP-22,38,2);}
  }else if(st==='warehouse'){
    wallBack(x,L,TOP-56,'#ff9a6a','#ffd08a');F(T([40,56,74]),0,TOP-56,W,5);
    for(let X=0;X<W;X++)F(X%6<3?T([58,84,110]):T([48,72,96]),X,TOP-51,1,67);
    for(let wx=60;wx<W-100;wx+=220){F(T([34,46,60]),wx,TOP-40,80,56);for(let yy=TOP-40;yy<face0;yy+=4)F(T([44,60,78]),wx,yy,80,1);F('#f0c440',wx,TOP-44,80,3);}
  }else if(st==='glass'){
    F('#1c2036',0,0,W,TOP-56);F(T([70,76,100]),0,TOP-56,W,6);
    for(let X=0;X<W;X+=80){F(T([60,66,90]),X,TOP-50,4,66);F('#a8dcf0',X+4,TOP-44,76,52);F('#d4f0fa',X+4,TOP-44,76,10);F(T([90,98,126]),X+4,TOP-50,76,6);const sc=['#ff6b81','#ffd166','#7cf3ff','#3ddc97','#b28dff'];ptext(x,['SHOP','CAFE','SALE','MODE','TOYS'][(X/80)%5],X+30,TOP-49,sc[(X/80)%5],1);for(let k=0;k<5;k++)F('rgba(255,255,255,.35)',X+10+k*4,TOP-40+k*4,2,1);}
  }else if(st==='fence'||st==='parapet'||st==='cabin'){
    wh=st==='parapet'?20:28;
    if(st==='parapet'){wallBack(x,L,face0-wh,'#2e2350','#ff9b8a');for(let X=0;X<W;X+=26){const hh=20+Math.floor(hash2(X,3)*46);F('#3a2d58',X,face0-wh-hh,22,hh);for(let wy=face0-wh-hh+4;wy<face0-wh-2;wy+=6)for(let wx2=X+3;wx2<X+20;wx2+=5)if(hash2(wx2,wy)>0.5)F('#ffd98a',wx2,wy,2,2);}}
    else if(st==='cabin'){wallBack(x,L,face0-wh,'#bfe3ff','#f2fbff');for(let X=0;X<W;X+=18){const hh=20+Math.floor(hash2(X,7)*30);for(let k=0;k<hh;k++){const w=Math.floor(k/hh*9);F('#2f6b4f',X+9-w,face0-wh-hh+k,w*2+1,1);}F('#ffffff',X+7,face0-wh-hh+2,4,2);}}
    else{wallBack(x,L,face0-wh,'#8fd3ff','#d8f1ff');for(let X=0;X<W;X+=14){const hh=10+Math.floor(hash2(X,5)*16);for(let dy=0;dy<hh;dy++){const w=Math.round(Math.sqrt(Math.max(0,hh*hh-dy*dy))*0.6);F(dy<3?'#7cc46a':'#5aa64e',X+7-w,face0-wh-dy,w*2,1);}}}
    if(st==='fence'){F(T([120,130,140]),0,face0-wh,W,2);for(let X=0;X<W;X++)for(let yy=face0-wh+2;yy<face0;yy++)if(((X+yy)%6===0)||((X-yy+600)%6===0))F(T([150,160,170]),X,yy,1,1);for(let X=0;X<W;X+=60)F(T([90,96,104]),X,face0-wh-4,3,wh+4);}
    else if(st==='parapet'){F(T([120,104,110]),0,face0-wh,W,4);F(T([96,84,92]),0,face0-wh+4,W,wh-4);for(let X=0;X<W;X+=20)F(T([84,72,80]),X,face0-wh+4,1,wh-4);}
    else{for(let yy=face0-wh;yy<face0;yy+=5){F(T([140,96,62]),0,yy,W,4);F(T([104,70,44]),0,yy+4,W,1);}F('#f4fbff',0,face0-wh-2,W,3);}
  }else if(st==='building'){
    F('#0e0b1e',0,0,W,TOP-56);
    for(let X=0;X<W;X+=4)for(let yy=TOP-56;yy<face0;yy+=6){F(T([40,36,66]),X,yy,4,6);if(hash2(X,yy)>0.62&&yy<face0-8)F(hash2(yy,X)>0.5?'#ffd98a':'#9fd6ff',X+1,yy+1,2,3);}
    const neon=['#ff4fd8','#7cf3ff','#ffd166','#3ddc97'];for(let X=80;X<W-120;X+=260){F('#1a1530',X-2,TOP-46,58,14);ptext(x,['NEON','HOTEL','24/7','RAMEN','ARCADE'][(X/260)%5|0],X+2,TOP-43,neon[(X/260)%4|0],2);}
  }else if(st==='concrete'){
    wallBack(x,L,TOP-56,'#9ec8e8','#dfeefa');
    for(let yy=TOP-52;yy<face0;yy++)for(let X=0;X<W;X+=2){let cc=[150,152,160];if(hash2(X>>3,yy>>2)>0.8)cc=[136,138,148];if((yy-TOP)%18===0)cc=[120,122,130];F(T(cc),X,yy,2,1);}
    for(let X=100;X<W-60;X+=300){F('#2a2a33',X,TOP-30,26,26);F('#3a3a46',X+2,TOP-28,22,22);for(let k=0;k<22;k+=4)F('#22222a',X+2,TOP-28+k,22,1);}
    for(let X=40;X<W;X+=230){const cols=['#ff6b81','#7cf3ff','#ffd166','#b28dff'];ptext(x,['KANAL','SK8','RAD','ZONE'][(X/230|0)%4],X,TOP-22,cols[(X/230|0)%4],3);}
  }else if(st==='furnace'){
    F('#120808',0,0,W,TOP-56);
    for(let yy=TOP-56;yy<face0;yy++)for(let X=0;X<W;X++){const row=Math.floor(yy/4),ox=(row&1)*6;let cc=(yy%4===0||((X+ox)%12===0))?[40,24,24]:[74,40,36];F(T(cc),X,yy,1,1);}
    for(let X=120;X<W-80;X+=280){F('#2a0c06',X-2,TOP-38,44,38);F('#ff7a1a',X,TOP-36,40,36);F('#ffd27a',X+6,TOP-30,28,24);F('#fff2c0',X+14,TOP-22,12,10);}
  }
  if(L.def.wallText)ptext(x,L.def.wallText,L.def.wallTextX||90,face0-14,'#e9b949',2);
  F(th.side,0,face0-wh,16,L.H+wh-16);F(th.side,W-16,face0-wh,16,L.H+wh-16);
  F('rgba(255,255,255,.12)',15,face0,1,L.H-32);F('rgba(255,255,255,.12)',W-16,face0,1,L.H-32);
  F(th.side,0,TOP+L.H-16,W,16);F('rgba(255,255,255,.15)',16,TOP+L.H-16,W-32,1);
  F('rgba(0,0,0,.25)',16,face0,W-32,2);
}
const RAMPMAT={wood:{b:[184,128,82],l:[232,184,130],d:[132,88,56],s:[110,72,46]},concrete:{b:[172,174,184],l:[214,216,224],d:[124,126,138],s:[134,136,148]},metal:{b:[132,140,158],l:[194,202,218],d:[88,94,112],s:[72,78,96]},steel:{b:[146,156,180],l:[200,210,230],d:[104,112,136],s:[86,92,114]},stairs:{b:[156,152,160],l:[196,192,200],d:[112,108,118],s:[100,96,106]}};
function drawRamp(x,r,th){
  const M=RAMPMAT[r.mat||th.ramp]||RAMPMAT.wood,T=c=>TCOL(th,c);
  const base=T(M.b),lite=T(M.l),dark=T(M.d),side=T(M.s),wood=(r.mat||th.ramp)==='wood',stairs=r.mat==='stairs';
  if(r.dir==='N'){
    for(let wy=r.y+r.h-1;wy>=r.y;wy--){
      const ta=(r.y+r.h-wy)/r.h,tb=(r.y+r.h-wy-1)/r.h,top=TOP+wy-rampH(r,ta),bot=TOP+wy+1-rampH(r,tb);
      const k=clamp(rampSlope(r,(ta+tb)/2)/2,0,1);let col=mixc(base,lite,k*0.8);
      const step=r.y+r.h-wy;
      if(stairs){if(Math.floor(step/6)%2)col=mixc(base,dark,0.35);}
      else if(wood&&step%6===0)col=mixc(base,dark,0.6);
      x.fillStyle=rgbs(col);x.fillRect(r.x,Math.floor(top),r.w,Math.ceil(bot-top)+1);
      if(!stairs){x.fillStyle=rgbs(mixc(base,dark,0.45));for(let sx=r.x+20;sx<r.x+r.w;sx+=48)x.fillRect(sx,Math.floor(top),1,Math.ceil(bot-top)+1);}
    }
    if(r.vert){x.fillStyle='#4a5068';x.fillRect(r.x,TOP+r.y-r.H-2,r.w,4);x.fillStyle='#c9d0de';x.fillRect(r.x,TOP+r.y-r.H-2,r.w,2);x.fillStyle='#f4f7fc';x.fillRect(r.x,TOP+r.y-r.H-2,r.w,1);}
    else{x.fillStyle=rgbs(lite);x.fillRect(r.x,TOP+r.y-r.H-1,r.w,1);}
    x.fillStyle=rgbs(mixc(side,[0,0,0],0.2));x.fillRect(r.x,TOP+r.y+r.h-1,r.w,1);
    return;
  }
  const W2=r.dir==='W';
  for(let wx=r.x;wx<r.x+r.w;wx++){
    const t=W2?(r.x+r.w-wx-0.5)/r.w:(wx+0.5-r.x)/r.w,hh=Math.round(rampH(r,t)),k=clamp(rampSlope(r,t)/2,0,1);
    let col=W2?mixc(base,dark,k*0.5):mixc(base,lite,k*0.7);
    const step=W2?(r.x+r.w-wx):(wx-r.x);
    if(stairs){if(Math.floor(step/6)%2)col=mixc(col,dark,0.35);}
    else if(wood&&step%6===0)col=mixc(base,dark,0.7);
    x.fillStyle=rgbs(col);x.fillRect(wx,TOP+r.y-hh,1,r.h);
    if(!wood&&!stairs&&hash2(wx,r.y)>0.9){x.fillStyle=rgbs(mixc(col,dark,0.3));x.fillRect(wx,TOP+r.y-hh+Math.floor(hash2(r.y,wx)*r.h),1,2);}
    x.fillStyle=rgbs(side);x.fillRect(wx,TOP+r.y+r.h-hh,1,hh);
    x.fillStyle=rgbs(mixc(side,lite,0.22));for(let yy=4;yy<hh;yy+=6)x.fillRect(wx,TOP+r.y+r.h-hh+yy,1,1);
    if(hh>0){x.fillStyle=rgbs(mixc(side,lite,0.5));x.fillRect(wx,TOP+r.y+r.h-hh,1,1);}
    x.fillStyle='rgba(0,0,0,.18)';x.fillRect(wx,TOP+r.y-hh,1,1);
  }
  if(r.vert){const cx=W2?r.x:r.x+r.w-2;x.fillStyle='#4a5068';x.fillRect(cx-(W2?0:1),TOP+r.y-r.H-1,3,r.h+1);x.fillStyle='#c9d0de';x.fillRect(cx,TOP+r.y-r.H-1,2,r.h+1);x.fillStyle='#f4f7fc';x.fillRect(cx,TOP+r.y-r.H-1,1,r.h+1);}
}

/* ===== Box-Sprites ===== */
function bres(c,x0,y0,x1,y1,col){c.fillStyle=col;const dx=Math.abs(x1-x0),dy=-Math.abs(y1-y0),sx=x0<x1?1:-1,sy=y0<y1?1:-1;let e=dx+dy;for(;;){c.fillRect(x0,y0,1,1);if(x0===x1&&y0===y1)break;const e2=2*e;if(e2>=dy){e+=dy;x0+=sx;}if(e2<=dx){e+=dx;y0+=sy;}}}
const CONT_COL=[[200,64,60],[52,104,170],[60,150,96],[226,140,46],[120,90,170]];
const CAR_COL=[[214,60,72],[250,200,60],[70,150,220],[90,200,140],[230,230,240]];
function paintBox(b,th){
  const w=b.w,T=b.h,Hh=b.H,[c,x]=mk(w,T+Hh),C=a=>tcs(th,a),F=(col,X,Y,W,H)=>{x.fillStyle=col;x.fillRect(X,Y,W,H);};
  const k=b.kind;
  const front=(col,pat)=>{F(C(col),0,T,w,Hh);F(C(mixc(col,[255,255,255],0.18)),0,T,w,1);F(C(mixc(col,[0,0,0],0.35)),0,T+Hh-2,w,2);};
  if(k==='deck'){
    F(C([180,126,82]),0,0,w,T);for(let yy=0;yy<T;yy+=6){F(C([148,100,63]),0,yy,w,1);F(C([196,140,94]),0,yy+1,w,1);}
    for(let yy=3;yy<T;yy+=6)for(let xx=(yy*7)%23;xx<w;xx+=29)F(C([160,110,70]),xx,yy,2,1);
    F('#4a5068',0,0,3,T);F('#c9d0de',0,0,2,T);F('#f4f7fc',0,0,1,T);F('#4a5068',w-3,0,3,T);F('#c9d0de',w-2,0,2,T);
    front([112,74,48]);for(let xx=4;xx<w;xx+=14)F(C([84,54,31]),xx,T,2,Hh);for(let yy=T+8;yy<T+Hh;yy+=10)F(C([94,62,39]),0,yy,w,1);
  }else if(k==='funbox'||k==='ledge'||k==='platform'){
    const top=k==='funbox'?[168,174,192]:k==='ledge'?[152,150,166]:[160,150,160],sd=k==='funbox'?[108,114,136]:k==='ledge'?[102,100,118]:[112,102,114];
    F(C(top),0,0,w,T);for(let i=0;i<w*T/12;i++){const xx=Math.floor(hash2(i,7)*w),yy=Math.floor(hash2(i,9)*T);F(C(hash2(i,3)>0.5?mixc(top,[255,255,255],0.12):mixc(top,[0,0,0],0.1)),xx,yy,1,1);}
    if(k==='funbox'&&w>40){ptext(x,b.label||'RAD',Math.floor(w/2)-11,Math.floor(T/2)-5,'#ff6b81',2);ptext(x,b.label||'RAD',Math.floor(w/2)-12,Math.floor(T/2)-6,'#ffd166',2);}
    F('#e6e9f2',0,0,w,1);F('#e6e9f2',0,0,1,T);F('#e6e9f2',w-1,0,1,T);F(C(mixc(top,[255,255,255],0.3)),0,T-1,w,1);
    front(sd);if(k==='funbox'&&Hh>=12){for(let xx=0;xx<w;xx++)for(let yy=T+4;yy<T+Math.min(Hh-3,9);yy++)F(((xx+yy)>>2)&1?'#f0c440':'#2a2a3a',xx,yy,1,1);}
  }else if(k==='crate'){
    F(C([196,146,92]),0,0,w,T);for(let yy=4;yy<T;yy+=5)F(C([176,125,74]),1,yy,w-2,1);
    F(C([126,82,48]),0,0,w,1);F(C([126,82,48]),0,T-1,w,1);F(C([126,82,48]),0,0,1,T);F(C([126,82,48]),w-1,0,1,T);
    front([163,111,64]);F(C([110,69,36]),0,T,1,Hh);F(C([110,69,36]),w-1,T,1,Hh);bres(x,1,T+1,w-2,T+Hh-3,C([122,77,40]));bres(x,w-2,T+1,1,T+Hh-3,C([122,77,40]));
  }else if(k==='container'){
    const col=CONT_COL[(b.color||0)%5];F(C(col),0,0,w,T);
    const hor=w>=T;for(let i=3;i<(hor?w:T);i+=4){if(hor)F(C(mixc(col,[0,0,0],0.2)),i,0,1,T);else F(C(mixc(col,[0,0,0],0.2)),0,i,w,1);}
    F(C(mixc(col,[255,255,255],0.25)),0,0,w,1);F(C(mixc(col,[255,255,255],0.15)),0,0,1,T);
    front(mixc(col,[0,0,0],0.2));for(let i=2;i<w;i+=4)F(C(mixc(col,[0,0,0],0.38)),i,T+1,1,Hh-3);
    if(w>40)ptext(x,'CC-'+(100+(b.color||0)*37),6,T+Math.floor(Hh/2)-2,'rgba(255,255,255,.75)',1);
  }else if(k==='planter'){
    F(C([186,182,176]),0,0,w,T);F(C([92,64,44]),2,2,w-4,T-4);
    F(C([40,34,40]),2,2,w-4,T-4);
    const nb=Math.max(2,Math.floor(w*T/90));
    for(let i=0;i<nb;i++){const bx=4+Math.floor(hash2(i,b.x)*(w-8)),by=3+Math.floor(hash2(b.y,i)*(T-6)),r=3+Math.floor(hash2(i,b.y)*4);disc(x,bx,by+1,r,'#1c3626');disc(x,bx,by,r,C([52,96,66]));disc(x,bx-1,by-1,Math.max(1,r-2),C([84,140,86]));F(C([132,186,112]),bx-2,by-r+1,2,1);}
    front([120,128,146]);F(C([150,158,176]),0,T,w,2);
  }else if(k==='bench'||k==='table'){
    const wc=k==='bench'?[176,120,70]:[188,134,82];F(C(wc),0,0,w,T);for(let yy=0;yy<T;yy+=4)F(C(mixc(wc,[0,0,0],0.3)),0,yy,w,1);
    F(C(mixc(wc,[255,255,255],0.2)),0,0,w,1);F('rgba(0,0,0,0)',0,T,w,Hh);
    F(C([70,70,84]),2,T,3,Hh);F(C([70,70,84]),w-5,T,3,Hh);F(C(mixc(wc,[0,0,0],0.25)),0,T,w,2);
  }else if(k==='car'){
    const col=CAR_COL[(b.color||0)%5];F(C(col),0,2,w,T-4);F(C(col),2,0,w-4,T);
    F(C([40,50,70]),Math.floor(w*0.28),2,Math.floor(w*0.44),T-4);F(C([120,170,210]),Math.floor(w*0.3),3,Math.floor(w*0.12),T-6);F(C([120,170,210]),Math.floor(w*0.6),3,Math.floor(w*0.1),T-6);
    F(C(mixc(col,[255,255,255],0.35)),2,1,w-4,1);
    if(b.tag==='taxi'){F('#222',Math.floor(w*0.45),Math.floor(T/2)-2,8,4);F('#ffd166',Math.floor(w*0.45)+1,Math.floor(T/2)-1,6,2);}
    front(mixc(col,[0,0,0],0.25));F(C([30,30,40]),6,T+Hh-6,12,6);F(C([30,30,40]),w-18,T+Hh-6,12,6);F('#ffe9a0',1,T+3,4,3);F('#ff6060',w-5,T+3,4,3);
  }else if(k==='fountain'){
    F(C([190,186,196]),0,0,w,T);F(C([60,140,200]),4,4,w-8,T-8);
    for(let i=0;i<w*T/20;i++)F(C([150,210,240]),4+Math.floor(hash2(i,2)*(w-10)),4+Math.floor(hash2(3,i)*(T-10)),3,1);
    F(C([230,230,236]),Math.floor(w/2)-5,Math.floor(T/2)-5,10,10);F(C([140,200,240]),Math.floor(w/2)-3,Math.floor(T/2)-3,6,6);
    F('#f4f4f8',0,0,w,1);front([150,146,158]);
  }else if(k==='roof'||k==='ac'||k==='skylight'){
    if(k==='roof'){F(C([130,122,114]),0,0,w,T);for(let i=0;i<w*T/5;i++)F(C(hash2(i,4)>0.5?[150,142,132]:[110,104,96]),Math.floor(hash2(i,b.x)*w),Math.floor(hash2(b.y,i)*T),1,1);F(C([160,150,146]),0,0,w,2);front([96,84,92]);}
    else if(k==='ac'){F(C([176,182,192]),0,0,w,T);F(C([90,96,110]),Math.floor(w/2)-9,3,18,T-6);for(let i=0;i<16;i+=3)F(C([60,64,76]),Math.floor(w/2)-8+i,4,1,T-8);F('#ffffff',0,0,w,1);front([140,146,158]);for(let i=2;i<w;i+=3)F(C([110,116,128]),i,T+2,1,Hh-4);}
    else{F(C([90,110,130]),0,0,w,T);for(let i=0;i<w;i+=10){F(C([150,200,230]),i+1,1,8,T-2);F(C([210,240,255]),i+2,2,2,T-6);}F(C([180,184,190]),0,0,w,1);front([150,154,160]);}
  }else if(k==='snowbox'){
    F(C([244,250,255]),0,0,w,T);for(let i=0;i<w;i+=7)F(C([220,232,244]),i,Math.floor(hash2(i,3)*T),5,1);front([130,94,64]);F(C([244,250,255]),0,T,w,3);for(let i=0;i<w;i+=5)F(C([244,250,255]),i,T+3,2,1+Math.floor(hash2(i,1)*3));
  }else if(k==='cabin'||k==='building'){
    const isC=k==='cabin';const top=isC?[150,64,52]:[54,50,80],sd=isC?[140,96,62]:[44,40,70];
    F(C(top),0,0,w,T);for(let yy=0;yy<T;yy+=4)F(C(mixc(top,[0,0,0],0.2)),0,yy,w,1);if(isC){F('#f4fbff',0,0,w,4);F('#f4fbff',0,Math.floor(T/2),w,2);}
    else{F(C([80,76,110]),0,0,w,2);for(let i=0;i<4;i++)F(C([70,74,92]),6+i*Math.floor(w/4),6,Math.floor(w/6),Math.floor(T/4));}
    F(C(sd),0,T,w,Hh);
    for(let yy=T+6;yy<T+Hh-8;yy+=isC?5:12){if(isC)F(C(mixc(sd,[0,0,0],0.25)),0,yy,w,1);else for(let xx=6;xx<w-10;xx+=14)F(hash2(xx,yy)>0.45?'#ffd98a':C([70,74,110]),xx,yy,8,7);}
    if(isC){F(C([90,60,40]),Math.floor(w/2)-9,T+Hh-30,18,30);F('#ffd98a',12,T+14,14,12);F('#ffd98a',w-26,T+14,14,12);}
    F(C(mixc(sd,[0,0,0],0.4)),0,T+Hh-2,w,2);
  }else if(k==='podium'){
    F(C([238,238,244]),0,0,w,T);F('#ffd166',0,0,w,1);F('#ffd166',0,T-1,w,1);front([200,200,210]);F('#ffd166',0,T,w,1);
  }else if(k==='fuselage'){
    F(C([230,234,242]),0,0,w,T);F(C([248,250,253]),0,2,w,4);F(C([207,213,226]),0,T-5,w,5);F(C([222,72,88]),0,Math.floor(T/2)-1,w,3);
    for(let xx=24;xx<w-40;xx+=24)F(C([195,202,216]),xx,0,1,T);
    F(C([62,111,174]),w-42,3,18,T-6);F(C([93,147,211]),w-41,4,16,T-8);F('#b8e2ff',w-40,5,6,3);
    front([185,193,210]);F(C([194,58,74]),0,T+5,w,3);for(let xx=24;xx<w-56;xx+=16){F(C([58,95,147]),xx-1,T+11,6,6);F(C([91,143,207]),xx,T+12,4,4);F('#d4ecff',xx,T+12,1,1);}
    x.clearRect(w-4,0,4,2);x.clearRect(w-2,0,2,5);x.clearRect(w-4,T+Hh-2,4,2);x.clearRect(w-2,T+Hh-5,2,5);
  }else if(k==='wing'||k==='tail'){
    F(C([217,222,232]),0,0,w,T);F(C([244,246,251]),w-2,0,2,T);F(C([184,192,207]),5,0,1,T);for(let yy=12;yy<T;yy+=18)F(C([198,205,219]),0,yy,w,1);
    const tip=k==='wing'?7:4;if(b.side==='n')F(C([222,72,88]),0,0,w,tip);else F(C([222,72,88]),0,T-tip,w,tip);
    front([169,177,195]);
  }else if(k==='crucible'){
    F(C([70,64,70]),0,0,w,T);F(C([40,36,40]),4,4,w-8,T-8);F('#ff8c2a',7,7,w-14,T-14);F('#ffd27a',11,11,w-22,T-22);F('#fff2c0',Math.floor(w/2)-3,Math.floor(T/2)-3,6,6);
    front([60,54,58]);for(let i=4;i<w;i+=10)F(C([84,78,84]),i,T+2,3,Hh-4);
  }else if(k==='watertower'){
    F(C([130,90,70]),0,0,w,T);for(let i=0;i<w;i+=5)F(C([110,74,56]),i,0,1,T);F(C([150,110,86]),0,0,w,2);front([120,84,62]);for(let i=0;i<w;i+=5)F(C([100,68,50]),i,T,1,Hh);F(C([60,60,70]),0,T+6,w,2);F(C([60,60,70]),0,T+Hh-10,w,2);
  }else{
    F(C([150,150,166]),0,0,w,T);F('#e6e9f2',0,0,w,1);front([104,104,120]);
  }
  if(k!=='car'&&k!=='fuselage'){x.fillStyle='rgba(14,12,30,.85)';x.fillRect(0,0,w,1);x.fillRect(0,0,1,T+Hh);x.fillRect(w-1,0,1,T+Hh);x.fillRect(0,T+Hh-1,w,1);x.fillStyle='rgba(14,12,30,.45)';x.fillRect(0,T,w,1);}
  return c;
}

/* ===== Deko-Sprites ===== */
function disc(x,cx,cy,r,col){x.fillStyle=col;for(let dy=-r;dy<=r;dy++){const w=Math.round(Math.sqrt(Math.max(0,r*r-dy*dy+0.4)));x.fillRect(cx-w,cy+dy,w*2+1,1);}}
function outline(c,col){
  const x=c.getContext('2d'),w=c.width,h=c.height,id=x.getImageData(0,0,w,h),d=id.data,o=new Uint8ClampedArray(d);const [r,g,b]=hex2rgb(col);
  for(let y=0;y<h;y++)for(let X=0;X<w;X++){const i=(y*w+X)*4;if(d[i+3]>0)continue;
    const n=(X>0&&d[i-1]>0)||(X<w-1&&d[i+7]>0)||(y>0&&d[i-w*4+3]>0)||(y<h-1&&d[i+w*4+3]>0);
    if(n){o[i]=r;o[i+1]=g;o[i+2]=b;o[i+3]=255;}}
  x.putImageData(new ImageData(o,w,h),0,0);return c;
}
function decorSprite(dc,th){
  const C=a=>tcs(th,a),k=dc.kind;let c,x,ax,ay;
  const F=(col,X,Y,W,H)=>{x.fillStyle=col;x.fillRect(X,Y,W,H);};
  if(k==='tree'||k==='bush'){
    const big=k==='tree';[c,x]=mk(big?44:24,big?60:18);ax=big?22:12;ay=big?58:16;
    if(big){F(C([110,74,48]),19,34,6,24);F(C([86,56,36]),23,34,2,24);}
    const cy=big?22:9,rr=big?16:8,g0=C([52,112,62]),g1=C([72,146,74]),g2=C([110,184,96]);
    disc(x,ax-(big?8:4),cy+3,rr-4,g0);disc(x,ax+(big?8:4),cy+3,rr-4,g0);disc(x,ax,cy,rr,g0);disc(x,ax-2,cy-2,rr-3,g1);disc(x,ax-5,cy-6,Math.max(2,rr-9),g2);
    for(let i=0;i<10;i++)F(g2,ax-rr+Math.floor(hash2(i,dc.x)*rr*2),cy-rr+Math.floor(hash2(dc.y,i)*rr*1.4),2,1);
    if(th===THEMES.winter){F('#f4fbff',ax-10,cy-rr+2,20,3);F('#f4fbff',ax-14,cy-4,6,2);}
    outline(c,'#1d2a22');
  }else if(k==='pine'){
    [c,x]=mk(36,64);ax=18;ay=62;F(C([100,70,46]),16,50,5,12);
    for(let t=0;t<3;t++){const y0=6+t*14,hh=20;for(let i=0;i<hh;i++){const w=Math.floor((i/hh)*(10+t*3));F(C(i%3?[44,104,72]:[36,88,62]),18-w,y0+i,w*2+1,1);}F('#f4fbff',18-6-t*2,y0+hh-3,12+t*4,2);F('#f4fbff',17,y0,3,2);}
    outline(c,'#16261e');
  }else if(k==='palm'){
    [c,x]=mk(50,64);ax=25;ay=62;for(let i=0;i<40;i++)F(C(i%4<2?[150,110,70]:[126,90,56]),24+Math.round(Math.sin(i/12)*3),22+i,4,1);
    for(const [dx,dy] of [[-1,0],[1,0],[-0.7,0.6],[0.7,0.6],[0,-1],[-0.6,-0.7],[0.6,-0.7]])for(let i=0;i<18;i++)F(C(i>12?[96,170,80]:[60,130,64]),25+Math.round(dx*i),22+Math.round(dy*i*0.6+i*i*0.02),3,2);
    outline(c,'#1d2a22');
  }else if(k==='lamp'){
    [c,x]=mk(16,66);ax=8;ay=64;F('#22263a',4,4,8,60);F('#343a54',4,4,2,60);F('#1a1d2c',10,4,2,60);F('#9fd8ff',6,8,4,10);F('#e6f6ff',7,9,2,4);F('#5aa0e0',6,16,4,2);F('#1a1d2c',2,60,12,4);outline(c,'#0e0c1c');
  }else if(k==='barrel'){
    const col=[[200,64,60],[52,104,170],[226,170,46]][(dc.c||0)%3];[c,x]=mk(14,20);ax=7;ay=19;
    F(C(col),1,4,12,15);F(C(mixc(col,[255,255,255],0.25)),2,4,3,15);F(C(mixc(col,[0,0,0],0.3)),11,4,2,15);F(C(mixc(col,[0,0,0],0.35)),1,8,12,1);F(C(mixc(col,[0,0,0],0.35)),1,14,12,1);
    F(C(mixc(col,[255,255,255],0.15)),1,1,12,4);F(C(mixc(col,[0,0,0],0.4)),4,2,6,2);outline(c,'#1a1222');
  }else if(k==='cone'){
    [c,x]=mk(10,14);ax=5;ay=13;F(C([60,60,70]),0,11,10,2);for(let i=0;i<10;i++){const w=1+Math.floor(i/2.5);F(C(i>3&&i<6?[250,250,250]:[255,120,40]),5-w,1+i,w*2,1);}outline(c,'#1a1222');
  }else if(k==='bin'){
    [c,x]=mk(12,18);ax=6;ay=17;F(C([70,120,90]),1,4,10,13);F(C([96,150,112]),2,4,2,13);F(C([50,90,66]),1,2,10,3);for(let i=3;i<11;i+=3)F(C([56,100,74]),i,6,1,9);outline(c,'#141a16');
  }else if(k==='bollard'){
    [c,x]=mk(8,14);ax=4;ay=13;F(C([60,60,70]),1,2,6,11);F('#f0c440',1,4,6,2);F('#f0c440',1,8,6,2);F(C([90,90,100]),2,1,4,2);outline(c,'#141020');
  }else if(k==='hoop'){
    [c,x]=mk(20,68);ax=10;ay=66;F(C([80,84,100]),9,14,3,52);F('#f4f4f8',2,2,16,11);F('#ff6b4a',6,6,8,1);F('#ff6b4a',6,6,1,4);F('#ff6b4a',13,6,1,4);F('#ff8c42',5,13,10,2);outline(c,'#141020');
  }else if(k==='neon'){
    const col=dc.col||'#ff4fd8',txt=dc.text||'OPEN';const w=ptextW(txt,2)+8;[c,x]=mk(w,40);ax=Math.floor(w/2);ay=38;
    F(C([50,50,64]),ax-1,16,3,22);F('#140f24',0,0,w,16);F(col,0,0,w,1);F(col,0,15,w,1);ptext(x,txt,4,3,col,2);outline(c,'#0a0614');
  }else if(k==='snowman'){
    [c,x]=mk(20,30);ax=10;ay=29;disc(x,10,22,7,'#f4fbff');disc(x,10,11,5,'#ffffff');F('#222',8,9,1,1);F('#222',11,9,1,1);F('#ff8c42',10,11,3,1);F('#d7263d',5,15,10,2);F('#222',6,3,8,3);F('#222',4,5,12,1);outline(c,'#1a2030');
  }else if(k==='mannequin'){
    [c,x]=mk(14,34);ax=7;ay=33;disc(x,7,5,3,'#f4f4f8');F('#f4f4f8',4,9,6,12);F(['#ff6b81','#7cf3ff','#ffd166'][(dc.c||0)%3],3,10,8,8);F('#f4f4f8',5,21,2,10);F('#f4f4f8',8,21,2,10);F(C([80,80,90]),2,31,10,2);outline(c,'#1a1424');
  }else if(k==='plant'){
    [c,x]=mk(18,26);ax=9;ay=25;F(C([196,110,70]),4,16,10,9);F(C([170,90,56]),4,16,10,2);for(let i=0;i<9;i++){const a=-Math.PI/2+(i-4)*0.35;for(let t=0;t<9;t++)F(C(t>5?[110,190,96]:[60,140,70]),9+Math.round(Math.cos(a)*t),16+Math.round(Math.sin(a)*t*1.2),2,1);}outline(c,'#16201a');
  }else if(k==='hydrant'){
    [c,x]=mk(10,14);ax=5;ay=13;F('#d7263d',2,3,6,10);F('#ff5a6a',3,3,1,10);F('#d7263d',0,6,10,2);F('#b01c30',3,1,4,2);outline(c,'#1a1018');
  }else if(k==='forklift'){
    [c,x]=mk(34,34);ax=17;ay=32;F(C([240,190,40]),4,10,20,16);F(C([255,214,90]),4,10,20,3);F(C([60,60,70]),8,4,2,8);F(C([60,60,70]),18,4,2,8);F(C([60,60,70]),8,3,12,2);F(C([40,40,48]),24,4,3,26);F(C([120,124,136]),26,22,6,2);F(C([30,30,36]),5,24,7,7);F(C([30,30,36]),17,24,7,7);outline(c,'#141016');
  }else if(k==='furnace'){
    [c,x]=mk(40,48);ax=20;ay=46;F(C([70,50,46]),2,6,36,40);F(C([90,66,60]),2,6,36,3);F('#ff7a1a',10,18,20,18);F('#ffd27a',14,22,12,12);F('#fff2c0',17,26,6,6);F(C([50,34,32]),0,2,40,5);outline(c,'#120808');
  }else if(k==='dish'){
    [c,x]=mk(18,20);ax=9;ay=19;disc(x,9,8,7,C([220,224,232]));disc(x,8,7,4,C([190,196,208]));F(C([90,94,110]),8,14,3,5);F(C([60,64,80]),5,18,9,2);outline(c,'#141020');
  }else if(k==='crane'){
    [c,x]=mk(70,110);ax=35;ay=108;F(C([240,180,40]),30,10,8,98);for(let i=12;i<104;i+=6)bres(x,30,i,37,i+6,C([180,130,20]));F(C([240,180,40]),0,8,70,6);for(let i=0;i<70;i+=6)bres(x,i,8,i+6,13,C([180,130,20]));F(C([60,60,70]),58,14,1,40);F(C([60,60,70]),55,54,7,4);F(C([90,90,100]),26,100,16,8);outline(c,'#141016');
  }else{
    [c,x]=mk(8,8);ax=4;ay=7;F('#f0f',0,0,8,8);
  }
  return {c,ax,ay};
}
