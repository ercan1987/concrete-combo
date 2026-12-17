'use strict';
/* ===== Skater-Sprites (vorgerendert + gecacht, mit Outline) ===== */
const SPR=new Map();
const POSES={stand:{leg:6,arms:'down'},crouch:{leg:4,arms:'down'},deep:{leg:3,arms:'out'},air:{leg:4,arms:'up'},grab:{leg:2,arms:'grab'},balL:{leg:5,arms:'out',bal:-1},bal:{leg:5,arms:'out',bal:0},balR:{leg:5,arms:'out',bal:1},push:{leg:6,arms:'down',push:1}};
function skaterFrame(ch,skin,face,pose,glow){
  const key=ch.id+'|'+skin+'|'+face+'|'+pose+'|'+(glow?1:0);let f=SPR.get(key);if(f)return f;
  if(pose==='lie'){const s=skaterFrame(ch,skin,1,'stand',false),[c,x]=mk(34,26);x.translate(30,4);x.rotate(Math.PI/2);x.drawImage(s,0,0);SPR.set(key,c);return c;}
  const P=ch.skins[skin].c,PO=POSES[pose]||POSES.stand,[c,x]=mk(26,34);
  const F=(col,X,Y,W,H)=>{x.fillStyle=col;x.fillRect(X,Y,W,H);};
  const dk=(k,a)=>shadeHex(P[k],-(a||0.22)),lt=(k,a)=>shadeHex(P[k],a||0.18);
  const side=face===1||face===3,back=face===2,cx=13,fy=32,Lg=PO.leg;
  const hy=fy-2-Lg-2,ty=hy-7,hd=ty-10;
  if(!side){
    F(P.shoe,cx-6,fy-2,5,2);F(P.shoe,cx+1,fy-2,5,2);F(dk('shoe',0.35),cx-6,fy-1,5,1);F(dk('shoe',0.35),cx+1,fy-1,5,1);
    F(P.pants,cx-5,fy-2-Lg,4,Lg);F(P.pants,cx+1,fy-2-Lg,4,Lg);F(dk('pants'),cx-5,fy-2-Lg,1,Lg);F(dk('pants'),cx+4,fy-2-Lg,1,Lg);
    F(P.pants,cx-5,hy,10,2);F(dk('pants',0.35),cx-5,hy,10,1);
    F(P.top,cx-5,ty,10,7);F(lt('top'),cx-5,ty,3,3);F(dk('top'),cx+3,ty,2,7);F(dk('top',0.3),cx-5,ty+6,10,1);
    if(!back){F(P.acc,cx-1,ty+2,2,3);F(P.skin,cx-1,ty,2,1);}
    const b=PO.bal||0;
    if(PO.arms==='out'){F(P.top,cx-9,ty+1-b,4,2);F(P.top,cx+5,ty+1+b,4,2);F(P.skin,cx-11,ty-b,2,2);F(P.skin,cx+9,ty+b,2,2);}
    else if(PO.arms==='up'){F(P.top,cx-8,ty-2,2,4);F(P.top,cx+6,ty-2,2,4);F(P.skin,cx-8,ty-4,2,2);F(P.skin,cx+6,ty-4,2,2);}
    else if(PO.arms==='grab'){F(P.top,cx-7,ty+1,2,4);F(P.skin,cx-7,ty+5,2,2);F(P.top,cx+5,ty+1,2,4);F(P.skin,cx+5,ty+5,2,fy-ty-7);}
    else{F(P.top,cx-7,ty+1,2,4);F(P.top,cx+5,ty+1,2,4);F(P.skin,cx-7,ty+5,2,2);F(P.skin,cx+5,ty+5,2,2);}
    F(P.skin,cx-6,hd+1,12,9);F(P.skin,cx-5,hd,10,11);F(shadeHex(P.skin,-0.12),cx+4,hd+2,2,7);
    if(!back){
      F('#231a36',cx-4,hd+4,2,3);F('#231a36',cx+2,hd+4,2,3);F('#ffffff',cx-4,hd+4,1,1);F('#ffffff',cx+2,hd+4,1,1);
      F('#ff9aa8',cx-5,hd+7,2,1);F('#ff9aa8',cx+3,hd+7,2,1);F(shadeHex(P.skin,-0.35),cx-1,hd+8,2,1);
    }else{F(P.hair,cx-6,hd+1,12,9);F(P.hair,cx-5,hd,10,10);F(dk('hair'),cx-5,hd+8,10,1);}
    if(ch.hair==='long'){F(P.hair,cx-7,hd+2,2,10);F(P.hair,cx+5,hd+2,2,10);}
    if(ch.hair==='ponytail'&&back)F(P.hair,cx-1,hd+8,2,7);
    if(ch.hair==='beard'&&!back){F(P.hair,cx-5,hd+7,10,3);F(P.hair,cx-3,hd+10,6,1);F(shadeHex(P.skin,-0.35),cx-1,hd+8,2,1);}
    const h=ch.hat;
    if(h==='cap'){F(P.hat,cx-6,hd-2,12,5);F(lt('hat'),cx-4,hd-2,4,1);F(dk('hat',0.3),cx-6,hd+2,12,1);if(!back){F(dk('hat',0.4),cx-7,hd+3,14,1);F(P.hair,cx-6,hd+3,1,3);F(P.hair,cx+5,hd+3,1,3);}}
    else if(h==='beanie'){F(P.hat,cx-6,hd-3,12,6);F(dk('hat',0.2),cx-6,hd+1,12,2);for(let i=0;i<12;i+=2)F(lt('hat',0.12),cx-6+i,hd-2,1,3);F(P.acc,cx-2,hd-5,4,2);if(!back)F(P.hair,cx-5,hd+3,10,1);}
    else if(h==='bucket'){F(P.hat,cx-6,hd-2,12,4);F(lt('hat'),cx-4,hd-2,4,1);F(dk('hat',0.25),cx-8,hd+2,16,2);}
    else if(h==='headphones'){F(P.hair,cx-6,hd-2,12,5);F(lt('hair',0.15),cx-3,hd-2,4,1);F(P.hat,cx-6,hd-3,12,1);F(P.hat,cx-8,hd+3,3,5);F(P.hat,cx+5,hd+3,3,5);F(P.acc,cx-8,hd+4,1,3);F(P.acc,cx+7,hd+4,1,3);}
    else if(h==='bandana'){F(P.hair,cx-6,hd-2,12,4);F(P.hat,cx-6,hd+1,12,2);F(lt('hat'),cx-6,hd+1,12,1);F(P.hat,cx+6,hd+1,2,3);}
  }else{
    F(P.shoe,cx-3,fy-2,7,2);F(dk('shoe',0.35),cx-3,fy-1,7,1);
    F(dk('pants',0.15),cx-2,fy-2-Lg,3,Lg);F(P.pants,cx,fy-2-Lg,3,Lg);
    F(P.pants,cx-3,hy,7,2);F(dk('pants',0.35),cx-3,hy,7,1);
    F(P.top,cx-3,ty,7,7);F(lt('top'),cx-3,ty,2,3);F(dk('top',0.3),cx-3,ty+6,7,1);
    const b=PO.bal||0;
    if(PO.arms==='out'){F(P.top,cx+2,ty+b,4,2);F(P.skin,cx+6,ty-1+b,2,2);F(dk('top'),cx-6,ty+1-b,3,2);F(shadeHex(P.skin,-0.2),cx-8,ty-b,2,2);}
    else if(PO.arms==='up'){F(P.top,cx+1,ty-3,2,4);F(P.skin,cx+1,ty-5,2,2);}
    else if(PO.arms==='grab'){F(P.top,cx,ty+1,2,4);F(P.skin,cx,ty+5,2,fy-ty-7);}
    else{F(dk('top',0.1),cx,ty+1,2,4);F(P.skin,cx,ty+5,2,2);}
    F(P.skin,cx-5,hd+1,11,9);F(P.skin,cx-4,hd,9,11);
    F(P.hair,cx-5,hd,4,9);F(dk('hair'),cx-5,hd+8,4,1);
    F('#231a36',cx+3,hd+4,2,3);F('#ffffff',cx+3,hd+4,1,1);F('#ff9aa8',cx+3,hd+7,2,1);
    if(ch.hair==='long')F(P.hair,cx-5,hd+2,4,11);
    if(ch.hair==='ponytail'){F(P.hair,cx-8,hd+3,3,6);F(dk('hair'),cx-8,hd+8,3,1);}
    if(ch.hair==='beard'){F(P.hair,cx+1,hd+7,5,3);}
    const h=ch.hat;
    if(h==='cap'){F(P.hat,cx-5,hd-2,11,4);F(lt('hat'),cx-2,hd-2,4,1);F(dk('hat',0.4),cx+5,hd+1,4,1);}
    else if(h==='beanie'){F(P.hat,cx-5,hd-3,11,6);F(dk('hat',0.2),cx-5,hd+1,11,2);F(P.acc,cx-1,hd-5,3,2);}
    else if(h==='bucket'){F(P.hat,cx-5,hd-2,11,4);F(dk('hat',0.25),cx-7,hd+2,15,1);}
    else if(h==='headphones'){F(P.hat,cx-4,hd-3,9,1);F(P.hat,cx-2,hd+3,3,5);F(P.acc,cx-1,hd+4,1,3);}
    else if(h==='bandana'){F(P.hat,cx-5,hd+1,11,2);F(P.hat,cx-8,hd+1,3,3);}
  }
  if(face===3){const [c2,x2]=mk(26,34);x2.translate(26,0);x2.scale(-1,1);x2.drawImage(c,0,0);outline(c2,glow?'#ffd166':'#1d1430');SPR.set(key,c2);return c2;}
  outline(c,glow?'#ffd166':'#1d1430');SPR.set(key,c);return c;
}
function faceIdx(a){a=norm(a);if(Math.abs(a)<Math.PI/4)return 1;if(a>=Math.PI/4&&a<3*Math.PI/4)return 0;if(a<=-Math.PI/4&&a>-3*Math.PI/4)return 2;return 3;}
function drawBoardPx(g,cx,cy,ang,wsc,bd){
  const Lh=8.5,hw=Math.max(0.7,2.8*Math.abs(wsc)),under=wsc<0,c=Math.cos(ang),s=Math.sin(ang);
  if(!under&&Math.abs(wsc)>0.5){g.fillStyle=bd.wheel;for(const uu of [-5.5,5.5])for(const vv of [-hw-0.7,hw+0.7])g.fillRect(Math.round(cx+uu*c-vv*s),Math.round(cy+uu*s+vv*c),1,1);}
  const grip=bd.grip,gripE=shadeHex(bd.grip,0.25),u1=bd.deck,u2=bd.deck2;
  for(let py=-10;py<=10;py++)for(let px=-10;px<=10;px++){
    const uu=px*c+py*s,vv=-px*s+py*c;
    if(Math.abs(vv)<=hw&&Math.abs(uu)<=Lh-(Math.abs(vv)>hw-1?1:0)){
      const edge=Math.abs(vv)>hw-1||Math.abs(uu)>Lh-1.2;
      g.fillStyle=under?(Math.abs(uu)<2.5?u2:(edge?shadeHex(u1,-0.2):u1)):(edge?gripE:grip);g.fillRect(cx+px,cy+py,1,1);
    }
  }
}
/* Item-Icons */
const ICONS=new Map();
function itemIcon(kind){
  let c=ICONS.get(kind);if(c)return c;let x;[c,x]=mk(14,14);const F=(col,X,Y,W,H)=>{x.fillStyle=col;x.fillRect(X,Y,W,H);};
  switch(kind){
    case 'wrench':F('#ffcc4d',3,8,2,2);F('#ffcc4d',5,6,2,2);F('#ffcc4d',7,4,2,2);F('#ffcc4d',7,1,5,2);F('#ffcc4d',7,1,2,4);F('#ffcc4d',10,1,2,4);F('#fff1b0',7,4,1,1);break;
    case 'book':F('#3a7bd5',2,2,10,10);F('#5f9cf0',2,2,10,2);F('#ffffff',3,4,8,1);F('#ffffff',3,6,6,1);F('#ffd166',9,2,2,10);break;
    case 'ring':disc(x,7,7,5,'#ff5a4a');disc(x,7,7,2,'rgba(0,0,0,0)');x.clearRect(5,5,5,5);F('#ffffff',2,6,2,2);F('#ffffff',10,6,2,2);F('#ffffff',6,2,2,2);F('#ffffff',6,10,2,2);break;
    case 'bag':F('#ff6b81',3,5,8,8);F('#ff99aa',3,5,8,2);F('#2a1a30',5,2,1,3);F('#2a1a30',8,2,1,3);F('#2a1a30',5,2,4,1);break;
    case 'bearing':disc(x,7,7,5,'#c9d0de');disc(x,7,7,3,'#4a5068');disc(x,7,7,1,'#f4f7fc');F('#ffffff',5,3,2,1);break;
    case 'neon':F('#ff4fd8',2,5,10,4);F('#ffc0f0',3,6,8,2);F('#888',1,5,1,4);F('#888',12,5,1,4);break;
    case 'spray':F('#3ddc97',4,4,6,9);F('#7ff0c0',4,4,2,9);F('#dddddd',5,1,4,3);F('#222222',6,0,2,1);break;
    case 'feather':for(let i=0;i<9;i++)F(i%2?'#dfe6f0':'#ffffff',3+i,10-i,3,2);F('#8a94a8',2,11,2,2);break;
    case 'crystal':F('#bff9ff',6,1,2,12);F('#bff9ff',1,6,12,2);F('#ffffff',3,3,2,2);F('#ffffff',9,9,2,2);F('#ffffff',9,3,2,2);F('#ffffff',3,9,2,2);break;
    case 'gear':disc(x,7,7,5,'#c0c4cc');for(const [a,b] of [[6,0],[6,12],[0,6],[12,6],[2,2],[10,10],[10,2],[2,10]])F('#c0c4cc',a,b,2,2);disc(x,7,7,2,'#4a5068');break;
    case 'tape':F('#3b3550',1,3,12,8);F('#ffd166',2,4,10,3);F('#f6f4ff',3,8,2,2);F('#f6f4ff',9,8,2,2);break;
  }
  outline(c,'#1d1430');ICONS.set(kind,c);return c;
}
