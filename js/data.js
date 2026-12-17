'use strict';
/* ===== Skater, Skins, Boards (alles Eigenentwürfe) ===== */
const STATS=[['air','Air'],['ollie','Ollie'],['speed','Speed'],['spin','Spin'],['landing','Landung'],['rail','Rail-Balance'],['manual','Manual-Balance']];
const CHARS=[
  {id:'kai',name:'Kai Brenner',tag:'Allrounder',bio:'Kann von allem etwas. Ideal zum Einstieg.',hat:'cap',hair:'short',
   stats:{air:6,ollie:6,speed:6,spin:6,landing:6,rail:6,manual:6},
   skins:[
    {name:'Standard',cost:0,c:{skin:'#ffd0a6',hair:'#6b3f2e',hat:'#ef5b6e',acc:'#ffffff',top:'#4fd1c5',pants:'#4a5aa8',shoe:'#f6f4ff'}},
    {name:'Nachtschicht',cost:900,c:{skin:'#ffd0a6',hair:'#3a2a22',hat:'#2b2d42',acc:'#7cf3ff',top:'#3a3f6a',pants:'#222433',shoe:'#7cf3ff'}},
    {name:'Sonnenbrand',cost:1400,c:{skin:'#ffd0a6',hair:'#e0a040',hat:'#ffd166',acc:'#ff6b81',top:'#ff8c42',pants:'#3e7cb1',shoe:'#ffffff'}},
    {name:'Goldjunge',cost:2600,c:{skin:'#ffd0a6',hair:'#6b3f2e',hat:'#ffcc33',acc:'#fff1a8',top:'#ffcc33',pants:'#2b2b2b',shoe:'#ffcc33'}}]},
  {id:'mila',name:'Mila Novak',tag:'Vert-Queen',bio:'Lebt in der Halfpipe. Riesige Airs, schnelle Spins.',hat:'beanie',hair:'ponytail',
   stats:{air:8,ollie:5,speed:6,spin:7,landing:7,rail:4,manual:5},
   skins:[
    {name:'Standard',cost:0,c:{skin:'#f6c9a8',hair:'#c0533a',hat:'#ff7eb6',acc:'#ffffff',top:'#ffd166',pants:'#5a4fcf',shoe:'#fff0f6'}},
    {name:'Polarlicht',cost:900,c:{skin:'#f6c9a8',hair:'#e8e8ff',hat:'#7cf3ff',acc:'#b28dff',top:'#5ee6c9',pants:'#2f3a8f',shoe:'#ffffff'}},
    {name:'Kirsche',cost:1400,c:{skin:'#f6c9a8',hair:'#3b1f2b',hat:'#d7263d',acc:'#ffffff',top:'#ff99aa',pants:'#1b1b2f',shoe:'#d7263d'}},
    {name:'Neon',cost:2600,c:{skin:'#f6c9a8',hair:'#39ff14',hat:'#111111',acc:'#39ff14',top:'#ff00a8',pants:'#111111',shoe:'#39ff14'}}]},
  {id:'theo',name:'Theo Okoye',tag:'Street-Technik',bio:'Grindet alles, was nicht wegläuft. Top-Balance.',hat:'bucket',hair:'short',
   stats:{air:4,ollie:6,speed:5,spin:5,landing:6,rail:8,manual:8},
   skins:[
    {name:'Standard',cost:0,c:{skin:'#8d5a3b',hair:'#1c1310',hat:'#3ddc97',acc:'#ffffff',top:'#7b5cd6',pants:'#2d3142',shoe:'#f6f4ff'}},
    {name:'Tarnfarbe',cost:900,c:{skin:'#8d5a3b',hair:'#1c1310',hat:'#556b2f',acc:'#c2b280',top:'#6b8e23',pants:'#3b3b2a',shoe:'#c2b280'}},
    {name:'Eisblau',cost:1400,c:{skin:'#8d5a3b',hair:'#1c1310',hat:'#ffffff',acc:'#7cf3ff',top:'#a0e7ff',pants:'#1f4e79',shoe:'#ffffff'}},
    {name:'Royal',cost:2600,c:{skin:'#8d5a3b',hair:'#1c1310',hat:'#6a0dad',acc:'#ffd700',top:'#6a0dad',pants:'#ffd700',shoe:'#ffffff'}}]},
  {id:'yuki',name:'Yuki Hara',tag:'Speed & Spin',bio:'Schnellste auf dem Brett. Dreht sich wie ein Kreisel.',hat:'headphones',hair:'long',
   stats:{air:5,ollie:5,speed:8,spin:8,landing:6,rail:5,manual:5},
   skins:[
    {name:'Standard',cost:0,c:{skin:'#ffe0c2',hair:'#1b1b2a',hat:'#2b2b3a',acc:'#ff6b81',top:'#f6f4ff',pants:'#3a3a5a',shoe:'#ff6b81'}},
    {name:'Sakura',cost:900,c:{skin:'#ffe0c2',hair:'#ffb7c5',hat:'#ffffff',acc:'#ff6b9e',top:'#ffd1dc',pants:'#6b4c7a',shoe:'#ffffff'}},
    {name:'Cyber',cost:1400,c:{skin:'#ffe0c2',hair:'#1b1b2a',hat:'#00e5ff',acc:'#ff2bd6',top:'#1e1e2e',pants:'#00e5ff',shoe:'#ff2bd6'}},
    {name:'Tiger',cost:2600,c:{skin:'#ffe0c2',hair:'#ff8c00',hat:'#111111',acc:'#ff8c00',top:'#ffb347',pants:'#111111',shoe:'#ff8c00'}}]},
  {id:'bruno',name:'Bruno Kessler',tag:'Big Air',bio:'Springt am höchsten und landet fast alles.',hat:'bandana',hair:'beard',
   stats:{air:7,ollie:8,speed:5,spin:4,landing:8,rail:5,manual:5},
   skins:[
    {name:'Standard',cost:0,c:{skin:'#f1b48b',hair:'#5a3a22',hat:'#ff8c42',acc:'#ffffff',top:'#c0392b',pants:'#34495e',shoe:'#f6f4ff'}},
    {name:'Holzfäller',cost:900,c:{skin:'#f1b48b',hair:'#8b4513',hat:'#2e8b57',acc:'#ffffff',top:'#b22222',pants:'#2f4f4f',shoe:'#8b4513'}},
    {name:'Wüste',cost:1400,c:{skin:'#f1b48b',hair:'#5a3a22',hat:'#e2c290',acc:'#8b5a2b',top:'#d2b48c',pants:'#8b5a2b',shoe:'#e2c290'}},
    {name:'Rockstar',cost:2600,c:{skin:'#f1b48b',hair:'#111111',hat:'#111111',acc:'#e0e0e0',top:'#222222',pants:'#111111',shoe:'#e0e0e0'}}]}
];
const BOARDS=[
  {name:'Klassik',cost:0,grip:'#2e2a3e',deck:'#ff6b81',deck2:'#ffd166',wheel:'#fff3d6'},
  {name:'Mint Wave',cost:300,grip:'#26323a',deck:'#5ee6c9',deck2:'#ffffff',wheel:'#c8fff2'},
  {name:'Holzmaserung',cost:500,grip:'#2b2420',deck:'#b5835a',deck2:'#7a5230',wheel:'#ffe6b3'},
  {name:'Lava',cost:700,grip:'#1d1414',deck:'#ff4500',deck2:'#ffd166',wheel:'#ff8c42'},
  {name:'Galaxie',cost:900,grip:'#141428',deck:'#3a1c71',deck2:'#ffaf7b',wheel:'#d76d77'},
  {name:'Goldrausch',cost:1600,grip:'#2a2410',deck:'#ffcc33',deck2:'#fff1a8',wheel:'#ffffff'}
];
function statVal(ch,k){return Math.min(10,ch.stats[k]+(charSave(ch.id).up[k]||0));}
function upgradeCost(v){return 150*v+150;}
function derive(ch){
  const s={};for(const [k] of STATS)s[k]=statVal(ch,k);
  return {s,maxPush:140+s.speed*6,ollie:132+s.ollie*4,ollieC:55+s.ollie*3,vertMul:1.38+s.air*0.035,pumpCap:128+s.air*5,
    spin:5.4+s.spin*0.42,landTol:0.42+s.landing*0.035,railK:1.45-s.rail*0.085,manK:1.45-s.manual*0.085};
}
const UNLOCK=[0,3,7,12,17,23,29,36,44,52];
