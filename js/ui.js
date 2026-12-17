'use strict';
/* ===== Menüs & HUD (hochauflösend, Pixelschrift) ===== */
const ucv=document.getElementById('ui'),u=ucv.getContext('2d');
let uS=1;
const U={sel:0,lsel:0,csel:0,tab:0,ssel:0,pmode:'career',psel:0,rsel:0,msg:'',msgT:0,load:null,rects:[]};
function ut(s,x,y,size,col,align,wt,noStroke){
  u.font=(wt||700)+' '+size+'px '+FONT;u.textAlign=align||'left';u.textBaseline='top';
  if(!noStroke){u.lineJoin='round';u.lineWidth=Math.max(1.4,size*0.28);u.strokeStyle='#140c28';u.strokeText(s,x,y);}
  u.fillStyle=col;u.fillText(s,x,y);
}
function panel(x,y,w,h,a,edge){u.fillStyle='rgba(20,13,40,'+(a==null?0.86:a)+')';u.fillRect(x,y,w,h);u.fillStyle=edge||'rgba(124,243,255,.4)';u.fillRect(x,y,w,1);u.fillRect(x,y+h-1,w,1);u.fillRect(x,y,1,h);u.fillRect(x+w-1,y,1,h);}
function btn(id,label,x,y,w,h,sel,sub,dis){
  u.fillStyle=sel?'#ffd166':dis?'rgba(20,13,40,.6)':'rgba(20,13,40,.88)';u.fillRect(x,y,w,h);
  u.fillStyle=sel?'#140c28':'rgba(124,243,255,.4)';u.fillRect(x,y+h-1,w,1);
  ut(label,x+8,y+Math.round(h/2)-6,11,sel?'#140c28':dis?'rgba(255,255,255,.4)':'#ffffff','left',700,sel);
  if(sub)ut(sub,x+w-8,y+Math.round(h/2)-5,9,sel?'#140c28':'#ffd166','right',700,sel);
  U.rects.push({id,x,y,w,h});
}
function tapHit(e){for(const r of U.rects)if(e.x>=r.x&&e.x<r.x+r.w&&e.y>=r.y&&e.y<r.y+r.h)return r.id;return null;}
function sprite(ch,skin,face,pose,x,y,sc,glow){u.imageSmoothingEnabled=false;u.drawImage(skaterFrame(ch,skin,face,pose,glow),x,y,26*sc,34*sc);}
function bars(x,y,base,up,w){for(let i=0;i<10;i++){u.fillStyle=i<base?'#7cf3ff':i<base+up?'#ffd166':'rgba(255,255,255,.15)';u.fillRect(x+i*(w/10),y,w/10-1,5);}}
function flash(m){U.msg=m;U.msgT=2;}

const MENU=[['Karriere',()=>{U.pmode='career';go('levels');}],['Free Skate',()=>{U.pmode='free';go('levels');}],['Skater wählen',()=>{U.csel=SAVE.char;go('chars');}],['Shop',()=>{U.tab=0;U.ssel=0;go('shop');}],['Musik',()=>{SAVE.music=!SAVE.music;persist();setVolumes();}],['Sound',()=>{SAVE.sfx=!SAVE.sfx;persist();setVolumes();}]];
function go(s){state=s;U.sel=0;sfx.ui();if(s==='menu'||s==='levels'||s==='chars'||s==='shop')musicPlay(MENU_MUSIC);}
const MENU_MUSIC={seed:3,bpm:104,mood:'dorian'};
function levelLocked(i){return totalGoals()<UNLOCK[i];}
function startLevel(i,m){levelIdx=i;U.load={i,m,t:0};state='loading';releaseAllTouch();}
function shopRows(){
  const ch=CHARS[SAVE.char],cs=charSave(ch.id);
  if(U.tab===0)return STATS.map(([k,lab])=>{const v=statVal(ch,k);return {label:lab,k,v,base:ch.stats[k],up:cs.up[k]||0,cost:v>=10?null:upgradeCost(v)};});
  if(U.tab===1)return ch.skins.map((s,i)=>({label:s.name,i,owned:cs.skins.includes(i),eq:cs.skin===i,cost:s.cost}));
  return BOARDS.map((b,i)=>({label:b.name,i,owned:SAVE.boards.includes(i),eq:SAVE.board===i,cost:b.cost,b}));
}
function shopBuy(){
  const ch=CHARS[SAVE.char],cs=charSave(ch.id),row=shopRows()[U.ssel];if(!row)return;
  if(U.tab===0){if(row.cost==null){flash('Schon auf Maximum');sfx.deny();return;}if(SAVE.cash<row.cost){flash('Nicht genug Geld');sfx.deny();return;}SAVE.cash-=row.cost;cs.up[row.k]=(cs.up[row.k]||0)+1;sfx.buy();flash(row.label+' verbessert!');}
  else if(U.tab===1){if(row.owned){cs.skin=row.i;sfx.ui();flash(row.label+' angezogen');}else if(SAVE.cash>=row.cost){SAVE.cash-=row.cost;cs.skins.push(row.i);cs.skin=row.i;sfx.buy();flash(row.label+' gekauft!');}else{flash('Nicht genug Geld');sfx.deny();}}
  else{if(row.owned){SAVE.board=row.i;sfx.ui();flash(row.label+' ausgewählt');}else if(SAVE.cash>=row.cost){SAVE.cash-=row.cost;SAVE.boards.push(row.i);SAVE.board=row.i;sfx.buy();flash(row.label+' gekauft!');}else{flash('Nicht genug Geld');sfx.deny();}}
  persist();
}
const PAUSE=['Weiter','Neustart','Level-Auswahl','Hauptmenü'];
const RESULT=['Nochmal','Level-Auswahl','Shop','Hauptmenü'];
function pauseAct(i){if(i===0){paused=false;}else if(i===1){startLevel(levelIdx,mode);}else{paused=false;setGrind(false);setRoll(0);go(i===2?'levels':'menu');}}
function resultAct(i){if(i===0)startLevel(levelIdx,mode);else if(i===1)go('levels');else if(i===2){U.tab=0;U.ssel=0;go('shop');}else go('menu');}
function endRun(){state='result';U.rsel=0;setGrind(false);setRoll(0);const lid=LV.def.id;if(run.score>(SAVE.best[lid]||0)){SAVE.best[lid]=run.score;run.newBest=true;}persist();sfx.goal();}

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
    else if(back){go('menu');}
    else if(ok||tap!=null){if(tap==='back'){go('menu');return;}if(tap!=null&&tap!=='go'&&tap!==U.lsel){U.lsel=tap;sfx.ui();return;}if(levelLocked(U.lsel)){flash('Gesperrt: '+UNLOCK[U.lsel]+' Ziele nötig');sfx.deny();return;}startLevel(U.lsel,U.pmode);}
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
    if(nav==='left'){U.tab=(U.tab+2)%3;U.ssel=0;sfx.ui();}else if(nav==='right'){U.tab=(U.tab+1)%3;U.ssel=0;sfx.ui();}
    else if(nav==='up'){U.ssel=(U.ssel+n-1)%n;sfx.ui();}else if(nav==='down'){U.ssel=(U.ssel+1)%n;sfx.ui();}
    else if(back||tap==='back'){go('menu');}
    else if(tap!=null&&String(tap).startsWith('tab')){U.tab=+String(tap).slice(3);U.ssel=0;sfx.ui();}
    else if(tap==='char'){U.csel=SAVE.char;go('chars');}
    else if(ok||tap!=null){if(tap!=null&&tap!==U.ssel){U.ssel=tap;sfx.ui();return;}shopBuy();}
    return;
  }
  if(state==='result'){
    if(performance.now()-U.rt<700)return;
    if(nav==='up'){U.rsel=(U.rsel+3)%4;sfx.ui();}else if(nav==='down'){U.rsel=(U.rsel+1)%4;sfx.ui();}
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
  ut('Ziele  '+Object.keys(done).length+'/10',x,y,9,'#7cf3ff');y+=14;
  for(const g of lv.goals){const d=!!done[g.id];
    u.fillStyle=d?'#3ddc97':'rgba(255,255,255,.22)';u.fillRect(x,y+2,6,6);
    if(d){u.fillStyle='#140c28';u.fillRect(x+1,y+4,2,2);u.fillRect(x+3,y+5,2,2);}
    ut(g.text,x+10,y,7,d?'#bdf5d8':'#ffffff','left',600);
    if(showCash)ut(money(g.cash),x+w,y,7,d?'rgba(255,209,102,.5)':'#ffd166','right',600);y+=11;}
}
function hud(t){
  ut(fmt(run.score),10,6,17,'#ffffff');
  ut(money(SAVE.cash)+(mode==='free'?'   Free Skate':''),11,25,7,'#ffd166','left',600);
  u.fillStyle='#140c28';u.fillRect(10,35,82,6);
  u.fillStyle=specialOn?(Math.floor(t*8)%2?'#ffd166':'#ff6b81'):'#ffd166';u.fillRect(11,36,80*spec,4);
  ut(specialOn?'SPECIAL':'Special',96,34,7,specialOn?'#ffd166':'rgba(255,255,255,.7)','left',600);
  if(mode==='career'){const tl=Math.ceil(timeLeft);ut(Math.floor(tl/60)+':'+String(tl%60).padStart(2,'0'),VW-(isTouch?44:10),6,17,timeLeft<10?'#ff6b81':'#ffffff','right');if(timeLeft<=0)ut('letzte Combo!',VW-(isTouch?44:10),25,7,'#ff6b81','right',600);}
  let x=VW/2-70;
  for(const ch of 'SKATE'){const got=run.letters.has(ch);u.fillStyle=got?'#7cf3ff':'rgba(20,13,40,.7)';u.fillRect(x,8,11,11);u.font='700 9px '+FONT;u.textAlign='center';u.textBaseline='top';u.fillStyle=got?'#140c28':'rgba(255,255,255,.35)';u.fillText(ch,x+5.5,9.5);x+=13;}
  u.imageSmoothingEnabled=false;u.drawImage(itemIcon(LV.def.coll.icon),x+3,7,12,12);ut(run.items+'/5',x+17,8,9,'#ffd166');
  u.globalAlpha=run.tape?1:0.3;u.drawImage(itemIcon('tape'),x+40,7,12,12);u.globalAlpha=1;
  if(mode==='career'){const d=goalsDone(LV.def.id);ut('Ziele '+d+'/10',x+56,8,9,'#bdf5d8');}
  if(combo.tricks.length){
    const names=combo.tricks.map(q=>q.name);let s=names.join(' + ');u.font='600 8px '+FONT;while(names.length>1&&u.measureText(s).width>VW-60){names.shift();s='… + '+names.join(' + ');}
    ut(s,VW/2,isTouch?200:222,8,'#ffffff','center',600);
    ut(fmt(combo.base)+' × '+combo.tricks.length,VW/2,isTouch?212:234,15,specialOn?'#ffd166':'#7cf3ff','center');
  }else if(lastCombo&&lastCombo.t>0){
    u.globalAlpha=Math.min(1,lastCombo.t*2);ut(lastCombo.text,VW/2,isTouch?202:224,17,lastCombo.bad?'#ff6b81':'#ffd166','center');
    let sub=lastCombo.sub;if(!lastCombo.bad){const names=lastCombo.tricks.map(q=>q.name);sub=names.join(' + ');u.font='600 7px '+FONT;while(names.length>1&&u.measureText(sub).width>VW-80){names.shift();sub='… + '+names.join(' + ');}}
    if(sub)ut(sub,VW/2,isTouch?224:246,7,'rgba(255,255,255,.9)','center',600);u.globalAlpha=1;
  }
  for(const q of popups){u.globalAlpha=Math.min(1,q.t*2);ut(q.text,q.x-cam.x,q.y-q.z-cam.y-24,9,q.col,'center');}u.globalAlpha=1;
  let ty=46;for(const q of toasts){u.globalAlpha=Math.min(1,q.t*2);u.font='700 9px '+FONT;const w=u.measureText(q.text).width+16;panel(VW/2-w/2,ty,w,15,0.9,'rgba(255,209,102,.6)');ut(q.text,VW/2,ty+3,9,q.col,'center');ty+=18;}u.globalAlpha=1;
  if(now<6){u.globalAlpha=Math.min(1,(6-now)/1.2);panel(VW/2-110,ty+4,220,38,0.85);ut(LV.def.name,VW/2,ty+8,12,'#7cf3ff','center');ut(mode==='career'?'2 Minuten · Ziele mit P ansehen':'Free Skate · keine Zeit, keine Ziele',VW/2,ty+25,7,'#ffffff','center',600);u.globalAlpha=1;}
}
function drawUI(t){
  u.setTransform(uS,0,0,uS,0,0);u.clearRect(0,0,VW,VH);U.rects=[];
  if(U.msgT>0)U.msgT-=1/60;
  if(state==='play'){hud(t);if(paused){u.fillStyle='rgba(12,8,26,.72)';u.fillRect(0,0,VW,VH);ut('PAUSE',24,24,24,'#ffd166');PAUSE.forEach((s,i)=>btn(i,s,24,64+i*24,150,20,U.psel===i));panel(196,24,268,150,0.85);goalsPanel(206,32,248,LV.def,true);ut(isTouch?'':'Esc/P: weiter',24,166,8,'rgba(255,255,255,.6)','left',600);}}
  else if(state==='loading'){u.fillStyle='#0b0816';u.fillRect(0,0,VW,VH);ut('Lade '+LEVELS[U.load.i].name+' …',VW/2,VH/2-8,14,'#7cf3ff','center');}
  else if(state==='title'){
    u.fillStyle='rgba(12,8,26,.45)';u.fillRect(0,0,VW,VH);
    ut('CONCRETE',VW/2,50+Math.sin(t*2)*2,40,'#ffd166','center');ut('COMBO',VW/2,92+Math.sin(t*2+0.5)*2,40,'#7cf3ff','center');
    CHARS.forEach((ch,i)=>sprite(ch,charSave(ch.id).skin||0,[0,1,0,3,0][i],i%2?'air':'stand',VW/2-150+i*60,148,2));
    if(Math.floor(t*2)%2===0)ut(isTouch?'Tippen zum Starten':'Enter oder Leertaste',VW/2,230,12,'#ffffff','center');
  }else if(state==='menu'){
    u.fillStyle='rgba(12,8,26,.5)';u.fillRect(0,0,VW,VH);
    ut('CONCRETE COMBO',20,16,24,'#ffd166');
    MENU.forEach(([lab],i)=>btn(i,lab,20,52+i*24,170,20,U.sel===i,i===4?(SAVE.music?'An':'Aus'):i===5?(SAVE.sfx?'An':'Aus'):null));
    const ch=CHARS[SAVE.char],cs=charSave(ch.id);panel(214,52,250,190,0.85);
    sprite(ch,cs.skin||0,[0,1,2,3][Math.floor(t/1.2)%4],'stand',226,60,3);
    ut(ch.name,318,62,13,'#ffffff');ut(ch.tag,318,79,8,'#7cf3ff','left',600);
    STATS.forEach(([k,lab],i)=>{ut(lab,318,96+i*12,7,'#ffffff','left',600);bars(392,98+i*12,ch.stats[k],Math.min(10,ch.stats[k]+(cs.up[k]||0))-ch.stats[k],64);});
    ut('Geld: '+money(SAVE.cash),226,186,11,'#ffd166');ut('Ziele gesamt: '+totalGoals()+'/100',226,202,9,'#bdf5d8','left',600);ut('Board: '+(BOARDS[SAVE.board]||BOARDS[0]).name,226,216,8,'#ffffff','left',600);
    ut(isTouch?'Tippen zum Wählen':'↑↓ wählen · Enter bestätigen',20,200,8,'rgba(255,255,255,.65)','left',600);
  }else if(state==='levels'){
    u.fillStyle='rgba(12,8,26,.62)';u.fillRect(0,0,VW,VH);
    ut(U.pmode==='career'?'Karriere · Level wählen':'Free Skate · Level wählen',16,10,14,'#ffd166');btn('back','‹ Zurück',380,8,84,18,false);
    LEVELS.forEach((lv,i)=>{const cx=16+(i%5)*90,cy=34+Math.floor(i/5)*62,lk=levelLocked(i),sel=U.lsel===i;
      u.fillStyle=sel?'#ffd166':'rgba(20,13,40,.9)';u.fillRect(cx,cy,84,56);
      const th=THEMES[lv.theme];u.fillStyle=lk?'#2a2340':rgbs(TCOL(th,MATS[th.floor](5,5,0.5)));u.fillRect(cx+3,cy+3,78,26);
      if(lk){ut('GESPERRT',cx+42,cy+10,7,'#ffffff','center',600);ut(UNLOCK[i]+' Ziele',cx+42,cy+19,7,'#ffd166','center',600);}
      ut(lv.name,cx+4,cy+32,8,sel?'#140c28':'#ffffff','left',700,sel);ut(goalsDone(lv.id)+'/10',cx+4,cy+44,7,sel?'#140c28':'#bdf5d8','left',600,sel);
      U.rects.push({id:i,x:cx,y:cy,w:84,h:56});});
    panel(16,162,448,100,0.9);const lv=LEVELS[U.lsel];
    goalsPanel(24,168,200,lv,true);
    ut(lv.name,250,170,13,'#7cf3ff');ut('Rekord: '+fmt(SAVE.best[lv.id]||0),250,188,8,'#ffffff','left',600);
    ut('Sammeln: 5 '+lv.coll.name,250,200,8,'#ffffff','left',600);
    if(levelLocked(U.lsel))ut('Noch '+(UNLOCK[U.lsel]-totalGoals())+' Ziele bis zur Freischaltung',250,214,8,'#ff6b81','left',600);
    else btn('go',U.pmode==='career'?'Start (2:00)':'Start',250,226,200,22,true);
  }else if(state==='chars'){
    u.fillStyle='rgba(12,8,26,.65)';u.fillRect(0,0,VW,VH);ut('Skater wählen',16,10,14,'#ffd166');btn('back','‹ Zurück',380,8,84,18,false);
    CHARS.forEach((ch,i)=>{const cx=16+i*90,sel=U.csel===i;u.fillStyle=sel?'#ffd166':'rgba(20,13,40,.9)';u.fillRect(cx,34,84,92);sprite(ch,charSave(ch.id).skin||0,sel?[0,1,2,3][Math.floor(t*2)%4]:0,sel&&Math.floor(t)%2?'air':'stand',cx+16,38,2,SAVE.char===i);
      ut(ch.name.split(' ')[0],cx+42,108,9,sel?'#140c28':'#ffffff','center',700,sel);U.rects.push({id:i,x:cx,y:34,w:84,h:92});});
    const ch=CHARS[U.csel],cs=charSave(ch.id);panel(16,134,448,128,0.9);
    ut(ch.name,26,142,14,'#ffffff');ut(ch.tag,26,160,9,'#7cf3ff','left',600);ut(ch.bio,26,174,8,'#ffffff','left',600);
    STATS.forEach(([k,lab],i)=>{const col=i<4?0:1,yy=196+(i%4)*14,xx=26+col*220;ut(lab,xx,yy,8,'#ffffff','left',600);bars(xx+92,yy+2,ch.stats[k],Math.min(10,ch.stats[k]+(cs.up[k]||0))-ch.stats[k],90);});
    btn('go',SAVE.char===U.csel?'Ausgewählt':'Diesen Skater nehmen',262,236,196,20,true);
  }else if(state==='shop'){
    u.fillStyle='rgba(12,8,26,.7)';u.fillRect(0,0,VW,VH);ut('Shop',16,10,14,'#ffd166');ut(money(SAVE.cash),120,12,13,'#ffd166');btn('back','‹ Zurück',380,8,84,18,false);
    ['Skills','Outfits','Boards'].forEach((s,i)=>btn('tab'+i,s,16+i*96,34,90,18,U.tab===i));
    const ch=CHARS[SAVE.char],cs=charSave(ch.id),rows=shopRows();
    panel(16,58,290,204,0.9);
    rows.forEach((r,i)=>{const y=64+i*26,sel=U.ssel===i;u.fillStyle=sel?'rgba(255,209,102,.22)':'rgba(255,255,255,.04)';u.fillRect(20,y,282,23);U.rects.push({id:i,x:20,y,w:282,h:23});
      if(U.tab===0){ut(r.label,26,y+3,9,'#ffffff');bars(26,y+15,r.base,r.up,120);ut(r.cost==null?'MAX':money(r.cost),296,y+6,9,r.cost==null?'#3ddc97':SAVE.cash>=r.cost?'#ffd166':'#ff6b81','right');}
      else{ut(r.label,26,y+6,9,'#ffffff');ut(r.eq?'Aktiv':r.owned?'Besitzt du':money(r.cost),296,y+6,9,r.eq?'#3ddc97':r.owned?'#7cf3ff':SAVE.cash>=r.cost?'#ffd166':'#ff6b81','right');
        if(U.tab===2){u.fillStyle=r.b.deck;u.fillRect(150,y+8,60,6);u.fillStyle=r.b.deck2;u.fillRect(174,y+8,12,6);u.fillStyle=r.b.wheel;u.fillRect(156,y+14,3,2);u.fillRect(201,y+14,3,2);}}});
    panel(314,58,150,204,0.9);
    const skinPrev=U.tab===1&&rows[U.ssel]?rows[U.ssel].i:(cs.skin||0);sprite(ch,skinPrev,[0,1,2,3][Math.floor(t/1.2)%4],'stand',350,62,3);
    ut(ch.name,389,170,10,'#ffffff','center');btn('char','Skater wechseln',322,236,134,20,false);
    ut(U.tab===0?'Upgrades gelten für diesen Skater':U.tab===1?'Outfits für diesen Skater':'Boards für alle Skater',389,186,7,'rgba(255,255,255,.7)','center',600);
    ut(isTouch?'Tippen: wählen, nochmal tippen: kaufen':'←→ Tab · ↑↓ wählen · Enter kaufen',389,200,6,'rgba(255,255,255,.6)','center',600);
  }else if(state==='result'){
    u.fillStyle='rgba(12,8,26,.78)';u.fillRect(0,0,VW,VH);
    ut('SESSION VORBEI',24,18,22,'#ffd166');ut(fmt(run.score)+' Punkte',24,48,16,'#ffffff');
    ut(run.newBest?'Neuer Level-Rekord!':'Rekord: '+fmt(SAVE.best[LV.def.id]||0),24,70,9,run.newBest?'#7cf3ff':'rgba(255,255,255,.8)','left',600);
    ut('Beste Combo: '+fmt(run.bestCombo),24,84,9,'#ffd166','left',600);
    ut('Verdient: '+money(run.cash)+'   ·   Konto: '+money(SAVE.cash),24,98,9,'#ffd166','left',600);
    RESULT.forEach((s,i)=>btn(i,s,24,124+i*24,150,20,U.rsel===i));
    panel(196,18,268,150,0.85);goalsPanel(206,26,248,LV.def,true);
    if(run.goalsNew.length){panel(196,174,268,76,0.85,'rgba(61,220,151,.6)');ut('Neu erfüllt:',206,180,9,'#3ddc97');run.goalsNew.slice(0,4).forEach((g,i)=>ut('✓ '+g.text+'  +'+money(g.cash),206,194+i*12,7,'#ffffff','left',600));}
  }
  if(U.msgT>0){u.globalAlpha=Math.min(1,U.msgT*2);u.font='700 10px '+FONT;const w=u.measureText(U.msg).width+20;panel(VW/2-w/2,VH-34,w,18,0.95,'rgba(255,209,102,.7)');ut(U.msg,VW/2,VH-30,10,'#ffd166','center');u.globalAlpha=1;}
}
