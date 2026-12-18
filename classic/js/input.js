'use strict';
/* ===== Eingabe: Tastatur, analoger Touch-Joystick, gleitende Touch-Buttons ===== */
const ACTS=['left','right','up','down','ollie','flip','grab','grind'];
const held={},lastPress={},prevPress={};
for(const a of ACTS){held[a]=0;lastPress[a]=-9;prevPress[a]=-9;}
const events=[];
const ANA={x:0,y:0,on:false};
const KEYMAP={ArrowLeft:'left',KeyA:'left',ArrowRight:'right',KeyD:'right',ArrowUp:'up',KeyW:'up',ArrowDown:'down',KeyS:'down',Space:'ollie',KeyJ:'flip',KeyK:'grab',KeyL:'grind'};
function press(a){if(held[a])return;held[a]=1;events.push({a,d:1});}
function release(a){if(!held[a])return;held[a]=0;events.push({a,d:0});}
addEventListener('keydown',e=>{
  audioInit();
  const a=KEYMAP[e.code];
  if(a){e.preventDefault();if(!e.repeat)press(a);return;}
  if(e.repeat)return;
  if(e.code==='Enter'||e.code==='NumpadEnter')events.push({a:'ok',d:1});
  else if(e.code==='Escape'||e.code==='KeyP')events.push({a:'pause',d:1});
  else if(e.code==='Backspace'){e.preventDefault();events.push({a:'back',d:1});}
  else if(e.code==='KeyM')events.push({a:'mute',d:1});
  else if(e.code==='KeyR')events.push({a:'restart',d:1});
});
addEventListener('keyup',e=>{const a=KEYMAP[e.code];if(a){e.preventDefault();release(a);}});
addEventListener('blur',()=>{for(const a of ACTS)release(a);ANA.on=false;});
function dirVec(){
  if(ANA.on){const l=Math.hypot(ANA.x,ANA.y);if(l>0.22)return [ANA.x/l,ANA.y/l];return [0,0];}
  let h=(held.right?1:0)-(held.left?1:0),v=(held.down?1:0)-(held.up?1:0);const l=Math.hypot(h,v);return l?[h/l,v/l]:[0,0];
}
function dirKey(){const h=(held.right?1:0)-(held.left?1:0),v=(held.down?1:0)-(held.up?1:0);return (v<0?'u':v>0?'d':'')+(h<0?'l':h>0?'r':'');}

/* Touch-Ebene */
const TC=document.getElementById('touch'),tctx=TC.getContext('2d');
const isTouch=(window.matchMedia&&matchMedia('(pointer: coarse)').matches)||('ontouchstart' in window)||navigator.maxTouchPoints>0;
const T={joy:null,btns:[],ptr:new Map(),pause:null,w:0,h:0,dpr:1,R:60};
if(isTouch)TC.classList.add('on');
function layoutTouch(){
  T.w=innerWidth;T.h=innerHeight;T.dpr=Math.min(window.devicePixelRatio||1,2);
  TC.width=Math.round(T.w*T.dpr);TC.height=Math.round(T.h*T.dpr);
  const r=clamp(Math.min(T.w,T.h)*0.078,26,50);T.R=r*1.5;
  const cx=T.w-r*3.1,cy=T.h-r*3.1,o=r*1.6;
  T.btns=[
    {a:'ollie',x:cx,y:cy+o,r:r*1.1,label:'OLLIE',col:'124,243,255'},
    {a:'flip',x:cx-o,y:cy,r,label:'FLIP',col:'255,107,129'},
    {a:'grab',x:cx,y:cy-o,r,label:'GRAB',col:'255,209,102'},
    {a:'grind',x:cx+o,y:cy,r,label:'GRIND',col:'61,220,151'}
  ];
  T.pause={x:T.w-26,y:26,r:18};
  T.home={x:r*2.4,y:T.h-r*2.4};
}
addEventListener('resize',layoutTouch);layoutTouch();
function gameActive(){return state==='play'&&!paused;}
function stageTap(cx,cy){const r=document.getElementById('stage').getBoundingClientRect();events.push({a:'tap',d:1,x:(cx-r.left)/r.width*VW,y:(cy-r.top)/r.height*VH});}
function hitBtn(x,y,lenient){let best=null,bd=1e9;for(const b of T.btns){const d=Math.hypot(x-b.x,y-b.y);if(d<b.r*(lenient||1.15)&&d<bd){bd=d;best=b;}}return best;}
function setDigital(){
  const x=ANA.x,y=ANA.y,on=ANA.on;
  const dz=(cur,val,onT,offT)=>cur?val>offT:val>onT;
  const r=on&&dz(held.right,x,0.42,0.3),l=on&&dz(held.left,-x,0.42,0.3),d=on&&dz(held.down,y,0.42,0.3),u=on&&dz(held.up,-y,0.42,0.3);
  r?press('right'):release('right');l?press('left'):release('left');d?press('down'):release('down');u?press('up'):release('up');
}
function updJoy(){
  const j=T.joy;let dx=j.x-j.bx,dy=j.y-j.by;const l=Math.hypot(dx,dy);
  if(l>T.R){j.bx=j.x-dx/l*T.R;j.by=j.y-dy/l*T.R;dx=j.x-j.bx;dy=j.y-j.by;}
  ANA.x=dx/T.R;ANA.y=dy/T.R;ANA.on=true;setDigital();
}
TC.addEventListener('pointerdown',e=>{
  e.preventDefault();audioInit();
  try{TC.setPointerCapture(e.pointerId);}catch(_){}
  if(!gameActive()){stageTap(e.clientX,e.clientY);return;}
  if(Math.hypot(e.clientX-T.pause.x,e.clientY-T.pause.y)<T.pause.r*1.4){events.push({a:'pause',d:1});return;}
  const b=hitBtn(e.clientX,e.clientY,1.25);
  if(b){T.ptr.set(e.pointerId,{type:'btn',a:b.a});press(b.a);return;}
  if(e.clientX<T.w*0.55&&!T.joy){T.joy={id:e.pointerId,bx:e.clientX,by:e.clientY,x:e.clientX,y:e.clientY};T.ptr.set(e.pointerId,{type:'joy'});updJoy();}
},{passive:false});
TC.addEventListener('pointermove',e=>{
  const q=T.ptr.get(e.pointerId);if(!q)return;e.preventDefault();
  if(q.type==='joy'&&T.joy){T.joy.x=e.clientX;T.joy.y=e.clientY;updJoy();}
  else if(q.type==='btn'){const b=hitBtn(e.clientX,e.clientY,1.4);if(b&&b.a!==q.a){release(q.a);q.a=b.a;press(b.a);}}
},{passive:false});
function endPtr(e){
  const q=T.ptr.get(e.pointerId);if(!q)return;
  if(q.type==='joy'){T.joy=null;ANA.on=false;ANA.x=ANA.y=0;setDigital();}
  else release(q.a);
  T.ptr.delete(e.pointerId);
}
TC.addEventListener('pointerup',endPtr);TC.addEventListener('pointercancel',endPtr);
TC.addEventListener('contextmenu',e=>e.preventDefault());
function releaseAllTouch(){for(const [id,q] of T.ptr){if(q.type==='btn')release(q.a);}T.ptr.clear();T.joy=null;ANA.on=false;setDigital();}
function drawTouch(){
  const c=tctx;c.setTransform(T.dpr,0,0,T.dpr,0,0);c.clearRect(0,0,T.w,T.h);
  if(!isTouch||!gameActive())return;
  c.lineWidth=2.5;
  if(T.joy){
    const j=T.joy;
    c.fillStyle='rgba(20,12,40,.28)';c.beginPath();c.arc(j.bx,j.by,T.R,0,TAU);c.fill();
    c.strokeStyle='rgba(255,255,255,.35)';c.stroke();
    c.fillStyle='rgba(255,255,255,.55)';c.beginPath();c.arc(j.x,j.y,T.R*0.42,0,TAU);c.fill();
  }else{
    c.strokeStyle='rgba(255,255,255,.18)';c.beginPath();c.arc(T.home.x,T.home.y,T.R,0,TAU);c.stroke();
    c.fillStyle='rgba(255,255,255,.12)';c.beginPath();c.arc(T.home.x,T.home.y,T.R*0.42,0,TAU);c.fill();
  }
  c.font='600 '+Math.round(T.btns[1].r*0.36)+'px '+FONT;c.textAlign='center';c.textBaseline='middle';
  for(const b of T.btns){
    const on=held[b.a];
    c.fillStyle='rgba('+b.col+','+(on?0.55:0.2)+')';c.beginPath();c.arc(b.x,b.y,b.r,0,TAU);c.fill();
    c.strokeStyle='rgba('+b.col+','+(on?0.95:0.6)+')';c.stroke();
    c.fillStyle='rgba(255,255,255,'+(on?1:0.85)+')';c.fillText(b.label,b.x,b.y+1);
  }
  const pz=T.pause;c.fillStyle='rgba(20,12,40,.45)';c.beginPath();c.arc(pz.x,pz.y,pz.r,0,TAU);c.fill();
  c.fillStyle='#fff';c.fillRect(pz.x-6,pz.y-7,4,14);c.fillRect(pz.x+2,pz.y-7,4,14);
}
