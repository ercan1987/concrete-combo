"""Mila, Theo, Yuki, Bruno: Körper = Kais gemalte Bögen (gliedweise in die eigene Statur gezogen, neu eingekleidet), Kopf = eigene gemalte Bögen.
python3 skater.py schwellen            Helligkeitsstufen je Kai-Bogen (einmal)          -> stufen.json
python3 skater.py test mila aus.png ride:0,2,4 method:6 …                                -> Bilder ansehen
python3 skater.py alles mila           alle Haltungen in 16 Ansichten                     -> idx_mila.npz"""
import numpy as np,cv2,json,sys,os
from multiprocessing import Pool
from scipy import ndimage as ndi
import zwischen as z,bauen,posen,wege,tricks,sprites as sp,figuren as F,kopf as KO
from bauen import SC,CELL
DIRS=z.DIRS; NL=15
W,H,AX,AY=136,140,68,102                                    # größere Leinwand als bei Kai; beim Packen wird auf Kais Ankerpunkt umgerechnet
for m in(z,sp): m.W,m.H,m.AX,m.AY=W,H,AX,AY
#            OschV UschV SchuhV OschH UschH SchuhH Rumpf OarmV UarmV HandV OarmH UarmH HandH Hals Rucksack
STATUR=dict(
 mila =dict(s=.97,w=(.90,.94,1.,.90,.94,1.,.86,.84,.86,.9,.84,.86,.9,.9,1.)),
 theo =dict(s=1.04,w=(.94,.96,1.,.94,.96,1.,.94,.90,.90,1.,.90,.90,1.,1.,1.)),
 yuki =dict(s=.90,w=(.96,1.,1.04,.96,1.,1.04,.90,.90,.94,.95,.90,.94,.95,.9,1.)),
 bruno=dict(s=1.05,w=(1.16,.78,1.06,1.16,.78,1.06,1.2,1.22,1.12,1.15,1.22,1.12,1.15,1.3,1.)))
# feste Zuordnung Kugel -> Stelle entlang des Glieds (0 = Anfang, 1 = Ende)
LIMB=z.LIMB; N0=int((LIMB<13).sum())+6                      # Körper ohne Kopf: bis einschließlich Hals
def _t():
    T=np.zeros(len(LIMB)); i=0; n=26; L=lambda k: np.linspace(0,1,k)
    for s in range(2): T[i:i+n]=L(n); T[i+n:i+2*n]=L(n); T[i+2*n:i+2*n+28]=np.r_[L(14),L(14)]; i+=2*n+28
    for c in range(4): T[i:i+n]=L(n); i+=n
    T[i:i+8]=-.1; i+=8
    for s in range(2): T[i:i+n]=L(n); T[i+n:i+2*n]=L(n); T[i+2*n:i+2*n+6]=L(6); i+=2*n+6
    T[i:i+6]=L(6); return T
TPOS=_t()
SOLE=np.zeros(len(LIMB),bool); SOLE[2*26+14:2*26+28]=SOLE[2*26+28+2*26+14:2*(2*26+28)]=True
def koerper(pose,f):
    """Kugeln des Körpers (ohne Kopf) in der Statur der Figur + Richtungen; Rucksack für Theo"""
    S=posen.body(pose); st=STATUR[f]; P=np.array([p for p,_,_ in S],float); R=np.array([r for _,r,_ in S]); kopf=P[N0+20 if len(S)>N0+20 else -1]
    o=2*(2*26+28); a=P[o:o+104].reshape(4,26,3); up=a[:,-1].mean(0)-a[:,0].mean(0); up/=np.linalg.norm(up); lat=a[3,-1]-a[0,-1]; lat-=up*(lat@up); lat/=np.linalg.norm(lat); fw=np.cross(up,lat)
    L=LIMB[:N0].copy(); T=TPOS[:N0].copy(); hd=P[N0+20]                                      # erste Kugel des Kopfes (nach 6 Hals + 20 Kopfhörer)
    P,R=P[:N0],R[:N0]; mats=[z.REFMAT[k] for _,_,k in S][:N0]; part=[{'shoe':1,'sole':1,'white':2}.get(k,0) for _,_,k in S][:N0]
    if f=='theo':
        hc,ch=a[:,0].mean(0),a[:,-1].mean(0); q=[(hc+(ch-hc)*t+lat*s-fw*(4.3-.5*abs(2*t-1)),2.1) for t in(.12,.32,.52,.72,.9) for s in(-1.5,0,1.5)]
        P=np.r_[P,np.array([p for p,_ in q])]; R=np.r_[R,[r for _,r in q]]; L=np.r_[L,[14]*15]; T=np.r_[T,np.repeat((.12,.32,.52,.72,.9),3)]; mats+=[6]*15; part+=[0]*15
    knie=[]
    for k in(0,80):
        hp,kn,an=P[k],P[k+26],P[k+51]; v=kn-(hp+an)/2; v-=(an-hp)*(v@(an-hp))/max((an-hp)@(an-hp),1e-6); knie.append(v/np.linalg.norm(v) if np.linalg.norm(v)>1.2 else fw)
    w=np.array(st['w'])[L]; return dict(P=P*st['s'],R=R*st['s']*w,w=w*st['s'],L=L,T=T,mat=np.array(mats),part=np.array(part),up=up,lat=lat,fw=fw,knie=knie,hd=hd*st['s'])
def bild(P,R,hd):
    c,s=np.cos(hd),np.sin(hd); wx=P[:,0]*c-P[:,1]*s; wy=P[:,0]*s+P[:,1]*c; return np.stack([z.OX+wx*SC,z.OY+(wy*.75-P[:,2])*SC],1),R*SC,(wy*.8+P[:,2]*.6)*SC
def raster(C,R,Z):
    zb=np.full((z.HH,z.WW),-1e9,np.float32); K=np.full((z.HH,z.WW),-1,np.int32)
    for k in range(len(R)):
        X,Y=C[k]; r=R[k]; x0,x1,y0,y1=int(max(0,X-r)),int(min(z.WW,X+r+1)),int(max(0,Y-r)),int(min(z.HH,Y+r+1))
        if x1<=x0 or y1<=y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)); q=1-((gx-X)/r)**2-((gy-Y)/r)**2; d=Z[k]+np.sqrt(np.clip(q,0,1))*r; sub=zb[y0:y1,x0:x1]; ok=(q>0)&(d>sub); K[y0:y1,x0:x1][ok]=k; sub[ok]=d[ok]
    return K,zb
NB=np.eye(NL,dtype=bool); NB[:14,:14]=z.NB
SRCM={}
def quelle(src,d):
    """Kais Figur, Kopf und Kopfhörer als „Loch“ markiert"""
    if (src,d) not in SRCM:
        if len(SRCM)>6: SRCM.pop(next(iter(SRCM)))
        fg,m,l,ln,C0,K0,LS=z.source(src,d); pv=np.array(z.spheres(posen.POSE[src],DIRS[d])[4]); O=lambda a,n: cv2.dilate(a.astype(np.uint8),np.ones((n,n),np.uint8))>0
        ph=O(np.where(K0>=0,pv[K0],-1)==4,13); weg=(LS==13)|(m==0)|(ph&np.isin(m,(4,5,6,7)))
        SRCM[src,d]=(fg&~O(weg&fg,5),m,l,ln,C0[:N0],LS)
    return SRCM[src,d]
def warp(src,d,pose,f):
    fg,m,l,ln,C0,LS=quelle(src,d); B=koerper(pose,f); C1,R,Zt=bild(B['P'],B['R'],DIRS[d]); K,zb=raster(C1,R,Zt); L=B['L']; C0=np.r_[C0,C1[N0:]]
    FR=z.front(pose,d,*z.spheres(pose,DIRS[d])[:3],posen.DECK.get(src)); rm=np.where(K>=0,B['mat'][K],-1); part=np.where(K>=0,B['part'][K],-1)
    dist,ind=ndi.distance_transform_edt(K<0,return_indices=True); KN=K[tuple(ind)]; yy,xx=np.mgrid[0:z.HH,0:z.WW]; LT=L[KN]
    a0,a1=z.frames2d(C0[:N0],L[:N0]),z.frames2d(C1[:N0],L[:N0]); da=np.where(np.isnan(a0)|np.isnan(a1),0,(a0-a1+np.pi)%(2*np.pi)-np.pi); da=np.r_[da,0]; da[13]=0
    for h,arm in((9,8),(12,11)): da[h]=da[arm]
    c,s=np.cos(da)[LT],np.sin(da)[LT]; w=B['w'][KN]; qx,qy=(xx-C1[KN,0])/w,(yy-C1[KN,1])/w
    ix,iy=np.rint(C0[KN,0]+c*qx-s*qy).astype(int),np.rint(C0[KN,1]+s*qx+c*qy).astype(int); Hq,Wq=fg.shape; ok=(ix>=0)&(iy>=0)&(ix<Wq)&(iy<Hq); ix=ix.clip(0,Wq-1); iy=iy.clip(0,Hq-1)
    good=ok&(LT<14)&NB[LT,np.minimum(LS[iy,ix],13)]; Fm=good&fg[iy,ix]&(dist<13*w)&(LT!=13)
    nn,lb=cv2.connectedComponents((Fm|(K>=0)).astype(np.uint8),connectivity=4); Fm&=np.isin(lb,np.unique(lb[K>=0]))
    LN=ln[iy,ix]; Mt=np.where(Fm,m[iy,ix],-1); Lt=np.where(Fm,l[iy,ix],0.); inner=ndi.binary_erosion(K>=0,iterations=3); hole=inner&(~Fm|LN); G=Fm&~LN
    if hole.any():
        rf=np.where(part==2,3,rm); Mt[hole]=rf[hole]; near=ndi.distance_transform_edt(~G,return_indices=True)[1]; Lt[hole]=Lt[tuple(near)][hole]; same=Mt[tuple(near)]==rf
        med={k:np.median(l[(m==k)&fg]) if ((m==k)&fg).any() else 90 for k in range(8)}
        for k in range(7): q=hole&(rf==k)&~same; Lt[q]=med[k]*.9
        G=G|hole
    for v in(2,5):
        zz=(LT==v)&(K>=0)
        if zz.sum()>150 and np.isin(Mt[zz&G],(4,5,7)).mean()<.35: q=zz&G&(Mt==3); Mt[q]=rm[q]; Lt[q]=np.where(rm[q]==4,205,150)
    gm,gl,fr=z.grid(G,G,Mt,Lt,np.where(rm==0,1,rm),part,FR)
    # je Zelle: Kugel, Lage am Glied, Oberflächenrichtung
    cx=np.clip(np.rint(z.OX+(np.arange(W)+.5-AX)*CELL).astype(int),0,z.WW-1); cy=np.clip(np.rint(z.OY+(np.arange(H)+.5-AY)*CELL).astype(int),0,z.HH-1); kc=KN[cy][:,cx]; X=(cx[None]-C1[kc,0])/R[kc]; Y=(cy[:,None]-C1[kc,1])/R[kc]; n=np.hypot(X,Y); e=np.maximum(n,1); X,Y=X/e,Y/e
    nz=np.sqrt(np.clip(1-X*X-Y*Y,0,1)); wx,wy,wz=X,Y*.6+nz*.8,-Y*.8+nz*.6; co,si=np.cos(DIRS[d]),np.sin(DIRS[d]); N=np.stack([wx*co+wy*si,-wx*si+wy*co,wz],-1)
    return gm,gl,fr,dict(L=L[kc],T=B['T'][kc],N=N,K=kc,Z=ndi.grey_dilation(zb,3)[cy][:,cx],li=np.clip(wx*-.45+wy*.35+wz*.82,0,1),sole=np.r_[SOLE[:N0],np.zeros(len(L)-N0,bool)][kc]),B
def einkleiden(f,gm,sh,q,B,yy,xx):
    """Kais Kleidung -> Kleidung der Figur, je Zelle (Werkstoff 0-7, Stufe 0-3)"""
    L,T,N=q['L'],q['T'],q['N']; on=gm>=0; g,s=gm.copy(),sh.copy(); up,lat,fw=B['up'],B['lat'],B['fw']; nl,nf=N@lat,N@fw
    arm=np.isin(L,(7,8,10,11)); ua,fa=np.isin(L,(7,10)),np.isin(L,(8,11)); bein=np.isin(L,(0,1,3,4)); osch,usch=np.isin(L,(0,3)),np.isin(L,(1,4)); rumpf=L==6; schuh=np.isin(L,(2,5)); aus=np.where(np.isin(L,(7,8,0,1)),nl,-nl)
    kn=np.where((L<2)[...,None],B['knie'][0],B['knie'][1]); nk=(N*kn).sum(-1)
    def setz(w,mat,st=None): w=w&on; g[w]=mat; s[w]=(st[w] if isinstance(st,np.ndarray) else st) if st is not None else s[w]
    dunkel=np.maximum(s-1,0)
    setz(rumpf&(gm==7),7)
    if f=='mila':
        setz(rumpf&(nf>.5)&(abs(nl)<.52)&np.isin(gm,(2,6,7)),7,np.clip(s,1,3)); setz(rumpf&(T<.16)&np.isin(gm,(2,7)),7); setz(fa&(T>.80)&(gm==2),2,dunkel)
        setz(((osch&(T>.80))|(usch&(T<.20)))&(nk>.15)&(gm==3),6,np.where(nk>.80,3,np.where(nk>.45,2,1)))
        setz(schuh&(gm==5),4,1); setz(schuh&q['sole'],6,1)
    elif f=='theo':
        k=(rumpf|arm)&(gm==2); r=np.round(T*np.where(rumpf,15,9)); c=np.round((nl if f else 0)*4+.5)
        setz(k&((r%4==1)),2,dunkel); setz(k&rumpf&(c%3==1),2,np.maximum(s-1,0)); setz(k&(r%4==1)&rumpf&(c%3==1),2,0)
        setz(rumpf&(nf>.55)&(abs(nl)<.38)&np.isin(gm,(2,6,7)),7,np.clip(s,1,3)); setz(rumpf&(nf>.1)&(abs(abs(nl)-.62)<.15)&(T>.25),6,1); setz(ua&(T<.16)&(nf<.6)&(nf>-.5)&(gm==2),6,2)
        rs=L==14; setz(rs,6,np.where(q['li']>.86,3,np.where(q['li']>.6,2,1))); setz(rs&(abs(T-.52)<.06),6,0)
    elif f=='yuki':
        setz((ua|fa)&(aus>.80)&(gm==2),7,np.clip(s,1,3)); setz(bein&(aus>.80)&(gm==3),5,np.clip(s,1,2)); setz(rumpf&(nf>.93)&(gm==2),7,2); setz(fa&(T>.86)&(gm==2),5,np.clip(s,1,2)); setz(rumpf&(T<.05)&np.isin(gm,(2,7)),2,0)
        setz(schuh&(gm==5),7,2); setz(schuh&q['sole'],7,2); setz(rumpf&(gm==7)&(T<.05),2,0)
    elif f=='bruno':
        setz(arm&(gm==2),1); setz(rumpf&(T>.93)&(abs(nl)>.55)&(gm==2),1); setz(fa&(T>.72)&(T<.92)&(g==1),5,np.clip(s,1,2))
        setz(usch&(T>.10)&(gm==3),1,np.clip(s+1,0,3)); setz(usch&(T>.66)&(g==1),7,np.clip(s,1,3)); setz(usch&(T<=.10)&(gm==3),3,dunkel); setz(schuh&(gm==3),7,1)
        setz(schuh&(gm==5),7,2); setz(schuh&q['sole'],7,1)
    return g,s
def abschluss(g,s,fr,auge=None):
    idx=np.where(g<0,-1,g*4+s).astype(int); idx[g==8]=99; best=idx>=0
    ruhig=np.isin(g,(1,5,7))|(auge if auge is not None else False)
    for _ in range(2):
        nb=np.stack([np.roll(idx,(a,b),(0,1)) for a in(-1,0,1) for b in(-1,0,1) if a or b],-1); allein=(nb==idx[...,None]).sum(-1)==0; nv=(nb>=0).sum(-1)>=5; new=idx.copy()
        for r,c in np.argwhere(allein&nv&(idx>=0)&(idx!=99)&~ruhig): v=nb[r,c]; v=v[(v>=0)&(v!=99)]; new[r,c]=np.bincount(v).argmax() if len(v) else idx[r,c]
        idx=new
    n,lab,st,_=cv2.connectedComponentsWithStats((idx>=0).astype(np.uint8),connectivity=8)
    for k in range(1,n):
        if st[k,4]<6: idx[lab==k]=-1
    f=(idx>=0).astype(np.uint8); ring=(cv2.dilate(f,cv2.getStructuringElement(cv2.MORPH_CROSS,(3,3)))>0)&(f==0); idx[ring]=99; return np.where((idx>=0)&fr,idx+200,idx)
STUFEN=json.load(open('stufen.json')) if os.path.exists('stufen.json') else {}
def figur(f,a,b,t,src,d,kopf=True):
    key=a==b and a in posen.POSE; pose=posen.POSE[a] if key else (wege.ALL[a] if a==b else wege.mix(a,b,t)); gm,gl,fr,q,B=warp(src,d,pose,f); th=STUFEN[src][d%2]; sh=np.zeros_like(gm)
    for k in range(8): sh[gm==k]=np.minimum(np.searchsorted(th[k],gl[gm==k],side='right'),3)
    sh[(gm==6)&(sh==0)]=1; yy,xx=np.mgrid[0:H,0:W]; g,s=einkleiden(f,gm,sh,q,B,yy,xx)
    if kopf: g,s,fr=KO.aufsetzen(f,g,s,fr,q,B,pose,d,(W,H,AX,AY))
    return abschluss(g,s,fr)
# ---- Stufen aus Kais Schlüsselbildern ----
def _st(key):
    o=[]
    for h in(0,1):
        v={k:[] for k in range(8)}
        for d in range(h,16,2):
            gm,gl,_=z.grid(*z.warp(key,d,posen.POSE[key],True,posen.DECK.get(key)))
            for k in range(8): v[k].append(gl[gm==k])
        o.append([np.quantile(np.concatenate(v[k]),z.Q[k]).tolist() if sum(map(len,v[k])) else [0]*len(z.Q[k]) for k in range(8)])
    return key,o
def farbe(v,f,bg=(70,130,60)):
    o=np.zeros((*v.shape,3),np.uint8); o[:]=bg
    for m in range(8):
        for j in range(4): o[v==m*4+j]=F.hx(F.RAMP[f][m][j])
    o[v==99]=F.hx('#141021'); return o
def mit_board(v,f,brd,d):
    import test4 as T
    T.PAL=F.RAMP[f]; im=farbe(np.where(v>=200,-1,v),f); s=STATUR[f]['s']; T.board(im,(*(np.array(brd[:3])*s),*brd[3:]),d*np.pi/8,AX,AY); fr=np.where(v>=200,v-200,-1); c=farbe(fr,f); m=fr>=0; im[m]=c[m]; return im
def _job(a):
    f,d=a; G={}
    for A,b,t,src in sorted(wege.FRAMES,key=lambda q:q[3]): G[f'{A}|{b}|{t:.4f}|{d}']=figur(f,A,b,t,src,d).astype(np.int16)
    print(f,'Ansicht',d,flush=True); return G
if __name__=='__main__':
    c=sys.argv[1]
    if c=='schwellen':
        with Pool(2) as p: json.dump(dict(p.imap_unordered(_st,list(posen.POSE))),open('stufen.json','w'))
    elif c=='test':
        f=sys.argv[2]; rows=[]
        for a in sys.argv[4:]:
            k,ds=a.split(':'); src=wege.QUELLE[k]; brd=posen.full(wege.ALL[k],posen.DECK.get(k))['brd']; rows.append(np.hstack([mit_board(figur(f,k,k,0.,src,int(d),KO.da(f)),f,brd,int(d)) for d in ds.split(',')]))
        w=max(r.shape[1] for r in rows); im=np.vstack([np.pad(r,((0,0),(0,w-r.shape[1]),(0,0))) for r in rows]); cv2.imwrite(sys.argv[3],cv2.resize(im,None,fx=2,fy=2,interpolation=0)); print(im.shape)
    elif c=='alles':
        for f in sys.argv[2:]:
            with Pool(2) as p:
                G={}
                for g in p.imap_unordered(_job,[(f,d) for d in range(16)]): G.update(g)
            np.savez_compressed(f'idx_{f}.npz',**G); print(f,len(G),'Bilder')
