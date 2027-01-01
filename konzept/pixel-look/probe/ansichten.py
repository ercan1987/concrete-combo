"""alle 16 Ansichten fertiger Trick-Bilder mit Board: python3 ansichten.py aus.png pose…"""
import numpy as np,cv2,sys,test4 as T,wege,tricks,posen
Z=np.load('idx16.npz'); rows=[]
for k in sys.argv[2:]:
    brd=posen.full(wege.ALL[k],posen.DECK.get(k))['brd']; r=[]
    for d in range(16):
        v=Z[f'{k}|{k}|0.0000|{d}']; bk=np.where(v>=200,-1,v); im=T.color(bk,(70,130,60)); T.board(im,brd,d*np.pi/8)
        fr=np.where(v>=200,v-200,-1); c=T.color(fr); m=fr>=0; im[m]=c[m]; cv2.putText(im,str(d),(2,12),0,.4,(255,255,255),1); r.append(im)
    rows.append(np.vstack([np.hstack(r[:8]),np.hstack(r[8:])]))
im=np.vstack(rows); cv2.imwrite(sys.argv[1],cv2.resize(im,None,fx=2,fy=2,interpolation=0)); print(im.shape)
