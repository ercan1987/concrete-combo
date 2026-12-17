'use strict';
/* ===== Audio: SFX-Bus + Musik-Bus, Dauerschleifen statt Start/Stopp ===== */
const AU={ctx:null,master:null,sfx:null,mus:null,nbuf:null,rollG:null,rollF:null,grindG:null};
let pendingMusic=null;
function audioInit(){
  if(AU.ctx){if(AU.ctx.state==='suspended')AU.ctx.resume();return;}
  try{
    const c=new (window.AudioContext||window.webkitAudioContext)();AU.ctx=c;
    const comp=c.createDynamicsCompressor();comp.threshold.value=-16;comp.ratio.value=4;comp.connect(c.destination);
    AU.master=c.createGain();AU.master.gain.value=0.85;AU.master.connect(comp);
    AU.sfx=c.createGain();AU.sfx.gain.value=SAVE.sfx?0.6:0;AU.sfx.connect(AU.master);
    AU.mus=c.createGain();AU.mus.gain.value=SAVE.music?0.3:0;AU.mus.connect(AU.master);
    const len=c.sampleRate*2;AU.nbuf=c.createBuffer(1,len,c.sampleRate);
    const d=AU.nbuf.getChannelData(0);for(let i=0;i<len;i++)d[i]=Math.random()*2-1;
    const loop=(type,freq,q)=>{const s=c.createBufferSource();s.buffer=AU.nbuf;s.loop=true;const f=c.createBiquadFilter();f.type=type;f.frequency.value=freq;f.Q.value=q;const g=c.createGain();g.gain.value=0;s.connect(f);f.connect(g);g.connect(AU.sfx);s.start();return [g,f];};
    [AU.rollG,AU.rollF]=loop('lowpass',380,0.7);
    [AU.grindG]=loop('bandpass',2600,3);
    if(pendingMusic)musicPlay(pendingMusic);
  }catch(e){AU.ctx=null;}
}
function setRoll(v){if(!AU.ctx)return;const t=AU.ctx.currentTime;AU.rollG.gain.setTargetAtTime(v*0.45,t,0.08);AU.rollF.frequency.setTargetAtTime(220+v*520,t,0.1);}
function setGrind(on){if(!AU.ctx)return;AU.grindG.gain.setTargetAtTime(on?0.2:0,AU.ctx.currentTime,on?0.015:0.06);}
function setVolumes(){if(!AU.ctx)return;const t=AU.ctx.currentTime;AU.sfx.gain.setTargetAtTime(SAVE.sfx?0.6:0,t,0.05);AU.mus.gain.setTargetAtTime(SAVE.music?0.3:0,t,0.1);}
function noise(dur,freq,q,vol,type,delay){
  if(!AU.ctx)return;const c=AU.ctx,t=c.currentTime+(delay||0),s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();
  s.buffer=AU.nbuf;f.type=type||'bandpass';f.frequency.value=freq;f.Q.value=q;
  g.gain.setValueAtTime(vol,t);g.gain.exponentialRampToValueAtTime(0.001,t+dur);
  s.connect(f);f.connect(g);g.connect(AU.sfx);s.start(t,Math.random());s.stop(t+dur+0.05);
}
function tone(f1,f2,dur,type,vol,delay,bus){
  if(!AU.ctx)return;const c=AU.ctx,t=c.currentTime+(delay||0),o=c.createOscillator(),g=c.createGain();
  o.type=type;o.frequency.setValueAtTime(f1,t);o.frequency.exponentialRampToValueAtTime(Math.max(20,f2),t+dur);
  g.gain.setValueAtTime(0.0001,t);g.gain.linearRampToValueAtTime(vol,t+0.008);g.gain.exponentialRampToValueAtTime(0.001,t+dur);
  o.connect(g);g.connect(bus||AU.sfx);o.start(t);o.stop(t+dur+0.05);
}
const sfx={
  pop(){noise(0.06,2400,1.3,0.7);tone(180,60,0.09,'sine',0.4);},
  land(v){v=v==null?1:v;noise(0.12,520,0.7,0.6*v,'lowpass');tone(105,45,0.12,'sine',0.45*v);},
  flick(){noise(0.05,4400,2.5,0.3);},
  trick(){tone(760,1000,0.05,'square',0.035);},
  bank(m){const n=Math.min(5,1+Math.floor(m/2));for(let i=0;i<n;i++){const f=523*Math.pow(1.26,i);tone(f,f*1.01,0.12,'triangle',0.13,i*0.06);}},
  bail(){noise(0.35,260,0.6,0.8,'lowpass');tone(300,70,0.4,'sawtooth',0.08);},
  bump(){noise(0.07,300,1,0.4,'lowpass');},
  collect(){tone(880,880,0.06,'square',0.07);tone(1320,1320,0.1,'square',0.07,0.06);},
  goal(){[0,4,7,12].forEach((s,i)=>{const f=440*Math.pow(2,s/12);tone(f,f,0.16,'triangle',0.15,i*0.08);});},
  cash(){tone(1200,1600,0.05,'square',0.05);tone(1600,2000,0.07,'square',0.05,0.05);},
  special(){for(let i=0;i<5;i++){const f=440*Math.pow(1.19,i*2);tone(f,f,0.13,'square',0.05,i*0.06);}},
  splash(){noise(0.4,900,0.5,0.6,'lowpass');},
  ui(){tone(660,660,0.03,'square',0.03);},
  buy(){[0,7,12].forEach((s,i)=>{const f=660*Math.pow(2,s/12);tone(f,f,0.1,'square',0.05,i*0.05);});},
  deny(){tone(200,150,0.15,'square',0.05);}
};

/* ===== Eigene prozedurale Chiptune-Musik ===== */
const MUS={song:null,step:0,next:0,timer:null};
function midiF(n){return 440*Math.pow(2,(n-69)/12);}
function makeSong(cfg){
  const R=srand(cfg.seed*9301+49297);
  const scales={minor:[0,2,3,5,7,8,10],dorian:[0,2,3,5,7,9,10],major:[0,2,4,5,7,9,11],mixo:[0,2,4,5,7,9,10]};
  const sc=scales[cfg.mood]||scales.minor;
  const progs=[[0,5,3,4],[0,3,4,4],[0,5,2,6],[0,6,5,4],[0,2,5,4],[0,4,5,3],[0,3,6,4]];
  const pick=a=>a[Math.floor(R()*a.length)];
  const kicks=[[1,0,0,0,1,0,0,0,1,0,0,0,1,0,0,0],[1,0,0,0,0,0,1,0,1,0,0,0,0,0,0,0],[1,0,0,1,0,0,1,0,0,0,1,0,0,0,0,0],[1,0,0,0,0,0,0,1,1,0,1,0,0,0,0,0]];
  const snares=[[0,0,0,0,1,0,0,0,0,0,0,0,1,0,0,0],[0,0,0,0,1,0,0,0,0,0,0,0,1,0,0,1]];
  const bassR=[[1,0,0,1,0,0,1,0,1,0,0,1,0,0,1,0],[1,0,1,0,1,0,1,0,1,0,1,0,1,0,1,0],[1,0,0,0,1,0,2,0,1,0,0,0,1,0,2,0]];
  const mel=[];const tones=[0,2,4,4,7,1,3];
  for(let i=0;i<32;i++)mel.push(R()<(i%2?0.18:0.55)?pick(tones)+(R()<0.2?7:0):null);
  return {root:cfg.root||(38+Math.floor(R()*8)),sc,prog:pick(progs),bpm:cfg.bpm,kick:pick(kicks),snare:pick(snares),hat:R()<0.5?1:2,bass:pick(bassR),mel,arp:R()<0.6,swing:R()<0.3?0.12:0};
}
function deg(s,d,oct){const n=s.sc.length,o=Math.floor(d/n),i=((d%n)+n)%n;return s.root+s.sc[i]+12*(o+oct);}
function musicPlay(cfg){
  pendingMusic=cfg;if(!AU.ctx)return;
  if(MUS.cfg===cfg&&MUS.song)return;
  MUS.cfg=cfg;MUS.song=makeSong(cfg);MUS.step=0;MUS.next=AU.ctx.currentTime+0.12;
  if(!MUS.timer)MUS.timer=setInterval(musSchedule,25);
}
function musSchedule(){
  const c=AU.ctx;if(!c||!MUS.song)return;
  const spb=60/MUS.song.bpm/4;
  while(MUS.next<c.currentTime+0.15){musStep(MUS.step,MUS.next+(MUS.step%2?MUS.song.swing*spb:0),spb);MUS.next+=spb;MUS.step++;}
}
function mnote(f,t,dur,type,vol,cut){
  const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.type=type;o.frequency.value=f;
  let out=g;
  if(cut){const fl=c.createBiquadFilter();fl.type='lowpass';fl.frequency.value=cut;o.connect(fl);fl.connect(g);}else o.connect(g);
  g.gain.setValueAtTime(0.0001,t);g.gain.linearRampToValueAtTime(vol,t+0.01);g.gain.exponentialRampToValueAtTime(0.001,t+dur);
  out.connect(AU.mus);o.start(t);o.stop(t+dur+0.05);
}
function mdrum(kind,t){
  const c=AU.ctx;
  if(kind==='k'){const o=c.createOscillator(),g=c.createGain();o.type='sine';o.frequency.setValueAtTime(140,t);o.frequency.exponentialRampToValueAtTime(42,t+0.12);g.gain.setValueAtTime(0.9,t);g.gain.exponentialRampToValueAtTime(0.001,t+0.16);o.connect(g);g.connect(AU.mus);o.start(t);o.stop(t+0.2);}
  else{const s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();s.buffer=AU.nbuf;
    if(kind==='s'){f.type='bandpass';f.frequency.value=1800;f.Q.value=0.8;g.gain.setValueAtTime(0.45,t);g.gain.exponentialRampToValueAtTime(0.001,t+0.14);}
    else{f.type='highpass';f.frequency.value=7000;g.gain.setValueAtTime(kind==='H'?0.16:0.09,t);g.gain.exponentialRampToValueAtTime(0.001,t+(kind==='H'?0.09:0.03));}
    s.connect(f);f.connect(g);g.connect(AU.mus);s.start(t,Math.random()*1.5);s.stop(t+0.2);}
}
function musStep(i,t,spb){
  const s=MUS.song,st=i%16,bar=Math.floor(i/16)%4,sect=Math.floor(i/64)%4,ch=s.prog[bar];
  if(s.kick[st])mdrum('k',t);
  if(s.snare[st]&&sect>0)mdrum('s',t);
  if(sect>0&&(s.hat===2||st%2===0))mdrum(st%4===2?'H':'h',t);
  const b=s.bass[st];if(b)mnote(midiF(deg(s,ch+(b===2?4:0),0)),t,spb*1.7,'triangle',0.32,900);
  if(st===0){for(const k of [0,2,4])mnote(midiF(deg(s,ch+k,2)),t,spb*15,'triangle',0.045,1800);}
  if(s.arp&&st%2===0&&sect!==0){const ar=[0,2,4,7];mnote(midiF(deg(s,ch+ar[(st/2)%4],3)),t,spb*0.9,'square',0.028,2600);}
  const m=s.mel[(i%32)];if(m!=null&&sect>=2)mnote(midiF(deg(s,ch+m,3)),t,spb*1.8,'square',0.045,3200);
}
