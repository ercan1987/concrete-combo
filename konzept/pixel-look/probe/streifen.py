"""Bilderreihe aus --trickshow: python3 streifen.py aus.png id:von-bis:schritt …"""
import cv2,sys,numpy as np
rows=[]
for a in sys.argv[2:]:
    k,r,s=a.split(':'); x,y=map(int,r.split('-')); fr=[cv2.imread(f'/tmp/ts/{k}_{f:03d}.png') for f in range(x,y,int(s))]; fr=[f[20:240,25:195] for f in fr if f is not None]; rows.append(np.hstack(fr))
w=max(r.shape[1] for r in rows); rows=[np.pad(r,((0,0),(0,w-r.shape[1]),(0,0))) for r in rows]; im=np.vstack(rows); cv2.imwrite(sys.argv[1],im); print(im.shape)
