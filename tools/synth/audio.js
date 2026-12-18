'use strict';
/* ===== Audio: SFX-Bus + Musik-Bus ===== */
const AU={ctx:null,master:null,sfx:null,mus:null,nbuf:null,rollG:null,rollF:null,grindG:null,gtrO:null,gtrM:null,crackle:null};
function audioInit(){
  if(AU.ctx){if(AU.ctx.state==='suspended')AU.ctx.resume();return;}
  try{
    const c=new (window.AudioContext||window.webkitAudioContext)();AU.ctx=c;
    const comp=c.createDynamicsCompressor();comp.threshold.value=-14;comp.ratio.value=3.5;comp.connect(c.destination);
    AU.master=c.createGain();AU.master.gain.value=0.9;AU.master.connect(comp);
    AU.sfx=c.createGain();AU.sfx.gain.value=SAVE.sfx?0.55:0;AU.sfx.connect(AU.master);
    AU.mus=c.createGain();AU.mus.gain.value=SAVE.music?0.5:0;AU.mus.connect(AU.master);
    const len=c.sampleRate*2;AU.nbuf=c.createBuffer(1,len,c.sampleRate);
    const d=AU.nbuf.getChannelData(0);for(let i=0;i<len;i++)d[i]=Math.random()*2-1;
    const loop=(type,freq,q)=>{const s=c.createBufferSource();s.buffer=AU.nbuf;s.loop=true;const f=c.createBiquadFilter();f.type=type;f.frequency.value=freq;f.Q.value=q;const g=c.createGain();g.gain.value=0;s.connect(f);f.connect(g);g.connect(AU.sfx);s.start();return [g,f];};
    [AU.rollG,AU.rollF]=loop('lowpass',380,0.7);[AU.grindG]=loop('bandpass',2600,3);
    /* Gitarren-Ketten: Verzerrer -> Cabinet-Filter */
    const curve=k=>{const n=2048,a=new Float32Array(n);for(let i=0;i<n;i++){const x=i*2/n-1;a[i]=(1+k)*x/(1+k*Math.abs(x));}return a;};
    const chain=(drive,cut,vol)=>{const inp=c.createGain();inp.gain.value=1;const sh=c.createWaveShaper();sh.curve=curve(drive);sh.oversample='2x';const hp=c.createBiquadFilter();hp.type='highpass';hp.frequency.value=90;const lp=c.createBiquadFilter();lp.type='lowpass';lp.frequency.value=cut;lp.Q.value=0.8;const pk=c.createBiquadFilter();pk.type='peaking';pk.frequency.value=1400;pk.gain.value=4;const out=c.createGain();out.gain.value=vol;inp.connect(sh);sh.connect(hp);hp.connect(lp);lp.connect(pk);pk.connect(out);out.connect(AU.mus);return inp;};
    AU.gtrO=chain(18,3800,0.16);AU.gtrM=chain(16,1300,0.2);AU.gtrF=chain(40,2600,0.13);
    musicKick();
  }catch(e){AU.ctx=null;}
}
function setRoll(v){if(!AU.ctx)return;const t=AU.ctx.currentTime;AU.rollG.gain.setTargetAtTime(v*0.4,t,0.08);AU.rollF.frequency.setTargetAtTime(220+v*520,t,0.1);}
function setGrind(on){if(!AU.ctx)return;AU.grindG.gain.setTargetAtTime(on?0.18:0,AU.ctx.currentTime,on?0.015:0.06);}
function setVolumes(){if(!AU.ctx)return;const t=AU.ctx.currentTime;AU.sfx.gain.setTargetAtTime(SAVE.sfx?0.55:0,t,0.05);AU.mus.gain.setTargetAtTime(SAVE.music?0.5:0,t,0.1);}
function noise(dur,freq,q,vol,type,delay,bus){
  if(!AU.ctx)return;const c=AU.ctx,t=c.currentTime+(delay||0),s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();
  s.buffer=AU.nbuf;f.type=type||'bandpass';f.frequency.value=freq;f.Q.value=q;
  g.gain.setValueAtTime(vol,t);g.gain.exponentialRampToValueAtTime(0.001,t+dur);
  s.connect(f);f.connect(g);g.connect(bus||AU.sfx);s.start(t,Math.random());s.stop(t+dur+0.05);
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
  trick(){tone(760,1000,0.05,'square',0.03);},
  bank(m){const n=Math.min(5,1+Math.floor(m/2));for(let i=0;i<n;i++){const f=523*Math.pow(1.26,i);tone(f,f*1.01,0.12,'triangle',0.12,i*0.06);}},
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

/* ===== Jukebox: 10 eigene Instrumental-Tracks (synthetisch, erfundene Bands) ===== */
const TRACKS=[
  {title:'Kickflip Kids',artist:'Grip Tape Riot',genre:'Punkrock',style:'punk',bpm:172,root:52,mode:'major',seed:11},
  {title:'Concrete Waves',artist:'Night Bus Club',genre:'Indie Rock',style:'indie',bpm:124,root:50,mode:'major',seed:23},
  {title:'Boom Bap Bowl',artist:'MC Kugellager',genre:'Hip-Hop',style:'boombap',bpm:92,root:45,mode:'minor',seed:37},
  {title:'Ledge Lords',artist:'808 Haie',genre:'Trap',style:'trap',bpm:140,root:41,mode:'minor',seed:41},
  {title:'Rail Riot',artist:'Halfpipe Heroes',genre:'Hard Rock',style:'hardrock',bpm:132,root:40,mode:'minor',seed:53},
  {title:'Sunset Session',artist:'Polaroid Kids',genre:'Indie Pop',style:'indiepop',bpm:114,root:53,mode:'major',seed:67},
  {title:'Bordstein Cypher',artist:'Bordstein Kollektiv',genre:'Rap-Beat',style:'rap',bpm:96,root:43,mode:'minor',seed:71},
  {title:'Wheelbite Boogie',artist:'The Wheelbites',genre:'Garage Rock',style:'garage',bpm:150,root:45,mode:'mixo',seed:83},
  {title:'Neon Owls',artist:'Lo-Fi Plaza',genre:'Lo-Fi Hip-Hop',style:'lofi',bpm:80,root:48,mode:'dorian',seed:97},
  {title:'Final Grind',artist:'Bailout',genre:'Skate Punk',style:'skatepunk',bpm:186,root:40,mode:'minor',seed:101},
  {title:'Grind Time Ghosts',artist:'Kugellager Crew',genre:'Post-Punk',style:'indie',bpm:138,root:47,mode:'minor',seed:113},
  {title:'Manual Mondays',artist:'Coping Club',genre:'Lo-Fi Hip-Hop',style:'lofi',bpm:84,root:46,mode:'dorian',seed:127},
  {title:'Bowl Burner',artist:'Grip Tape Riot',genre:'Skate Punk',style:'skatepunk',bpm:178,root:45,mode:'major',seed:131},
  {title:'Nachtschicht',artist:'808 Haie',genre:'Trap',style:'trap',bpm:146,root:44,mode:'minor',seed:149},
  {title:'Pool Party Panic',artist:'The Wheelbites',genre:'Surf-Garage',style:'garage',bpm:160,root:50,mode:'mixo',seed:157},
  {title:'Asphalt Anthem',artist:'Halfpipe Heroes',genre:'Hard Rock',style:'hardrock',bpm:126,root:42,mode:'minor',seed:163}
];
const SCALES={major:[0,2,4,5,7,9,11],minor:[0,2,3,5,7,8,10],dorian:[0,2,3,5,7,9,10],mixo:[0,2,4,5,7,9,10]};
const MUS={song:null,bar:0,step:0,next:0,timer:null,gapUntil:0,idx:0,changedAt:0};
const midiF=n=>440*Math.pow(2,(n-69)/12);
function buildSong(tr){
  const R=srand(tr.seed*7919+17),pick=a=>a[Math.floor(R()*a.length)];
  const majP=[[0,4,5,3],[0,5,3,4],[0,3,0,4],[5,3,0,4],[0,4,3,3]],minP=[[0,5,2,6],[0,6,5,4],[0,3,4,4],[0,5,3,4],[0,2,5,4]];
  const P=tr.mode==='major'||tr.mode==='mixo'?majP:minP;
  const prog={intro:pick(P),verse:pick(P),chorus:pick(P),bridge:pick(P),outro:null};prog.outro=prog.chorus;
  const target=Math.round(180*tr.bpm/240),secs=[];
  const add=(type,n)=>{for(let i=0;i<n;i++)secs.push({type,i,len:n});};
  add('intro',4);let cyc=0;
  while(secs.length<target-12){add('verse',8);add('chorus',8);cyc++;if(cyc===2)add('bridge',8);}
  add('chorus',8);add('outro',4);
  const motif=()=>{const m=[];for(let i=0;i<32;i++)m.push(R()<(i%4===0?0.7:i%2?0.22:0.45)?pick([0,1,2,2,4,4,5,7,7,9]):null);return m;};
  return {tr,sc:SCALES[tr.mode],prog,secs,mel:{verse:motif(),chorus:motif(),bridge:motif()},bars:secs.length,swing:tr.style==='boombap'||tr.style==='lofi'||tr.style==='rap'?0.2:tr.style==='garage'?0.14:0};
}
function deg(s,d,oct){const n=s.sc.length,o=Math.floor(d/n),i=((d%n)+n)%n;return s.tr.root+s.sc[i]+12*(o+oct);}
function chordNotes(s,dg,oct){return [deg(s,dg,oct),deg(s,dg+2,oct),deg(s,dg+4,oct)];}
function musicKick(){if(!AU.ctx)return;if(!MUS.timer)MUS.timer=setInterval(musSchedule,25);if(!MUS.song)musicSelect(SAVE.track||0);}
function musicSelect(i){MUS.idx=(i+TRACKS.length)%TRACKS.length;SAVE.track=MUS.idx;MUS.song=buildSong(TRACKS[MUS.idx]);MUS.bar=0;MUS.step=0;MUS.gapUntil=0;MUS.changedAt=performance.now();if(AU.ctx)MUS.next=AU.ctx.currentTime+0.15;}
function musicNext(){musicSelect(MUS.idx+1);}
function nowPlaying(){return TRACKS[MUS.idx];}
function musSchedule(){
  const c=AU.ctx;if(!c||!MUS.song)return;
  if(MUS.gapUntil){if(c.currentTime<MUS.gapUntil)return;musicSelect(MUS.idx+1);MUS.next=c.currentTime+0.05;}
  const s=MUS.song,spb=60/s.tr.bpm/4;
  while(MUS.next<c.currentTime+0.18){
    if(MUS.bar>=s.bars){MUS.gapUntil=MUS.next+3;return;}
    const sw=(MUS.step%2)?s.swing*spb:0;
    if(SAVE.music)musStep(s,MUS.bar,MUS.step,MUS.next+sw,spb);
    MUS.next+=spb;MUS.step++;if(MUS.step>=16){MUS.step=0;MUS.bar++;}
  }
}
/* Instrumente */
function env(g,t,a,peak,dec,sus){g.gain.setValueAtTime(0.0001,t);g.gain.linearRampToValueAtTime(peak,t+a);g.gain.exponentialRampToValueAtTime(Math.max(0.0002,sus||0.0002),t+a+dec);}
function osc(type,f,t,dur,vol,dest,cut,detune){
  const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.type=type;o.frequency.value=f;if(detune)o.detune.value=detune;
  let n=o;if(cut){const fl=c.createBiquadFilter();fl.type='lowpass';fl.frequency.value=cut;o.connect(fl);n=fl;}
  n.connect(g);g.gain.setValueAtTime(0.0001,t);g.gain.linearRampToValueAtTime(vol,t+0.006);g.gain.exponentialRampToValueAtTime(0.0002,t+dur);
  g.connect(dest||AU.mus);o.start(t);o.stop(t+dur+0.05);return o;
}
function nz(t,dur,vol,type,freq,q,dest,off){const c=AU.ctx,s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();s.buffer=AU.nbuf;f.type=type;f.frequency.value=freq;f.Q.value=q||0.7;g.gain.setValueAtTime(vol,t);g.gain.exponentialRampToValueAtTime(0.0002,t+dur);s.connect(f);f.connect(g);g.connect(dest||AU.mus);s.start(t,off==null?Math.random()*1.5:off);s.stop(t+dur+0.05);}
const DR={
  kick(t,v,soft){const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.type='sine';o.frequency.setValueAtTime(soft?120:160,t);o.frequency.exponentialRampToValueAtTime(42,t+0.11);g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(0.001,t+(soft?0.22:0.3));o.connect(g);g.connect(AU.mus);o.start(t);o.stop(t+0.35);if(!soft)nz(t,0.02,v*0.4,'highpass',3000,0.5);},
  snare(t,v,soft){nz(t,soft?0.12:0.18,v*0.7,'bandpass',soft?1500:1900,0.7);const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.type='triangle';o.frequency.setValueAtTime(220,t);o.frequency.exponentialRampToValueAtTime(150,t+0.08);g.gain.setValueAtTime(v*0.5,t);g.gain.exponentialRampToValueAtTime(0.001,t+0.1);o.connect(g);g.connect(AU.mus);o.start(t);o.stop(t+0.12);},
  clap(t,v){for(let i=0;i<3;i++)nz(t+i*0.011,0.05+i*0.04,v*0.55,'bandpass',1300,1.1);},
  hat(t,v,open){nz(t,open?0.22:0.035,v,'highpass',open?6500:8000,0.6);},
  crash(t,v){nz(t,1.4,v,'highpass',5000,0.4);},
  rim(t,v){nz(t,0.03,v,'bandpass',3200,4);},
  tom(t,v,f){const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.type='sine';o.frequency.setValueAtTime(f,t);o.frequency.exponentialRampToValueAtTime(f*0.6,t+0.2);g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(0.001,t+0.25);o.connect(g);g.connect(AU.mus);o.start(t);o.stop(t+0.3);}
};
function gtr(notes,t,dur,chain,vol){for(const n of notes){const f=midiF(n);osc('sawtooth',f,t,dur,vol,chain,null,-7);osc('sawtooth',f,t,dur,vol*0.8,chain,null,8);}}
function bass(n,t,dur,vol,type,cut){osc(type||'sawtooth',midiF(n),t,dur,vol,AU.mus,cut||700);if(!type||type==='sawtooth')osc('sine',midiF(n),t,dur,vol*0.7,AU.mus);}
function sub808(n,t,dur,vol,glideFrom){const c=AU.ctx,o=c.createOscillator(),g=c.createGain();o.type='sine';const f=midiF(n);o.frequency.setValueAtTime(glideFrom?midiF(glideFrom):f*1.02,t);o.frequency.exponentialRampToValueAtTime(f,t+(glideFrom?0.12:0.03));g.gain.setValueAtTime(vol,t);g.gain.exponentialRampToValueAtTime(0.001,t+dur);o.connect(g);g.connect(AU.mus);o.start(t);o.stop(t+dur+0.05);}
function keys(notes,t,dur,vol){for(const n of notes){const f=midiF(n);osc('sine',f,t,dur,vol);osc('triangle',f*2,t,dur*0.5,vol*0.25);}}
function pluck(n,t,vol,cut){osc('square',midiF(n),t,0.22,vol,AU.mus,cut||2200);osc('triangle',midiF(n)*2,t,0.12,vol*0.4);}
function lead(n,t,dur,vol,type){osc(type||'square',midiF(n),t,dur,vol,AU.mus,3200,4);}
function musStep(s,bar,st,t,spb){
  const sec=s.secs[bar],type=sec.type,sty=s.tr.style,pr=s.prog[type],ch=pr[sec.i%4],lastBar=sec.i===sec.len-1,first=sec.i===0;
  const chorus=type==='chorus',intro=type==='intro',outro=type==='outro',bridge=type==='bridge';
  const V=chorus?1:intro?0.6:0.85;
  const crashAt=st===0&&first&&(chorus||bridge);
  const fill=lastBar&&st>=12&&!outro;
  if(sty==='punk'||sty==='skatepunk'){
    const sp=sty==='skatepunk';
    if(crashAt)DR.crash(t,0.35);
    if(!intro||sec.i>=2){
      if(fill){DR.snare(t,0.6);if(st%2)DR.tom(t,0.5,140-st*4);}
      else{if(st%8===0||(chorus&&sp&&st%2===0))DR.kick(t,chorus&&sp?0.55:0.9);if(st===4||st===12)DR.snare(t,0.8);if(st%2===0)DR.hat(t,chorus?0.12:0.09,chorus&&st%4===2);}
    }
    const pc=[deg(s,ch,0)+12,deg(s,ch,0)+19,deg(s,ch,0)+24];
    if(sp&&!chorus&&!intro){gtr(pc.slice(0,2),t,spb*0.8,AU.gtrM,0.5);}
    else if(st%2===0)gtr(pc,t,spb*(chorus?1.9:1.2),chorus?AU.gtrO:AU.gtrM,0.42);
    if(st%2===0&&!intro)bass(deg(s,ch,-1)+12,t,spb*1.6,0.32);
    if(bridge&&s.mel.bridge[(bar*4+(st>>2))%32]!=null&&st%4===0)lead(deg(s,ch+s.mel.bridge[(bar*4+(st>>2))%32],2),t,spb*3.5,0.07,'sawtooth');
  }else if(sty==='hardrock'||sty==='garage'){
    if(crashAt)DR.crash(t,0.35);
    const kp=sty==='garage'?[1,0,0,0,0,0,1,0,1,0,0,0,0,0,0,0]:[1,0,0,1,0,0,1,0,1,0,1,0,0,0,0,0];
    if(!intro){if(fill){if(st%2===0)DR.tom(t,0.6,160-st*5);}else{if(kp[st])DR.kick(t,0.9);if(st===4||st===12)DR.snare(t,0.85);if(st%2===0)DR.hat(t,0.09,chorus&&st===14);}}
    const r=deg(s,ch,0)+12;
    if(chorus||bridge){if(st%4===0)gtr([r,r+7,r+12],t,spb*3.8,AU.gtrO,0.42);}
    else{const rf=sty==='garage'?[1,0,1,1,0,1,0,1,1,0,1,1,0,1,0,1]:[1,1,1,1,2,0,1,1,2,0,1,1,1,1,2,0];const v=rf[st];if(v===1)gtr([r,r+7],t,spb*0.7,AU.gtrM,0.45);else if(v===2)gtr([r,r+7,r+12],t,spb*1.8,sty==='garage'?AU.gtrF:AU.gtrO,0.38);}
    if(!intro&&st%2===0)bass(deg(s,ch,-1)+12,t,spb*1.7,0.34);
    if(chorus&&st%4===0){const m=s.mel.chorus[(bar%2)*16+st>>1];if(m!=null)lead(deg(s,ch+m,2),t,spb*3.6,0.06,'sawtooth');}
  }else if(sty==='indie'||sty==='indiepop'){
    if(crashAt)DR.crash(t,0.25);
    if(!intro||sec.i>=2){
      if(fill&&st%2===0)DR.snare(t,0.45+st*0.03);
      else{if(chorus?st%4===0:(st===0||st===8||st===10))DR.kick(t,0.85);if(st===4||st===12)DR.snare(t,0.7);DR.hat(t,st%2?0.04:0.07,chorus&&st%4===2);}
    }
    const arp=[0,2,4,7,4,2,0,4];pluck(deg(s,ch+arp[st%8],2),t,sty==='indiepop'?0.07:0.08,sty==='indiepop'?1800:2600);
    if(chorus&&st%8===0&&sty==='indie')gtr(chordNotes(s,ch,1),t,spb*7.5,AU.gtrO,0.16);
    if(st===0&&sty==='indiepop')keys(chordNotes(s,ch,1),t,spb*15,0.05);
    if(!intro&&st%2===0)bass(deg(s,ch,-1)+12,t,spb*1.8,0.28,'square',600);
    if((chorus||(sty==='indiepop'&&type==='verse'))&&st%2===0){const m=s.mel[chorus?'chorus':'verse'][((bar%2)*16+st)>>1];if(m!=null)lead(deg(s,ch+m,2),t,spb*1.8,0.07,sty==='indiepop'?'triangle':'square');}
  }else if(sty==='boombap'||sty==='rap'||sty==='lofi'){
    const lo=sty==='lofi',kp=sty==='rap'?[1,0,0,1,0,0,0,1,0,0,1,0,0,0,0,0]:[1,0,0,0,0,0,0,1,0,0,1,0,0,0,0,0];
    if(!intro||lo){if(kp[st])DR.kick(t,lo?0.6:0.95,lo);if(st===4||st===12)DR.snare(t,lo?0.45:0.8,lo);if(st%2===0)DR.hat(t,lo?0.04:0.07,false);if(!lo&&st===14&&chorus)DR.hat(t,0.05,true);}
    if(st===0)keys(lo?[deg(s,ch,1),deg(s,ch+2,1),deg(s,ch+4,1),deg(s,ch+6,1)]:chordNotes(s,ch,1),t,spb*(lo?15:3),lo?0.07:0.08);
    if(!lo&&st===10)keys(chordNotes(s,ch,1),t,spb*2,0.06);
    if(kp[st]&&!intro)bass(deg(s,ch,-1),t,spb*(lo?6:3),0.42,'triangle',500);
    if(lo&&st===8&&chorus){const m=s.mel.chorus[(bar*2)%32];if(m!=null)lead(deg(s,ch+m,2),t,spb*6,0.05,'triangle');}
    if(sty==='rap'&&chorus&&st%4===2){const m=s.mel.chorus[(bar*4+(st>>2))%32];if(m!=null)lead(deg(s,ch+m,2),t,spb*1.5,0.05,'square');}
    if(lastBar&&st===14&&!lo&&!intro){const c=AU.ctx,o=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain();o.buffer=AU.nbuf;f.type='bandpass';f.Q.value=6;f.frequency.setValueAtTime(400,t);f.frequency.exponentialRampToValueAtTime(3000,t+0.12);f.frequency.exponentialRampToValueAtTime(600,t+0.24);g.gain.setValueAtTime(0.35,t);g.gain.exponentialRampToValueAtTime(0.001,t+0.26);o.connect(f);f.connect(g);g.connect(AU.mus);o.start(t,0.3);o.stop(t+0.3);}
    if(st%4===0&&Math.random()<(lo?0.8:0.4))nz(t+Math.random()*spb*3,0.01,0.05,'highpass',2500,0.5);
  }else if(sty==='trap'){
    const hb=!intro;
    if(hb){
      const roll=lastBar&&st>=12;
      if(roll){for(let k=0;k<3;k++)DR.hat(t+k*spb/3,0.06,false);}else DR.hat(t,st%2?0.045:0.07,false);
      if(st===8)DR.clap(t,0.9);
      const kp=[1,0,0,0,0,0,1,0,0,0,1,0,0,0,0,0];
      if(kp[st]){DR.kick(t,0.6);sub808(deg(s,ch,-1),t,spb*(st===0?6:3.5),0.6,st===10&&Math.random()<0.5?deg(s,ch,-1)+5:null);}
    }else if(st===0)sub808(deg(s,ch,-1),t,spb*12,0.35);
    if(st===0)keys(chordNotes(s,ch,1),t,spb*15,0.035);
    if(st%2===0){const m=s.mel[chorus?'chorus':'verse'][((bar%2)*16+st)>>1];if(m!=null&&(chorus||st%4===0))osc('triangle',midiF(deg(s,ch+m,3)),t,spb*1.6,0.07,AU.mus);}
  }
}
