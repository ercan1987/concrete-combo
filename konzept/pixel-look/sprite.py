"""Konzeptbild -> echter Sprite: Hintergrund weg, auf Zielhöhe im Pixelraster, feste Palette, harte Kanten."""
import numpy as np, cv2
from collections import deque
def bgmask(im, tol=26):
    h,w=im.shape[:2]; lab=cv2.cvtColor(im,cv2.COLOR_BGR2LAB).astype(np.float32)
    ref=np.median(np.concatenate([lab[2:12].reshape(-1,3),lab[-14:-4].reshape(-1,3)]),0)
    d=np.linalg.norm(lab-ref,axis=2); free=(d<tol).astype(np.uint8)
    n,l=cv2.connectedComponents(free,connectivity=4)
    border=set(l[0])|set(l[-1])|set(l[:,0])|set(l[:,-1]); border.discard(0)
    bg=np.isin(l,list(border))
    # eingeschlossene Lücken (zwischen Armen/Beinen) ab gewisser Größe auch freistellen
    cnt=np.bincount(l.ravel())
    for k in range(1,n):
        if k not in border and cnt[k]>260: 
            if np.median(d[l==k])<9: bg|=(l==k)
    return bg
def cells(a,n_out,axis):
    N=a.shape[axis]; return [(int(round(i*N/n_out)),max(int(round(i*N/n_out))+1,int(round((i+1)*N/n_out)))) for i in range(n_out)]
def kmeans(px,k,seed=3):
    px=px.astype(np.float32); crit=(cv2.TERM_CRITERIA_EPS+cv2.TERM_CRITERIA_MAX_ITER,60,0.2); cv2.setRNGSeed(seed)
    _,lb,c=cv2.kmeans(px,min(k,len(px)),None,crit,4,cv2.KMEANS_PP_CENTERS); return c
def palette(im,fg,k):
    lab=cv2.cvtColor(im,cv2.COLOR_BGR2LAB)[fg].astype(np.float32)
    # Farben gleichmäßig gewichten, damit kleine Akzente (Augen, Räder) überleben
    q=(lab/10).astype(int); key=q[:,0]*10000+q[:,1]*100+q[:,2]; u,inv,c=np.unique(key,return_inverse=True,return_counts=True)
    rng=np.random.default_rng(1); w=1/np.sqrt(c[inv]); idx=rng.choice(len(lab),min(20000,len(lab)),p=w/w.sum(),replace=False)
    return kmeans(lab[idx],k)
def make(im,box,H,k=20,dark=0.34,pal=None,tol=26):
    x0,y0,x1,y1=box; c=im[y0:y1,x0:x1]; bg=bgmask(im,tol)[y0:y1,x0:x1]; fg=~bg
    n,l,st,_=cv2.connectedComponentsWithStats(fg.astype(np.uint8),connectivity=8)
    for i in range(1,n):
        if st[i,4]<120: fg[l==i]=False
    ys,xs=np.where(fg); c=c[ys.min():ys.max()+1,xs.min():xs.max()+1]; fg=fg[ys.min():ys.max()+1,xs.min():xs.max()+1]
    h,w=fg.shape; W=max(1,round(w*H/h)); lab=cv2.cvtColor(c,cv2.COLOR_BGR2LAB).astype(np.float32)
    if pal is None: pal=palette(c,fg,k)
    out=np.zeros((H,W,4),np.uint8); pb=cv2.cvtColor(pal[None].clip(0,255).astype(np.uint8),cv2.COLOR_LAB2BGR)[0]
    near=np.argmin(((lab[:,:,None,:]-pal[None,None])**2).sum(3),2); L=pal[:,0]; darkp=L<62
    for j,(a,b) in enumerate(cells(c,H,0)):
        for i,(p,q) in enumerate(cells(c,W,1)):
            f=fg[a:b,p:q]
            if f.mean()<0.5: continue
            m=near[a:b,p:q][f]; cn=np.bincount(m,minlength=len(pal)).astype(float)
            ds=cn[darkp].sum()/cn.sum()
            pick=(np.argmax(np.where(darkp,cn,-1)) if ds>dark else np.argmax(np.where(darkp,-1,cn) if ds<1 else cn))
            out[j,i,:3]=pb[pick]; out[j,i,3]=255
    return out,pal
def up(s,f): return np.repeat(np.repeat(s,f,0),f,1)
def on(s,bg=(150,140,130)):
    o=np.full(s.shape[:2]+(3,),bg,np.uint8); m=s[...,3]>0; o[m]=s[m][:,:3]; return o
def clean_src(im,bg,shadow=None,erode=0):
    """Bodenschatten raus, hellen Saum abtragen"""
    bg=bg.copy()
    if shadow is not None:
        lab=cv2.cvtColor(im,cv2.COLOR_BGR2LAB).astype(np.float32)
        s=cv2.cvtColor(np.uint8([[shadow]]),cv2.COLOR_BGR2LAB).astype(np.float32)[0,0]
        m=(np.linalg.norm(lab-s,axis=2)<20); m[:600]=False
        m=cv2.morphologyEx(m.astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,5)))>0
        bg|=cv2.dilate(m.astype(np.uint8),np.ones((3,3)))>0
    if erode: bg=cv2.dilate(bg.astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(erode*2+1,)*2))>0
    return bg
def make2(im,box,H,k=20,dark=0.34,pal=None,shadow=None,erode=0,keep=0.02,tol=26,cov=0.5):
    x0,y0,x1,y1=box; bg=clean_src(im,bgmask(im,tol),shadow,erode); c=im[y0:y1,x0:x1]; fg=~bg[y0:y1,x0:x1]
    n,l,st,_=cv2.connectedComponentsWithStats(fg.astype(np.uint8),connectivity=8)
    big=st[1:,4].max()
    for i in range(1,n):
        if st[i,4]<keep*big: fg[l==i]=False
    ys,xs=np.where(fg); sl=(slice(ys.min(),ys.max()+1),slice(xs.min(),xs.max()+1)); c=c[sl]; fg=fg[sl]
    h,w=fg.shape; W=max(1,round(w*H/h)); lab=cv2.cvtColor(c,cv2.COLOR_BGR2LAB).astype(np.float32)
    if pal is None: pal=palette(c,fg,k)
    pal=np.asarray(pal,np.float32)
    pb=cv2.cvtColor(pal[None].clip(0,255).astype(np.uint8),cv2.COLOR_LAB2BGR)[0]
    near=np.argmin(((lab[:,:,None,:]-pal[None,None])**2).sum(3),2); darkp=pal[:,0]<62
    out=np.zeros((H,W,4),np.uint8)
    for j,(a,b) in enumerate(cells(c,H,0)):
        for i,(p,q) in enumerate(cells(c,W,1)):
            f=fg[a:b,p:q]
            if f.mean()<cov: continue
            cn=np.bincount(near[a:b,p:q][f],minlength=len(pal)).astype(float); ds=cn[darkp].sum()/cn.sum()
            pick=np.argmax(np.where(darkp,cn,-1)) if ds>dark else np.argmax(np.where(darkp,-1,cn))
            out[j,i,:3]=pb[pick]; out[j,i,3]=255
    # einzelne lose Pixel entfernen
    al=(out[...,3]>0).astype(np.uint8); n,l,st,_=cv2.connectedComponentsWithStats(al,connectivity=8)
    for i in range(1,n):
        if st[i,4]<4: out[l==i]=0
    return out,pal
def hexlab(hs): return cv2.cvtColor(np.uint8([[[int(h[5:7],16),int(h[3:5],16),int(h[1:3],16)] for h in hs]]),cv2.COLOR_BGR2LAB)[0].astype(np.float32)
LOOKS={
 'kompakt':dict(H=48,k=22,erode=0),
 'graffiti':dict(H=64,k=24,erode=0,keep=0.05),
 'cartoon':dict(H=64,k=20,erode=2,shadow=(168,74,80)),
 'modern':dict(H=64,k=24,erode=3,shadow=(168,122,134)),
 'mini':dict(H=24,k=14,erode=2,shadow=(180,134,140),dark=0.5),
 'zine':dict(H=64,pal=hexlab(['#0f1416','#1d3a3c','#0d8f99','#fb3b14','#f6b21b','#e9b45c','#fffaf0']),erode=2,dark=0.42),
}
POSES={'push':('kai',(0,22,700,835)),'ollie':('kai',(718,0,1380,690)),'grind':('mila',(0,0,655,835)),'carve':('mila',(742,40,1427,835))}
