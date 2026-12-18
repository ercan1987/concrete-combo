'use strict';
/* ===== Spielzustand, Physik, Tricks, Ziele ===== */
let state='title',mode='career',paused=false,now=0,timeLeft=120,run=null,p=null,combo={tricks:[],base:0},specialOn=false,spec=0;
let items=[],parts=[],popups=[],toasts=[],lastCombo=null,shake=0,PS=null,CH=null,levelIdx=0,BD=BOARDS[0];
const cam={x:0,y:0};
const FLIPS={'':['Kickflip',100,'flip'],l:['Heelflip',100,'flip'],r:['Varial Kickflip',150,'varial'],u:['Impossible',150,'imp'],d:['Pop Shove-It',100,'shove'],ul:['Hardflip',175,'hard'],ur:['360 Flip',200,'tre'],dl:['360 Shove-It',150,'shove2'],dr:['Varial Heelflip',150,'varial']};
const GRABS={'':['Method',150],l:['Melon',150],r:['Indy',150],u:['Nosegrab',175],d:['Tailgrab',175],ul:['Crossbone',200],ur:['Japan',200],dl:['Stalefish',200],dr:['Mute',175]};
const GRINDN={'':['50-50',100,0],u:['Nosegrind',120,0],d:['5-0',120,0],l:['Boardslide',120,1],r:['Lipslide',140,1],ul:['Crooked',150,0],ur:['Overcrook',150,0],dl:['Feeble',150,0],dr:['Smith',150,0]};
const LIPN={'':['Rock to Fakie',150,1],u:['Nose Stall',150,0],d:['Axle Stall',150,1],l:['Disaster',200,0],r:['Blunt to Fakie',200,1],ul:['Nosepick',200,0],ur:['Tail Stall',175,1],dl:['Smith Stall',175,0],dr:['Feeble Stall',175,0]};

function newPlayer(st){
  return {x:st[0],y:st[1],z:0,vx:0,vy:0,vz:0,m:st[2],s:0,hd:st[2],st:'ground',crouch:0,charge:0,pushing:false,
    flip:null,grab:null,spin:0,airAt:0,z0:0,peak:0,vertRamp:null,takeoffX:0,takeoffY:0,gr:null,lip:null,man:null,manBuf:null,
    bal:0,balV:0,wind:0,landWin:0,bailT:0,board:null,skipRelease:false,safeX:st[0],safeY:st[1],respX:st[0],respY:st[1],respT:0,hazard:false,landT:0,trail:[],fakieAir:false};
}
function initRun(m){
  mode=m;paused=false;now=0;timeLeft=120;CH=CHARS[SAVE.char];PS=derive(CH);BD=BOARDS[SAVE.board]||BOARDS[0];
  run={score:0,letters:new Set(),items:0,tape:false,gaps:new Set(),grinds:new Set(),lips:new Set(),bestCombo:0,maxSpin:0,maxAir:0,maxManual:0,grindTime:{},cash:0,goalsNew:[]};
  const d=LV.def;p=newPlayer(d.start);combo={tricks:[],base:0};specialOn=false;spec=0;
  items=[];for(const k in d.letters){const q=d.letters[k];items.push({t:'L',ch:k,x:q[0],y:q[1],z:q[2],got:false});}
  for(const q of d.coll.pos)items.push({t:'C',icon:d.coll.icon,x:q[0],y:q[1],z:q[2],got:false});
  items.push({t:'TAPE',x:d.tape[0],y:d.tape[1],z:d.tape[2],got:false});
  parts=[];popups=[];toasts=[];lastCombo=null;shake=0;cam.x=p.x-GW/2;cam.y=p.y-GH/2;
  for(const a of ACTS){lastPress[a]=-9;prevPress[a]=-9;}
  p.skipRelease=!!held.ollie;
}
function cfg(){return CHARS[SAVE.char];}

/* Combo */
function addTrick(name,pts){let reps=0;for(const t of combo.tricks)if(t.name===name)reps++;const f=Math.max(0.25,1-0.25*reps);const e={name,pts:pts*f,f};combo.tricks.push(e);recalc();sfx.trick();return e;}
function recalc(){let s=0;for(const t of combo.tricks)s+=t.pts;combo.base=s;}
function bankCombo(){
  if(!combo.tricks.length)return;
  const mult=combo.tricks.length,total=Math.round(combo.base)*mult;
  run.score+=total;run.bestCombo=Math.max(run.bestCombo,total);
  lastCombo={text:'+'+fmt(total),tricks:combo.tricks,t:2.4,bad:false};
  const was=specialOn;spec=Math.min(1,spec+total/4500);
  if(spec>=1&&!was){specialOn=true;popup('SPECIAL!','#ffd166');sfx.special();}
  combo={tricks:[],base:0};sfx.bank(mult);checkGoals();
}
function popup(text,col){popups.push({text,x:p.x,y:p.y,z:p.z+36,t:1.4,col});}
function toast(text,col){toasts.push({text,t:3.2,col:col||'#ffd166'});}
function goalDone(g){
  switch(g.t){
    case 'score':return run.score>=g.v;case 'skate':return run.letters.size>=5;case 'items':return run.items>=5;case 'tape':return run.tape;
    case 'combo':return run.bestCombo>=g.v;case 'gap':return run.gaps.has(g.tag);case 'grind':return run.grinds.has(g.tag);
    case 'grindtime':return (run.grindTime[g.tag]||0)>=g.v;case 'manual':return run.maxManual>=g.v;case 'spin':return run.maxSpin>=g.v;
    case 'air':return run.maxAir>=g.v;case 'lip':return run.lips.has(g.tag);
  }return false;
}
function checkGoals(){
  if(state!=='play'||mode!=='career')return;
  const lid=LV.def.id;if(!SAVE.goals[lid])SAVE.goals[lid]={};
  for(const g of LV.def.goals)if(!SAVE.goals[lid][g.id]&&goalDone(g)){
    SAVE.goals[lid][g.id]=true;SAVE.cash+=g.cash;run.cash+=g.cash;run.goalsNew.push(g);
    toast('ZIEL: '+g.text+'   +'+money(g.cash));sfx.goal();sfx.cash();persist();
  }
}
function checkGaps(){
  for(const gp of LV.def.gaps)if(inArr(gp.a,p.takeoffX,p.takeoffY)&&inArr(gp.b,p.x,p.y)){
    addTrick(gp.name,gp.pts);
    if(!run.gaps.has(gp.name)){run.gaps.add(gp.name);popup('GAP: '+gp.name.toUpperCase(),'#ffd166');}else popup(gp.name.toUpperCase()+'!','#ffd166');
  }
  checkGoals();
}

/* Tricks */
function isFakie(){return Math.abs(norm(p.hd-p.m))>Math.PI/2;}
const wantGrind=()=>held.grind||now-lastPress.grind<DF().gbuf;
function specialGrindTap(){return specialOn&&now-prevPress.grind<0.6&&now-lastPress.grind<0.35;}
function tryFlip(){
  if(p.st!=='air')return;
  if(specialOn&&p.flip&&!p.flip.special&&p.flip.t<0.3&&now-prevPress.flip<0.32){
    const sp=slotTrick('special','flip');if(sp){const i=combo.tricks.indexOf(p.flip.e);if(i>=0)combo.tricks.splice(i,1);
    p.flip={kind:sp.a||'under',t:0,dur:sp.a==='mctwist'?0.8:0.62,special:true,e:addTrick(sp.n,sp.p)};if(sp.a==='mctwist')p.autoSpin=Math.PI*3*(p.hd>0?1:-1);popup('SPECIAL!','#ff6b81');sfx.special();}return;
  }
  if(p.flip||p.grab)return;
  const tr=slotTrick('flip',dirKey());if(!tr)return;const kind=tr.a||'flip';
  p.flip={kind,t:0,dur:{tre:0.46,hard:0.46,shove:0.32,flip2:0.5,flip3:0.62,shove3:0.55,bodyflip:0.5,body:0.45,north:0.45}[kind]||0.4,e:addTrick((p.fakieAir?'Fakie ':'')+tr.n,tr.p)};sfx.flick();
}
function tryGrab(){
  if(p.st!=='air')return;
  if(specialOn&&p.grab&&!p.grab.special&&p.grab.t<0.3&&now-prevPress.grab<0.32){
    const sp=slotTrick('special','grab');if(sp){const i=combo.tricks.indexOf(p.grab.e);if(i>=0)combo.tricks.splice(i,1);
    p.grab={name:sp.n,t:0,special:true,rate:sp.rate||400,e:addTrick(sp.n,sp.p)};popup('SPECIAL!','#ff6b81');sfx.special();}return;
  }
  if(p.flip||p.grab)return;
  const tr=slotTrick('grab',dirKey());if(!tr)return;p.grab={name:tr.n,t:0,rate:150+tr.p*0.4,e:addTrick(tr.n,tr.p)};
}

/* Physik */
function curVel(){if(p.st==='ground'||p.st==='manual')return [Math.cos(p.m)*p.s,Math.sin(p.m)*p.s];if(p.st==='grind')return [p.gr.r.ux*p.gr.sgn*p.gr.spd,p.gr.r.uy*p.gr.sgn*p.gr.spd];return [p.vx,p.vy];}
function takeoff(vz,vx,vy){
  if(p.st==='ground'&&p.landWin>0)bankCombo();
  if(p.st==='grind')setGrind(false);
  p.fakieAir=(p.st==='ground'||p.st==='manual')?isFakie():false;
  p.st='air';p.vz=vz;p.vx=vx;p.vy=vy;p.takeoffX=p.x;p.takeoffY=p.y;p.z0=p.z;p.peak=0;
  p.spin=0;p.autoSpin=0;p.flip=null;p.grab=null;p.vertRamp=null;p.landWin=0;p.man=null;p.gr=null;p.lip=null;p.charge=0;p.airAt=now;
}
function placeOnRamp(r,t){if(r.dir==='W')p.x=r.x+r.w*(1-t);else if(r.dir==='E')p.x=r.x+r.w*t;else p.y=r.y+r.h*(1-t);p.z=rampH(r,t);}
function vertLaunch(r,bonus){
  const [ux,uy]=rampDirV(r),vx=Math.cos(p.m)*p.s,vy=Math.sin(p.m)*p.s,dot=vx*ux+vy*uy;
  const into=Math.max(0,dot),tx=vx-dot*ux,ty=vy-dot*uy;
  placeOnRamp(r,0.985);
  if(wantGrind()&&Math.hypot(tx,ty)<70&&!bonus){startLip(r);return;}
  const z=p.z;takeoff(into*PS.vertMul+(bonus||0),tx,ty);p.vertRamp=r;p.z0=r.H;p.z=z;
}
function ollie(){
  if(p.st==='lip'){dropIn();return;}
  let vx,vy,extra=0;
  if(p.st==='grind'){const r=p.gr.r,k=dirVec();vx=r.ux*p.gr.sgn*p.gr.spd+k[0]*55;vy=r.uy*p.gr.sgn*p.gr.spd+k[1]*55;}
  else{
    vx=Math.cos(p.m)*p.s;vy=Math.sin(p.m)*p.s;
    const gn=groundAt(p.x,p.y);
    if(gn.ramp){const sa=slopeAlong(gn.ramp,p.x,p.y,p.m);
      if(gn.ramp.vert&&sa>0&&rampT(gn.ramp,p.x,p.y)>0.6){vertLaunch(gn.ramp,30+18*p.charge);sfx.pop();return;}
      extra=Math.min(40,Math.max(0,sa)*p.s*0.8);}
  }
  takeoff(PS.ollie+PS.ollieC*p.charge+extra,vx,vy);sfx.pop();dust(p.x,p.y,p.z,6);
  if(now-lastPress.flip<0.15)tryFlip();else if(held.grab)tryGrab();
}
function startLip(r){
  if(p.st==='ground'&&p.landWin>0)bankCombo();
  if(p.st==='air'){awardAir();}
  const [ux,uy]=rampDirV(r);placeOnRamp(r,0.985);
  let nm,pts,fk;
  const sp=specialGrindTap()?slotTrick('special','lip'):null;const tr=sp||slotTrick('lip',dirKey())||TRICKS.rocktofakie;nm=tr.n;pts=tr.p;fk=tr.fk?1:0;if(sp){popup('SPECIAL!','#ff6b81');sfx.special();}
  p.st='lip';p.vx=p.vy=p.vz=0;p.flip=null;p.grab=null;p.vertRamp=null;
  p.lip={r,t:0,fakie:fk,e:addTrick(nm,pts),ang:Math.atan2(uy,ux)};p.hd=Math.atan2(uy,ux);
  p.bal=rnd(-0.1,0.1);p.balV=rnd(-0.3,0.3);p.wind=0;run.lips.add(r.tag||'*');checkGoals();sfx.land(0.4);
}
function dropIn(){
  const r=p.lip.r,[ux,uy]=rampDirV(r);placeOnRamp(r,0.93);
  p.st='ground';p.m=Math.atan2(-uy,-ux);p.s=95;p.hd=p.lip.fakie?p.m+Math.PI:p.m;p.lip=null;sfx.land(0.5);dust(p.x,p.y,p.z,4);
  if(p.manBuf&&now-p.manBuf.t<0.4){startManual(p.manBuf.nose);return;}
  if(combo.tricks.length)p.landWin=0.15;
}
function startGrind(r){
  awardAir();
  let nm,pts,perp;
  const sp=specialGrindTap()?slotTrick('special','grind'):null;const tr=sp||slotTrick('grind',dirKey())||TRICKS.fiftyfifty;nm=tr.n;pts=tr.p;perp=tr.perp?1:0;if(sp){popup('SPECIAL!','#ff6b81');sfx.special();}
  const vd=p.vx*r.ux+p.vy*r.uy;let sgn=Math.sign(vd);if(Math.abs(vd)<20)sgn=Math.sign(Math.cos(p.hd)*r.ux+Math.sin(p.hd)*r.uy)||1;
  const tt=clamp((p.x-r.x1)*r.ux+(p.y-r.y1)*r.uy,0,r.len);
  p.st='grind';p.flip=null;p.grab=null;p.vertRamp=null;
  p.gr={r,sgn,t:tt,spd:Math.max(Math.abs(vd),95),T:0,rate:tr.rate||150,e:addTrick(nm,pts),bang:Math.atan2(r.uy*sgn,r.ux*sgn)+(perp?Math.PI/2:0)};
  p.hd=Math.atan2(r.uy*sgn,r.ux*sgn);p.x=r.x1+r.ux*tt;p.y=r.y1+r.uy*tt;p.z=r.h;p.vz=0;
  p.bal=rnd(-0.1,0.1);p.balV=rnd(-0.3,0.3);p.wind=0;
  run.grinds.add(r.tag);checkGaps();sfx.land(0.4);setGrind(true);
}
function startManual(nose){
  p.st='manual';p.man={nose,t:0,e:addTrick(nose?'Nose Manual':'Manual',nose?120:100)};p.manBuf=null;
  p.bal=rnd(-0.1,0.1);p.balV=rnd(-0.3,0.3);p.wind=0;p.landWin=0;
}
function manualReq(nose){if(p.st==='ground')startManual(nose);else if(p.st==='air')p.manBuf={t:now,nose};}
function balance(dt,input,t,K){
  const d=(1+t*0.3)*K;
  if(Math.random()<dt*1.5)p.wind=(Math.random()-0.5)*2.4*d;
  p.balV+=(p.bal*2.6*d+p.wind)*dt+input*6*dt;p.balV*=1-0.8*dt;p.bal+=p.balV*dt;
  if(Math.abs(p.bal)>=1){bail();return false;}return true;
}
function awardAir(){
  const deg=Math.round(Math.abs(p.spin)/Math.PI)*180;
  if(deg>=180){addTrick((p.spin>0?'FS ':'BS ')+deg,deg/180*150*(deg>=540?1.5:1));if(deg>=360)popup(deg+'!','#7cf3ff');p.lastSpin=deg;}else p.lastSpin=0;
  p.spin=0;
}
function bail(){
  setGrind(false);sfx.bail();
  const lost=Math.round(combo.base)*combo.tricks.length;
  lastCombo={text:'BAIL!',sub:lost?fmt(lost)+' Punkte verloren':'',t:2,bad:true};
  combo={tricks:[],base:0};specialOn=false;spec=0;
  const [vx,vy]=curVel();p.vx=vx*0.6;p.vy=vy*0.6;if(p.st!=='air')p.vz=0;
  p.board={x:p.x,y:p.y,z:p.z,vx:vx*1.1,vy:vy*1.1,vz:90,rot:p.hd,vr:12};
  p.st='bail';p.bailT=1.4;p.flip=null;p.grab=null;p.gr=null;p.lip=null;p.man=null;p.landWin=0;p.vertRamp=null;shake=0.3;
}
function recover(){
  if(p.hazard){p.x=p.respX;p.y=p.respY;p.hazard=false;}
  p.x=clamp(p.x,20,LV.W-20);p.y=clamp(p.y,20,LV.H-20);
  let gn=groundAt(p.x,p.y);if(gn.h>=WALL){p.x=p.respX;p.y=p.respY;gn=groundAt(p.x,p.y);}
  p.z=gn.h>=WALL?0:gn.h;p.st='ground';p.s=0;p.board=null;p.crouch=0;p.charge=0;p.hd=p.m;p.safeX=p.x;p.safeY=p.y;
}
function hazardHit(mat){
  if(mat==='water')sfx.splash();burst(p.x,p.y,p.z,mat==='lava'?'#ff8c2a':mat==='water'?'#9fd6ff':'#555577');
  p.hazard=true;bail();lastCombo.text=mat==='water'?'PLATSCH!':mat==='lava'?'AUTSCH!':'ABSTURZ!';
}
function land(gn){
  let vx=p.vx,vy=p.vy,pump=false;
  if(gn.ramp){
    const r=gn.ramp,t=clamp(rampT(r,p.x,p.y),0,1),sl=rampSlope(r,t),[ux,uy]=rampDirV(r);
    let conv=Math.abs(p.vz)*clamp(sl/1.6,0,1)/PS.vertMul;
    if(p.vertRamp===r){conv=Math.min(PS.pumpCap,conv*1.06);pump=true;}
    vx-=ux*conv;vy-=uy*conv;
  }
  const sp=Math.hypot(vx,vy);let m;
  if(sp>8)m=Math.atan2(vy,vx);else if(gn.ramp){const [ux,uy]=rampDirV(gn.ramp);m=Math.atan2(-uy,-ux);}else m=p.hd;
  if(SAVE.diff===0&&!p.flip){const a=norm(p.hd-m),b=norm(p.hd-m-Math.PI);if(Math.abs(a)<1.2&&Math.abs(a)>0.1)p.hd=m;else if(Math.abs(b)<1.2&&Math.abs(b)>0.1)p.hd=m+Math.PI;}
  const d=Math.abs(norm(p.hd-m)),tol=PS.landTol;
  p.z=gn.h;
  if((sp>8&&d>tol&&d<Math.PI-tol)||(DF().flipBail&&p.flip&&p.flip.t<p.flip.dur*0.8)){p.m=m;p.s=sp;bail();return;}
  const mat=matAt(p.x,p.y);if(HAZ[mat]){p.m=m;p.s=sp;hazardHit(mat);return;}
  awardAir();checkGaps();
  if(p.lastSpin)run.maxSpin=Math.max(run.maxSpin,p.lastSpin);
  run.maxAir=Math.max(run.maxAir,p.peak);
  p.m=m;p.s=sp;p.vz=0;p.st='ground';p.vertRamp=null;p.flip=null;p.grab=null;p.landT=0.12;
  p.hd=d>Math.PI/2?m+Math.PI:m;
  sfx.land(pump?0.7:1);dust(p.x,p.y,p.z,7);
  if(p.manBuf&&now-p.manBuf.t<DF().manWin+0.1){startManual(p.manBuf.nose);return;}
  p.manBuf=null;if(combo.tricks.length)p.landWin=0.15;
  checkGoals();
}
function upGround(dt,manual){
  const gnow=groundAt(p.x,p.y),mat=matAt(p.x,p.y),fr=FRIC[mat]||1,ice=mat==='ice';
  const maxS=PS.maxPush*(specialOn?1.1:1);
  p.pushing=false;
  if(!manual){
    const [dx,dy]=dirVec();
    if(dx||dy){
      const want=Math.atan2(dy,dx);
      if(p.s<18){const f=isFakie();p.m=want;p.hd=f?want+Math.PI:want;}
      const diff=norm(want-p.m);
      if(Math.abs(diff)>2.3){p.s=Math.max(0,p.s-(ice?60:280)*dt);p.m+=Math.sign(diff)*1.6*dt;if(p.s>60&&Math.random()<0.3)dust(p.x,p.y,p.z,1);}
      else{const tr=(ice?1.6:DF().turn)*dt;p.m+=clamp(diff,-tr,tr);if(Math.abs(diff)<0.9&&p.s<maxS){p.s=Math.min(maxS,p.s+(ice?60:DF().acc)*dt);p.pushing=true;}}
    }
    if(held.ollie)p.charge=Math.min(1,p.charge+dt*2.2);
    const tc=held.ollie?0.4+0.6*p.charge:0;p.crouch+=(tc-p.crouch)*Math.min(1,dt*14);
  }else if(held.ollie)p.charge=Math.min(1,p.charge+dt*2.2);
  if(p.s>maxS)p.s-=35*dt;else p.s=Math.max(0,p.s-(p.pushing?0:(manual?8:14)*fr)*dt);
  if(mat==='convE'){const vx=Math.cos(p.m)*p.s+70*dt*8,vy=Math.sin(p.m)*p.s;p.s=Math.hypot(vx,vy);if(p.s>1)p.m=Math.atan2(vy,vx);}
  if(gnow.ramp){
    const r=gnow.ramp,t=clamp(rampT(r,p.x,p.y),0,1),sl=rampSlope(r,t),[ux,uy]=rampDirV(r);
    const ax=-GR*sl*ux,ay=-GR*sl*uy,cm=Math.cos(p.m),sm=Math.sin(p.m);
    if(p.s<4&&sl>0.05){p.m=Math.atan2(ay,ax);p.s=4;}
    else{p.s+=(ax*cm+ay*sm)*dt;if(p.s>15)p.m+=(-ax*sm+ay*cm)/p.s*dt;}
    if(p.s<0){p.s=-p.s;p.m+=Math.PI;}
  }
  const tgt=isFakie()?p.m+Math.PI:p.m;p.hd+=norm(tgt-p.hd)*Math.min(1,dt*14);
  const cm=Math.cos(p.m),sm=Math.sin(p.m);
  let nx=p.x+cm*p.s*dt,ny=p.y+sm*p.s*dt;
  if(gnow.ramp&&gnow.ramp.vert){const r=gnow.ramp;if(inLat(r,nx,ny)&&rampT(r,nx,ny)>=1){vertLaunch(r,0);return;}}
  let gn=groundAt(nx,ny);
  if(gn.h>p.z+5){
    let vx=cm*p.s,vy=sm*p.s;
    if(groundAt(nx,p.y).h>p.z+5){vx=-vx*0.25;nx=p.x;}
    if(groundAt(p.x,ny).h>p.z+5){vy=-vy*0.25;ny=p.y;}
    if(p.s>110)sfx.bump();
    p.s=Math.hypot(vx,vy);if(p.s>1)p.m=Math.atan2(vy,vx);
    gn=groundAt(nx,ny);if(gn.h>p.z+5){nx=p.x;ny=p.y;gn=gnow;}
  }
  const along=gnow.ramp?slopeAlong(gnow.ramp,p.x,p.y,p.m):0;
  p.x=nx;p.y=ny;
  if(gn.h<p.z-3){takeoff(along>0?p.s*along*2.2:0,Math.cos(p.m)*p.s,Math.sin(p.m)*p.s);return;}
  p.z=gn.h;
  const m2=matAt(p.x,p.y);if(HAZ[m2]){hazardHit(m2);return;}
}
function upAir(dt){
  const pz=p.z;
  p.vz-=G*dt;p.z+=p.vz*dt;p.peak=Math.max(p.peak,p.z-p.z0);
  let nx=p.x+p.vx*dt,ny=p.y+p.vy*dt;
  if(p.vertRamp){const r=p.vertRamp;if(inLat(r,nx,ny)){if(rampT(r,nx,ny)>0.985){if(r.dir==='W')nx=r.x+r.w*0.015;else if(r.dir==='E')nx=r.x+r.w*0.985;else ny=r.y+r.h*0.015;}}else p.vertRamp=null;}
  const blk=g=>g.h>=WALL||(g.box&&g.h>p.z+5);
  if(blk(groundAt(nx,ny))){
    if(blk(groundAt(nx,p.y))){nx=p.x;p.vx=0;}
    if(blk(groundAt(p.x,ny))){ny=p.y;p.vy=0;}
    if(blk(groundAt(nx,ny))){nx=p.x;ny=p.y;}
  }
  p.x=nx;p.y=ny;
  const sw=DF().spinWin,sp=(held.right&&lastPress.right>=p.airAt-sw?1:0)-(held.left&&lastPress.left>=p.airAt-sw?1:0);
  if(p.autoSpin){const a=Math.sign(p.autoSpin)*Math.min(Math.abs(p.autoSpin),9*dt);p.hd+=a;p.spin+=a;p.autoSpin-=a;if(Math.abs(p.autoSpin)<1e-3)p.autoSpin=0;}
  else if(sp){const a=sp*PS.spin*dt;p.hd+=a;p.spin+=a;}
  else{
    let T;if(p.vertRamp){const [ux,uy]=rampDirV(p.vertRamp);T=Math.atan2(-uy,-ux);}else if(Math.hypot(p.vx,p.vy)>15)T=Math.atan2(p.vy,p.vx);else T=null;
    if(T!=null){const d=norm(p.hd-T),d2=norm(p.hd-T-Math.PI),dd=Math.abs(d)<Math.abs(d2)?d:d2;if(Math.abs(dd)<0.7)p.hd-=dd*Math.min(1,dt*4);}
  }
  p.crouch+=((p.grab?1:0.55)-p.crouch)*Math.min(1,dt*10);
  if(p.flip){p.flip.t+=dt;if(p.flip.t>=p.flip.dur)p.flip=null;}
  if(p.grab){if(held.grab){p.grab.t+=dt;p.grab.e.pts+=p.grab.rate*p.grab.e.f*dt;recalc();}else p.grab=null;}
  if(p.vz<0&&wantGrind()){
    if(p.vertRamp&&pz>=p.vertRamp.H&&p.z<=p.vertRamp.H+2&&Math.hypot(p.vx,p.vy)<60){startLip(p.vertRamp);return;}
    let best=null,bd=DF().snap;
    for(const r of LV.grinds){
      if(!(p.z<=r.h+12&&pz>=r.h-1))continue;
      const tt=(p.x-r.x1)*r.ux+(p.y-r.y1)*r.uy;if(tt<-2||tt>r.len+2)continue;
      const dd=Math.abs((p.x-r.x1)*r.uy-(p.y-r.y1)*r.ux);if(dd<bd){bd=dd;best=r;}
    }
    if(best){startGrind(best);return;}
  }
  const g2=groundAt(p.x,p.y);
  if(g2.h<WALL&&p.z<=g2.h&&(p.vz<=0||p.z<g2.h-1))land(g2);
}
function upGrind(dt){
  const gr=p.gr,r=gr.r;
  gr.t+=gr.sgn*gr.spd*dt;gr.spd=Math.max(80,gr.spd-8*dt);gr.T+=dt;gr.e.pts+=gr.rate*gr.e.f*dt;recalc();
  run.grindTime[r.tag]=Math.max(run.grindTime[r.tag]||0,gr.T);if(gr.T>1&&Math.random()<dt*2)checkGoals();
  p.x=r.x1+r.ux*gr.t;p.y=r.y1+r.uy*gr.t;p.z=r.h;
  if(held.ollie)p.charge=Math.min(1,p.charge+dt*2.2);
  p.crouch+=((held.ollie?0.5+0.5*p.charge:0.3)-p.crouch)*Math.min(1,dt*12);
  if(Math.random()<0.5)spark(p.x-r.ux*gr.sgn*6,p.y-r.uy*gr.sgn*6,p.z,-r.ux*gr.sgn,-r.uy*gr.sgn);
  if(!balance(dt,(held.right?1:0)-(held.left?1:0),gr.T,PS.railK))return;
  if(gr.t<0||gr.t>r.len)takeoff(40,r.ux*gr.sgn*gr.spd,r.uy*gr.sgn*gr.spd);
}
function upLip(dt){const lp=p.lip;lp.t+=dt;lp.e.pts+=150*lp.e.f*dt;recalc();if(held.ollie)p.charge=Math.min(1,p.charge+dt*2.2);balance(dt,(held.up?1:0)-(held.down?1:0),lp.t,PS.manK);}
function upManual(dt){
  const mn=p.man;mn.t+=dt;mn.e.pts+=(mn.nose?130:110)*mn.e.f*dt;recalc();
  run.maxManual=Math.max(run.maxManual,mn.t);if(mn.t>1&&Math.random()<dt*2)checkGoals();
  if(!balance(dt,(held.up?1:0)-(held.down?1:0),mn.t,PS.manK))return;
  upGround(dt,true);
}
function upBail(dt){
  p.bailT-=dt;const f=Math.pow(0.2,dt);p.vx*=f;p.vy*=f;
  let nx=p.x+p.vx*dt,ny=p.y+p.vy*dt;const gn=groundAt(nx,ny);if(gn.h>p.z+5){nx=p.x;ny=p.y;p.vx=p.vy=0;}
  p.x=nx;p.y=ny;const g2=groundAt(p.x,p.y),gh=g2.h>=WALL?0:g2.h;
  if(p.z>gh){p.vz-=G*dt;p.z+=p.vz*dt;if(p.z<=gh){p.z=gh;p.vz=0;dust(p.x,p.y,p.z,6);sfx.land(0.6);}}else{p.z=gh;p.vz=0;}
  const b=p.board;
  if(b){b.vz-=G*dt;let bx=b.x+b.vx*dt,by=b.y+b.vy*dt;if(groundAt(bx,by).h>b.z+5){b.vx*=-0.4;b.vy*=-0.4;bx=b.x;by=b.y;}
    b.x=bx;b.y=by;b.z+=b.vz*dt;const bg=groundAt(b.x,b.y).h,bgh=bg>=WALL?0:bg;
    if(b.z<=bgh){b.z=bgh;b.vz=Math.abs(b.vz)>80?-b.vz*0.35:0;const ff=Math.pow(0.3,dt);b.vx*=ff;b.vy*=ff;}b.rot+=b.vr*dt;b.vr*=Math.pow(0.3,dt);}
  if(p.bailT<=0)recover();
}

/* Partikel & Items */
function dust(x,y,z,n){for(let i=0;i<n;i++)parts.push({x:x+rnd(-6,6),y:y+rnd(-3,3),z,vx:rnd(-40,40),vy:rnd(-20,20),vz:rnd(10,50),life:rnd(0.3,0.6),max:0.6,col:'#e6e0f4',g:120,s:2});}
function spark(x,y,z,dx,dy){parts.push({x,y,z,vx:dx*rnd(40,120)+rnd(-30,30),vy:dy*rnd(40,120)+rnd(-30,30),vz:rnd(30,110),life:rnd(0.15,0.35),max:0.35,col:Math.random()<0.5?'#ffd166':'#ff9f43',g:500,s:1});}
function burst(x,y,z,col){for(let i=0;i<16;i++){const a=i/16*TAU;parts.push({x,y,z,vx:Math.cos(a)*70,vy:Math.sin(a)*40,vz:rnd(20,90),life:0.55,max:0.55,col,g:120,s:2});}}
function collectItems(){
  for(const it of items){
    if(it.got)continue;const dx=p.x-it.x,dy=p.y-it.y;
    if(dx*dx+dy*dy<130&&Math.abs(p.z-it.z)<14){
      it.got=true;sfx.collect();burst(it.x,it.y,it.z,'#ffd166');
      if(it.t==='C'){run.items++;popup(LV.def.coll.name.toUpperCase()+' '+run.items+'/5','#ffd166');}
      else if(it.t==='TAPE'){run.tape=true;popup('GEHEIMES TAPE!','#ff6b81');}
      else{run.letters.add(it.ch);popup(it.ch+'!','#7cf3ff');}
      checkGoals();
    }
  }
}

/* Schritt */
function step(dt){
  now+=dt;
  if(mode==='career'&&timeLeft>0){timeLeft-=dt;if(timeLeft<=0){timeLeft=0;popup('ZEIT!','#ff6b81');}}
  if(specialOn){spec-=dt/30;if(spec<=0){spec=0;specialOn=false;}}
  if(p.landT>0)p.landT-=dt;
  switch(p.st){case 'ground':upGround(dt,false);break;case 'air':upAir(dt);break;case 'grind':upGrind(dt);break;case 'manual':upManual(dt);break;case 'lip':upLip(dt);break;case 'bail':upBail(dt);break;}
  /* Eingrenzung: nie außerhalb der Welt oder in Objekten */
  if(p.st!=='bail'){
    const gq=groundAt(p.x,p.y);
    if(gq.h>=WALL||(gq.box&&p.z<gq.h-6)){p.x=p.safeX;p.y=p.safeY;p.vx=p.vy=0;if(p.st==='ground'||p.st==='manual')p.s*=0.3;}
    else{p.safeX=p.x;p.safeY=p.y;
      if(p.st==='ground'&&gq.h<1&&!HAZ[matAt(p.x,p.y)]){p.respT-=dt;if(p.respT<=0){p.respT=0.4;let ok=true;for(const [ox,oy] of [[24,0],[-24,0],[0,24],[0,-24]])if(HAZ[matAt(p.x+ox,p.y+oy)])ok=false;if(ok){p.respX=p.x;p.respY=p.y;}}}}
  }
  if(p.st==='ground'&&p.landWin>0){p.landWin-=dt;if(p.landWin<=0){p.landWin=0;bankCombo();}}
  if(p.st!=='bail')collectItems();
  if(mode==='career'&&timeLeft<=0&&p.st==='ground'&&p.landWin<=0){bankCombo();endRun();return;}
  const [vx,vy]=curVel();
  const tx=p.x+vx*0.3-GW/2,ty=p.y-p.z*0.6+vy*0.25-GH/2+14;
  cam.x+=(tx-cam.x)*Math.min(1,dt*5);cam.y+=(ty-cam.y)*Math.min(1,dt*5);
  cam.x=clamp(cam.x,0,Math.max(0,LV.W-GW));cam.y=clamp(cam.y,-TOP+8,Math.max(-TOP+8,LV.H-GH));
  for(const q of parts){q.vz-=q.g*dt;q.x+=q.vx*dt;q.y+=q.vy*dt;q.z=Math.max(0,q.z+q.vz*dt);q.life-=dt;}
  if(parts.length)parts=parts.filter(q=>q.life>0);if(parts.length>500)parts.splice(0,parts.length-500);
  for(const q of popups){q.z+=26*dt;q.t-=dt;}popups=popups.filter(q=>q.t>0);
  for(const q of toasts)q.t-=dt;toasts=toasts.filter(q=>q.t>0);
  if(lastCombo)lastCombo.t-=dt;if(shake>0)shake-=dt;
  const sp=Math.hypot(vx,vy);
  if(p.trail.length>6)p.trail.shift();if(sp>190||specialOn)p.trail.push([p.x,p.y,p.z]);else if(p.trail.length)p.trail.shift();
  setRoll((p.st==='ground'||p.st==='manual')?Math.min(1,p.s/260):0);
  if(LV.th.amb!=='none'&&Math.random()<dt*(LV.th.amb==='snow'?40:LV.th.amb==='sparks'?14:6))ambient();
}
function ambient(){
  const a=LV.th.amb,x=cam.x+rnd(0,GW),y=cam.y+rnd(-20,GH);
  if(a==='snow')parts.push({x,y,z:rnd(60,120),vx:rnd(-12,4),vy:rnd(4,14),vz:-20,life:4,max:4,col:'#ffffff',g:0,s:1});
  else if(a==='dust')parts.push({x,y,z:rnd(10,80),vx:rnd(-6,6),vy:rnd(-4,4),vz:rnd(-3,3),life:3,max:3,col:'rgba(255,240,200,.6)',g:0,s:1});
  else if(a==='leaves')parts.push({x,y,z:rnd(40,90),vx:rnd(10,24),vy:rnd(-4,8),vz:-10,life:4,max:4,col:Math.random()<0.5?'#e0a040':'#7cc46a',g:0,s:2});
  else if(a==='sparks')parts.push({x,y,z:rnd(20,60),vx:rnd(-20,20),vy:rnd(-10,10),vz:rnd(20,60),life:1.2,max:1.2,col:Math.random()<0.5?'#ffd166':'#ff8c2a',g:60,s:1});
}

/* Welt zeichnen */
function R(g,x,y,w,h,col){g.fillStyle=col;g.fillRect(x|0,y|0,w,h);}
function pEll(g,cx,cy,rx,ry,col){g.fillStyle=col;for(let dy=-ry;dy<=ry;dy++){const hw=Math.round(rx*Math.sqrt(Math.max(0,1-(dy*dy)/(ry*ry+0.01))));g.fillRect(cx-hw,cy+dy,hw*2+1,1);}}
function boardAnim(kind,ph){
  const c=Math.cos(ph*TAU),l=Math.sin(ph*Math.PI);
  switch(kind){case 'flip':return {ws:c,rot:0,lift:l*5};case 'varial':return {ws:c,rot:ph*Math.PI,lift:l*5};case 'imp':return {ws:c,rot:Math.sin(ph*TAU)*0.6,lift:l*7};
    case 'shove':return {ws:1,rot:ph*Math.PI,lift:l*4};case 'shove2':return {ws:1,rot:ph*TAU,lift:l*5};case 'hard':return {ws:c,rot:l*1.2,lift:l*6};
    case 'tre':return {ws:c,rot:ph*TAU,lift:l*6};case 'under':return {ws:Math.cos(ph*TAU*2),rot:Math.sin(ph*TAU)*0.9,lift:l*9};
    case 'flip2':return {ws:Math.cos(ph*TAU*2),rot:0,lift:l*7};case 'flip3':return {ws:Math.cos(ph*TAU*3),rot:0,lift:l*9};case 'shove3':return {ws:1,rot:ph*Math.PI*3,lift:l*7};
    case 'north':return {ws:1,rot:0,lift:l*4};case 'body':return {ws:1,rot:0,lift:l*6};case 'bodyflip':return {ws:c,rot:0,lift:l*7};case 'mctwist':return {ws:c,rot:ph*TAU,lift:l*8};}
  return {ws:1,rot:0,lift:0};
}
function shadowAt(g,wx,wy,gz,hgt,cx,cy){const r=Math.max(4,Math.round(12-hgt/12));pEll(g,Math.round(wx-cx),Math.round(wy-gz-cy),r,Math.max(1,Math.round(r*0.45)),'rgba(18,10,42,.4)');}
let faceL=false;
function playerFrame(){
  if(p.grab)return FR.tuck;
  if(p.flip)return FR.squat;
  if(p.st==='air')return p.vz>40?FR.up:FR.down;
  if(p.st==='grind'||p.st==='manual'||p.st==='lip')return FR.bal;
  if(p.landT>0||p.crouch>0.5)return FR.low;
  if(p.pushing&&Math.floor(now*5)%2)return FR.push;
  return FR.ride;
}
function drawPlayer(g,cx,cy,t){
  const ch=cfg(),cs=charSave(ch.id),skin=cs.skin||0,bi=SAVE.board||0;
  const gq=groundAt(p.x,p.y),gz=gq.h>=WALL?0:gq.h;
  const c=Math.cos(p.st==='grind'?p.gr.bang-(p.gr.r?0:0):p.hd);if(c>0.25)faceL=false;else if(c<-0.25)faceL=true;
  if(p.st==='bail'){
    const b=p.board;if(b){const bg=groundAt(b.x,b.y).h,bgz=bg>=WALL?0:bg;shadowAt(g,b.x,b.y,bgz,b.z-bgz,cx,cy);drawSideBoard(g,Math.round(b.x-cx),Math.round(b.y-b.z-cy),Math.cos(b.rot*1.3),Math.cos(b.rot*0.7),0,bi);}
    shadowAt(g,p.x,p.y,gz,p.z-gz,cx,cy);
    const sx=Math.round(p.x-cx),sy=Math.round(p.y-p.z-cy);
    if(p.bailT>0.7)drawSkater(g,ch,skin,bi,FR.stumble,faceL,sx,sy);
    else{g.save();g.translate(sx,sy);g.rotate(faceL?-Math.PI/2:Math.PI/2);drawSkater(g,ch,skin,bi,FR.idle,faceL,0,10);g.restore();for(let i=0;i<3;i++){const a=t*6+i*TAU/3;R(g,sx+(faceL?-22:22)+Math.cos(a)*6,sy-14+Math.sin(a)*2,2,2,'#ffd166');}}
    return;
  }
  const fr=playerFrame();
  for(let i=0;i<p.trail.length;i++){const q=p.trail[i];drawSkater(g,ch,skin,bi,fr,faceL,Math.round(q[0]-cx),Math.round(q[1]-q[2]-cy),0.1+i*0.04);}
  shadowAt(g,p.x,p.y,gz,p.z-gz,cx,cy);
  const sx=Math.round(p.x-cx),sy=Math.round(p.y-p.z-cy);
  if(p.flip){
    const ph=clamp(p.flip.t/p.flip.dur,0,1),a=boardAnim(p.flip.kind,ph);
    let fl=faceL;if(p.flip.kind==='body'||p.flip.kind==='bodyflip')fl=ph<0.5?faceL:!faceL;
    const lift=Math.round(a.lift);
    drawSideBoard(g,sx+(p.flip.kind==='north'?(fl?-1:1)*Math.round(Math.sin(ph*Math.PI)*6):0),sy-2,a.ws,Math.cos(a.rot),0,bi);
    drawSkater(g,ch,skin,bi,FR.squat,fl,sx,sy-6-lift);
  }else drawSkater(g,ch,skin,bi,fr,faceL,sx,sy+1);
  if(specialOn&&Math.floor(t*10)%2){g.fillStyle='rgba(255,209,102,.9)';g.fillRect(sx-14+Math.floor(hash2(Math.floor(t*10),1)*28),sy-40+Math.floor(hash2(1,Math.floor(t*10))*36),2,2);}
  if(p.st==='grind'){const mx=sx,my=sy-56;R(g,mx-17,my-2,34,5,'rgba(14,10,30,.8)');R(g,mx-16,my-1,5,3,'#ff6b81');R(g,mx+11,my-1,5,3,'#ff6b81');R(g,mx-4,my-1,8,3,'#3ddc97');R(g,mx+Math.round(p.bal*15),my-3,1,7,'#ffffff');}
  else if(p.st==='manual'||p.st==='lip'){const mx=sx+22,my=sy-26;R(g,mx-2,my-16,5,33,'rgba(14,10,30,.8)');R(g,mx-1,my-15,3,5,'#ff6b81');R(g,mx-1,my+11,3,5,'#ff6b81');R(g,mx-1,my-4,3,8,'#3ddc97');R(g,mx-3,my-Math.round(p.bal*15),7,1,'#ffffff');}
}
function drawRail(g,r,cx,cy){
  const k=r.kind||'rail',bar=k==='pipe'?'#a8675a':k==='log'?'#8a5a36':'#8f98b2',hi=k==='pipe'?'#d89a84':k==='log'?'#b98256':'#eef2fa',post=k==='log'?'#6a4226':'#4d5470',th=k==='rail'?3:4;
  if(r.y1===r.y2){
    const y=r.y1-cy,n=Math.max(2,Math.round((r.x2-r.x1)/40)+1);
    for(let i=0;i<n;i++){const px=Math.round(r.x1+3+(r.x2-r.x1-6)*i/(n-1)-cx);R(g,px,y-r.h,2,r.h,post);R(g,px-1,y-1,4,1,'#2a2e40');}
    R(g,r.x1-cx,y-r.h-th+1,r.x2-r.x1,th,bar);R(g,r.x1-cx,y-r.h-th+1,r.x2-r.x1,1,hi);
    if(k==='log')for(let xx=r.x1+10;xx<r.x2;xx+=26)R(g,xx-cx,y-r.h-2,2,1,'#5a3a20');
  }else{
    const x=r.x1-cx,n=Math.max(2,Math.round((r.y2-r.y1)/40)+1);
    for(let i=0;i<n;i++){const py=Math.round(r.y1+3+(r.y2-r.y1-6)*i/(n-1)-cy);R(g,x,py-r.h,2,r.h,post);R(g,x-1,py-1,4,1,'#2a2e40');}
    R(g,x-1,r.y1-cy-r.h-1,th,r.y2-r.y1,bar);R(g,x-1,r.y1-cy-r.h-1,1,r.y2-r.y1,hi);
  }
}
function drawItem(g,it,cx,cy,t){
  const gq=groundAt(it.x,it.y),gz=gq.h>=WALL?0:gq.h;shadowAt(g,it.x,it.y,gz,it.z-gz,cx,cy);
  const x=Math.round(it.x-cx),y=Math.round(it.y-it.z-cy+Math.sin(t*3+it.x)*2);
  if(it.t==='L'){pEll(g,x,y,7,7,'#1d1430');pEll(g,x,y,6,6,'#7cf3ff');pEll(g,x-1,y-1,3,3,'#c8fbff');ptext(g,it.ch,x-1,y-2,'#1d1430',1);}
  else{const ic=itemIcon(it.t==='TAPE'?'tape':it.icon);g.drawImage(ic,x-7,y-7);if(Math.floor(t*4+it.x)%3===0)R(g,x+6,y-8,1,1,'#ffffff');}
}
function renderWorld(g,t,showP){
  g.setTransform(1,0,0,1,0,0);g.imageSmoothingEnabled=false;
  let cx=Math.round(cam.x),cy=Math.round(cam.y);
  if(shake>0){cx+=Math.round(rnd(-3,3)*shake*3);cy+=Math.round(rnd(-3,3)*shake*3);}
  cx=clamp(cx,0,Math.max(0,LV.W-GW));cy=clamp(cy,-TOP,LV.H-GH);
  g.fillStyle='#0b0816';g.fillRect(0,0,GW,GH);
  g.drawImage(LV.layer,cx,cy+TOP,GW,GH,0,0,GW,GH);
  for(const z of LV.zones)if(z.mat==='water'||z.mat==='lava'){if(z.x>cx+GW||z.x+z.w<cx||z.y>cy+GH||z.y+z.h<cy)continue;g.fillStyle=z.mat==='water'?'rgba(220,245,255,.5)':'rgba(255,240,180,.6)';for(let i=0;i<z.w*z.h/600;i++){const xx=z.x+((hash2(i,z.x)*z.w+t*(z.mat==='water'?14:6)*(1+hash2(z.y,i)))%z.w),yy=z.y+hash2(i,z.y)*z.h;if(Math.sin(t*3+i)>0.4)g.fillRect(Math.round(xx-cx),Math.round(yy-cy),2,1);}}
  const list=[];
  for(const b of LV.boxes){if(b.kind==='none')continue;if(b.x+b.w<cx-4||b.x>cx+GW+4||b.y+b.h<cy-4||b.y-b.H>cy+GH+4)continue;
    let k=b.y+b.h;if(showP&&p.z>=b.H-2&&p.x>b.x-8&&p.x<b.x+b.w+8&&p.y>b.y-40&&p.y<b.y+b.h+8)k=Math.min(k,p.y-0.5);list.push([k,0,b]);}
  for(const r of LV.rails){if(Math.max(r.x1,r.x2)<cx-4||Math.min(r.x1,r.x2)>cx+GW+4||Math.max(r.y1,r.y2)<cy-30||Math.min(r.y1,r.y2)>cy+GH+30)continue;list.push([r.y1===r.y2?r.y1+0.1:r.y1,1,r]);}
  for(const d of LV.decor){if(d.x<cx-60||d.x>cx+GW+60||d.y<cy-10||d.y-d.spr.ay>cy+GH+10)continue;list.push([d.y,4,d]);}
  if(showP){for(const it of items)if(!it.got&&it.x>cx-20&&it.x<cx+GW+20)list.push([it.y,2,it]);list.push([p.y,3,null]);}
  list.sort((a,b)=>a[0]-b[0]);
  for(const [k,type,o] of list){
    if(type===0){g.drawImage(o.spr,o.x-cx,o.y-o.H-cy);
      if(o.kind==='fuselage'){const px=o.x+o.w-cx,py=o.y+o.h/2-o.H/2-cy,a=t*38,l=Math.round(Math.cos(a)*13);pEll(g,px+1,Math.round(py),1,13,'rgba(220,226,240,.28)');R(g,px,Math.min(py-l,py+l),2,Math.abs(2*l)+1,'#3a3550');R(g,px-1,py-2,4,4,'#de4858');}
      else if(o.kind==='fountain'){for(let i=0;i<3;i++){const a=t*4+i*2;R(g,o.x+o.w/2-cx+Math.sin(a)*3,o.y+o.h/2-o.H-cy-6-Math.abs(Math.sin(a*1.3))*8,2,2,'rgba(200,240,255,.9)');}}
      else if(o.kind==='crucible'&&Math.random()<0.2)parts.push({x:o.x+rnd(8,o.w-8),y:o.y+rnd(8,o.h-8),z:o.H+2,vx:rnd(-20,20),vy:rnd(-10,10),vz:rnd(40,90),life:0.6,max:0.6,col:'#ffd166',g:200,s:1});}
    else if(type===1)drawRail(g,o,cx,cy);
    else if(type===2)drawItem(g,o,cx,cy,t);
    else if(type===4){g.drawImage(o.spr.c,Math.round(o.x-cx-o.spr.ax),Math.round(o.y-cy-o.spr.ay));}
    else drawPlayer(g,cx,cy,t);
  }
  for(const q of parts){g.fillStyle=q.col;g.globalAlpha=clamp(q.life/q.max,0,1);g.fillRect(Math.round(q.x-cx),Math.round(q.y-q.z-cy),q.s,q.s);}
  g.globalAlpha=1;
  if(LV.th.night){
    g.globalCompositeOperation='lighter';
    for(const l of LV.lights){if(l.x<cx-80||l.x>cx+GW+80||l.y<cy-80||l.y>cy+GH+80)continue;const gr=g.createRadialGradient(l.x-cx,l.y-cy-30,2,l.x-cx,l.y-cy-30,60);gr.addColorStop(0,'rgba('+l.col.join(',')+',0.22)');gr.addColorStop(1,'rgba(0,0,0,0)');g.fillStyle=gr;g.fillRect(l.x-cx-60,l.y-cy-90,120,120);}
    g.globalCompositeOperation='source-over';
  }else if(LV.th.wall==='metal'){
    g.fillStyle='rgba(255,236,190,0.05)';for(let i=0;i<5;i++){const bx=((i*300-cx*0.7)%1500+1500)%1500-300;g.beginPath();g.moveTo(bx,-10);g.lineTo(bx+46,-10);g.lineTo(bx+150,GH);g.lineTo(bx+70,GH);g.closePath();g.fill();}
  }
  const vg=g.createRadialGradient(GW/2,GH/2,GH*0.45,GW/2,GH/2,GW*0.72);vg.addColorStop(0,'rgba(0,0,0,0)');vg.addColorStop(1,'rgba(10,6,24,0.35)');g.fillStyle=vg;g.fillRect(0,0,GW,GH);
}
