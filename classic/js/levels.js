'use strict';
/* ===== 10 eigene Level ===== */
function stdGoals(i,collName,extra){
  const f=1+0.18*i,m=1+0.1*i,r=n=>Math.round(n/500)*500,c=n=>Math.round(n*m/50)*50;
  const hi=r(8000*f),pro=r(25000*f),sick=r(60000*f),cb=r(5000*f);
  return [
    {id:'high',t:'score',v:hi,text:'High Score: '+fmt(hi),cash:c(250)},
    {id:'pro',t:'score',v:pro,text:'Pro Score: '+fmt(pro),cash:c(500)},
    {id:'sick',t:'score',v:sick,text:'Sick Score: '+fmt(sick),cash:c(1000)},
    {id:'skate',t:'skate',text:'Sammle S-K-A-T-E',cash:c(500)},
    {id:'items',t:'items',text:'Finde 5 '+collName,cash:c(500)},
    {id:'tape',t:'tape',text:'Finde das geheime Tape',cash:c(750)},
    {id:'combo',t:'combo',v:cb,text:'Lande eine '+fmt(cb)+'er Combo',cash:c(500)},
    ...extra.map((g,k)=>Object.assign({id:'x'+k},g,{cash:c(g.cash)}))
  ];
}
const both=(name,pts,a,b)=>[{name,pts,a,b},{name,pts,a:b,b:a}];
const LEVELS=[
 {id:'hangar',name:'Hangar 07',theme:'hangar',w:1600,h:1100,start:[740,700,0],wallText:'HANGAR 07',
  coll:{name:'Goldschlüssel',icon:'wrench',pos:[[900,18,88],[1582,400,86],[1380,380,22],[84,904,32],[1100,778,36]]},
  letters:{S:[385,560,20],K:[18,200,80],A:[392,300,50],T:[770,470,44],E:[1105,700,24]},tape:[1450,18,106],
  build(B){
    B.qp(16,16,44,420,'W',40).qp(320,16,44,420,'E',40).box(364,16,56,420,40,'deck').zone(60,16,260,420,'wood');
    B.bank(420,200,48,80,'W',40,{mat:'wood'}).qp(420,16,1164,44,'N',40).qp(1540,60,44,640,'E',40);
    B.funbox(700,430,140,80,16,'we');
    B.rail(250,560,520,560,10).rail(580,620,840,620,12).rail(1380,220,1380,520,12);
    B.box(980,760,240,36,26,'fuselage').box(1080,640,50,120,14,'wing',{side:'n',tag:'wing'}).box(1080,796,50,120,14,'wing',{side:'s',tag:'wing'}).box(980,736,22,24,12,'tail',{side:'n'}).box(980,796,22,24,12,'tail',{side:'s'});
    B.box(60,880,48,48,22,'crate').box(108,888,36,40,12,'crate').kicker(144,888,40,40,'W',12);
    B.halfpipe(420,840,300,110,28,32);
    B.funbox(1300,900,110,70,18,'wes');
    B.rectLine(940,600,320,360,'#e2b848',2,true).paint(1000,980,2,100,'#e2b848',true);
    B.decor('forklift',620,300).decor('barrel',1470,760).decor('barrel',1486,776,{c:1}).decor('barrel',260,1000,{c:2}).decor('barrel',560,1040).decor('cone',900,1000).decor('cone',930,1010).decor('cone',960,1000);
    for(const [lx,ly] of [[200,160],[520,180],[800,200],[1100,200],[1380,180],[200,620],[600,700],[900,560],[1300,620],[300,980],[800,1020],[1300,1020]])B.light(lx,ly,150,[255,226,170]);
    B.decal('tracks',700,960,{len:200}).decal('grate',1200,300).decal('grate',500,680);
  },
  gaps:[...both('Funbox Gap',300,[650,420,56,100],[841,420,100,100]),...both('Über den Rumpf',500,[960,630,280,129],[960,797,280,130]),{name:'Rail Hop',pts:350,a:[460,540,70,40],b:[570,600,130,40]},{name:'Deck Transfer',pts:250,a:[316,16,48,420],b:[364,16,56,420]}],
  goals:stdGoals(0,'Goldschlüssel',[{t:'grind',tag:'wing',text:'Grinde die Tragfläche',cash:400},{t:'gap',tag:'Über den Rumpf',text:'Gap: Über den Rumpf',cash:400},{t:'air',v:50,text:'Big Air: 50 px über der Kante',cash:500}])},

 {id:'schule',name:'Schulhof Nordstadt',theme:'school',w:1700,h:1150,start:[850,560,0],wallText:'GESAMTSCHULE NORD',wallTextX:200,
  coll:{name:'Hausaufgabenhefte',icon:'book',pos:[[1350,470,8],[552,427,20],[1682,400,86],[940,400,24],[320,1040,8]]},
  letters:{S:[290,260,20],K:[850,70,34],A:[18,600,74],T:[760,650,40],E:[1336,898,26]},tape:[1682,120,104],
  build(B){
    B.box(640,16,420,110,24,'platform',{tag:'podest'}).stairs(720,126,260,48,'N',24).bank(1060,40,48,70,'W',24,{mat:'concrete'});
    B.qp(16,300,40,560,'W',36).qp(1640,80,44,640,'E',40);
    B.rail(160,260,420,260,10,{tag:'bike'}).rail(160,300,420,300,10,{tag:'bike'});
    B.box(520,420,64,14,10,'bench').box(620,520,64,14,10,'bench').box(300,720,64,14,10,'bench').box(1240,780,64,14,10,'bench');
    B.box(880,380,120,40,14,'planter').box(480,880,140,40,14,'planter').box(1020,640,40,120,14,'planter');
    B.zone(1120,300,460,340,'court').rectLine(1130,310,440,320,'#f4f4f8',2).paint(1349,310,2,320,'#f4f4f8').rectLine(1310,430,80,80,'#f4f4f8',2);
    B.decor('hoop',1138,480).decor('hoop',1562,480);
    B.box(1300,880,72,36,16,'table').box(1430,880,72,36,16,'table');
    B.funbox(700,620,120,60,14,'we',{label:'SK8'});
    B.zone(30,940,620,194,'grass');
    for(const [tx,ty] of [[120,1010],[260,1080],[420,1000],[560,1090]])B.decor('tree',tx,ty);
    B.decor('bush',90,960).decor('bush',600,960).decal('flowers',340,980).decal('flowers',200,1100);
    B.kicker(200,560,40,40,'E',14);
    B.decor('bin',500,400).decor('bin',1200,760).decor('lamp',600,300).decor('lamp',1100,280).decor('lamp',300,860).decor('lamp',1500,860);
    B.decal('graffiti',1450,700,{text:'SCHOOLS OUT',c:1,s:2}).decal('manhole',900,980);
  },
  gaps:[{name:'Treppen-Drop',pts:400,a:[640,16,420,110],b:[640,176,420,200]},...both('Pflanzkübel-Gap',350,[830,370,52,60],[1001,370,90,60]),{name:'Kicker-Gap',pts:250,a:[200,560,40,40],b:[440,520,200,120]}],
  goals:stdGoals(1,'Hausaufgabenhefte',[{t:'grind',tag:'bike',text:'Grinde den Fahrradständer',cash:400},{t:'gap',tag:'Treppen-Drop',text:'Gap: Treppen-Drop',cash:400},{t:'manual',v:4,text:'Manual 4 Sekunden lang',cash:500}])},

 {id:'docks',name:'Pier 4',theme:'docks',w:1800,h:1200,start:[900,700,Math.PI],wallText:'PIER 4',wallTextX:560,
  coll:{name:'Rettungsringe',icon:'ring',pos:[[200,186,42],[1719,600,86],[520,470,24],[675,724,30],[1500,1000,8]]},
  letters:{S:[480,420,24],K:[488,164,66],A:[1301,650,84],T:[868,324,42],E:[1020,940,30]},tape:[1301,700,110],
  build(B){
    B.qp(500,16,800,44,'N',40);
    B.box(120,140,160,96,32,'container',{color:0,tag:'cont'}).bank(160,236,80,44,'N',32,{mat:'steel'});
    B.box(320,140,48,160,32,'container',{color:1,tag:'cont'}).box(408,140,160,48,56,'container',{color:2});
    B.rail(200,420,760,420,14,{tag:'kran',kind:'pipe'}).rail(200,470,760,470,14,{tag:'kran',kind:'pipe'});
    B.zone(16,900,1768,160,'planks').zone(16,1060,1768,124,'water').zone(960,820,120,240,'water');
    B.halfpipe(1300,560,420,180,40,44);
    B.box(820,300,96,48,32,'container',{color:3,tag:'cont'}).bank(776,304,44,40,'E',32,{mat:'steel'});
    B.box(600,700,60,36,12,'crate').box(660,712,30,24,20,'crate');
    B.box(120,880,780,14,10,'ledge',{tag:'kai'}).box(1100,880,180,14,10,'ledge',{tag:'kai'});
    B.decor('crane',1500,470);
    for(let bx=60;bx<1760;bx+=140)if(bx<940||bx>1100)B.decor('bollard',bx,1050);
    B.decor('barrel',900,640).decor('barrel',916,650,{c:1}).decor('barrel',300,600,{c:2}).decor('lamp',700,880).decor('lamp',1200,880).decor('lamp',400,330);
    B.light(1000,960,180,[255,190,120]).light(400,640,160,[255,200,140]);
  },
  gaps:[...both('Container-Hop',450,[120,140,160,96],[320,140,48,160]),...both('Becken-Gap',400,[880,820,80,240],[1081,820,100,240]),{name:'Kran-Transfer',pts:300,a:[200,410,560,20],b:[200,460,560,20]}],
  goals:stdGoals(2,'Rettungsringe',[{t:'gap',tag:'Container-Hop',text:'Gap: Container-Hop',cash:450},{t:'grind',tag:'kran',text:'Grinde die Kranschiene',cash:400},{t:'spin',v:540,text:'Lande einen 540er',cash:500}])},

 {id:'mall',name:'Galleria',theme:'mall',w:1600,h:1100,start:[800,800,-Math.PI/2],
  coll:{name:'Einkaufstüten',icon:'bag',pos:[[325,580,22],[1583,500,74],[800,890,26],[700,70,42],[1080,960,22]]},
  letters:{S:[330,124,54],K:[800,495,28],A:[17,500,74],T:[1250,40,42],E:[520,960,22]},tape:[1360,124,70],
  build(B){
    B.box(200,16,1200,114,32,'platform',{tag:'mezz'}).stairs(460,130,140,56,'N',32).bank(1100,130,120,60,'N',32,{mat:'metal'});
    B.rail(220,124,440,124,44,{tag:'gelaender'}).rail(620,124,1080,124,44,{tag:'gelaender'}).rail(1240,124,1380,124,44,{tag:'gelaender'});
    B.box(720,440,160,110,18,'fountain',{tag:'brunnen'});
    B.box(560,470,60,50,14,'planter').box(980,470,60,50,14,'planter');
    B.box(700,620,70,14,10,'bench').box(830,620,70,14,10,'bench').box(700,380,70,14,10,'bench').box(830,380,70,14,10,'bench');
    B.qp(16,200,40,600,'W',36).qp(1544,200,40,600,'E',36);
    B.box(300,560,50,40,12,'podium').box(1250,560,50,40,12,'podium');
    B.funbox(700,860,200,60,16,'we',{label:'SALE'}).kicker(320,860,40,50,'E',14);
    B.rail(400,960,640,960,12,{tag:'mallrail'}).rail(960,960,1200,960,12);
    B.zone(600,340,400,320,'carpet');
    B.decor('mannequin',360,620).decor('mannequin',1240,620,{c:1}).decor('plant',560,700).decor('plant',1040,700).decor('plant',400,300).decor('plant',1200,300).decor('bin',650,700);
    for(const [lx,ly] of [[300,300],[800,300],[1300,300],[300,700],[800,700],[1300,700],[500,1000],[1100,1000]])B.light(lx,ly,170,[230,240,255]);
  },
  gaps:[...both('Brunnen-Gap',450,[660,440,60,110],[881,440,100,110]),{name:'Mezzanine-Drop',pts:300,a:[200,16,1200,114],b:[200,200,1200,200]}],
  goals:stdGoals(3,'Einkaufstüten',[{t:'grind',tag:'brunnen',text:'Grinde den Brunnenrand',cash:400},{t:'gap',tag:'Brunnen-Gap',text:'Gap: Brunnen-Gap',cash:450},{t:'manual',v:5,text:'Manual 5 Sekunden lang',cash:500}])},

 {id:'park',name:'Betonwerk',theme:'park',w:1800,h:1200,start:[900,720,0],
  coll:{name:'Kugellager',icon:'bearing',pos:[[201,200,84],[599,300,84],[1100,700,22],[740,828,22],[1783,420,86]]},
  letters:{S:[450,600,20],K:[400,18,84],A:[930,530,30],T:[1400,325,34],E:[1241,860,72]},tape:[400,18,114],
  build(B){
    B.bowl(200,16,400,380,40,{tag:'bowl'}).box(152,16,48,380,40,'platform').box(600,16,48,380,40,'platform');
    B.qp(700,16,1084,44,'N',40).qp(1740,100,44,640,'E',40);
    B.funbox(860,480,140,100,20,'wes',{label:'BETON'});
    B.kicker(1160,300,40,50,'E',20).box(1320,290,160,70,24,'ledge',{tag:'euro'});
    B.halfpipe(1240,800,360,140,28,32,{floor:'smooth'});
    B.rail(300,600,600,600,10).rail(300,680,600,680,10,{tag:'flat'}).rail(1100,620,1100,760,12);
    B.box(640,820,200,16,12,'ledge',{tag:'hubba'}).box(380,900,16,160,12,'ledge');
    B.zone(16,1080,1768,104,'grass');
    for(const tx of [100,330,560,820,1060,1300,1540,1720])B.decor('tree',tx,1150);
    B.decor('lamp',700,500).decor('lamp',1150,500).decor('lamp',300,800).decor('bin',1050,460).decor('bush',150,1060);
    B.decal('graffiti',1000,950,{text:'SKATE OR DIE',c:3,s:2}).decal('graffiti',450,450,{text:'BOWL',c:0,s:3});
  },
  gaps:[{name:'Euro Gap',pts:450,a:[1150,290,60,70],b:[1320,280,170,90]},...both('Pyramiden-Gap',350,[810,470,60,120],[1001,470,90,120])],
  goals:stdGoals(4,'Kugellager',[{t:'spin',v:540,text:'Lande einen 540er',cash:500},{t:'lip',tag:'bowl',text:'Lip Trick im Bowl',cash:400},{t:'gap',tag:'Euro Gap',text:'Gap: Euro Gap',cash:450}])},

 {id:'plaza',name:'Neon Plaza',theme:'plaza',w:1800,h:1200,start:[900,710,0],
  coll:{name:'Neonröhren',icon:'neon',pos:[[720,430,24],[1783,500,84],[345,922,30],[900,18,88],[1550,1100,8]]},
  letters:{S:[850,650,24],K:[17,500,82],A:[900,540,28],T:[745,1000,50],E:[1250,760,22]},tape:[160,100,100],
  build(B){
    B.box(16,16,300,200,90,'building').box(1484,16,300,200,90,'building');
    B.qp(316,16,1168,44,'N',40).qp(16,216,44,560,'W',40).qp(1740,216,44,560,'E',40);
    B.box(600,420,240,20,14,'ledge',{tag:'plaza'}).box(960,420,240,20,14,'ledge',{tag:'plaza'}).box(600,640,600,20,14,'ledge',{tag:'plaza'});
    B.box(840,500,120,80,16,'fountain');
    B.zone(16,860,1768,200,'asphalt').paint(16,958,1768,3,'#f4f4f8',true);
    B.box(300,900,90,44,20,'car',{color:0}).box(700,980,90,44,20,'car',{color:1,tag:'taxi'}).box(1200,900,90,44,20,'car',{color:2});
    B.kicker(620,980,40,44,'E',16);
    B.rail(400,760,700,760,12,{tag:'plaza'}).rail(1100,760,1400,760,12);
    B.decor('neon',500,330,{text:'SK8',col:'#ff4fd8'}).decor('neon',1300,330,{text:'OPEN',col:'#7cf3ff'}).decor('neon',900,1110,{text:'BAR',col:'#ffd166'});
    for(const lx of [200,560,1000,1440,1640])B.decor('lamp',lx,850);
    B.decor('hydrant',480,860).decor('bin',1150,620).decor('palm',150,1120).decor('palm',1680,1120);
    B.light(900,540,200,[140,180,255]);
  },
  gaps:[{name:'Taxi-Gap',pts:450,a:[610,970,50,64],b:[791,960,120,90]},{name:'Aufs Dach',pts:600,a:[16,216,44,560],b:[16,16,300,200]}],
  goals:stdGoals(5,'Neonröhren',[{t:'gap',tag:'Taxi-Gap',text:'Gap: Über das Taxi',cash:450},{t:'grindtime',tag:'plaza',v:3,text:'Grinde 3 Sek. die Plaza-Kante',cash:500},{t:'gap',tag:'Aufs Dach',text:'Finde den Weg aufs Dach',cash:600}])},

 {id:'kanal',name:'Flutkanal',theme:'canal',w:1400,h:1700,start:[600,1500,-Math.PI/2],
  coll:{name:'Spraydosen',icon:'spray',pos:[[1000,700,24],[920,950,26],[17,1500,84],[1060,1315,26],[400,1200,24]]},
  letters:{S:[380,300,24],K:[17,800,84],A:[360,535,26],T:[700,590,40],E:[1383,1200,84]},tape:[1383,200,108],
  build(B){
    B.qp(16,16,56,1668,'W',40).qp(1328,16,56,1668,'E',40);
    B.zone(680,16,40,1668,'water').zone(660,400,80,60,'planks').zone(660,1000,80,60,'planks');
    B.rail(120,300,640,300,14,{tag:'rohr',kind:'pipe'}).rail(760,700,1280,700,14,{tag:'rohr',kind:'pipe'}).rail(120,1200,640,1200,14,{kind:'pipe'});
    B.box(300,520,120,30,16,'ledge').box(900,900,40,140,16,'ledge').box(980,1300,160,30,16,'ledge');
    B.kicker(600,560,40,60,'E',16).kicker(760,1400,40,60,'W',16);
    for(const gy of [200,600,1100,1500])B.decal('grate',640,gy).decal('grate',740,gy+40);
    B.decal('graffiti',200,800,{text:'FLUT',c:0,s:4}).decal('graffiti',900,450,{text:'RAD',c:2,s:3}).decal('graffiti',950,1550,{text:'SK8',c:4,s:3});
    B.decor('barrel',500,900).decor('barrel',516,910,{c:2}).decor('cone',820,1200).decor('bush',150,1620).decor('bush',1250,60);
  },
  gaps:[...both('Rinnen-Gap',400,[560,16,120,1668],[721,16,140,1668])],
  goals:stdGoals(6,'Spraydosen',[{t:'gap',tag:'Rinnen-Gap',text:'Gap: Über die Rinne',cash:400},{t:'grind',tag:'rohr',text:'Grinde das große Rohr',cash:400},{t:'air',v:60,text:'Big Air: 60 px an der Böschung',cash:500}])},

 {id:'dach',name:'Über den Dächern',theme:'roof',w:1800,h:1300,start:[400,700,0],
  coll:{name:'Taubenfedern',icon:'feather',pos:[[230,220,26],[1250,1000,22],[400,18,78],[1659,780,86],[575,615,40]]},
  letters:{S:[360,500,22],K:[1160,230,30],A:[820,330,40],T:[490,940,20],E:[1241,800,84]},tape:[1480,290,70],
  build(B){
    B.zone(760,16,120,1268,'void').zone(880,560,904,80,'void').zone(760,900,120,30,'planks');
    B.kicker(700,300,48,60,'E',18).kicker(880,1100,48,60,'W',18);
    B.box(200,200,60,40,16,'ac').box(300,200,60,40,16,'ac').box(420,900,140,80,10,'skylight');
    B.box(1100,200,120,60,20,'roof').bank(1100,260,120,44,'N',20,{mat:'wood'});
    B.box(1440,260,80,60,60,'watertower').box(1400,280,40,40,36,'crate');
    B.halfpipe(1240,720,420,160,40,44);
    B.rail(120,500,600,500,12,{tag:'rohr2',kind:'pipe'}).rail(1000,1000,1500,1000,12,{kind:'pipe'});
    B.qp(16,16,744,44,'N',36);
    B.box(560,600,30,30,30,'roof');
    B.decor('dish',300,1100).decor('dish',1600,1150).decor('dish',1000,400).decor('plant',150,800);
    B.decal('tracks',200,1150,{len:120});
  },
  gaps:[...both('Dachsprung',450,[690,16,70,1268],[881,16,200,1268]),...both('Gassen-Sprung',450,[880,480,904,80],[880,641,904,120])],
  goals:stdGoals(7,'Taubenfedern',[{t:'gap',tag:'Dachsprung',text:'Gap: Dachsprung',cash:450},{t:'gap',tag:'Gassen-Sprung',text:'Gap: Gassen-Sprung',cash:450},{t:'grind',tag:'rohr2',text:'Grinde die Dachleitung',cash:400}])},

 {id:'winter',name:'Winterpark',theme:'winter',w:1700,h:1200,start:[850,640,0],
  coll:{name:'Schneekristalle',icon:'crystal',pos:[[649,180,84],[1200,760,22],[850,420,8],[1200,224,50],[300,1100,8]]},
  letters:{S:[500,700,22],K:[151,180,84],A:[980,880,26],T:[470,910,26],E:[1683,500,84]},tape:[1200,150,70],
  build(B){
    B.zone(600,300,500,240,'ice');
    B.halfpipe(150,100,500,170,40,44);
    B.qp(1640,100,44,700,'E',40);
    B.rail(300,700,700,700,12,{tag:'stamm',kind:'log'}).rail(1000,760,1400,760,12,{kind:'log'});
    B.box(900,860,160,40,16,'snowbox',{tag:'snowbox'}).funbox(400,880,140,60,16,'we',{label:'FROST'});
    B.box(1100,100,200,120,60,'cabin').bank(1140,220,120,60,'N',40,{mat:'wood'});
    for(const [tx,ty] of [[60,400],[90,600],[60,800],[1560,920],[1620,1080],[1350,1100],[700,1120],[200,1000],[1480,300]])B.decor('pine',tx,ty);
    B.decor('snowman',800,600).decor('snowman',1300,950).decor('lamp',600,560).decor('lamp',1100,560).decor('lamp',800,1000);
  },
  gaps:[{name:'Aufs Hüttendach',pts:500,a:[1140,220,120,60],b:[1100,100,200,120]},...both('Funbox-Gap',350,[350,870,60,80],[541,870,80,80])],
  goals:stdGoals(8,'Schneekristalle',[{t:'grind',tag:'stamm',text:'Grinde einen Baumstamm',cash:400},{t:'gap',tag:'Aufs Hüttendach',text:'Rauf aufs Hüttendach',cash:500},{t:'spin',v:720,text:'Lande einen 720er',cash:700}])},

 {id:'giesserei',name:'Gießerei',theme:'foundry',w:1900,h:1300,start:[950,900,0],
  coll:{name:'Zahnräder',icon:'gear',pos:[[240,820,34],[1640,820,34],[1599,120,104],[600,1150,22],[17,700,80]]},
  letters:{S:[350,400,24],K:[301,120,104],A:[950,1040,30],T:[330,600,50],E:[1883,700,84]},tape:[301,200,134],
  build(B){
    B.halfpipe(300,16,1300,240,56,48,{floor:'metal'});
    B.zone(60,560,656,60,'lava').zone(1200,560,640,60,'lava');
    B.zone(800,720,300,48,'convE');
    B.box(200,800,80,80,24,'crucible').box(1600,800,80,80,24,'crucible');
    B.funbox(860,1000,180,80,20,'wes',{label:'HEISS'});
    B.rail(100,400,600,400,14,{kind:'pipe',tag:'pipe10'}).rail(1300,400,1800,400,14,{kind:'pipe'}).rail(400,1150,800,1150,12,{kind:'pipe'});
    B.kicker(300,640,60,48,'N',18).kicker(1500,640,60,48,'N',18);
    B.qp(1840,300,44,800,'E',40).qp(16,300,44,800,'W',40);
    B.decor('furnace',120,1250).decor('furnace',1780,1250).decor('furnace',950,330).decor('barrel',700,880).decor('barrel',716,890,{c:2}).decor('barrel',1200,880,{c:0});
    B.light(950,640,260,[255,140,60]);
  },
  gaps:[...both('Lava-Sprung',500,[60,621,1780,90],[60,470,1780,89])],
  goals:stdGoals(9,'Zahnräder',[{t:'air',v:90,text:'Mega-Air: 90 px in der Riesen-Halfpipe',cash:800},{t:'gap',tag:'Lava-Sprung',text:'Gap: Lava-Sprung',cash:500},{t:'grindtime',tag:'pipe10',v:4,text:'Grinde 4 Sek. auf dem Rohr',cash:500}])}
];
