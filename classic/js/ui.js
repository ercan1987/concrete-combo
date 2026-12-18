'use strict';
/* ===== Menüs & HUD (hochauflösend, Pixelschrift) ===== */
const ucv=document.getElementById('ui'),u=ucv.getContext('2d');
let uS=1;
const U={sel:0,lsel:0,csel:0,tab:0,ssel:0,scroll:0,pmode:'career',psel:0,rsel:0,msg:'',msgT:0,load:null,rects:[],tcat:0,tslot:0,tfocus:0,tlist:0,jsel:0,rt:0};
const UK=VW/GW;
function ut(s,x,y,size,col,align,wt,noStroke){
  u.font=(wt||700)+' '+size+'px '+FONT;u.textAlign=align||'left';u.textBaseline='top';
  if(!noStroke){u.lineJoin='round';u.lineWidth=Math.max(1.4,size*0.28);u.strokeStyle='#0e0b22';u.strokeText(s,x,y);}
  u.fillStyle=col;u.fillText(s,x,y);
}
function panel(x,y,w,h,a,edge){u.fillStyle='rgba(16,14,36,'+(a==null?0.88:a)+')';u.fillRect(x,y,w,h);u.fillStyle=edge||'rgba(124,180,255,.35)';u.fillRect(x,y,w,1);u.fillRect(x,y+h-1,w,1);u.fillRect(x,y,1,h);u.fillRect(x+w-1,y,1,h);}
function btn(id,label,x,y,w,h,sel,sub,dis){
  u.fillStyle=sel?'#ffd166':dis?'rgba(16,14,36,.6)':'rgba(16,14,36,.9)';u.fillRect(x,y,w,h);
  u.fillStyle=sel?'#0e0b22':'rgba(124,180,255,.35)';u.fillRect(x,y+h-1,w,1);
  ut(label,x+8,y+Math.round(h/2)-6,11,sel?'#0e0b22':dis?'rgba(255,255,255,.4)':'#ffffff','left',700,sel);
  if(sub)ut(sub,x+w-8,y+Math.round(h/2)-5,9,sel?'#0e0b22':'#ffd166','right',700,sel);
  U.rects.push({id,x,y,w,h});
}
function tapHit(e){for(let i=U.rects.length-1;i>=0;i--){const r=U.rects[i];if(e.x>=r.x&&e.x<r.x+r.w&&e.y>=r.y&&e.y<r.y+r.h)return r.id;}return null;}
function portraitDraw(ch,skin,x,y,h){const p=portrait(ch,skin);u.imageSmoothingEnabled=false;const sc=h/p.height;u.drawImage(p,x,y,Math.round(p.width*sc),Math.round(h));}
function frameDraw(ch,skin,fr,x,y,sc,left){const s=skaterSet(ch,skin,SAVE.board||0),f=ART.frames[fr],cv=(left?s.L:s.R)[fr];u.imageSmoothingEnabled=false;u.drawImage(cv,x,y,f.w*sc,f.h*sc);}
function bars(x,y,base,up,w){for(let i=0;i<10;i++){u.fillStyle=i<base?'#7cc4ff':i<base+up?'#ffd166':'rgba(255,255,255,.15)';u.fillRect(x+i*(w/10),y,w/10-1,5);}}
function flash(m){U.msg=m;U.msgT=2;}

const MENU=[
  ['Karriere',()=>{U.pmode='career';go('levels');}],['Free Skate',()=>{U.pmode='free';go('levels');}],
  ['Skater wählen',()=>{U.csel=SAVE.char;go('chars');}],['Trickset',()=>{U.tcat=0;U.tslot=0;U.tfocus=0;go('tricks');}],
  ['Shop',()=>{U.tab=0;U.ssel=0;U.scroll=0;go('shop');}],['Jukebox',()=>{U.jsel=MUS.idx;go('music');}],
  ['Schwierigkeit',()=>{SAVE.diff=(SAVE.diff+1)%3;persist();sfx.ui();}],['Sound',()=>{SAVE.sfx=!SAVE.sfx;persist();setVolumes();}]
];
function go(s){state=s;U.sel=0;sfx.ui();}
function levelLocked(i){return totalGoals()<UNLOCK[i];}
function startLevel(i,m){levelIdx=i;U.load={i,m,t:0};state='loading';releaseAllTouch();}
const SHOPTABS=['Skills','Tricks','Outfits','Boards'];
const TCATS=[['flip','Flips'],['grab','Grabs'],['grind','Grinds'],['lip','Lip Tricks'],['special','Specials']];
function shopRows(){
  const ch=CHARS[SAVE.char],cs=charSave(ch.id);
  if(U.tab===0)return STATS.map(([k,lab])=>{const v=statVal(ch,k);return {label:lab,k,v,base:ch.stats[k],up:cs.up[k]||0,cost:v>=10?null:upgradeCost(v)};});
  if(U.tab===1)return Object.values(TRICKS).filter(t=>t.c>0).sort((a,b)=>TCATS.findIndex(c=>c[0]===a.t)-TCATS.findIndex(c=>c[0]===b.t)||a.c-b.c).map(t=>({label:t.n,tr:t,owned:SAVE.tricks.includes(t.id),cost:t.c}));
  if(U.tab===2)return ch.skins.map((s,i)=>({label:s.name,i,owned:cs.skins.includes(i),eq:cs.skin===i,cost:s.cost}));
  return BOARDS.map((b,i)=>({label:b.name,i,owned:SAVE.boards.includes(i),eq:SAVE.board===i,cost:b.cost,b}));
}
function shopBuy(){
  const ch=CHARS[SAVE.char],cs=charSave(ch.id),row=shopRows()[U.ssel];if(!row)return;
  const pay=c=>{if(SAVE.cash<c){flash('Nicht genug Geld');sfx.deny();return false;}SAVE.cash-=c;sfx.buy();return true;};
  if(U.tab===0){if(row.cost==null){flash('Schon auf Maximum');sfx.deny();return;}if(pay(row.cost)){cs.up[row.k]=(cs.up[row.k]||0)+1;flash(row.label+' verbessert!');}}
  else if(U.tab===1){if(row.owned){flash('Schon gekauft – im Trickset zuweisen');return;}if(pay(row.cost)){SAVE.tricks.push(row.tr.id);flash(row.label+' gekauft! Im Trickset zuweisen');}}
  else if(U.tab===2){if(row.owned){cs.skin=row.i;sfx.ui();flash(row.label+' angezogen');}else if(pay(row.cost)){cs.skins.push(row.i);cs.skin=row.i;flash(row.label+' gekauft!');}}
  else{if(row.owned){SAVE.board=row.i;sfx.ui();flash(row.label+' ausgewählt');}else if(pay(row.cost)){SAVE.boards.push(row.i);SAVE.board=row.i;flash(row.label+' gekauft!');}}
  persist();
}
function tSlots(){const cat=TCATS[U.tcat][0];return cat==='special'?['flip','grab','grind','lip']:DIRS;}
function tOwned(){const cat=TCATS[U.tcat][0];if(cat==='special'){const sub=tSlots()[U.tslot];return Object.values(TRICKS).filter(t=>t.t==='special'&&t.sub===sub&&ownsTrick(t.id));}return Object.values(TRICKS).filter(t=>t.t===cat&&ownsTrick(t.id));}
function tAssign(){const cat=TCATS[U.tcat][0],key=tSlots()[U.tslot],tr=tOwned()[U.tlist];if(!tr)return;const sl=charSave(CHARS[SAVE.char].id).slots;
  if(cat!=='special'){for(const k of DIRS)if(sl[cat][k]===tr.id&&k!==key)sl[cat][k]=sl[cat][key];}
  sl[cat][key]=tr.id;persist();sfx.buy();flash(tr.n+' zugewiesen');U.tfocus=0;}
const PAUSE=['Weiter','Neustart','Level-Auswahl','Hauptmenü'];
const RESULT=['Nochmal','Level-Auswahl','Shop','Trickset','Hauptmenü'];
const GRID=['ul','u','ur','l','','r','dl','d','dr'];
function pauseAct(i){if(i===0){paused=false;}else if(i===1){startLevel(levelIdx,mode);}else{paused=false;setGrind(false);setRoll(0);go(i===2?'levels':'menu');}}
function resultAct(i){if(i===0)startLevel(levelIdx,mode);else if(i===1)go('levels');else if(i===2){U.tab=0;U.ssel=0;U.scroll=0;go('shop');}else if(i===3){U.tcat=0;U.tslot=0;U.tfocus=0;go('tricks');}else go('menu');}
function endRun(){state='result';U.rsel=0;U.rt=performance.now();setGrind(false);setRoll(0);const lid=LV.def.id;if(run.score>(SAVE.best[lid]||0)){SAVE.best[lid]=run.score;run.newBest=true;}persist();sfx.goal();}

function uiEvent(e){
  if(!e.d)return;
  const nav=e.a,ok=nav==='ok'||nav==='ollie',back=nav==='pause'||nav==='back'||nav==='grab';
  const tap=nav==='tap'?tapHit(e):null;
  if(state==='title'){if(ok||nav==='tap'){go('menu');}return;}
  if(state==='menu'){
    if(nav==='up'){U.sel=(U.sel+MENU.length-1)%MENU.length;sfx.ui();}else if(nav==='down'){U.sel=(U.sel+1)%MENU.length;sfx.ui();}
    else if(ok)MENU[U.sel][1]();else if(tap!=null){U.sel=tap;MENU[tap][1]();}return;
  }
  if(state==='levels'){
    if(nav==='left'){U.lsel=(U.lsel+9)%10;sfx.ui();}else if(nav==='right'){U.lsel=(U.lsel+1)%10;sfx.ui();}
    else if(nav==='up'||nav==='down'){U.lsel=(U.lsel+5)%10;sfx.ui();}
    else if(back||tap==='back'){go('menu');}
    else if(ok||tap!=null){if(tap!=null&&tap!=='go'&&tap!==U.lsel){U.lsel=tap;sfx.ui();return;}if(levelLocked(U.lsel)){flash('Gesperrt: '+UNLOCK[U.lsel]+' Ziele nötig');sfx.deny();return;}startLevel(U.lsel,U.pmode);}
    return;
  }
  if(state==='chars'){
    if(nav==='left'){U.csel=(U.csel+4)%5;sfx.ui();}else if(nav==='right'){U.csel=(U.csel+1)%5;sfx.ui();}
    else if(back||tap==='back'){go('menu');}
    else if(ok||tap!=null){if(tap!=null&&tap!=='go'&&tap!==U.csel){U.csel=tap;sfx.ui();return;}SAVE.char=U.csel;persist();sfx.buy();flash(CHARS[U.csel].name+' gewählt');go('menu');}
    return;
  }
  if(state==='shop'){
    const n=shopRows().length;
    if(nav==='left'){U.tab=(U.tab+3)%4;U.ssel=0;U.scroll=0;sfx.ui();}else if(nav==='right'){U.tab=(U.tab+1)%4;U.ssel=0;U.scroll=0;sfx.ui();}
    else if(nav==='up'){U.ssel=(U.ssel+n-1)%n;sfx.ui();}else if(nav==='down'){U.ssel=(U.ssel+1)%n;sfx.ui();}
    else if(back||tap==='back'){go('menu');}
    else if(tap==='up'){U.ssel=Math.max(0,U.ssel-7);}else if(tap==='dn'){U.ssel=Math.min(n-1,U.ssel+7);}
    else if(tap!=null&&String(tap).startsWith('tab')){U.tab=+String(tap).slice(3);U.ssel=0;U.scroll=0;sfx.ui();}
    else if(tap==='char'){U.csel=SAVE.char;go('chars');}
    else if(ok||tap!=null){if(tap!=null&&tap!==U.ssel){U.ssel=tap;sfx.ui();return;}shopBuy();}
    if(U.ssel<U.scroll)U.scroll=U.ssel;if(U.ssel>U.scroll+7)U.scroll=U.ssel-7;
    return;
  }
  if(state==='tricks'){
    const own=tOwned(),sp=TCATS[U.tcat][0]==='special';
    if(tap==='back'||(back&&U.tfocus===0)){go('menu');return;}
    if(back){U.tfocus=0;return;}
    if(tap!=null&&String(tap).startsWith('cat')){U.tcat=+String(tap).slice(3);U.tslot=0;U.tfocus=0;sfx.ui();return;}
    if(tap!=null&&String(tap).startsWith('s')){U.tslot=+String(tap).slice(1);U.tfocus=1;U.tlist=0;sfx.ui();return;}
    if(tap!=null&&String(tap).startsWith('t')){const i=+String(tap).slice(1);if(U.tfocus===1&&U.tlist===i)tAssign();else{U.tfocus=1;U.tlist=i;sfx.ui();}return;}
    if(U.tfocus===0){
      if(sp){if(nav==='up'||nav==='left'){U.tslot=(U.tslot+3)%4;sfx.ui();}else if(nav==='down'||nav==='right'){U.tslot=(U.tslot+1)%4;sfx.ui();}}
      else if(['up','down','left','right'].includes(nav)){const pos=GRID.indexOf(DIRS[U.tslot]);let r=Math.floor(pos/3),c=pos%3;
        if(nav==='up')r=(r+2)%3;else if(nav==='down')r=(r+1)%3;else if(nav==='left')c=(c+2)%3;else c=(c+1)%3;U.tslot=DIRS.indexOf(GRID[r*3+c]);sfx.ui();}
      if(nav==='flip'){U.tcat=(U.tcat+1)%5;U.tslot=0;sfx.ui();}
      if(ok){U.tfocus=1;U.tlist=0;sfx.ui();}
    }else if(own.length){
      if(nav==='up'){U.tlist=(U.tlist+own.length-1)%own.length;sfx.ui();}else if(nav==='down'){U.tlist=(U.tlist+1)%own.length;sfx.ui();}
      else if(ok)tAssign();
    }
    return;
  }
  if(state==='music'){
    if(nav==='up'){U.jsel=(U.jsel+9)%10;sfx.ui();}else if(nav==='down'){U.jsel=(U.jsel+1)%10;sfx.ui();}
    else if(back||tap==='back'){go('menu');}
    else if(tap==='mus'||nav==='flip'){SAVE.music=!SAVE.music;persist();setVolumes();}
    else if(tap==='next'){musicNext();U.jsel=MUS.idx;persist();}
    else if(ok||tap!=null){if(tap!=null&&tap!==U.jsel){U.jsel=tap;sfx.ui();return;}musicSelect(U.jsel);if(!SAVE.music){SAVE.music=true;setVolumes();}persist();}
    return;
  }
  if(state==='result'){
    if(performance.now()-U.rt<700)return;
    if(nav==='up'){U.rsel=(U.rsel+4)%5;sfx.ui();}else if(nav==='down'){U.rsel=(U.rsel+1)%5;sfx.ui();}
    else if(ok)resultAct(U.rsel);else if(tap!=null)resultAct(tap);return;
  }
  if(state==='play'&&paused){
    if(nav==='up'){U.psel=(U.psel+3)%4;sfx.ui();}else if(nav==='down'){U.psel=(U.psel+1)%4;sfx.ui();}
    else if(nav==='pause'){paused=false;}else if(ok)pauseAct(U.psel);else if(tap!=null)pauseAct(tap);
  }
}

/* ===== Zeichnen ===== */
function goalsPanel(x,y,w,lv,showCash){
  const lid=lv.id,done=SAVE.goals[lid]||{};
  ut('Ziele  '+Object.keys(done).length+'/10',x,y,9,'#7cc4ff');y+=14;
  for(const g of lv.goals){const d=!!done[g.id];
    u.fillStyle=d?'#3ddc97':'rgba(255,255,255,.22)';u.fillRect(x,y+2,6,6);
    if(d){u.fillStyle='#0e0b22';u.fillRect(x+1,y+4,2,2);u.fillRect(x+3,y+5,2,2);}
    ut(g.text,x+10,y,7,d?'#bdf5d8':'#ffffff','left',600);
    if(showCash)ut(money(g.cash),x+w,y,7,d?'rgba(255,209,102,.5)':'#ffd166','right',600);y+=11;}
}
function nowPlayingBadge(t,x,y,align){
  const tr=nowPlaying();if(!tr)return;const age=(performance.now()-MUS.changedAt)/1000;
  if(state==='play'&&!paused&&age>5)return;u.globalAlpha=state==='play'&&!paused?Math.min(1,(5-age)*2):1;
  ut('♪ '+tr.title+' – '+tr.artist,x,y,8,'#ffd166',align||'left',600);u.globalAlpha=1;
}
function hud(t){
  ut(fmt(run.score),10,6,17,'#ffffff');
  ut(money(SAVE.cash)+(mode==='free'?'   Free Skate':''),11,25,7,'#ffd166','left',600);
  u.fillStyle='#0e0b22';u.fillRect(10,35,82,6);
  u.fillStyle=specialOn?(Math.floor(t*8)%2?'#ffd166':'#ff6b81'):'#ffd166';u.fillRect(11,36,80*spec,4);
  ut(specialOn?'SPECIAL – Taste 2×':'Special',96,34,7,specialOn?'#ffd166':'rgba(255,255,255,.7)','left',600);
  if(mode==='career'){const tl=Math.ceil(timeLeft);ut(Math.floor(tl/60)+':'+String(tl%60).padStart(2,'0'),VW-(isTouch?44:10),6,17,timeLeft<10?'#ff6b81':'#ffffff','right');if(timeLeft<=0)ut('letzte Combo!',VW-(isTouch?44:10),25,7,'#ff6b81','right',600);}
  let x=VW/2-70;
  for(const ch of 'SKATE'){const got=run.letters.has(ch);u.fillStyle=got?'#7cc4ff':'rgba(16,14,36,.7)';u.fillRect(x,8,11,11);u.font='700 9px '+FONT;u.textAlign='center';u.textBaseline='top';u.fillStyle=got?'#0e0b22':'rgba(255,255,255,.35)';u.fillText(ch,x+5.5,9.5);x+=13;}
  u.imageSmoothingEnabled=false;u.drawImage(itemIcon(LV.def.coll.icon),x+3,7,12,12);ut(run.items+'/5',x+17,8,9,'#ffd166');
  u.globalAlpha=run.tape?1:0.3;u.drawImage(itemIcon('tape'),x+40,7,12,12);u.globalAlpha=1;
  if(mode==='career'){const d=goalsDone(LV.def.id);ut('Ziele '+d+'/10',x+56,8,9,'#bdf5d8');}
  nowPlayingBadge(t,10,46);
  const cy0=isTouch?196:222;
  if(combo.tricks.length){
    const names=combo.tricks.map(q=>q.name);let s=names.join(' + ');u.font='600 8px '+FONT;while(names.length>1&&u.measureText(s).width>VW-60){names.shift();s='… + '+names.join(' + ');}
    ut(s,VW/2,cy0,8,'#ffffff','center',600);
    ut(fmt(combo.base)+' × '+combo.tricks.length,VW/2,cy0+12,15,specialOn?'#ffd166':'#7cc4ff','center');
  }else if(lastCombo&&lastCombo.t>0){
    u.globalAlpha=Math.min(1,lastCombo.t*2);ut(lastCombo.text,VW/2,cy0+2,17,lastCombo.bad?'#ff6b81':'#ffd166','center');
    let sub=lastCombo.sub;if(!lastCombo.bad){const names=lastCombo.tricks.map(q=>q.name);sub=names.join(' + ');u.font='600 7px '+FONT;while(names.length>1&&u.measureText(sub).width>VW-80){names.shift();sub='… + '+names.join(' + ');}}
    if(sub)ut(sub,VW/2,cy0+24,7,'rgba(255,255,255,.9)','center',600);u.globalAlpha=1;
  }
  for(const q of popups){u.globalAlpha=Math.min(1,q.t*2);ut(q.text,(q.x-cam.x)*UK,(q.y-q.z-cam.y)*UK-30,9,q.col,'center');}u.globalAlpha=1;
  let ty=58;for(const q of toasts){u.globalAlpha=Math.min(1,q.t*2);u.font='700 9px '+FONT;const w=u.measureText(q.text).width+16;panel(VW/2-w/2,ty,w,15,0.92,'rgba(255,209,102,.6)');ut(q.text,VW/2,ty+3,9,q.col,'center');ty+=18;}u.globalAlpha=1;
  if(now<5){u.globalAlpha=Math.min(1,(5-now)/1.2);panel(VW/2-120,26,240,34,0.88);ut(LV.def.name,VW/2,29,12,'#7cc4ff','center');ut((mode==='career'?'2 Minuten · Ziele mit P':'Free Skate · keine Zeit')+' · '+DF().name,VW/2,45,7,'#ffffff','center',600);u.globalAlpha=1;}
}
function drawUI(t){
  u.setTransform(uS,0,0,uS,0,0);u.clearRect(0,0,VW,VH);U.rects=[];
  if(U.msgT>0)U.msgT-=1/60;
  if(state==='play'){hud(t);if(paused){u.fillStyle='rgba(10,8,26,.74)';u.fillRect(0,0,VW,VH);ut('PAUSE',24,24,24,'#ffd166');PAUSE.forEach((s,i)=>btn(i,s,24,64+i*24,150,20,U.psel===i));panel(196,24,268,150,0.88);goalsPanel(206,32,248,LV.def,true);nowPlayingBadge(t,24,170);}}
  else if(state==='loading'){u.fillStyle='#0b0a1a';u.fillRect(0,0,VW,VH);ut('Lade '+LEVELS[U.load.i].name+' …',VW/2,VH/2-8,14,'#7cc4ff','center');}
  else if(state==='title'){
    u.fillStyle='rgba(10,8,26,.5)';u.fillRect(0,0,VW,VH);
    ut('CONCRETE',VW/2,24+Math.sin(t*2)*2,40,'#ffd166','center');ut('COMBO',VW/2,66+Math.sin(t*2+0.5)*2,40,'#7cc4ff','center');
    CHARS.forEach((ch,i)=>frameDraw(ch,charSave(ch.id).skin||0,[9,12,13,15,7][i],VW/2-196+i*80,128,2,i>2));
    if(Math.floor(t*2)%2===0)ut(isTouch?'Tippen zum Starten':'Enter oder Leertaste',VW/2,240,12,'#ffffff','center');
  }else if(state==='menu'){
    u.fillStyle='rgba(10,8,26,.55)';u.fillRect(0,0,VW,VH);
    ut('CONCRETE COMBO',16,12,22,'#ffd166');
    MENU.forEach(([lab],i)=>btn(i,lab,16,42+i*23,170,20,U.sel===i,i===6?DF().name:i===7?(SAVE.sfx?'An':'Aus'):i===5?(SAVE.music?'An':'Aus'):null));
    const ch=CHARS[SAVE.char],cs=charSave(ch.id);panel(200,42,264,206,0.88);
    portraitDraw(ch,cs.skin||0,210,50,150);
    ut(ch.name,280,52,13,'#ffffff');ut(ch.tag,280,69,8,'#7cc4ff','left',600);
    STATS.forEach(([k,lab],i)=>{ut(lab,280,86+i*12,7,'#ffffff','left',600);bars(370,88+i*12,ch.stats[k],Math.min(10,ch.stats[k]+(cs.up[k]||0))-ch.stats[k],84);});
    ut('Geld: '+money(SAVE.cash),280,176,11,'#ffd166');ut('Ziele gesamt: '+totalGoals()+'/100',280,192,8,'#bdf5d8','left',600);ut('Board: '+(BOARDS[SAVE.board]||BOARDS[0]).name,280,204,8,'#ffffff','left',600);
    nowPlayingBadge(t,210,226);
    ut(isTouch?'Tippen zum Wählen':'↑↓ wählen · Enter bestätigen',16,230,8,'rgba(255,255,255,.65)','left',600);
  }else if(state==='levels'){
    u.fillStyle='rgba(10,8,26,.66)';u.fillRect(0,0,VW,VH);
    ut(U.pmode==='career'?'Karriere · Level wählen':'Free Skate · Level wählen',16,10,14,'#ffd166');btn('back','‹ Zurück',380,8,84,18,false);
    LEVELS.forEach((lv,i)=>{const cx=16+(i%5)*90,cy=34+Math.floor(i/5)*62,lk=levelLocked(i),sel=U.lsel===i;
      u.fillStyle=sel?'#ffd166':'rgba(16,14,36,.92)';u.fillRect(cx,cy,84,56);
      const th=THEMES[lv.theme];u.fillStyle=lk?'#24203c':rgbs(TCOL(th,MATS[th.floor](5,5,0.5)));u.fillRect(cx+3,cy+3,78,26);
      if(lk){ut('GESPERRT',cx+42,cy+10,7,'#ffffff','center',600);ut(UNLOCK[i]+' Ziele',cx+42,cy+19,7,'#ffd166','center',600);}
      ut(lv.name,cx+4,cy+32,8,sel?'#0e0b22':'#ffffff','left',700,sel);ut(goalsDone(lv.id)+'/10',cx+4,cy+44,7,sel?'#0e0b22':'#bdf5d8','left',600,sel);
      U.rects.push({id:i,x:cx,y:cy,w:84,h:56});});
    panel(16,162,448,100,0.92);const lv=LEVELS[U.lsel];
    goalsPanel(24,168,200,lv,true);
    ut(lv.name,250,170,13,'#7cc4ff');ut('Rekord: '+fmt(SAVE.best[lv.id]||0),250,188,8,'#ffffff','left',600);
    ut('Sammeln: 5 '+lv.coll.name,250,200,8,'#ffffff','left',600);ut('Schwierigkeit: '+DF().name,250,212,8,'#bdf5d8','left',600);
    if(levelLocked(U.lsel))ut('Noch '+(UNLOCK[U.lsel]-totalGoals())+' Ziele bis zur Freischaltung',250,226,8,'#ff6b81','left',600);
    else btn('go',U.pmode==='career'?'Start (2:00)':'Start',250,230,200,22,true);
  }else if(state==='chars'){
    u.fillStyle='rgba(10,8,26,.7)';u.fillRect(0,0,VW,VH);ut('Skater wählen',16,10,14,'#ffd166');btn('back','‹ Zurück',380,8,84,18,false);
    CHARS.forEach((ch,i)=>{const cx=16+i*90,sel=U.csel===i;u.fillStyle=sel?'#ffd166':'rgba(16,14,36,.92)';u.fillRect(cx,34,84,100);portraitDraw(ch,charSave(ch.id).skin||0,cx+20,38,78);
      ut(ch.name.split(' ')[0],cx+42,118,9,sel?'#0e0b22':'#ffffff','center',700,sel);U.rects.push({id:i,x:cx,y:34,w:84,h:100});});
    const ch=CHARS[U.csel],cs=charSave(ch.id);panel(16,140,448,122,0.92);
    ut(ch.name,26,146,14,'#ffffff');ut(ch.tag,26,164,9,'#7cc4ff','left',600);ut(ch.bio,26,178,8,'#ffffff','left',600);
    STATS.forEach(([k,lab],i)=>{const col=i<4?0:1,yy=196+(i%4)*14,xx=26+col*220;ut(lab,xx,yy,8,'#ffffff','left',600);bars(xx+92,yy+2,ch.stats[k],Math.min(10,ch.stats[k]+(cs.up[k]||0))-ch.stats[k],90);});
    btn('go',SAVE.char===U.csel?'Ausgewählt':'Diesen Skater nehmen',262,236,196,20,true);
  }else if(state==='shop'){
    u.fillStyle='rgba(10,8,26,.74)';u.fillRect(0,0,VW,VH);ut('Shop',16,10,14,'#ffd166');ut(money(SAVE.cash),80,12,13,'#ffd166');btn('back','‹ Zurück',380,8,84,18,false);
    SHOPTABS.forEach((s,i)=>btn('tab'+i,s,16+i*62,32,58,18,U.tab===i));
    const ch=CHARS[SAVE.char],cs=charSave(ch.id),rows=shopRows();
    panel(16,54,300,208,0.92);
    rows.slice(U.scroll,U.scroll+8).forEach((r,k)=>{const i=k+U.scroll,y=58+k*25,sel=U.ssel===i;u.fillStyle=sel?'rgba(255,209,102,.22)':'rgba(255,255,255,.04)';u.fillRect(20,y,292,22);U.rects.push({id:i,x:20,y,w:292,h:22});
      if(U.tab===0){ut(r.label,26,y+2,9,'#ffffff');bars(26,y+14,r.base,r.up,120);ut(r.cost==null?'MAX':money(r.cost),306,y+6,9,r.cost==null?'#3ddc97':SAVE.cash>=r.cost?'#ffd166':'#ff6b81','right');}
      else if(U.tab===1){ut(r.label,26,y+2,9,'#ffffff');ut(TCATS.find(c=>c[0]===r.tr.t)[1]+(r.tr.sub?' ('+r.tr.sub+' 2×)':'')+' · '+r.tr.p+' Pkt',26,y+13,6,'#7cc4ff','left',600);ut(r.owned?'Besitzt du':money(r.cost),306,y+6,9,r.owned?'#3ddc97':SAVE.cash>=r.cost?'#ffd166':'#ff6b81','right');}
      else{ut(r.label,26,y+6,9,'#ffffff');ut(r.eq?'Aktiv':r.owned?'Besitzt du':money(r.cost),306,y+6,9,r.eq?'#3ddc97':r.owned?'#7cc4ff':SAVE.cash>=r.cost?'#ffd166':'#ff6b81','right');
        if(U.tab===3){u.fillStyle=rgbs(hsv2rgb(r.b.h,r.b.s,Math.min(1,0.75*r.b.vm)));u.fillRect(150,y+9,70,4);u.fillStyle='#2a2236';u.fillRect(150,y+8,70,1);u.fillStyle='#e8dcd0';u.fillRect(158,y+14,3,2);u.fillRect(209,y+14,3,2);}}});
    if(rows.length>8){btn('dn','▼',290,32,26,18,false);btn('up','▲',262,32,26,18,false);}
    panel(324,54,140,208,0.92);
    const skinPrev=U.tab===2&&rows[U.ssel]?rows[U.ssel].i:(cs.skin||0);portraitDraw(ch,skinPrev,354,60,130);
    ut(ch.name,394,194,9,'#ffffff','center');btn('char','Skater wechseln',330,236,128,20,false);
    ut(['Upgrades für diesen Skater','Danach im Trickset zuweisen','Outfits für diesen Skater','Boards für alle Skater'][U.tab],394,208,6,'rgba(255,255,255,.75)','center',600);
    ut(isTouch?'Tippen: wählen · nochmal: kaufen':'←→ Tab · ↑↓ wählen · Enter kaufen',394,220,6,'rgba(255,255,255,.6)','center',600);
  }else if(state==='tricks'){
    u.fillStyle='rgba(10,8,26,.76)';u.fillRect(0,0,VW,VH);ut('Trickset · '+CHARS[SAVE.char].name,16,10,14,'#ffd166');btn('back','‹ Zurück',380,8,84,18,false);
    TCATS.forEach(([k,lab],i)=>btn('cat'+i,lab,16+i*90,32,86,18,U.tcat===i));
    const cat=TCATS[U.tcat][0],sl=charSave(CHARS[SAVE.char].id).slots[cat],slots=tSlots();
    panel(16,56,250,206,0.92);
    if(cat==='special'){const lab={flip:'Flip-Taste 2×',grab:'Grab-Taste 2×',grind:'Grind-Taste 2×',lip:'Lip: Grind 2×'};
      slots.forEach((k,i)=>{const y=66+i*44,sel=U.tslot===i,inv=sel&&U.tfocus===0;u.fillStyle=sel?(U.tfocus===0?'#ffd166':'rgba(255,209,102,.4)'):'rgba(255,255,255,.05)';u.fillRect(24,y,234,38);U.rects.push({id:'s'+i,x:24,y,w:234,h:38});
        ut(lab[k],30,y+4,8,inv?'#0e0b22':'#7cc4ff','left',600,inv);const tr=TRICKS[sl[k]];ut(tr?tr.n:'—',30,y+18,11,inv?'#0e0b22':'#ffffff','left',700,inv);});
      ut('Special nur bei vollem Special-Balken',30,244,7,'rgba(255,255,255,.65)','left',600);
    }else{
      GRID.forEach((k,pos)=>{const i=DIRS.indexOf(k),r=Math.floor(pos/3),c=pos%3,x=24+c*79,y=64+r*64,sel=U.tslot===i,inv=sel&&U.tfocus===0;
        u.fillStyle=sel?(U.tfocus===0?'#ffd166':'rgba(255,209,102,.4)'):'rgba(255,255,255,.05)';u.fillRect(x,y,75,60);U.rects.push({id:'s'+i,x,y,w:75,h:60});
        ut(DIRLABEL[k]+' + '+{flip:'J',grab:'K',grind:'L',lip:'L'}[cat],x+4,y+4,8,inv?'#0e0b22':'#7cc4ff','left',700,inv);
        const tr=TRICKS[sl[k]];const nm=tr?tr.n:'—';u.font='700 8px '+FONT;let l1='',l2='';for(const w of nm.split(' ')){if(!l2&&u.measureText((l1?l1+' ':'')+w).width<68)l1=(l1?l1+' ':'')+w;else l2=(l2?l2+' ':'')+w;}
        ut(l1,x+4,y+20,8,inv?'#0e0b22':'#ffffff','left',700,inv);if(l2)ut(l2,x+4,y+31,8,inv?'#0e0b22':'#ffffff','left',700,inv);if(tr)ut(tr.p+' Pkt',x+4,y+46,6,inv?'#0e0b22':'#ffd166','left',600,inv);});
    }
    panel(274,56,190,206,0.92);ut(U.tfocus?'Trick wählen · Enter = zuweisen':'Freigeschaltete Tricks',282,62,7,'#7cc4ff','left',600);
    const own=tOwned(),off=Math.max(0,Math.min(U.tlist-8,own.length-10));
    own.slice(off,off+10).forEach((tr,k)=>{const i=k+off,y=76+k*16,sel=U.tfocus===1&&U.tlist===i;u.fillStyle=sel?'#ffd166':'rgba(255,255,255,.04)';u.fillRect(280,y,178,14);U.rects.push({id:'t'+i,x:280,y,w:178,h:14});
      ut(tr.n,284,y+2,8,sel?'#0e0b22':'#ffffff','left',600,sel);ut(tr.p+'',454,y+2,8,sel?'#0e0b22':'#ffd166','right',600,sel);});
    if(!own.length)ut('Keine Tricks – im Shop kaufen',282,80,8,'#ff6b81','left',600);
    ut(isTouch?'Slot tippen, dann Trick 2× tippen':'Pfeile Slot · Enter Liste · J Kategorie · K zurück',282,244,6,'rgba(255,255,255,.6)','left',600);
  }else if(state==='music'){
    u.fillStyle='rgba(10,8,26,.78)';u.fillRect(0,0,VW,VH);ut('Jukebox',16,10,14,'#ffd166');btn('back','‹ Zurück',380,8,84,18,false);
    btn('mus','Musik: '+(SAVE.music?'An':'Aus'),186,8,100,18,false);btn('next','Nächster ▶',290,8,86,18,false);
    panel(16,32,448,232,0.92);
    TRACKS.forEach((tr,i)=>{const y=38+i*21,sel=U.jsel===i,pl=MUS.idx===i;u.fillStyle=sel?'rgba(255,209,102,.25)':'rgba(255,255,255,.04)';u.fillRect(22,y,436,19);U.rects.push({id:i,x:22,y,w:436,h:19});
      ut((pl?'▶ ':'')+(i+1)+'. '+tr.title,28,y+5,9,pl?'#ffd166':'#ffffff');ut(tr.artist,232,y+5,8,'#7cc4ff','left',600);ut(tr.genre+' · '+tr.bpm+' BPM',452,y+6,7,'rgba(255,255,255,.7)','right',600);});
    ut('Eigene synthetische Instrumentals · Playlist, ca. 3 Min pro Track, 3 Sek Pause',22,250,7,'rgba(255,255,255,.6)','left',600);
  }else if(state==='result'){
    u.fillStyle='rgba(10,8,26,.8)';u.fillRect(0,0,VW,VH);
    ut('SESSION VORBEI',24,18,22,'#ffd166');ut(fmt(run.score)+' Punkte',24,48,16,'#ffffff');
    ut(run.newBest?'Neuer Level-Rekord!':'Rekord: '+fmt(SAVE.best[LV.def.id]||0),24,70,9,run.newBest?'#7cc4ff':'rgba(255,255,255,.8)','left',600);
    ut('Beste Combo: '+fmt(run.bestCombo),24,84,9,'#ffd166','left',600);
    ut('Verdient: '+money(run.cash)+'  ·  Konto: '+money(SAVE.cash),24,98,9,'#ffd166','left',600);
    RESULT.forEach((s,i)=>btn(i,s,24,116+i*23,150,20,U.rsel===i));
    panel(196,18,268,150,0.88);goalsPanel(206,26,248,LV.def,true);
    if(run.goalsNew.length){panel(196,174,268,76,0.88,'rgba(61,220,151,.6)');ut('Neu erfüllt:',206,180,9,'#3ddc97');run.goalsNew.slice(0,4).forEach((g,i)=>ut('✓ '+g.text+'  +'+money(g.cash),206,194+i*12,7,'#ffffff','left',600));}
  }
  if(U.msgT>0){u.globalAlpha=Math.min(1,U.msgT*2);u.font='700 10px '+FONT;const w=u.measureText(U.msg).width+20;panel(VW/2-w/2,VH-34,w,18,0.96,'rgba(255,209,102,.7)');ut(U.msg,VW/2,VH-30,10,'#ffd166','center');u.globalAlpha=1;}
}
