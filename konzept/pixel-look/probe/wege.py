"""Bewegungsnetz: Schlüsselposen (gemalt), kleine Nebenposen (aus einer gemalten abgeleitet) und die Zwischenbilder je Übergang."""
from posen import POSE, V, GEMALT, DECK, full
import tricks
import numpy as np
def mod(base,**k): 
    p=dict(POSE[base]); p.update(k); return p
add=lambda a,b: tuple(x+y for x,y in zip(a,b))
# Nebenposen: gleiche Zeichnung, leicht andere Haltung (Atmen, Armrudern, tieferes Federn)
NEBEN={
 'ride2':('ride',mod('ride',hip=add(POSE['ride']['hip'],(-.2,-.5,-1.1)),bend=(.13,.36),hf=add(POSE['ride']['hf'],(.3,0,1.3)),hb=add(POSE['ride']['hb'],(-.3,0,1.2)))),
 'fall2':('fall',mod('fall',hf=add(POSE['fall']['hf'],(-.6,.4,3.4)),hb=add(POSE['fall']['hb'],(.6,.3,-2.6)),bend=(.10,.24))),
 'tuck2':('tuck',mod('tuck',hf=add(POSE['tuck']['hf'],(-.5,.3,2.8)),hb=add(POSE['tuck']['hb'],(.4,.3,-2.4)),bend=(.13,.48))),
}
NEBEN.update(tricks.NEBEN)
ALL=dict(POSE); ALL.update({k:v[1] for k,v in NEBEN.items()})
QUELLE={k:k for k in POSE}; QUELLE.update({k:v[0] for k,v in NEBEN.items()})
ALT=set(GEMALT)|{'ride2','fall2','tuck2'}            # Posen der ersten Fassung: alte Form, Übergänge untereinander bleiben unverändert
# Übergänge (von, nach, Zahl der Zwischenbilder)
WEGE=[('ride','ride2',2),('ride','crouch',4),('ride','push4',3),('push4','push1',3),('push1','push2',3),('push2','push3',3),('push3','push4',3),('push1','ride',3),
 ('crouch','pop',3),('pop','tuck',3),('tuck','tuck2',2),('tuck','fall',3),('fall','fall2',2),('fall','land',3),('land','ride',4),('land','crouch',1),('fall','ride',2),
 ('pop','kick',3),('kick','flip',4),('flip','fall',4),('flip','tuck',2),('pop','fall',3)]
def w(t): WEGE.extend((a,b,int(n)) for a,b,n in (x.split() for x in t.split(',') if x.strip()))
# Grabs: aus der Hocke in der Luft, _t = stärker gezogen; verwandte Grabs direkt verbunden
w('tuck method 4,tuck indy 3,tuck melon 3,tuck nosegrab 3,tuck tailgrab 3,tuck crossbone 3,tuck japan 4,tuck stalefish 3,tuck mute 3,tuck benihana 3,tuck madonna 3,tuck rocket 3,tuck judo 3,tuck stiffy 3,tuck airwalk 4,tuck christ 4')
for k in tricks.GRABS:
    if k!='christ': WEGE.append((k,k+'_t',2))
w('melon tweak 2,stalefish roastbeef 2,mute seatbelt 2,indy crail 2,indy delmar 2,christ rchrist 3,madonna judo 3')
# Flips
w('pop heel 3,heel flip 3,pop scoop 3,scoop flip 3,pop star 4,star fall 3,kick star 3,scoop star 3,pop hard 3,hard flip 3,pop imp 3,imp flip 3,pop pirou 3,pirou fall 3,pop north 3,north fall 3,pop south 3,south fall 3')
w('kick pirou 3,scoop pirou 3,heel star 3,hard star 3,pop nosegrab 3,nosegrab flip 3,tuck pirou 3,pirou hecht 3,hard pirou 3')
# Grinds und Manuals (_w = zur anderen Seite ausbalanciert)
w('fall g50 3,g50 gnose 3,g50 g5o 3,g50 slb 3,g50 slf 3,g50 smith 3,gnose crook 3,land g5o 3,g5o ride 3,gnose ride 3,g50 ride 3,g50 pop 2')
for k in tricks.WACK: WEGE.append((k,k+'_w',3))
w('gnose overcrook 2,smith feeble 2,slb blunt 3,slf nblunt 3,slf nslide 2,slb tslide 2,slf dark 2,slf casper 3,slf prim 3,smith sugar 2,crook hurr 2')
# Lips, Wallride, Jubel, Sturz
w('g50 stall 3,stall ride 3,stall invert 0,invert split 3,invert one 2,invert invert_w 2,split split_w 2,tuck wall 3,tuck wall2 3,ride cheer 3,cheer cheer2 2')
w('fall hecht 4,land hecht 4,hecht bauch 3,bauch bauch2 2,bauch crouch 5,sitz crouch 4,fall sitz 4')
# Kontaktpunkt auf dem Board (f,s,u), der auf Rail/Coping/Boden liegen muss -> Verschiebung der ganzen Figur im Spiel
_A,_N,_D=-7.6,7.6,-1.
KONTAKT=dict(g50=(0,0,-2.6),gnose=(_N,0,-2.6),crook=(_N,0,-2.6),overcrook=(_N,0,-2.6),g5o=(_A,0,-2.6),smith=(_A,0,-2.6),feeble=(_A,0,-2.6),sugar=(_A,0,-2.6),hurr=(_A,0,-2.6),
 slb=(0,0,_D),slf=(0,0,_D),nslide=(9,0,_D),tslide=(-9,0,_D),blunt=(-8.5,0,_D),nblunt=(8.5,0,_D),dark=(0,0,.4),casper=(-9,0,.4),prim=(0,3.3,-.4),stall=(-9,0,_D))
for _k in tricks.WACK:
    if _k in KONTAKT: KONTAKT[_k+'_w']=KONTAKT[_k]
DEF=dict(tf=0.,tb=0.,bd=(.05,1.))
def mix(a,b,t):
    if a not in ALT or b not in ALT:
        A,B=full(ALL[a],DECK.get(a)),full(ALL[b],DECK.get(b)); o={}
        for k in A:
            x,y=np.array(A[k],float),np.array(B[k],float); v=x+(y-x)*t
            if k in('upv','Df','Db','Uf','Ub','look'):
                n=np.linalg.norm(v); v=v/n if n>.15 else (x if t<.5 else y)
            o[k]=float(v) if v.ndim==0 else tuple(v)
        return o
    A,B=ALL[a],ALL[b]; o={}
    for k in set(A)|set(B)|set(DEF):
        x=np.array(A.get(k,DEF.get(k)),float); y=np.array(B.get(k,DEF.get(k)),float); v=x+(y-x)*t; o[k]=float(v) if v.ndim==0 else tuple(v)
    # Füße und Hände laufen in leichten Bögen statt auf der Geraden
    for k,h in(('ff',.10),('bf',.10)):
        d=np.linalg.norm(np.subtract(A[k],B[k]))
        if d>6 and min(A[k][2],B[k][2])<4: o[k]=add(o[k],(0,0,h*d*np.sin(np.pi*t)*(.9 if a+b in('push3push4','push4push1','push1ride') else .0)))
    return o
FRAMES=[(k,k,0.,QUELLE[k]) for k in ALL]
for a,b,n in WEGE:
    for i in range(1,n+1):
        t=i/(n+1); FRAMES.append((a,b,t,QUELLE[a] if t<=.5 else QUELLE[b]))
assert len({(a,b) for a,b,_ in WEGE})==len(WEGE)
if __name__=='__main__': print(len(ALL),'Posen',len(FRAMES),'Bilder je Ansicht',len(FRAMES)*16,'gesamt')
