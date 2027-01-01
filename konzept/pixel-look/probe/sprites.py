"""Farbstufen, Vorbereitung der gemalten Bögen und Abschluss eines Sprites (Kontur, Einzelpixel) – genutzt von zwischen.py"""
import json
from bauen import *
# Farbrampen dunkel -> hell (Look „Modern“)
RAMP={'hair':['#12306e','#1758a8','#1f86d8','#5cb6f2'],'skin':['#8a4a3a','#c47a58','#eba982'],'red':['#5e1020','#8e1722','#bb2026','#db4038'],
 'jean':['#161c40','#222b5c','#303c7c','#46569c'],'white':['#7c7f98','#bcbfd0','#f2f1ee'],'yellow':['#a8641c','#eaa62c'],'dark':['#141021','#33344f','#747a9c']}
OUT='#141021'
def bgr(h): return [int(h[5:7],16),int(h[3:5],16),int(h[1:3],16)]
NEAR=np.ones((3,3),np.uint8)
def prep(key):
    im=cv2.imread(f'gemalt/{key}.jpg'); fg=fgmask(im); mat,_=classify(im,fg,None,None); L=cv2.cvtColor(im,cv2.COLOR_BGR2LAB)[...,0].astype(np.float32)
    # Außenkontur des Bildes abtragen (dunkle Punkte am Rand) – die Kontur setzt das Raster selbst
    near_bg=cv2.dilate((~fg).astype(np.uint8),np.ones((11,11),np.uint8))>0
    edge=cv2.dilate((~fg).astype(np.uint8),np.ones((5,5),np.uint8))>0            # Mischfarben zwischen Kontur und Hintergrund
    line=fg&((near_bg&(L<78))|edge); return im,fg,mat,L,line
def finish(gm,gl,th):
    sh=np.zeros_like(gm)
    for k in range(8): sh[gm==k]=np.searchsorted(th[k],gl[gm==k],side='right')
    idx=np.where(gm<0,-1,gm*4+sh).astype(int); idx[gm==8]=99; idx[(gm==6)&(sh==0)]=25
    # Einzelpixel ohne gleichfarbigen Nachbarn an die Umgebung angleichen (Gesicht ausgenommen)
    face=cv2.dilate((gm==1).astype(np.uint8),NEAR)>0
    for _ in range(2):
        new=idx.copy()
        for r in range(1,H-1):
            for c in range(1,W-1):
                v=idx[r,c]
                if v<0 or v==99: continue
                nb=idx[r-1:r+2,c-1:c+2].ravel(); nb=np.delete(nb,4)
                if (nb==v).sum()==0:
                    same=nb[(nb>=0)]; 
                    if len(same)>=5: new[r,c]=np.bincount(same).argmax()
        idx=new
    # lose Inselchen weg
    n,lab,st,_=cv2.connectedComponentsWithStats((idx>=0).astype(np.uint8),connectivity=8)
    for k in range(1,n):
        if st[k,4]<6: idx[lab==k]=-1
    # Kontur: ein Pixel rundum
    f=(idx>=0).astype(np.uint8); ring=(cv2.dilate(f,cv2.getStructuringElement(cv2.MORPH_CROSS,(3,3)))>0)&(f==0); idx[ring]=99
    return idx
PAL={k*4+j:bgr(c) for k,n in enumerate(MAT+['white']) for j,c in enumerate(RAMP[n])}; PAL[99]=bgr(OUT)
def paint(idx):
    o=np.zeros((*idx.shape,4),np.uint8)
    for v,c in PAL.items(): o[idx==v]=c+[255]
    return o
