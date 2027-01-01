"""Gemalte Posen -> alle Einzelbilder (16 Ansichten, mit Zwischenbildern). Zwischenbilder: die gemalte Figur wird gliedweise
von der Schlüsselhaltung in die Zwischenhaltung bewegt (Puppe liefert je Bildpunkt Glied und Lage), danach wie bisher gerastert."""
import numpy as np, cv2, json, sys, os
from multiprocessing import Pool
from scipy import ndimage as ndi
import bauen, posen, wege
from bauen import *
import sprites as sp
DIRS=[i*np.pi/8 for i in range(16)]
ERSATZ={'flip':'flip_neu','push1':'push1_neu'}                                       # Bögen, die durch eine neue Fassung ersetzt sind
HH,WW=int(CH)+1,int(CW)+1
def sheet(key,d): return (ERSATZ.get(key,key) if d%2==0 else key+'_b'), d//2
def spheres(pose,hd):
    """Kugeln der Puppe: Bildlage, Radius, Tiefe, Werkstoff + Glied und Richtung des Glieds im Bild"""
    S=posen.body(pose); c,s=np.cos(hd),np.sin(hd); P=np.array([p for p,_,_ in S],float); R=np.array([r for _,r,_ in S])*SC
    wx=P[:,0]*c-P[:,1]*s; wy=P[:,0]*s+P[:,1]*c; X=OX+wx*SC; Y=OY+(wy*.75-P[:,2])*SC; Z=(wy*.8+P[:,2]*.6)*SC
    return np.stack([X,Y],1),R,Z,[REFMAT[k] for _,_,k in S],[{'shoe':1,'sole':1,'white':2,'eye':3,'phone':4}.get(k,0) for _,_,k in S]
def limbs():
    """Zuordnung Kugel -> Glied, aus dem festen Aufbau von posen.body (gleich für jede Pose)"""
    L=[]; n=26
    for s in range(2): L+=[0+s*3]*n+[1+s*3]*n+[2+s*3]*28             # Oberschenkel, Unterschenkel, Schuh (b: 3..)
    L+=[6]*(4*n+8)
    for s in range(2): L+=[7+s*3]*n+[8+s*3]*n+[9+s*3]*6              # Oberarm, Unterarm, Hand
    rest=len(posen.body(posen.POSE['ride']))-len(L); L+=[13]*rest; L=np.array(L); i0=len(L)-rest; L[i0:i0+6]=13
    return L
LIMB=limbs(); NL=14
def frames2d(C,L):
    """je Glied: Winkel der Hauptachse im Bild"""
    a=np.zeros(NL)
    for k in range(NL):
        q=np.where(L==k)[0]
        if k==13 or len(q)<2: continue
        if k==6: v=C[q[:26]][-1]-C[q[:26]][0]
        elif k in(2,5): v=C[q[13]]-C[q[0]]
        else: v=C[q[-1]]-C[q[0]]
        a[k]=np.arctan2(v[1],v[0]) if np.hypot(*v)>6 else np.nan
    return a
def raster(C,R,Z,val):
    zb=np.full((HH,WW),-1e9,np.float32); K=np.full((HH,WW),-1,np.int32)
    for k in range(len(R)):
        X,Y=C[k]; r=R[k]; x0,x1,y0,y1=int(max(0,X-r)),int(min(WW,X+r+1)),int(max(0,Y-r)),int(min(HH,Y+r+1))
        if x1<=x0 or y1<=y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)); q=1-((gx-X)/r)**2-((gy-Y)/r)**2; ok=q>0
        d=Z[k]+np.sqrt(np.clip(q,0,1))*r; sub=zb[y0:y1,x0:x1]; ok&=d>sub; K[y0:y1,x0:x1][ok]=k; sub[ok]=d[ok]
    return K
# Nachbarschaft der Glieder: Bildpunkte dürfen vom Nachbarglied stammen, nicht aber von einem, das nur davor lag
NB=np.eye(NL,dtype=bool)
for a,b in[(0,1),(1,2),(3,4),(4,5),(0,6),(3,6),(6,7),(7,8),(8,9),(6,10),(10,11),(11,12),(6,13),(0,3)]: NB[a,b]=NB[b,a]=True
CACHE={}
def source(key,d):
    """gemalte Figur, in den Raum der Puppe geholt und bereinigt: Maske, Material, Helligkeit, Linie + Gliederkarte"""
    if (key,d) in CACHE: return CACHE[key,d]
    sh,i=sheet(key,d); im,fg,mat,L,line=sp.prep(sh); M=np.float32(ALIGN[sh][i]); sz=(WW,HH)
    wp=lambda a,b=0: cv2.warpAffine(a,M,sz,flags=cv2.INTER_NEAREST|cv2.WARP_INVERSE_MAP,borderValue=b)
    f=wp(fg.astype(np.uint8))>0; m=wp(mat.astype(np.int16)+1).astype(int)-1; l=wp(L).copy(); ln=wp(line.astype(np.uint8))>0
    C,R,Z,rmv,pv=spheres(posen.POSE[key],DIRS[d]); K=raster(C,R,Z,None); rm=np.where(K>=0,np.array(rmv)[K],-1); part=np.where(K>=0,np.array(pv)[K],-1)
    O=lambda a,n: cv2.dilate(a.astype(np.uint8),np.ones((n,n),np.uint8))>0
    hair=O(rm==0,49); jean=O(rm==3,9); shoe=O(part==1,43); phone=O(part==4,19)
    m[(m==3)&hair&~(jean&~(rm==0)&(l<95))]=0
    wh=(m==4)&~shoe&~phone; redm=(m==2).astype(np.uint8); down=np.zeros_like(redm)
    nn,lb,st,_=cv2.connectedComponentsWithStats(redm,connectivity=8); ymean=np.argwhere(redm)[:,0].mean()
    for v in range(1,nn):
        if st[v,4]<2500:
            if st[v,1]>ymean: m[lb==v]=3
            redm[lb==v]=0
    for k in range(1,11): down[k:]|=redm[:-k]
    m[wh&(down>0)]=7; bad=wh&~(down>0); m[bad]=3; l[bad]=np.clip((l[bad]-150)*.35+52,40,86)
    near=ndi.distance_transform_edt(K<0,return_indices=True); LK=K[tuple(near[1])]
    CACHE[key,d]=(f,m,l,ln,C,K,LIMB[LK]); 
    if len(CACHE)>6: CACHE.pop(next(iter(CACHE)))
    return CACHE[key,d]
def warp(src,d,pose,ident=False):
    """-> Maske, Material, Helligkeit in der Zielhaltung, dazu Puppenkarten der Zielhaltung"""
    f,m,l,ln,C0,K0,LS=source(src,d); C1,R,Z,rmv,pv=spheres(pose,DIRS[d]); K=raster(C1,R,Z,None)
    rm=np.where(K>=0,np.array(rmv)[K],-1); part=np.where(K>=0,np.array(pv)[K],-1)
    if ident: return f&~ln,f,m,l,rm,part
    dist,ind=ndi.distance_transform_edt(K<0,return_indices=True); KN=K[tuple(ind)]; yy,xx=np.mgrid[0:HH,0:WW]; LT=LIMB[KN]
    a0,a1=frames2d(C0,LIMB),frames2d(C1,LIMB); da=np.where(np.isnan(a0)|np.isnan(a1),0,(a0-a1+np.pi)%(2*np.pi)-np.pi); da[13]=0
    for h,arm in((9,8),(12,11)): da[h]=da[arm]
    c,s=np.cos(da)[LT],np.sin(da)[LT]
    Ca,Cb=C0.copy(),C1.copy(); hd=LIMB==13                         # Kopf als Ganzes verschieben, damit die Haare ruhig bleiben
    h0=np.where(hd)[0][26]; Ca[hd]=C0[h0]; Cb[hd]=C1[h0]
    qx,qy=xx-Cb[KN,0],yy-Cb[KN,1]; sx=Ca[KN,0]+c*qx-s*qy; sy=Ca[KN,1]+s*qx+c*qy
    ix,iy=np.rint(sx).astype(int),np.rint(sy).astype(int); ok=(ix>=0)&(iy>=0)&(ix<WW)&(iy<HH); ix=ix.clip(0,WW-1); iy=iy.clip(0,HH-1)
    good=ok&NB[LT,LS[iy,ix]]; F=good&f[iy,ix]&(dist<34); LN=ln[iy,ix]; Mt=np.where(F,m[iy,ix],-1); Lt=np.where(F,l[iy,ix],0.)
    # verdeckt gewesene Stellen: Werkstoff der Puppe, mittlerer Ton, kein Loch
    inner=ndi.binary_erosion(K>=0,iterations=3); hole=inner&(~F|LN); G=F&~LN
    if hole.any():
        fl={0:0,1:1,2:2,3:3,4:4,5:5,6:6}; rf=np.where(part==2,3,rm); Mt[hole]=rf[hole]; near=ndi.distance_transform_edt(~G,return_indices=True)[1]; Lt[hole]=Lt[tuple(near)][hole]
        same=Mt[tuple(near)]==rf; med={k:np.median(l[(m==k)&f]) if ((m==k)&f).any() else 90 for k in range(8)}
        for k in range(7):
            q=hole&(rf==k)&~same; Lt[q]=med[k]*.9
        G=G|hole; F=F|hole
    # Schuh, der in der Zielhaltung fast ganz „Hose“ geworden ist: Farbe der Puppe nehmen
    for v in(2,5):
        z=(LIMB[KN]==v)&(K>=0)
        if z.sum()>150 and np.isin(Mt[z&G],(4,5,7)).mean()<.35:
            q=z&G&(Mt==3); Mt[q]=rm[q]; Lt[q]=np.where(rm[q]==4,205,150)
    return G,F,Mt,Lt,rm,part
def grid(G,F,m,l,rm,part):
    hair=cv2.dilate((rm==0).astype(np.uint8),np.ones((49,49),np.uint8))>0; phone=cv2.dilate((part==4).astype(np.uint8),np.ones((19,19),np.uint8))>0
    x0=OX-AX*CELL; y0=OY-AY*CELL; xs=np.rint(x0+np.arange(W+1)*CELL).astype(int); ys=np.rint(y0+np.arange(H+1)*CELL).astype(int)
    # je Zelle auszählen (schnell über Zellnummern)
    cx=np.searchsorted(xs,np.arange(WW),side='right')-1; cy=np.searchsorted(ys,np.arange(HH),side='right')-1
    val=(cx>=0)&(cx<W); valy=(cy>=0)&(cy<H); cell=np.where(valy[:,None]&val[None],cy[:,None].clip(0)*W+cx[None].clip(0),-1).ravel(); N=H*W
    g=cell>=0; area=np.bincount(cell[g],minlength=N)
    cnt=lambda q: np.bincount(cell[g&q.ravel()],minlength=N)/np.maximum(area,1)
    cov=cnt(G); hr=cnt(hair)>.5; ph=cnt(phone)>.5; on=cov>=np.where(hr,.36,.5)
    n=np.stack([np.bincount(cell[g&G.ravel()&(m.ravel()==k)],minlength=N) for k in range(8)],1).astype(float)
    hm=n[:,7].copy(); n[:,4]+=hm; n=n[:,:7]; tot=np.maximum(n.sum(1),1); q=hr&(n[:,1]>.22*tot); n[q,1]*=2.2; n[q,6]*=.5
    dk=n[:,6]/np.maximum(n.sum(1),1); n[:,5]*=1.25; pick=np.where((dk>.44)|(n[:,:6].sum(1)==0),6,n[:,:6].argmax(1))
    rr=np.stack([np.bincount(cell[g&(rm.ravel()==k)],minlength=N) for k in range(7)],1); u=np.where(rr.sum(1)>0,rr.argmax(1),6)
    gm=np.full(N,-1,np.int8); gl=np.zeros(N,np.float32); fold=on&(pick==6)&np.isin(u,(0,1,2,3))&~ph; gm[on]=pick[on]; gm[fold]=u[fold]
    hem=on&(pick==4)&(hm>n[:,4]/2); gm[hem]=7
    # mittlere Helligkeit des gewählten Werkstoffs (Median über sortierte Werte)
    sel=g&G.ravel(); ce=cell[sel]; mv=m.ravel()[sel]; lv=l.ravel()[sel]; want=pick[ce]; keep=(mv==want)|((mv==7)&(want==4)); ce,lv=ce[keep],lv[keep]
    o=np.lexsort((lv,ce)); ce,lv=ce[o],lv[o]; st=np.searchsorted(ce,np.arange(N)); en=np.searchsorted(ce,np.arange(N),side='right'); has=en>st; gl[has]=lv[((st+en-1)//2)[has]]
    gl[fold]=0; gm=gm.reshape(H,W); gl=gl.reshape(H,W)
    nn,lb,st,_=cv2.connectedComponentsWithStats((gm==1).astype(np.uint8),connectivity=8)
    for v in range(1,nn):
        if st[v,4]<6:
            ring=(cv2.dilate((lb==v).astype(np.uint8),sp.NEAR)>0)&(lb!=v)
            if (gm[ring]==2).mean()>.55: gm[lb==v]=2; gl[lb==v]=255
    # Farbsplitter (Haut, Weiß, Gelb, Dunkel) mitten in Pullover oder Hose
    for mv in(1,3,4,5,6):
        nn,lb,st,_=cv2.connectedComponentsWithStats((gm==mv).astype(np.uint8),connectivity=8)
        for v in range(1,nn):
            if st[v,4]<(7 if mv!=3 else 5):
                y,x,h,w=st[v,1],st[v,0],st[v,3],st[v,2]; sl=(slice(max(0,y-1),y+h+1),slice(max(0,x-1),x+w+1)); b=lb[sl]==v; ring=(cv2.dilate(b.astype(np.uint8),sp.NEAR)>0)&~b; u=gm[sl][ring]
                for to in(2,3):
                    if to!=mv and (u==to).mean()>=.7: gm[sl][b]=to; gl[sl][b]=np.median(gl[sl][ring&(gm[sl]==to)]) if (ring&(gm[sl]==to)).any() else 0
    ey=cv2.connectedComponents((part==3).astype(np.uint8))[1]
    for v in range(1,ey.max()+1):
        if (ey==v).sum()<14: continue
        yy,xx=np.argwhere(ey==v).mean(0); r0,c0=(yy-y0)/CELL,(xx-x0)/CELL; best=None
        for r in range(int(r0)-3,int(r0)+4):
            for c in range(int(c0)-3,int(c0)+4):
                if 0<r<H-2 and 0<c<W-1 and gm[r,c]==1 and gm[r+1,c]==1 and not (gm[r-1:r+2,c-1:c+2]==8).any():
                    e=(r+.5-r0)**2+(c+.5-c0)**2
                    if best is None or e<best[0]: best=(e,r,c)
        if best and best[0]<9: _,r,c=best; gm[r,c]=gm[r+1,c]=8
    return gm,gl
Q={0:[.14,.42,.84],1:[.14,.44],2:[.12,.42,.86],3:[.16,.50,.87],4:[.22,.55],5:[.40],6:[.55,.88],7:[.25,.55]}
def job(d):
    """alle Bilder einer Ansicht"""
    out={}; G={}
    for a,b,t,src in wege.FRAMES:
        key=a==b and a in posen.POSE
        pose=posen.POSE[a] if key else (wege.ALL[a] if a==b else wege.mix(a,b,t)); G[a,b,t]=(src,grid(*warp(src,d,pose,key)))
    return d,G
def finish_job(a):
    k,gm,gl,th=a; return k,sp.finish(gm,gl,th)
def main(dirs=range(16)):
    with Pool(2) as p:
        R=dict(p.imap_unordered(job,dirs)); TH={}
        # Helligkeitsstufen je gemaltem Bogen aus den Schlüsselbildern
        for key in posen.POSE:
            for h in(0,1):
                for k,q in Q.items():
                    v=[R[d][key,key,0.][1] for d in dirs if d%2==h]; v=np.concatenate([gl[gm==k] for gm,gl in v]) if v else np.zeros(0); TH[key,h,k]=np.quantile(v,q) if len(v) else np.zeros(len(q))
        J=[((a,b,t,d),gm,gl,{k:TH[src,d%2,k] for k in range(8)}) for d in dirs for (a,b,t),(src,(gm,gl)) in R[d].items()]
        return dict(p.imap_unordered(finish_job,J,chunksize=16))
ALIGN={}
if os.path.exists('align16.json'): ALIGN=json.load(open('align16.json'))
def align_all():
    """je Figur: Kopf und Füße der Zeichnung auf Kopf und Füße der Puppe legen (Höhe gestreckt, leichte Scherung)"""
    raw={}; 
    for key in list(posen.POSE)+[k+'_b' for k in posen.POSE]+['push1_neu','flip_neu']:
        base=key.split('_')[0]; dirs=posen.DIR2 if key.endswith('_b') else posen.DIR
        im=cv2.imread(f'gemalt/{key}.jpg'); fg=fgmask(im); refs=[refmap(base,d) for d in dirs]; mat,_=classify(im,fg,None,None); q,s,off=align(fg,refs,mat)
        hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); hairy=(hsv[...,0]>97)&(hsv[...,0]<109)&(hsv[...,1]>140)&(hsv[...,2]>95)&fg; yy,xx=np.mgrid[0:im.shape[0],0:im.shape[1]]; P=[]
        for i,(m,part) in enumerate(refs):
            cx,cy=(i%4)*CW,(i//4)*CH; dx,dy=off[i]; M=np.float32([[s,0,cx+OX-OX*s+dx*s],[0,s,cy+OY-OY*s+dy*s]])
            up=lambda a,n: cv2.dilate(cv2.warpAffine(a.astype(np.uint8),M,(im.shape[1],im.shape[0]),flags=cv2.INTER_NEAREST),np.ones((n,n),np.uint8))>0
            h=hairy&up(m==0,31); sh=np.isin(mat,(4,5))&up(part==1,27); c=lambda q: np.array([xx[q].mean(),yy[q].mean()])
            r=lambda q: np.argwhere(q).mean(0)[::-1]
            P.append((c(h),c(sh),r(m==0),r(part==1)))
        raw[key]=P
    # mittlere Abweichung (Haarform, Schuhform) herausrechnen
    inv=lambda p,i,s: (p-np.array([(i%4)*CW+OX,(i//4)*CH+OY]))/s+np.array([OX,OY])
    D={}; rat=[np.linalg.norm(0) for _ in()]
    R=np.array([[(a[1]-a[0])[1]/(a[3]-a[2])[1] for a in P] for P in raw.values()]); g=float(np.median(R)); print('Höhenverhältnis Mitte %.3f  Streuung %.3f'%(g,R.std()))
    for (key,P),rr in zip(raw.items(),R):
        D[key]=[]
        for i,(h,f,rh,rf) in enumerate(P):
            sy=float(np.clip((f-h)[1]/(rf-rh)[1],.96,1.16)); k=float(np.clip(((f-h)[0]-S0*(rf-rh)[0])/(rf-rh)[1],-.14,.14))
            mid=(rh*.35+rf*.65); pm=h*.35+f*.65                    # Punkt, der genau sitzt: näher an den Füßen
            D[key].append([[S0,k,float(pm[0]-S0*mid[0]-k*mid[1])],[0,sy,float(pm[1]-sy*mid[1])]])
        print(key,'Höhe',np.round(rr,2),'Scherung',np.round([a[0][1] for a in D[key]],2))
    json.dump(D,open('align16.json','w'))
if __name__=='__main__':
    if len(sys.argv)>1 and sys.argv[1]=='align': align_all(); sys.exit()
    I=main(); np.savez_compressed('idx16.npz',**{f'{a}|{b}|{t:.4f}|{d}':v.astype(np.int16) for (a,b,t,d),v in I.items()}); print(len(I),'Bilder')
