'use strict';
/* ===== Konstanten & Hilfsfunktionen ===== */
const VW=480,VH=270,GW=640,GH=360,TOP=80,WALL=999,TAU=Math.PI*2,G=420,GR=180;
const FONT='"Pixelify Sans",ui-monospace,Menlo,monospace';
const clamp=(v,a,b)=>v<a?a:v>b?b:v;
const norm=a=>{a=(a+Math.PI)%TAU;if(a<0)a+=TAU;return a-Math.PI;};
const rnd=(a,b)=>a+Math.random()*(b-a);
const fmt=n=>Math.round(n).toLocaleString('de-DE');
const money=n=>'$'+fmt(n);
const hash2=(x,y)=>{let h=(Math.imul(x|0,374761393)+Math.imul(y|0,668265263))|0;h=Math.imul(h^(h>>>13),1274126177);return ((h^(h>>>16))>>>0)/4294967296;};
const BAYER=[0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5].map(v=>v/16);
function srand(seed){let s=(seed>>>0)||1;return ()=>{s^=s<<13;s>>>=0;s^=s>>>17;s^=s<<5;s>>>=0;return s/4294967296;};}
function hex2rgb(h){h=h.replace('#','');return [parseInt(h.slice(0,2),16),parseInt(h.slice(2,4),16),parseInt(h.slice(4,6),16)];}
function rgbs(a){return 'rgb('+clamp(a[0]|0,0,255)+','+clamp(a[1]|0,0,255)+','+clamp(a[2]|0,0,255)+')';}
function mixc(a,b,k){return [a[0]+(b[0]-a[0])*k,a[1]+(b[1]-a[1])*k,a[2]+(b[2]-a[2])*k];}
function shadeHex(h,k){const a=hex2rgb(h);return rgbs(k<0?mixc(a,[20,12,40],-k):mixc(a,[255,250,240],k));}
const inRect=(o,x,y)=>x>=o.x&&x<o.x+o.w&&y>=o.y&&y<o.y+o.h;
const inArr=(a,x,y)=>x>=a[0]&&x<a[0]+a[2]&&y>=a[1]&&y<a[1]+a[3];
function mk(w,h){const c=document.createElement('canvas');c.width=Math.max(1,w);c.height=Math.max(1,h);const x=c.getContext('2d');x.imageSmoothingEnabled=false;return [c,x];}

/* 3x5-Pixelschrift */
const F3={A:'010101111101101',B:'110101110101110',C:'011100100100011',D:'110101101101110',E:'111100110100111',F:'111100110100100',G:'011100101101011',H:'101101111101101',I:'111010010010111',J:'001001001101010',K:'101101110101101',L:'100100100100111',M:'101111111101101',N:'110101101101101',O:'010101101101010',P:'110101110100100',Q:'010101101110011',R:'110101110101101',S:'011100010001110',T:'111010010010010',U:'101101101101111',V:'101101101101010',W:'101101111111101',X:'101101010101101',Y:'101101010010010',Z:'111001010100111','0':'111101101101111','1':'010110010010111','2':'110001010100111','3':'110001010001110','4':'101101111001001','5':'111100110001110','6':'011100111101111','7':'111001010010010','8':'111101111101111','9':'111101111001110','-':'000000111000000','!':'010010010000010','/':'001001010100100','.':'000000000000010',' ':'000000000000000'};
function ptext(c,str,x,y,col,s){s=s||1;c.fillStyle=col;let cx=x;for(const ch of String(str).toUpperCase()){const q=F3[ch]||F3[' '];for(let i=0;i<15;i++)if(q[i]==='1')c.fillRect(cx+(i%3)*s,y+Math.floor(i/3)*s,s,s);cx+=4*s;}}
function ptextW(str,s){return String(str).length*4*(s||1)-(s||1);}

/* ===== Speicherstand ===== */
const SAVE_KEY='cc_save_v2';
function defaultSave(){return {v:2,cash:0,char:0,board:0,boards:[0],chars:{},goals:{},best:{},music:true,sfx:true,diff:0,tricks:[],track:0};}
function loadSave(){try{const s=JSON.parse(localStorage.getItem(SAVE_KEY)||'null');if(s&&s.v===2)return Object.assign(defaultSave(),s);}catch(e){}return defaultSave();}
let SAVE=loadSave();
function persist(){try{localStorage.setItem(SAVE_KEY,JSON.stringify(SAVE));}catch(e){}}
function charSave(id){if(!SAVE.chars[id])SAVE.chars[id]={up:{},skin:0,skins:[0]};const c=SAVE.chars[id];if(!c.slots)c.slots=JSON.parse(JSON.stringify(DEFAULT_SLOTS));return c;}
function goalsDone(lid){const g=SAVE.goals[lid];return g?Object.keys(g).length:0;}
function totalGoals(){let n=0;for(const k in SAVE.goals)n+=Object.keys(SAVE.goals[k]).length;return n;}
