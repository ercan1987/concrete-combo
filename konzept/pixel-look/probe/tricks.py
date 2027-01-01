"""Trick-Posen für den Look „Modern“ – bewusst überzeichnet, damit jeder Trick an der Silhouette erkennbar ist.
Koordinaten wie posen.py (f = Nose, s = Zehenseite, u = oben). Das Board gehört zur Pose: brd=(Mitte f,s,u, yaw,pitch,roll) in Grad,
Drehsinn wie im Spiel (Basis = Rz(yaw)·Ry(pitch)·Rx(roll); pitch + = Nose runter, roll + = Zehenkante hoch)."""
import numpy as np
V=lambda *a: np.array(a,float)
def R(ax,d):
    a=np.radians(d); c,s=np.cos(a),np.sin(a)
    return {'x':np.array([[1,0,0],[0,c,-s],[0,s,c]]),'y':np.array([[c,0,s],[0,1,0],[-s,0,c]]),'z':np.array([[c,-s,0],[s,c,0],[0,0,1]])}[ax]
def basis(b): return R('z',b[3])@R('y',b[4])@R('x',b[5])
def on(b,f,s=0.,u=0.): return V(*b[:3])+basis(b)@V(f,s,u)
def T(hip,up,brd,yaw=-14,look=(1,.35,-.25),ff=None,bf=None,hf=None,hb=None,Hf=None,Hb=None,ffp=7.2,bfp=-7.2,kf=None,kb=None,flat=False,**k):
    """Füße stehen auf dem Board (ffp/bfp = Stelle auf dem Deck), außer ff/bf ist frei angegeben: (f,s,u[,Zehenrichtung f,s,u])
    Hand: hf/hb relativ zur Schulter oder Hf/Hb=(Stelle -1..1, 'toe'|'heel'|'mid') = greift das Board"""
    a=dict(hip=hip,up=up,brd=brd,yaw=yaw,look=look,ff=ff,bf=bf,hf=hf,hb=hb,Hf=Hf,Hb=Hb,ffp=ffp,bfp=bfp,kf=kf,kb=kb)
    B=basis(brd); n=B@V(0,0,1); p=dict(_a=a,hip=tuple(hip),upv=tuple(up),yaw=yaw,look=look,brd=tuple(brd)); 
    for s,fr,pos,dd in(('f',ff,ffp,V(.28,1,0)),('b',bf,bfp,V(.05,1,0))):
        if fr is None: p[s+'f']=tuple(on(brd,pos,.4)); p['D'+s]=tuple(B@dd); p['U'+s]=tuple(n)
        else:
            p[s+'f']=tuple(fr[:3]); d=V(*(fr[3:6] if len(fr)>=6 else dd)); d/=np.linalg.norm(d); u=V(*fr[6:9]) if len(fr)>=9 else V(0,0,1); u=u-d*(u@d)
            if np.linalg.norm(u)<.1: u=V(0,0,1)
            p['D'+s]=tuple(d); p['U'+s]=tuple(u/np.linalg.norm(u))
    for s,h,g in(('f',hf,Hf),('b',hb,Hb)):
        if g is not None:
            side={'toe':3.9,'heel':-3.9,'mid':0}[g[1]]; p['H'+s]=tuple(on(brd,g[0]*11.2,side,-.6))
        else: p['h'+s]=h
    if kf: p['kf']=kf
    if kb: p['kb']=kb
    p.update(k); return p
UP,OUT=(0,0,1),(0,1,0)
TRICK=dict(
# ---------- Grabs ----------
 # Method: Hohlkreuz, Knie nach unten, Board hinter dem Rücken hochgezogen, freier Arm steil nach oben
 method=T((1,1.5,20),(.05,-.55,1),(-.5,-9.5,20.5,0,-8,-78),yaw=-20,look=(1,.5,.25),Hf=(.12,'heel'),hb=(-4,4.5,10.5)),
 # Indy: Hocke über dem Board, hintere Hand vorne an der Zehenkante, vorderer Arm reißt nach oben
 indy=T((-1.5,-5.5,18.6),(.1,1.05,1),(0,0,14,0,0,20),yaw=8,look=(1,.5,.0),Hb=(-.1,'toe'),hf=(6.5,-4.5,9.5)),
 # Melon: vordere Hand greift hinter dem Bein die Fersenkante, hinterer Arm weit nach hinten oben
 melon=T((-1,1.5,19.5),(.6,-.12,1),(1,-2.5,15.5,-12,4,-42),yaw=-40,look=(1,.25,-.1),Hf=(.22,'heel'),hb=(-10,1.5,7)),
 # Nosegrab: Board steil, Nose in der Hand vor der Brust, hinteres Bein lang
 nosegrab=T((-5,-2.5,23),(.75,.3,1),(1.5,.5,14.5,0,-42,0),yaw=-24,look=(1,.25,-.05),Hf=(1.0,'mid'),hb=(-10,-1.5,7)),
 # Tailgrab: Tail an der Hand hinter dem Po, vorderes Bein lang nach vorn gestreckt, vorderer Arm nach oben
 tailgrab=T((1.5,-2.5,23),(-.55,.3,1),(.5,.5,14.5,0,40,0),yaw=8,look=(1,.35,-.2),Hb=(-1.0,'mid'),hf=(7.5,0,10)),
 # Crossbone: Method mit quer gerissenem Board, hinteres Bein durchgestreckt
 crossbone=T((-3.5,-3.5,20.5),(.3,1.05,1),(4.5,5,15,30,-28,16),yaw=14,look=(1,.5,.1),Hb=(-.55,'toe'),hf=(5,-6.5,10)),
 # Japan: wie Method, aber eingerollt – vordere Hand außen ums Knie an die Zehenkante
 japan=T((2,1.5,20.5),(.62,.1,1),(-2.5,-8.5,19,16,-26,-72),yaw=-34,look=(1,.5,-.3),Hf=(.42,'heel'),hb=(-7,-1.5,10)),
 # Stalefish: hintere Hand hinter dem Körper an die Fersenkante, vorderer Arm zeigt lang nach vorn
 stalefish=T((1.5,1,19),(-.55,-.2,1),(1,-2,14.5,10,-16,-34),yaw=38,look=(1,.35,.05),Hb=(-.2,'heel'),hf=(11,3.5,5)),
 # Mute: vordere Hand an der Zehenkante vor dem vorderen Fuß, hinterer Arm hoch
 mute=T((-1,-5.5,19.5),(.45,1.1,1),(0,.5,14.5,26,-12,18),yaw=-36,look=(1,.45,.05),Hf=(.32,'toe'),hb=(-7,-3,10)),
 # Benihana: hinterer Fuß fliegt nach unten weg, hintere Hand hält das Tail, vorderes Knie an der Brust
 benihana=T((-.5,-2.5,23),(-.35,.25,1),(1.5,.5,18,0,18,0),yaw=12,look=(1,.5,-.15),Hb=(-.98,'mid'),hf=(7,0,10),bf=(-9,7.5,7.5,-.3,1,-.5)),
 # Madonna: vorderes Bein hinter dem Board lang nach unten, vordere Hand an der Nose
 madonna=T((-1.5,-1,23),(.45,.1,1),(0,1.5,16.5,8,-24,10),yaw=-30,look=(1,.35,-.2),Hf=(.96,'mid'),hb=(-8.5,-1,9.5),ff=(8,-8.5,8.5,.8,.5,-.5)),
 # Rocket: beide Füße am Tail, beide Hände an der Nose, Board steht senkrecht
 rocket=T((-7.5,-1.5,20),(.5,.2,1),(3,1,17.5,0,-70,0),yaw=-76,look=(1,.1,.05),ff=(-1.2,-2.2,9.5,1,-.1,.45),bf=(-1.2,3.6,9.5,1,.15,.45),Hf=(1,'heel'),Hb=(1,'toe'),kf=(.7,-.6,.8),kb=(.7,.7,.8)),
 # Judo: vorderes Bein tritt waagerecht nach vorn, Hand hält die Fersenkante
 judo=T((-2.5,-1,23),(.0,-.1,1),(-3.5,-1,18,0,-8,-24),yaw=-18,look=(1,.25,0),ff=(15.5,1.5,20.5,.35,.1,1,-1,0,.4),Hf=(.5,'heel'),hb=(-8,1,9.5)),
 # Stiffy: beide Beine waagerecht durchgestreckt, Klappmesser
 stiffy=T((0,-6.5,22),(.1,1.0,1),(0,11.5,20.5,0,0,70),yaw=-8,look=(.8,.8,.1),Hf=(.1,'mid'),hb=(-8.5,-2,9)),
 # Airwalk: läuft in der Luft, Board an der Nose in der Hand
 airwalk=T((-1.5,-1,23.5),(.15,.12,1),(-1,7,23.5,4,-12,0),yaw=-46,look=(1,.1,-.05),ff=(-13,-4,12,.6,.1,-.8),bf=(12,1,11,.9,.1,.45),Hf=(1,'mid'),hb=(-7.5,0,9.5)),
 # Christ Air: gestreckt wie ein Kreuz, Board in der ausgestreckten Hand
 christ=T((0,0,23.5),(0,-.06,1),(-16.5,0,36,0,90,0),yaw=0,look=(.35,1,.25),ff=(1.6,0,6.3,.3,1,-.6),bf=(-1.6,0,5.9,-.2,1,-.6),hf=(12.3,0,2.5),hb=(-12.3,0,2.5)),
# ---------- Flips ----------
 # Heelflip: vorderer Fuß tritt zur Zehenseite heraus
 heel=T((-1.5,-3.5,22.5),(-.05,-.05,1),(0,0,7.5,0,0,0),yaw=4,look=(.8,.6,-.2),ff=(8.5,11.5,17,.35,1,.5),bf=(-7.5,.6,13),hf=(9.5,-3,6),hb=(-8.5,2,7.5)),
 # Shove-it: hinterer Fuß schaufelt nach hinten weg, vorderes Knie hoch
 scoop=T((.5,-1.5,22.5),(.25,.3,1),(0,0,7.5,0,0,0),yaw=18,look=(.9,.5,-.3),ff=(5.5,1.5,17),bf=(-13.5,-8,11.5,-.4,.7,-.5),hf=(8.5,3.5,5.5),hb=(-7.5,-4,8)),
 # 360 Flip: Explosion – Beine weit gespreizt, Arme in V
 star=T((-.4,-3,25),(0,.25,1),(0,0,7.5,0,0,0),yaw=-4,look=(.75,.65,-.3),ff=(14.5,2,18.5,.6,.8,.35),bf=(-14.5,2,18,-.6,.8,.35),hf=(8,0,10),hb=(-8,0,10)),
 # Hardflip: Board stellt sich zwischen den Beinen auf, vorderes Bein steil nach vorn oben
 hard=T((-2.5,-2,22.5),(-.35,.15,1),(0,0,7.5,0,0,0),yaw=-20,look=(1,.35,-.3),ff=(13.5,-1,24,.4,.3,1,-1,0,.3),bf=(-6,1,8.5),hf=(7.5,3,8.5),hb=(-9.5,0,4)),
 # Ollie North: vorderer Fuß schießt über die Nose hinaus
 north=T((-3,-1.5,21.5),(-.25,.15,1),(-1,0,9.4,0,-22,0),yaw=-22,look=(1,.25,-.15),ff=(16.5,1,15.5,1,.25,.35),hf=(8,2,7),hb=(-9.5,1,6)),
 # Ollie South: hinterer Fuß schießt über das Tail hinaus
 south=T((3,-1.5,21.5),(.35,.2,1),(1,0,9.4,0,22,0),yaw=-8,look=(1,.35,-.1),bf=(-16.5,1,15.5,-1,.25,.35),hf=(9.5,1,5),hb=(-7,0,9.5)),
 # Impossible: vorderes Knie an der Brust, hinteres Bein lang – das Board wickelt sich darum
 imp=T((.5,-2,24),(.2,.35,1),(0,0,7.5,0,0,0),yaw=-10,look=(.7,.6,-.4),ff=(6.5,4.5,22.5,.5,1,0),bf=(-5,1,7.5),hf=(8.5,0,7),hb=(-9,0,7.5)),
 # Body Varial: Pirouette, Arme eng am Körper, Knie angezogen
 pirou=T((0,-2.5,23),(0,.2,1),(0,0,11,0,0,0),yaw=0,look=(.6,.8,-.1),ff=(3,2,15.5),bf=(-3,1,14.5),hf=(-5,5.5,-3),hb=(5,5.5,-4)),
# ---------- Grinds (Board-Lage im Spiel, Körper im Board-Raum) ----------
 # 50-50: tief und breit, Arme wie Flügel
 g50=T((-1,-4,14.5),(.15,.5,1),(0,0,5,0,0,0),yaw=-24,look=(1,.3,-.1),hf=(9.5,3,5.5),hb=(-10.5,-.5,4)),
 # Nosegrind / Nose Manual: Gewicht weit nach vorn, Tail in der Luft
 gnose=T((4.5,-3,17),(.55,.25,1),(0,0,8.6,0,20,0),yaw=-30,look=(1,.25,-.2),hf=(8,4,4),hb=(-9,-2,9.5)),
 # 5-0 / Manual: Gewicht nach hinten, vorderes Bein lang, Arme ausgebreitet
 g5o=T((-5.5,-3,17),(-.45,.25,1),(0,0,8.6,0,-20,0),yaw=-18,look=(1,.25,-.05),hf=(9.5,1,8),hb=(-10.5,2,1.5)),
 # Boardslide: Board quer, Fahrt zur Fersenseite, Blick und Arm über die Schulter in Fahrtrichtung
 slb=T((0,1,14.8),(.1,-.12,1),(0,0,5,0,0,0),yaw=66,look=(.25,-1,-.1),hf=(3.5,10.5,4),hb=(-2,-11.5,4.5),kf=(.6,1,0),kb=(-.6,1,0)),
 # Lipslide: Board quer, Fahrt zur Zehenseite, surft frontal
 slf=T((0,-3.5,14),(-.05,.4,1),(0,0,5,0,0,0),yaw=-34,look=(.15,1,-.1),hf=(7,8,5.5),hb=(-9.5,-5,6.5),kf=(.5,1,0),kb=(-.5,1,0)),
 # Smith: hintere Achse auf der Kante, Nose hängt tief, vorderes Bein lang
 smith=T((-5,-3.5,16.5),(.1,.35,1),(0,0,7.4,10,20,-16),yaw=-10,look=(1,.35,-.35),hf=(9,-2,7.5),hb=(-9.5,3,6)),
 # Crooked: auf der Nose, Körper gegen das Board verdreht
 crook=T((3.5,-2.5,17),(.3,.45,1),(0,0,8.4,0,17,-12),yaw=34,look=(1,.4,-.1),hf=(6.5,6.5,6.5),hb=(-7.5,-5.5,8)),
# ---------- Lips ----------
 # Stall: an der Kante aufgerichtet, Hand am Tail-Bein, freier Arm hoch
 stall=T((-4.5,-3,16),(-.3,.45,1),(0,0,8,0,-26,0),yaw=-6,look=(1,.35,.05),hf=(6.5,0,10.5),hb=(-9.5,3,3)),
 # Invert: Handstand auf der Kante, Board gegriffen, Knie angezogen
 invert=dict(hip=(-.5,-4,21.5),upv=(.05,.62,-1),yaw=10,look=(.35,1,-.1),brd=(0,3.5,27.5,0,180,0),inv=1),
 # Gymnast / Eggplant: Handstand, Beine im Spagat
 split=dict(hip=(0,0,23),upv=(0,.04,-1),yaw=8,look=(.3,1,-.1),brd=(0,2,-90,0,0,0),inv=1),
# ---------- Wallride, Jubel ----------
 wall=T((-1,-4.5,15.5),(.15,.55,1),(0,0,6,0,0,-58),yaw=-14,look=(1,.1,.1),hf=(9,2,7),hb=(-9,0,8)),
 # … Wand auf der Zehenseite: Hand streift die Wand
 wall2=T((-1,-7.5,15),(.1,.45,1),(0,0,6,0,0,55),yaw=-20,look=(1,.35,.1),hf=(4,10.5,4.5),hb=(-9.5,-3,7)),
 cheer=T((-.4,-1.2,18),(0,.05,1),(0,0,5,0,0,0),yaw=-4,look=(.45,1,.25),hf=(5.5,.5,11),hb=(-5.5,.5,11)),
# ---------- Sturz ----------
 # Hechtsprung: waagerecht, Arme voraus
 hecht=T((-3,0,13),(1,.05,.2),(0,0,-90,0,0,0),yaw=-88,look=(1,0,.3),ff=(-22,-4.5,12.5,-.35,0,-1,1,0,0),bf=(-21.5,4.5,16.5,-.35,0,-1,1,0,0),hf=(9.5,-7.5,3),hb=(9.5,7.5,4)),
 # liegt auf dem Bauch
 bauch=T((-3,0,3.6),(1,.03,-.02),(0,0,-90,0,0,0),yaw=-88,look=(.9,.45,-.1),ff=(-20,-4.5,4.2,-1,-.3,-.1,0,0,-1),bf=(-19,5,4.2,-1,.4,-.1,0,0,-1),hf=(7.5,-7,-1.5),hb=(5,8.5,-1.5)),
 # sitzt benommen
 sitz=T((-3,-1,4.2),(-.12,.1,1),(0,0,-90,0,0,0),yaw=-62,look=(.8,.6,-.45),ff=(12.5,-4,2,.3,-.2,1,-1,0,0),bf=(10,7.5,2,.3,.4,1,-1,0,0),hf=(-1.5,2,8.5),hb=(-5,-3.5,-11)),
)
def handstand(p,split):
    """stützende Hand am Boden (hintere), Beine in der Luft"""
    b=p['brd']; B=basis(b); p=dict(p)
    if not split:
        for s,pos in(('f',-5.5),('b',5.5)): p[s+'f']=tuple(on(b,pos,-.4)); p['D'+s]=tuple(B@V(0,1,.1)); p['U'+s]=tuple(B@V(0,0,1))
        p['Hf']=tuple(on(b,-2.5,-3.9,-.6)); p['Hb']=(-2.5,2.5,0.6); p['kf']=(.5,1,-.2); p['kb']=(-.5,1,-.2)
    else:
        p['ff']=(15,-.5,31); p['Df']=(.8,.3,.5); p['Uf']=(0,0,-1); p['bf']=(-15,1,32); p['Db']=(-.8,.3,.5); p['Ub']=(0,0,-1); p['Hf']=(4,2,.6); p['Hb']=(-4,1,.6); p['kf']=(0,1,1); p['kb']=(0,1,1)
    return p
TRICK['invert']=handstand(TRICK['invert'],False); TRICK['split']=handstand(TRICK['split'],True)

# ---------- abgeleitete Posen (gleiche Zeichnung, andere Haltung): Name -> (gemalte Vorlage, Pose) ----------
def tweak(k):
    """Grab länger gehalten: Board weiter weggezogen, Körper stärker verdreht, freier Arm höher"""
    a=dict(TRICK[k]['_a']); h,b=V(*a['hip']),V(*a['brd']); d=b[:3]-h; d/=max(np.linalg.norm(d),1e-6); a['hip']=tuple(h-d*.5+V(0,0,.4)); a['brd']=tuple(np.r_[b[:3]+d*1.5,b[3:]*1.16])
    u=V(*a['up']); a['up']=(u[0]*1.25,u[1]*1.25,u[2])
    for s in('hf','hb'):
        if a[s] is not None: v=V(*a[s]); a[s]=tuple(v*V(.9,.9,1)+V(0,0,2.2))
    for s in('ff','bf'):
        if a[s] is not None: f=V(*a[s][:3]); a[s]=tuple(f+(f-h)/np.linalg.norm(f-h)*1.2)+tuple(a[s][3:])
    return T(**a)
def wackeln(k):
    """Balance: Arme kippen zur anderen Seite, Oberkörper lehnt mit"""
    a=dict(TRICK[k]['_a']); u=V(*a['up']); h=V(*a['hip']); a['up']=(u[0]+.04,u[1]-.24,u[2]); a['hip']=tuple(h+V(0,-.7,-.5)); f,b=V(*a['hf']),V(*a['hb'])
    up=f[2]>=b[2]; a['hf']=tuple(f+V(.6,0,-6 if up else 5.5)); a['hb']=tuple(b+V(-.6,0,5.5 if up else -6)); return T(**a)
GRABS=['method','indy','melon','nosegrab','tailgrab','crossbone','japan','stalefish','mute','benihana','madonna','rocket','judo','stiffy','airwalk','christ']
WACK=['g50','gnose','g5o','slb','slf','smith','crook','stall','wall','wall2']
NEBEN={k+'_t':(k,tweak(k)) for k in GRABS if k!='christ'}
NEBEN.update({k+'_w':(k,wackeln(k)) for k in WACK})
NEBEN.update(
 tweak=('melon',T((-1,2,19.5),(.55,-.3,1),(1.5,-4,16.5,32,-14,-62),yaw=-40,look=(1,.25,.1),Hf=(.1,'heel'),hb=(-8,2,10))),
 roastbeef=('stalefish',T((0,-3,19),(-.1,.5,1),(0,-.5,14,0,0,-26),yaw=30,look=(1,.45,0),Hb=(0,'heel'),hf=(7,1,9.5))),
 seatbelt=('mute',T((0,-4,19),(-.35,.85,1),(0,.5,15,-14,16,12),yaw=34,look=(1,.5,0),Hf=(-.7,'toe'),hb=(-8,-4,9))),
 crail=('indy',T((.5,-5,19),(.5,.95,1),(0,.5,15,14,-20,14),yaw=-40,look=(1,.5,0),Hb=(.8,'toe'),hf=(6,-7,9))),
 delmar=('indy',T((-2.5,-5,18.6),(-.35,.95,1),(.5,.5,14.5,-30,-4,34),yaw=14,look=(1,.5,.1),Hb=(-.1,'toe'),hf=(4,-5,10.5))),
 rchrist=('christ',T((0,0,23.5),(0,-.1,1),(0,-1,47.5,0,0,180),yaw=0,look=(.35,1,.35),ff=(1.6,0,6.3,.3,1,-.6),bf=(-1.6,0,5.9,-.2,1,-.6),hf=(5,0,11.3),hb=(-5,0,11.3))),
 overcrook=('gnose',T((3.5,-2.5,17),(.4,.05,1),(0,0,8.4,0,17,12),yaw=-58,look=(1,.05,-.1),hf=(6,5,8),hb=(-7,-6,6))),
 feeble=('smith',T((-4.5,-3,16.5),(-.2,.2,1),(0,0,7.4,-10,16,18),yaw=-30,look=(1,.25,-.25),hf=(8.5,5,5),hb=(-9,-1,9))),
 blunt=('slb',T((1.5,0,19.5),(-.28,-.1,1),(3.5,0,9.8,0,-38,0),yaw=66,look=(.25,-1,-.1),hf=(4,10,7),hb=(-3,-11.5,1),kf=(.6,1,0),kb=(-.6,1,0))),
 nblunt=('slf',T((-1.5,-3.5,19.5),(.28,.35,1),(-3.5,0,9.8,0,38,0),yaw=-34,look=(.15,1,-.1),hf=(8.5,7,1),hb=(-8,-5,8.5),kf=(.5,1,0),kb=(-.5,1,0))),
 nslide=('slf',T((-4,-3.5,14.5),(.3,.35,1),(-7.5,0,6,0,-9,0),yaw=-34,look=(.15,1,-.1),hf=(9,6,2),hb=(-8,-5,8.5),kf=(.5,1,0),kb=(-.5,1,0))),
 tslide=('slb',T((4,.8,15),(-.3,-.12,1),(7.5,0,6,0,9,0),yaw=66,look=(.25,-1,-.1),hf=(4,10,7.5),hb=(-3,-11.5,1),kf=(.6,1,0),kb=(-.6,1,0))),
 dark=('slf',T((0,-3,18),(-.05,.25,1),(0,0,5.4,0,0,180),yaw=-34,look=(.15,1,0),ff=(6.2,.4,8),bf=(-6.2,.4,8),hf=(6,5,10),hb=(-7,-4,10),kf=(.5,1,0),kb=(-.5,1,0))),
 casper=('slf',T((-2,-3,18.5),(-.3,.3,1),(0,0,7.5,0,-22,180),yaw=-34,look=(.15,1,-.1),ff=(5,.4,12),bf=(-9.5,1,5),hf=(7.5,6,8),hb=(-9.5,-5,3),kf=(.5,1,0),kb=(-.5,1,0))),
 prim=('slf',T((0,-1,24),(0,.12,1),(0,0,7.5,0,0,84),yaw=-20,look=(.15,1,0),ff=(5.5,.3,11.3),bf=(-5.5,.3,11.3),hf=(11.5,3,3),hb=(-11.5,-3,3),kf=(.5,1,0),kb=(-.5,1,0))),
 sugar=('smith',T((-4,-2,16.5),(.35,-.1,1),(0,0,7.4,15,14,-30),yaw=20,look=(1,.5,-.2),hf=(6.5,6,8),hb=(-9,-4,3))),
 hurr=('crook',T((2,-3,16),(.1,.6,1),(0,0,7.4,0,12,20),yaw=62,look=(1,.2,0),hf=(2.5,9,7),hb=(-5,-8,7.5))),
 cheer2=('cheer',T((-.4,-1.8,16.6),(0,.12,1),(0,0,5,0,0,0),yaw=-4,look=(.45,1,.15),hf=(8.5,1.5,7),hb=(-8.5,1.5,7))),
 bauch2=('bauch',T((-3,0,3.9),(1,.03,.05),(0,0,-90,0,0,0),yaw=-88,look=(.9,.45,.1),ff=(-20,-5,3.8,-1,-.3,-.1,0,0,-1),bf=(-19,5.5,4.6,-1,.4,-.1,0,0,-1),hf=(6.5,-8,-1.5),hb=(6,8.5,-1.5))),
)
_i=dict(TRICK['invert']); _i['bf']=(-6.5,-3,38.5); _i['Db']=(-.3,1,0); _i['Ub']=(0,.1,-1); _i['kb']=(-1,.4,.3); NEBEN['one']=('invert',_i)
_i=dict(TRICK['invert']); _i['hip']=(.8,-4.6,21.2); _i['upv']=(-.12,.5,-1); NEBEN['invert_w']=('invert',_i)
_s=dict(TRICK['split']); _s['ff']=(13,-3,33); _s['bf']=(-13.5,4,29.5); _s['upv']=(.1,.02,-1); NEBEN['split_w']=('split',_s)
