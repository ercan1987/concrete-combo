"""Bewegungsnetz: Schlüsselposen (gemalt), kleine Nebenposen (aus einer gemalten abgeleitet) und die Zwischenbilder je Übergang."""
from posen import POSE, V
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
ALL=dict(POSE); ALL.update({k:v[1] for k,v in NEBEN.items()})
QUELLE={k:k for k in POSE}; QUELLE.update({k:v[0] for k,v in NEBEN.items()})
# Übergänge (von, nach, Zahl der Zwischenbilder)
WEGE=[('ride','ride2',2),('ride','crouch',4),('ride','push4',3),('push4','push1',3),('push1','push2',3),('push2','push3',3),('push3','push4',3),('push1','ride',3),
 ('crouch','pop',3),('pop','tuck',3),('tuck','tuck2',2),('tuck','fall',3),('fall','fall2',2),('fall','land',3),('land','ride',4),('land','crouch',1),('fall','ride',2),
 ('pop','kick',3),('kick','flip',4),('flip','fall',4),('flip','tuck',2),('pop','fall',3)]
DEF=dict(tf=0.,tb=0.,bd=(.05,1.))
def mix(a,b,t):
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
if __name__=='__main__': print(len(ALL),'Posen',len(FRAMES),'Bilder je Ansicht',len(FRAMES)*16,'gesamt')
