"""Stufe 2: Rasterung mit festen Materialrampen -> sprites/kai.png (Atlas, Zeilen = Posen, Spalten = 8 Ansichten) + Vorschau"""
import json
from bauen import *
A=json.load(open('align.json'))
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
SRC={}
def figure(key,i):
    """-> Material- und Helligkeitsraster (H,W)"""
    im,fg,mat,L,line=SRC.setdefault(key,None) or prep(key); s,off=A[key]; dx,dy=off[i]; cx,cy=(i%4)*CW,(i//4)*CH; rm,part=refmap(key,posen.DIR[i])
    # Bogen in den Raum der Puppe holen (nächster Nachbar, damit nichts verschmiert)
    M=np.float32([[s,0,cx+OX-OX*s+dx*s],[0,s,cy+OY-OY*s+dy*s]]); sz=(int(CW)+1,int(CH)+1)
    wp=lambda a,b=0: cv2.warpAffine(a,M,sz,flags=cv2.INTER_NEAREST|cv2.WARP_INVERSE_MAP,borderValue=b)
    f=wp(fg.astype(np.uint8))>0; m=wp(mat.astype(np.int16)+1).astype(int)-1; l=wp(L); ln=wp(line.astype(np.uint8))>0
    hair=cv2.dilate((rm==0).astype(np.uint8),np.ones((49,49),np.uint8))>0; jean=cv2.dilate((rm==3).astype(np.uint8),np.ones((9,9),np.uint8))>0; shoe=cv2.dilate((part==1).astype(np.uint8),np.ones((43,43),np.uint8))>0
    phone=cv2.dilate((part==4).astype(np.uint8),np.ones((19,19),np.uint8))>0
    m[(m==3)&hair&~(jean&~(rm==0)&(l<95))]=0
    # „weißer Hosenboden“: Weiß an der Hüfte nur als schmaler Hemdsaum direkt unter dem Pullover stehen lassen
    wh=(m==4)&~shoe&~phone; redm=(m==2).astype(np.uint8); hem=cv2.dilate(redm,np.ones((1,1),np.uint8)); down=np.zeros_like(redm)
    nn,lb,st,_=cv2.connectedComponentsWithStats(redm,connectivity=8)
    for v in range(1,nn):
        if st[v,4]<2500:
            if st[v,1]>np.argwhere(redm)[:,0].mean(): m[lb==v]=3                      # rote Flecken auf der Hose
            redm[lb==v]=0
    for k in range(1,11): down[k:]|=redm[:-k]
    m[wh&(down>0)]=7; bad=wh&~(down>0); m[bad]=3; l=l.copy(); l[bad]=np.clip((l[bad]-150)*.35+52,40,86)
    # Raster
    gm=np.full((H,W),-1,np.int8); gl=np.zeros((H,W),np.float32); x0=OX-AX*CELL; y0=OY-AY*CELL
    for r in range(H):
        a,b=int(round(y0+r*CELL)),int(round(y0+(r+1)*CELL))
        if b<=0 or a>=sz[1]: continue
        a=max(a,0)
        for c in range(W):
            p,q=int(round(x0+c*CELL)),int(round(x0+(c+1)*CELL))
            if q<=0 or p>=sz[0]: continue
            p=max(p,0); ff=f[a:b,p:q]&~ln[a:b,p:q]
            hr=(hair[a:b,p:q]).mean()>.5
            if ff.mean()<(.36 if hr else .5): continue
            mm=m[a:b,p:q][ff]; n=np.bincount(mm[mm>=0],minlength=8).astype(float); hm=n[7]; n=n[:7]; n[4]+=hm
            head=hr
            if head and n[1]>.22*n.sum(): n[1]*=2.2; n[6]*=.5          # Gesicht bevorzugen
            dk=n[6]/max(n.sum(),1); n[5]*=1.25
            pick=6 if dk>.44 else int(np.argmax(n[:6])) if n[:6].sum()>0 else 6
            if pick==6:                                  # dunkle Falten: tiefste Stufe des Stoffes statt Schwarz
                rr=rm[a:b,p:q].ravel(); rr=rr[rr>=0]; u=np.bincount(rr,minlength=7).argmax() if len(rr) else 6
                if u in (0,1,2,3) and not phone[a:b,p:q].mean()>.5: gm[r,c]=u; gl[r,c]=0; continue
            gm[r,c]=pick if not(pick==4 and hm>n[4]/2) else 7; gl[r,c]=np.median(l[a:b,p:q][ff][(mm==pick)|((mm==7)&(pick==4))])
    # Glanzlichter auf dem Pullover wurden als Haut gelesen: kleine Hautflecken mitten im Rot zurückfärben
    nn,lb,st,_=cv2.connectedComponentsWithStats((gm==1).astype(np.uint8),connectivity=8)
    for v in range(1,nn):
        if st[v,4]<6:
            ring=(cv2.dilate((lb==v).astype(np.uint8),NEAR)>0)&(lb!=v)
            if (gm[ring]==2).mean()>.55: gm[lb==v]=2; gl[lb==v]=255
    # Augen: an der Stelle der Puppe, auf das nächste Hautfeld gerückt (1 x 2 Punkte)
    for v in np.unique(cv2.connectedComponents((part==3).astype(np.uint8))[1])[1:]:
        lb=cv2.connectedComponents((part==3).astype(np.uint8))[1]
        if (lb==v).sum()<14: continue
        yy,xx=np.argwhere(lb==v).mean(0); r0,c0=(yy-y0)/CELL,(xx-x0)/CELL; best=None
        for r in range(int(r0)-3,int(r0)+4):
            for c in range(int(c0)-3,int(c0)+4):
                if 0<r<H-2 and 0<c<W-1 and gm[r,c]==1 and gm[r+1,c]==1 and not (gm[r-1:r+2,c-1:c+2]==8).any():
                    d=(r+.5-r0)**2+(c+.5-c0)**2
                    if best is None or d<best[0]: best=(d,r,c)
        if best and best[0]<9: _,r,c=best; gm[r,c]=gm[r+1,c]=8
    return gm,gl
def shades(all_):
    """Helligkeitsschwellen je Material und Bogen (gleicht Unterschiede zwischen den Bögen aus)"""
    Q={0:[.14,.42,.84],1:[.14,.44],2:[.12,.42,.86],3:[.16,.50,.87],4:[.22,.55],5:[.40],6:[.55,.88],7:[.25,.55]}; out={}
    for key in posen.POSE:
        for k,q in Q.items():
            v=np.concatenate([gl[gm==k] for (kk,i),(gm,gl) in all_.items() if kk==key]); out[key,k]=np.quantile(v,q) if len(v) else np.zeros(len(q))
    return out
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
def build():
    G={(k,i):figure(k,i) for k in posen.POSE for i in range(8)}; T=shades(G)
    return {(k,i):finish(*G[k,i],{m:T[k,m] for m in range(8)}) for (k,i) in G}
if __name__=='__main__':
    I=build(); np.savez_compressed('idx.npz',**{f'{k}_{i}':v.astype(np.int16) for (k,i),v in I.items()})
    at=np.vstack([np.hstack([paint(I[k,i]) for i in range(8)]) for k in posen.POSE]); cv2.imwrite('kai.png',at)
    num=np.vstack([np.hstack([I[k,i] for i in range(8)]) for k in posen.POSE]); num=np.where(num==99,32,num); g=np.zeros((*num.shape,4),np.uint8); g[...,2]=np.where(num<0,0,num*7); g[...,3]=np.where(num<0,0,255); cv2.imwrite('kai_index.png',g)
    def view(keys,f,bg=(158,144,150)):
        o=np.vstack([np.hstack([I[k,i] for i in range(8)]) for k in keys]); p=paint(o); q=np.full((*o.shape,3),bg,np.uint8); q[p[...,3]>0]=p[p[...,3]>0][:,:3]; return np.repeat(np.repeat(q,f,0),f,1)
    K=list(posen.POSE); cv2.imwrite('v1.png',view(K[:3],3)); cv2.imwrite('v2.png',view(K[3:6],3)); cv2.imwrite('v3.png',view(K[6:9],3)); cv2.imwrite('v4.png',view(K[9:],3))
