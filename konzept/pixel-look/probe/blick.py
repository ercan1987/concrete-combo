"""Je Trick-Haltung und Fahrtrichtung: um wie viele Ansichten (−3..3) dreht sich die Figur in der Luft ein, damit Board und Griff gut zu sehen sind? -> blick.json"""
import numpy as np,json,test4 as T,wege,tricks,posen
Z=np.load('idx16.npz'); KEYS=[k for k in tricks.GRABS]+['tweak','roastbeef','seatbelt','crail','delmar','rchrist']+[k for k in('kick','heel','scoop','star','hard','north','south','imp')]
out={}
for k in KEYS:
    brd=posen.full(wege.ALL[k],posen.DECK.get(k))['brd']; vis=[]
    for d in range(16):
        v=Z[f'{k}|{k}|0.0000|{d}']; im=np.zeros((*v.shape,3),np.uint8); T.board(im,brd,d*np.pi/8); b=im.any(2)
        hid=b&(v>=200); g=b&~hid; w=np.nonzero((v>=0)|b)[1]; vis.append(g.sum()+1.6*(w.max()-w.min()))         # sichtbares Board + breite Silhouette
    if k in tricks.GRABS or k in('tweak','roastbeef','seatbelt','crail','delmar','rchrist'):
        pen=26 if k not in('christ','rchrist') else 40
        out[k]=[max(range(-3,4),key=lambda o:vis[(d+o)%16]-pen*abs(o)) for d in range(16)]; print(k,[int(x) for x in vis],out[k])
json.dump(out,open('blick.json','w'))
