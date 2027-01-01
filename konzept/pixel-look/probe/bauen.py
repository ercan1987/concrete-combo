"""Gemalte Bögen (gemalt/<pose>.jpg) -> echte Pixel-Sprites: auf die Posenvorlage ausrichten, festes Raster, feste Farbstufen je Material."""
import numpy as np, cv2, json, sys
import puppe, posen
K=1343/1440; PX=1.5; SC=posen.SC*K; CELL=SC/PX
CW,CH=480*K,720*K; OX,OY=240*K,600*K
W,H,AX,AY=112,118,56,90                   # Sprite-Leinwand und Ankerpunkt (Boden unter dem Board)
MAT=['hair','skin','red','jean','white','yellow','dark']
REFMAT={'hair':0,'skin':1,'red':2,'redd':2,'jean':3,'shoe':4,'sole':5,'phone':6,'white':4,'eye':6}
def refmap(key,hd):
    """Materialkarte + Maske der Puppe in Bogen-Auflösung"""
    S=posen.body(posen.POSE[key]); c,s=np.cos(hd),np.sin(hd); h,w=int(CH)+1,int(CW)+1
    zb=np.full((h,w),-1e9,np.float32); m=np.full((h,w),-1,np.int8); part=np.full((h,w),-1,np.int8)
    for p,r,col in S:
        wx=p[0]*c-p[1]*s; wy=p[0]*s+p[1]*c; X=OX+wx*SC; Y=OY+(wy*.75-p[2])*SC; R=r*SC
        x0,x1,y0,y1=int(max(0,X-R)),int(min(w,X+R+1)),int(max(0,Y-R)),int(min(h,Y+R+1))
        if x1<=x0 or y1<=y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)); q=1-((gx-X)/R)**2-((gy-Y)/R)**2; ok=q>0
        d=(wy*.8+p[2]*.6)*SC+np.sqrt(np.clip(q,0,1))*R; sub=zb[y0:y1,x0:x1]; ok&=d>sub
        m[y0:y1,x0:x1][ok]=REFMAT[col]; part[y0:y1,x0:x1][ok]={'shoe':1,'sole':1,'white':2,'eye':3,'phone':4}.get(col,0); sub[ok]=d[ok]
    return m,part
def fgmask(im):
    lab=cv2.cvtColor(im,cv2.COLOR_BGR2LAB).astype(np.float32); ref=np.median(lab[5:60].reshape(-1,3),0); d=np.linalg.norm(lab-ref,axis=2); free=(d<13).astype(np.uint8)
    n,l,st,_=cv2.connectedComponentsWithStats(free,connectivity=4); bg=l==l[3,3]
    for i in range(1,n):
        if not bg[l==i].any() and st[i,4]>150 and np.median(d[l==i])<6: bg|=l==i
    fg=(~bg).astype(np.uint8); fg=cv2.morphologyEx(fg,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
    n,l,st,_=cv2.connectedComponentsWithStats(fg,connectivity=8); out=np.zeros_like(fg)
    for i in range(1,n):
        if st[i,4]>900: out[l==i]=1
    return out>0
S0=1.04                                     # Bogen ist gegenüber der Puppe 4 % größer (Kopf–Fuß-Abstand, massstab.py)
def align(fg,refs,mat):
    """Versatz je Figur: Deckung der ganzen Figur, Schuhe zählen stärker (Füße müssen auf dem Board stehen)"""
    q=2; off=[]; sc=[]
    for i,(m,part) in enumerate(refs):
        cx,cy=(i%4)*CW,(i//4)*CH; pad=36; h,w=m.shape
        A=np.float32([[1/(q*S0),0,(-(cx+OX)/S0+OX+pad)/q],[0,1/(q*S0),(-(cy+OY)/S0+OY+pad)/q]]); sz=((w+2*pad)//q,(h+2*pad)//q)
        warp=lambda a: cv2.warpAffine(a.astype(np.float32),A,sz,flags=cv2.INTER_LINEAR)
        red=lambda a: cv2.resize(a.astype(np.float32),None,fx=1/q,fy=1/q,interpolation=cv2.INTER_AREA)
        tot=0
        low=np.zeros_like(fg); ys=np.where((part==1).any(1))[0]; low[int(cy+ys.min()-70):int(cy+ys.max()+70)]=True
        for a,b,wt in((warp(fg),red(m>=0),1.),(warp(np.isin(mat,(4,5))&low),red(part==1),1.3),(warp(mat==1),red(m==1),.3)):
            c=cv2.matchTemplate(a,b,cv2.TM_CCORR); box=cv2.matchTemplate(a,np.ones_like(b),cv2.TM_CCORR); tot=tot+wt*c/np.maximum(box+b.sum()-c,1)
        y,x=np.unravel_index(tot.argmax(),tot.shape); off.append((int(x*q-pad),int(y*q-pad))); sc.append(tot.max())
    return float(np.mean(sc)),S0,off
def classify(im,fg,refm,T):
    """Material je Bildpunkt: Farbe zuerst, Puppe entscheidet bei Blau (Haar/Hose) und Weiß (Hemd/Schuh)"""
    hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV).astype(int); h,s,v=hsv[...,0]*2,hsv[...,1]/255.,hsv[...,2]/255.
    out=np.full(fg.shape,-1,np.int8)
    dark=(v<.24)|((v<.36)&(s<.30)); blue=(h>185)&(h<262)&(s>.25)&~dark
    red=((h<13)|(h>335))&(s>.58)&~dark; skin=((h<36)|(h>350))&(s>.2)&(s<=.66)&(v>.48)&~red
    yel=(h>=28)&(h<60)&(s>.55)&(v>.5); wht=(s<.24)&(v>.42)
    out[fg]=6; out[fg&wht]=4; out[fg&skin]=1; out[fg&red]=2; out[fg&yel]=5; out[fg&blue]=3
    return out,blue
def load(key):
    im=cv2.imread(f'gemalt/{key}.jpg'); fg=fgmask(im); refs=[refmap(key,d) for d in posen.DIR]; mat,_=classify(im,fg,None,None); iou,s,off=align(fg,refs,mat); return im,fg,refs,iou,s,off
if __name__=='__main__':
    D={}
    for key in posen.POSE:
        im,fg,refs,iou,s,off=load(key); D[key]=(s,off); print(key,'Deckung %.3f  Maßstab %.2f'%(iou,s),off)
    json.dump({k:[float(s),[[int(a) for a in o] for o in off]] for k,(s,off) in D.items()},open('align.json','w'))
