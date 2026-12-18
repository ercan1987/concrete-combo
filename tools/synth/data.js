'use strict';
/* ===== Skater (Farbvarianten deines Sprites), Boards, Tricks ===== */
const STATS=[['air','Air'],['ollie','Ollie'],['speed','Speed'],['spin','Spin'],['landing','Landung'],['rail','Rail-Balance'],['manual','Manual-Balance']];
/* Recolor-Parameter: [Farbton, Sättigung, Helligkeitsfaktor]; null = Original */
const CHARS=[
  {id:'kai',name:'Kai Brenner',tag:'Allrounder',bio:'Kann von allem etwas. Ideal zum Einstieg.',
   stats:{air:6,ollie:6,speed:6,spin:6,landing:6,rail:6,manual:6},
   skins:[{name:'Original',cost:0,c:{}},
     {name:'Nachtschicht',cost:900,c:{hair:[265,0.6,1],acc:[185,0.8,1.1],jacket:[230,0.35,0.9]}},
     {name:'Glut',cost:1400,c:{hair:[12,0.8,1.1],acc:[40,0.85,1.2],jacket:[0,0.3,0.9],pants:[220,0.35,1]}},
     {name:'Goldjunge',cost:2600,c:{hair:[45,0.7,1.3],acc:[45,0.9,1.3],jacket:[40,0.25,1.4],pants:[0,0,0.8]}}]},
  {id:'mila',name:'Mila Novak',tag:'Vert-Queen',bio:'Lebt in der Halfpipe. Riesige Airs, schnelle Spins.',
   stats:{air:8,ollie:5,speed:6,spin:7,landing:7,rail:4,manual:5},
   skins:[{name:'Standard',cost:0,c:{hair:[330,0.6,1.25],acc:[165,0.7,1.2],jacket:[180,0.3,1.25],pants:[235,0.35,1]}},
     {name:'Polarlicht',cost:900,c:{hair:[180,0.45,1.4],acc:[280,0.7,1.2],jacket:[200,0.35,1.3],pants:[260,0.4,0.9]}},
     {name:'Kirsche',cost:1400,c:{hair:[350,0.75,0.9],acc:[0,0.85,1.1],jacket:[340,0.25,1.1],pants:[0,0,0.7]}},
     {name:'Neon',cost:2600,c:{hair:[110,0.9,1.3],acc:[310,0.9,1.3],jacket:[0,0,0.7],pants:[0,0,0.6]}}]},
  {id:'theo',name:'Theo Okoye',tag:'Street-Technik',bio:'Grindet alles, was nicht wegläuft. Top-Balance.',
   stats:{air:4,ollie:6,speed:5,spin:5,landing:6,rail:8,manual:8},
   skins:[{name:'Standard',cost:0,c:{hair:[240,0.15,0.45],skin:[22,0.5,0.62],acc:[140,0.7,1.1],jacket:[80,0.3,1.05],pants:[38,0.35,1.1]}},
     {name:'Tarnfarbe',cost:900,c:{hair:[240,0.15,0.45],skin:[22,0.5,0.62],acc:[60,0.5,1.1],jacket:[95,0.4,0.95],pants:[70,0.3,0.8]}},
     {name:'Eisblau',cost:1400,c:{hair:[240,0.15,0.45],skin:[22,0.5,0.62],acc:[190,0.7,1.3],jacket:[200,0.15,1.6],pants:[215,0.5,0.9]}},
     {name:'Royal',cost:2600,c:{hair:[240,0.15,0.45],skin:[22,0.5,0.62],acc:[48,0.9,1.3],jacket:[275,0.55,1.1],pants:[48,0.6,1.2]}}]},
  {id:'yuki',name:'Yuki Hara',tag:'Speed & Spin',bio:'Schnellste auf dem Brett. Dreht sich wie ein Kreisel.',
   stats:{air:5,ollie:5,speed:8,spin:8,landing:6,rail:5,manual:5},
   skins:[{name:'Standard',cost:0,c:{hair:[220,0.06,1.7],acc:[190,0.8,1.2],jacket:[275,0.45,1.05],pants:[0,0,0.65],skin:[20,0.25,1.05]}},
     {name:'Sakura',cost:900,c:{hair:[340,0.35,1.5],acc:[330,0.7,1.2],jacket:[340,0.2,1.5],pants:[280,0.3,0.9],skin:[20,0.25,1.05]}},
     {name:'Cyber',cost:1400,c:{hair:[185,0.8,1.2],acc:[310,0.9,1.2],jacket:[0,0,0.55],pants:[185,0.6,1]}},
     {name:'Tiger',cost:2600,c:{hair:[30,0.9,1.2],acc:[30,0.9,1.3],jacket:[30,0.5,1.2],pants:[0,0,0.55]}}]},
  {id:'bruno',name:'Bruno Kessler',tag:'Big Air',bio:'Springt am höchsten und landet fast alles.',
   stats:{air:7,ollie:8,speed:5,spin:4,landing:8,rail:5,manual:5},
   skins:[{name:'Standard',cost:0,c:{hair:[24,0.8,1.15],acc:[48,0.85,1.25],jacket:[355,0.45,1.15],pants:[218,0.4,1.05],skin:[18,0.4,0.9]}},
     {name:'Holzfäller',cost:900,c:{hair:[20,0.7,0.8],acc:[30,0.6,1],jacket:[140,0.4,0.9],pants:[25,0.35,0.9],skin:[18,0.4,0.9]}},
     {name:'Wüste',cost:1400,c:{hair:[30,0.5,0.9],acc:[25,0.5,1],jacket:[38,0.3,1.4],pants:[30,0.35,1],skin:[18,0.4,0.9]}},
     {name:'Rockstar',cost:2600,c:{hair:[0,0,0.4],acc:[0,0,1.6],jacket:[0,0,0.45],pants:[0,0,0.4],skin:[18,0.4,0.9]}}]}
];
const BOARDS=[
  {name:'Klassik',cost:0,h:345,s:0.65,vm:1},
  {name:'Mint Wave',cost:300,h:165,s:0.6,vm:1.2},
  {name:'Holzmaserung',cost:500,h:30,s:0.55,vm:1.05},
  {name:'Lava',cost:700,h:18,s:0.95,vm:1.3},
  {name:'Galaxie',cost:900,h:270,s:0.7,vm:1.1},
  {name:'Goldrausch',cost:1600,h:48,s:0.9,vm:1.4}
];
function statVal(ch,k){return Math.min(10,ch.stats[k]+(charSave(ch.id).up[k]||0));}
function upgradeCost(v){return 150*v+150;}
const UNLOCK=[0,3,7,12,17,23,29,36,44,52];

/* ===== Trick-Katalog ===== t:Typ n:Name p:Punkte c:Preis a:Animation */
const TRICKS={};
function T_(id,t,n,p,c,a,o){TRICKS[id]=Object.assign({id,t,n,p,c,a},o||{});}
// Flips
T_('kickflip','flip','Kickflip',100,0,'flip');T_('heelflip','flip','Heelflip',100,0,'flip');T_('shove','flip','Pop Shove-It',100,0,'shove');
T_('impossible','flip','Impossible',150,0,'imp');T_('varial','flip','Varial Kickflip',150,0,'varial');T_('hardflip','flip','Hardflip',175,0,'hard');
T_('treflip','flip','360 Flip',200,0,'tre');T_('shove360','flip','360 Shove-It',150,0,'shove2');T_('varialheel','flip','Varial Heelflip',150,0,'varial');
T_('doublekick','flip','Double Kickflip',220,400,'flip2');T_('doubleheel','flip','Double Heelflip',220,400,'flip2');T_('inward','flip','Inward Heelflip',190,350,'varial');
T_('laser','flip','Laser Flip',260,700,'tre');T_('bigspin','flip','Bigspin',180,350,'shove2');T_('ollienorth','flip','Ollie North',160,300,'north');
T_('olliesouth','flip','Ollie South',160,300,'north');T_('bodyvarial','flip','Body Varial',180,350,'body');T_('kfbv','flip','Kickflip Body Varial',240,600,'bodyflip');
T_('hospital','flip','Hospital Flip',230,550,'flip');T_('dolphin','flip','Dolphin Flip',220,500,'imp');T_('fingerflip','flip','Fingerflip',200,450,'flip');
T_('fsflip','flip','Frontside Flip',210,450,'tre');T_('shove540','flip','540 Shove-It',260,700,'shove3');T_('triplekick','flip','Triple Kickflip',320,900,'flip3');
T_('nollieflip','flip','Nollie Flip',180,400,'flip');T_('treheel','flip','360 Heelflip',240,650,'tre');
// Grabs
T_('method','grab','Method',150,0);T_('melon','grab','Melon',150,0);T_('indy','grab','Indy',150,0);T_('nosegrab','grab','Nosegrab',175,0);T_('tailgrab','grab','Tailgrab',175,0);
T_('crossbone','grab','Crossbone',200,0);T_('japan','grab','Japan',200,0);T_('stalefish','grab','Stalefish',200,0);T_('mute','grab','Mute',175,0);
T_('benihana','grab','Benihana',250,400);T_('madonna','grab','Madonna',280,600);T_('rocket','grab','Rocket Air',260,500);T_('judo','grab','Judo',270,550);
T_('roastbeef','grab','Roastbeef',220,400);T_('seatbelt','grab','Seatbelt',230,450);T_('stiffy','grab','Stiffy',220,400);T_('crail','grab','Crail Grab',240,450);
T_('airwalkg','grab','Airwalk',260,500);T_('delmar','grab','Del Mar Indy',240,450);T_('saran','grab','Saran Wrap',300,800);T_('tweak','grab','Tweaked Melon',230,400);
// Grinds
T_('fiftyfifty','grind','50-50',100,0);T_('nosegrind','grind','Nosegrind',120,0);T_('fiveo','grind','5-0',120,0);T_('boardslide','grind','Boardslide',120,0,null,{perp:1});
T_('lipslide','grind','Lipslide',140,0,null,{perp:1});T_('crooked','grind','Crooked',150,0);T_('overcrook','grind','Overcrook',150,0);T_('feeble','grind','Feeble',150,0);T_('smith','grind','Smith',150,0);
T_('noseslide','grind','Noseslide',150,300,null,{perp:1});T_('tailslide','grind','Tailslide',160,300,null,{perp:1});T_('bluntslide','grind','Bluntslide',210,500,null,{perp:1});
T_('noseblunt','grind','Nosebluntslide',230,600,null,{perp:1});T_('salad','grind','Salad',170,350);T_('suski','grind','Suski',170,350);T_('willy','grind','Willy',170,350);
T_('railstand','grind','Railstand',190,400,null,{perp:1});T_('sugarcane','grind','Sugarcane',200,450);
// Lips
T_('rocktofakie','lip','Rock to Fakie',150,0,null,{fk:1});T_('nosestall','lip','Nose Stall',150,0);T_('axlestall','lip','Axle Stall',150,0,null,{fk:1});
T_('disaster','lip','Disaster',200,0);T_('blunttofakie','lip','Blunt to Fakie',200,0,null,{fk:1});T_('nosepick','lip','Nosepick',200,0);
T_('tailstall','lip','Tail Stall',175,0,null,{fk:1});T_('smithstall','lip','Smith Stall',175,0);T_('feeblestall','lip','Feeble Stall',175,0);
T_('invert','lip','Invert',300,600);T_('handplant','lip','Handplant',280,500);T_('rocknroll','lip','Rock and Roll',200,300);T_('nosebluntstall','lip','Nose Blunt Stall',220,400);
T_('gymnast','lip','Gymnast Plant',320,700);T_('mute_invert','lip','Mute Invert',300,650);
// Specials (sub = welcher Doppeltipp)
T_('sp_underflip','special','Kickflip Underflip',900,0,'under',{sub:'flip'});T_('sp_christ','special','Christ Air',800,0,null,{sub:'grab',rate:400});
T_('sp_darkslide','special','Darkslide',900,0,null,{sub:'grind',perp:1,rate:300});T_('sp_eggplant','special','Eggplant',800,0,null,{sub:'lip'});
T_('sp_mctwist','special','McTwist',1100,2000,'mctwist',{sub:'flip'});T_('sp_doublehard','special','Double Hardflip',1100,2400,'flip2',{sub:'flip'});
T_('sp_ghettobird','special','Ghetto Bird',1000,2200,'hard',{sub:'flip'});T_('sp_rocketchrist','special','Rocket Christ',1000,2200,null,{sub:'grab',rate:450});
T_('sp_benivar','special','Benihana Varial',1000,2000,null,{sub:'grab',rate:400});T_('sp_hurricane','special','Hurricane',1000,2200,null,{sub:'grind',rate:320});
T_('sp_casper','special','Casper Slide',950,1800,null,{sub:'grind',perp:1,rate:300});T_('sp_onefoot','special','One-Foot Invert',1000,2000,null,{sub:'lip'});
const DIRS=['','u','d','l','r','ul','ur','dl','dr'];
const DIRLABEL={'':'—',u:'↑',d:'↓',l:'←',r:'→',ul:'↖',ur:'↗',dl:'↙',dr:'↘'};
const DEFAULT_SLOTS={
  flip:{'':'kickflip',l:'heelflip',r:'varial',u:'impossible',d:'shove',ul:'hardflip',ur:'treflip',dl:'shove360',dr:'varialheel'},
  grab:{'':'method',l:'melon',r:'indy',u:'nosegrab',d:'tailgrab',ul:'crossbone',ur:'japan',dl:'stalefish',dr:'mute'},
  grind:{'':'fiftyfifty',u:'nosegrind',d:'fiveo',l:'boardslide',r:'lipslide',ul:'crooked',ur:'overcrook',dl:'feeble',dr:'smith'},
  lip:{'':'rocktofakie',u:'nosestall',d:'axlestall',l:'disaster',r:'blunttofakie',ul:'nosepick',ur:'tailstall',dl:'smithstall',dr:'feeblestall'},
  special:{flip:'sp_underflip',grab:'sp_christ',grind:'sp_darkslide',lip:'sp_eggplant'}
};
function ownsTrick(id){return TRICKS[id].c===0||SAVE.tricks.includes(id);}
function slotTrick(cat,key){const ch=CHARS[SAVE.char],sl=charSave(ch.id).slots;const id=(sl[cat]||{})[key];return id&&TRICKS[id]?TRICKS[id]:null;}
/* Schwierigkeitsstufen */
const DIFFS=[
  {name:'Einsteiger',land:0.55,flipBail:false,balK:0.45,snap:16,gbuf:0.6,ollieOnPress:true,turn:5.6,acc:240,spinWin:0.45,manWin:0.5},
  {name:'Normal',land:0.18,flipBail:true,balK:0.8,snap:11,gbuf:0.4,ollieOnPress:false,turn:4.6,acc:190,spinWin:0.25,manWin:0.35},
  {name:'Profi',land:0,flipBail:true,balK:1,snap:8,gbuf:0.3,ollieOnPress:false,turn:3.8,acc:150,spinWin:0.2,manWin:0.3}
];
function DF(){return DIFFS[SAVE.diff||0];}
function derive(ch){
  const s={};for(const [k] of STATS)s[k]=statVal(ch,k);const D=DF();
  return {s,maxPush:140+s.speed*6,ollie:132+s.ollie*4+(D.ollieOnPress?30:0),ollieC:55+s.ollie*3,vertMul:1.38+s.air*0.035,pumpCap:128+s.air*5,
    spin:5.4+s.spin*0.42,landTol:0.42+s.landing*0.035+D.land,railK:(1.45-s.rail*0.085)*D.balK,manK:(1.45-s.manual*0.085)*D.balK};
}
