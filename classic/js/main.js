'use strict';
/* ===== Hauptschleife ===== */
const stageEl=document.getElementById('stage'),gcv=document.getElementById('game');
gcv.width=GW;gcv.height=GH;
const g=gcv.getContext('2d');g.imageSmoothingEnabled=false;
function resize(){
  const s=Math.min(innerWidth/VW,innerHeight/VH),sc=s>=2?Math.floor(s):s;
  const w=Math.round(VW*sc),h=Math.round(VH*sc);
  stageEl.style.width=w+'px';stageEl.style.height=h+'px';
  const dpr=Math.min(window.devicePixelRatio||1,2);
  ucv.width=Math.max(1,Math.round(w*dpr));ucv.height=Math.max(1,Math.round(h*dpr));uS=ucv.width/VW;
}
addEventListener('resize',resize);resize();
stageEl.addEventListener('pointerdown',e=>{audioInit();stageEl.focus();stageTap(e.clientX,e.clientY);});
document.addEventListener('visibilitychange',()=>{if(document.hidden&&state==='play'&&!paused){paused=true;U.psel=0;setGrind(false);setRoll(0);}});

function gameEvent(e){
  if(e.a==='pause'&&e.d){paused=true;U.psel=0;setGrind(false);setRoll(0);releaseAllTouch();return;}
  if(e.a==='restart'&&e.d){startLevel(levelIdx,mode);return;}
  if(e.a==='ok'||e.a==='tap'||e.a==='back')return;
  if(e.d){
    prevPress[e.a]=lastPress[e.a];lastPress[e.a]=now;
    if(e.a==='ollie'&&DF().ollieOnPress&&(p.st==='ground'||p.st==='manual'||p.st==='grind'||p.st==='lip')&&!p.skipRelease){p.charge=0.5;ollie();p.ollied=true;return;}
    if(e.a==='flip')tryFlip();
    else if(e.a==='grab')tryGrab();
    else if(e.a==='down'&&now-lastPress.up<0.3&&(p.st==='ground'||p.st==='air'))manualReq(false);
    else if(e.a==='up'&&now-lastPress.down<0.3&&(p.st==='ground'||p.st==='air'))manualReq(true);
  }else if(e.a==='ollie'){
    if(p.skipRelease){p.skipRelease=false;return;}
    if(p.ollied){p.ollied=false;return;}
    if(p.st==='ground'||p.st==='manual'||p.st==='grind'||p.st==='lip')ollie();
  }
}
function processEvents(){
  while(events.length){
    const e=events.shift();
    if(e.a==='mute'&&e.d){const on=!(SAVE.music||SAVE.sfx);SAVE.music=on;SAVE.sfx=on;persist();setVolumes();continue;}
    if(state==='play'&&!paused)gameEvent(e);else uiEvent(e);
  }
}
let last=performance.now(),acc=0;
function frame(ts){
  let d=(ts-last)/1000;last=ts;if(d>0.1)d=0.1;if(d<0)d=0;
  processEvents();
  if(state==='loading'){
    U.load.t++;
    if(U.load.t===2){LV=compileLevel(LEVELS[U.load.i],U.load.i);initRun(U.load.m);state='play';U.rt=0;}
  }else if(state==='play'&&!paused){acc+=d;const h=1/120;let n=0;while(acc>=h&&state==='play'&&!paused&&n<16){step(h);acc-=h;n++;}if(state==='result')U.rt=performance.now();}
  else{acc=0;if(state!=='play'){setRoll(0);const tt=ts/1000;cam.x=clamp(LV.W/2-GW/2+Math.sin(tt*0.11)*(LV.W/2-GW/2),0,LV.W-GW);cam.y=clamp(LV.H/2-GH/2+Math.sin(tt*0.17)*(LV.H/2-GH/2),-TOP+8,LV.H-GH);}}
  if(state!=='loading'||U.load.t<2)renderWorld(g,ts/1000,state==='play'||state==='result');
  drawUI(ts/1000);drawTouch();
  requestAnimationFrame(frame);
}
loadArt().then(()=>{
  LV=compileLevel(LEVELS[0],0);
  cam.x=LV.W/2-GW/2;cam.y=LV.H/2-GH/2;
  p=newPlayer(LEVELS[0].start);
  state='title';
  requestAnimationFrame(frame);
});
window.__cc={DF,SAVE_:()=>SAVE,MUS,TRACKS,musicSelect,get p(){return p;},get state(){return state;},get run(){return run;},get LV(){return LV;},startLevel,groundAt,SAVE:()=>SAVE,get combo(){return combo;},cam};
