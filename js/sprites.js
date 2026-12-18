'use strict';
/* ===== Skater-Sprites aus deinem Artwork: laden, umfärben, cachen ===== */
let ARTIMG=null,PORTIMG=null;
function loadImg(src){return new Promise((res,rej)=>{const i=new Image();i.onload=()=>res(i);i.onerror=rej;i.src=src;});}
function loadArt(){return Promise.all([loadImg(ART.atlas),loadImg(ART.portrait)]).then(([a,b])=>{ARTIMG=a;PORTIMG=b;});}
function rgb2hsv(r,g,b){r/=255;g/=255;b/=255;const mx=Math.max(r,g,b),mn=Math.min(r,g,b),d=mx-mn;let h=0;if(d){if(mx===r)h=((g-b)/d)%6;else if(mx===g)h=(b-r)/d+2;else h=(r-g)/d+4;h*=60;if(h<0)h+=360;}return [h,mx?d/mx:0,mx];}
function hsv2rgb(h,s,v){const c=v*s,x=c*(1-Math.abs((h/60)%2-1)),m=v-c;let r,g,b;if(h<60)[r,g,b]=[c,x,0];else if(h<120)[r,g,b]=[x,c,0];else if(h<180)[r,g,b]=[0,c,x];else if(h<240)[r,g,b]=[0,x,c];else if(h<300)[r,g,b]=[x,0,c];else [r,g,b]=[c,0,x];return [(r+m)*255,(g+m)*255,(b+m)*255];}
function classify(h,s,v){
  if(v<0.2)return null;
  if(h>=212&&h<=238&&s>=0.55&&v>=0.3)return 'hair';
  if((h>=328||h<=25)&&s<0.42&&v>=0.55)return 'skin';
  if(s<0.15&&v>=0.6)return 'shirt';
  if((h>=312||h<=15)&&s>=0.5&&v>=0.28)return 'acc';
  if(h>=278&&h<=352&&s>=0.22&&v>=0.2&&v<0.55)return 'pants';
  if(h>=236&&h<=278&&s<0.56&&v>=0.2)return 'jacket';
  return null;
}
function recolorCanvas(src,sx,sy,w,h,c,board,boardFrom){
  const [cv,x]=mk(w,h);x.drawImage(src,sx,sy,w,h,0,0,w,h);
  const id=x.getImageData(0,0,w,h),d=id.data;
  for(let y=0;y<h;y++)for(let X=0;X<w;X++){
    const i=(y*w+X)*4;if(!d[i+3])continue;
    const [hh,ss,vv]=rgb2hsv(d[i],d[i+1],d[i+2]);
    let k=classify(hh,ss,vv);
    if(board&&boardFrom!=null&&y>=boardFrom&&(k==='acc'||k==='pants'||((hh>=280||hh<=25)&&ss>0.25&&vv>=0.2))){const q=hsv2rgb(board.h,Math.min(1,ss*board.s/0.6),Math.min(1,vv*board.vm));d[i]=q[0];d[i+1]=q[1];d[i+2]=q[2];continue;}
    const t=k&&c[k];if(!t)continue;
    const q=hsv2rgb(t[0]%360,t[1]===0?0:Math.min(1,t[1]*(k==='skin'?1:Math.max(0.5,ss/0.6))),Math.min(1,vv*t[2]));
    d[i]=q[0];d[i+1]=q[1];d[i+2]=q[2];
  }
  x.putImageData(id,0,0);return cv;
}
function mirror(c){const [m,x]=mk(c.width,c.height);x.translate(c.width,0);x.scale(-1,1);x.drawImage(c,0,0);return m;}
const SKSET=new Map();
function skaterSet(ch,skin,boardIdx){
  const key=ch.id+'|'+skin+'|'+boardIdx;let s=SKSET.get(key);if(s)return s;
  const c=(ch.skins[skin]||ch.skins[0]).c,bd=BOARDS[boardIdx]||BOARDS[0];
  s={R:[],L:[]};
  ART.frames.forEach((f,i)=>{const bf=i>=7&&i<=15?(i===13||i===14?f.ay-12:f.ay-7):null;const cv=recolorCanvas(ARTIMG,f.x,f.y,f.w,f.h,c,bd,bf);s.R.push(cv);s.L.push(mirror(cv));});
  SKSET.set(key,s);return s;
}
const PORT=new Map();
function portrait(ch,skin){const key=ch.id+'|'+skin;let p=PORT.get(key);if(p)return p;p=recolorCanvas(PORTIMG,0,0,PORTIMG.width,PORTIMG.height,(ch.skins[skin]||ch.skins[0]).c,null,null);PORT.set(key,p);return p;}
/* Frame-Rollen */
const FR={idle:0,idle2:1,idle3:2,run:6,push:7,ride:9,low:10,ride2:11,bal:12,up:13,down:14,tuck:15,squat:16,stumble:4};
function drawSkater(g,ch,skin,boardIdx,frame,left,sx,sy,alpha){
  const s=skaterSet(ch,skin,boardIdx),f=ART.frames[frame],cv=(left?s.L:s.R)[frame];
  const ax=left?f.w-1-f.ax:f.ax;
  if(alpha!=null)g.globalAlpha=alpha;g.drawImage(cv,Math.round(sx-ax),Math.round(sy-f.ay));if(alpha!=null)g.globalAlpha=1;
}
/* Seitenansicht-Board für Flip-Animationen (im Stil deines Boards) */
function drawSideBoard(g,cx,cy,ws,ls,tilt,boardIdx){
  const bd=BOARDS[boardIdx]||BOARDS[0],rim=rgbs(hsv2rgb(bd.h,bd.s,Math.min(1,0.75*bd.vm))),rimD=rgbs(hsv2rgb(bd.h,bd.s,Math.min(1,0.45*bd.vm)));
  const L=Math.max(2,Math.round(13*Math.abs(ls))),th=Math.max(1,Math.round(3*Math.abs(ws))),under=ws<0;
  for(let i=-L;i<=L;i++){
    const yy=Math.round(cy+i*tilt);
    g.fillStyle='#120f22';g.fillRect(cx+i,yy-th,1,th+2);
    g.fillStyle=under?rim:'#2a2236';g.fillRect(cx+i,yy-th+1,1,th);
    if(Math.abs(i)<L-1){g.fillStyle=under?rimD:rim;g.fillRect(cx+i,under?yy-th+1:yy,1,1);}
  }
  if(Math.abs(ws)>0.4&&Math.abs(ls)>0.5){const wy=under?cy-th-2:cy+2;g.fillStyle='#e8dcd0';for(const wx of [-9,8]){g.fillRect(cx+Math.round(wx*ls),Math.round(wy+wx*tilt),2,2);}}
}
/* Item-Icons */
const ICONS=new Map();
function itemIcon(kind){
  let c=ICONS.get(kind);if(c)return c;let x;[c,x]=mk(14,14);const F=(col,X,Y,W,H)=>{x.fillStyle=col;x.fillRect(X,Y,W,H);};
  switch(kind){
    case 'wrench':F('#ffcc4d',3,8,2,2);F('#ffcc4d',5,6,2,2);F('#ffcc4d',7,4,2,2);F('#ffcc4d',7,1,5,2);F('#ffcc4d',7,1,2,4);F('#ffcc4d',10,1,2,4);F('#fff1b0',7,4,1,1);break;
    case 'book':F('#3a7bd5',2,2,10,10);F('#5f9cf0',2,2,10,2);F('#ffffff',3,4,8,1);F('#ffffff',3,6,6,1);F('#ffd166',9,2,2,10);break;
    case 'ring':F('#ff5a4a',3,2,8,2);F('#ff5a4a',3,10,8,2);F('#ff5a4a',2,3,2,8);F('#ff5a4a',10,3,2,8);F('#ffffff',2,6,2,2);F('#ffffff',10,6,2,2);F('#ffffff',6,2,2,2);F('#ffffff',6,10,2,2);break;
    case 'bag':F('#ff6b81',3,5,8,8);F('#ff99aa',3,5,8,2);F('#2a1a30',5,2,1,3);F('#2a1a30',8,2,1,3);F('#2a1a30',5,2,4,1);break;
    case 'bearing':disc(x,7,7,5,'#c9d0de');disc(x,7,7,3,'#4a5068');disc(x,7,7,1,'#f4f7fc');F('#ffffff',5,3,2,1);break;
    case 'neon':F('#ff4fd8',2,5,10,4);F('#ffc0f0',3,6,8,2);F('#888',1,5,1,4);F('#888',12,5,1,4);break;
    case 'spray':F('#3ddc97',4,4,6,9);F('#7ff0c0',4,4,2,9);F('#dddddd',5,1,4,3);F('#222222',6,0,2,1);break;
    case 'feather':for(let i=0;i<9;i++)F(i%2?'#dfe6f0':'#ffffff',3+i,10-i,3,2);F('#8a94a8',2,11,2,2);break;
    case 'crystal':F('#bff9ff',6,1,2,12);F('#bff9ff',1,6,12,2);F('#ffffff',3,3,2,2);F('#ffffff',9,9,2,2);F('#ffffff',9,3,2,2);F('#ffffff',3,9,2,2);break;
    case 'gear':disc(x,7,7,5,'#c0c4cc');for(const [a,b] of [[6,0],[6,12],[0,6],[12,6],[2,2],[10,10],[10,2],[2,10]])F('#c0c4cc',a,b,2,2);disc(x,7,7,2,'#4a5068');break;
    case 'tape':F('#3b3550',1,3,12,8);F('#ffd166',2,4,10,3);F('#f6f4ff',3,8,2,2);F('#f6f4ff',9,8,2,2);break;
  }
  outline(c,'#141228');ICONS.set(kind,c);return c;
}
