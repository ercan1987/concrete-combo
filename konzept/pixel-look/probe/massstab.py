import json,numpy as np,cv2
from bauen import *
A=json.load(open('align.json')); R={}
for key in posen.POSE:
    im=cv2.imread(f'gemalt/{key}.jpg'); fg=fgmask(im); refs=[refmap(key,d) for d in posen.DIR]; s0,off=A[key]; mat,_=classify(im,fg,None,None)
    P=[]
    for i,(m,part) in enumerate(refs):
        cx,cy=(i%4)*CW,(i//4)*CH; dx,dy=off[i]
        # Puppe -> Bogen
        M=np.float32([[s0,0,cx+OX-OX*s0+dx*s0],[0,s0,cy+OY-OY*s0+dy*s0]])
        hair=cv2.warpAffine((m==0).astype(np.uint8),M,(im.shape[1],im.shape[0])); shoe=cv2.warpAffine((part==1).astype(np.uint8),M,(im.shape[1],im.shape[0]))
        k=np.ones((45,45),np.uint8); hz=cv2.dilate(hair,k)>0; sz=cv2.dilate(shoe,np.ones((35,35),np.uint8))>0
        ai_h=np.argwhere((mat==3)&hz&(cv2.cvtColor(im,cv2.COLOR_BGR2HSV)[...,2]>120)); ai_s=np.argwhere(np.isin(mat,(4,5))&sz)
        rh=np.argwhere(m==0); rs=np.argwhere(part==1)
        if len(ai_s)<80: continue
        P.append((ai_h.mean(0)[::-1]-(cx,cy), ai_s.mean(0)[::-1]-(cx,cy), rh.mean(0)[::-1], rs.mean(0)[::-1]))
    d_ai=np.array([a[1][1]-a[0][1] for a in P]); d_r=np.array([a[3][1]-a[2][1] for a in P]); print(key,len(P),'Kopf-Fuß-Verhältnis',np.round(d_ai/d_r,3),'Mittel %.3f'%np.median(d_ai/d_r))
