"""Baukasten-Körper (m/w): Kais gemalte Bögen, ohne Kopf, in eigener Statur. Jeder Bildpunkt trägt keine Farbe, sondern seine Stelle am Körper –
die Kleidung malt erst das Spiel (scripts/game/look.gd). 16 Bit je Punkt:
  R = Glied (1-15) << 4 | Länge t (0-15)      G = Seite φ (0-7) << 5 | Stufe (0-3) << 3 | Stoffrand << 2 | vor dem Board << 1 | vor dem Kopf
Glieder: 1 Oberschenkel vorn 2 Unterschenkel vorn 3 Schuh vorn 4-6 dasselbe hinten 7 Rumpf 8 Oberarm vorn 9 Unterarm vorn 10 Hand vorn 11-13 hinten 14 Hals 15 Saum/Bund
python3 koerper.py test m aus.png ride:0,2 …   |   python3 koerper.py alles m w"""
import numpy as np,cv2,json,sys,os
from multiprocessing import Pool
from scipy import ndimage as ndi
import zwischen as z,bauen,posen,wege,sprites as sp,skater as S
from bauen import SC,CELL
W,H,AX,AY=S.W,S.H,S.AX,S.AY; DIRS=z.DIRS
S.STATUR['m']=dict(s=1.0,w=(1.02,1.04,1.,1.02,1.04,1.,1.,.97,.97,.95,.97,.97,.95,.95,1.))
S.STATUR['w']=dict(s=.96,w=(.98,1.,.96,.98,1.,.96,.88,.86,.88,.86,.86,.88,.86,.82,1.))
TAILLE={'m':None,'w':((-.2,0,.38,.75,1.),(1.08,1.04,.86,.98,.94))}            # Breite des Rumpfs entlang der Länge
KERN=np.array([.86,.78,9,.86,.78,9,9,.82,.80,9,.82,.80,9,9,9])                # ab hier ist ein Punkt nur Stoff (weite Hose, Ärmel), darunter Haut
_k=S.koerper
def koerper(pose,f):
    B=_k(pose,f); 
    if TAILLE.get(f):
        q=B['L']==6; k=np.interp(B['T'][q],*TAILLE[f]); B['R'][q]*=k; B['w'][q]*=k
    return B
S.koerper=koerper
def stoff(f,pose,d,src):
    """nur den Ausschnitt um die Figur rechnen (dreimal schneller)"""
    S.quelle(src,d); B=koerper(pose,f); C,R,_=S.bild(B['P'],B['R'],DIRS[d]); alt=(z.OX,z.OY,z.HH,z.WW); m=36
    x0=int(min((C[:,0]-R).min(),z.OX)-m)//4*4; y0=int((C[:,1]-R).min()-m)//4*4; x1=int(max((C[:,0]+R).max(),z.OX)+m); y1=int(max((C[:,1]+R).max(),z.OY)+m)
    try:
        z.OX,z.OY,z.HH,z.WW=alt[0]-x0,alt[1]-y0,(y1-y0)//4*4+4,(x1-x0)//4*4+4; return _stoff(f,pose,d,src)
    finally: z.OX,z.OY,z.HH,z.WW=alt
def _stoff(f,pose,d,src):
    gm,gl,fr,q,B=S.warp(src,d,pose,f); th=S.STUFEN[src][d%2]; sh=np.zeros(gm.shape,int)
    for k in range(8): sh[gm==k]=np.minimum(np.searchsorted(th[k],gl[gm==k],side='right'),3)
    on=gm>=0; sh[gm==6]=0
    L=q['L'].copy(); T=q['T']; N=q['N']; K=q['K']; P=B['P']
    # Achse je Glied und Bezugsrichtungen
    ach=np.zeros((15,3)); ref=np.zeros((15,3)); seit=np.zeros((15,3))
    for g in range(13):
        i=np.nonzero(B['L']==g)[0]; a=P[i[-1]]-P[i[0]] if g not in(6,) else B['up']; ach[g]=a/max(np.linalg.norm(a),1e-6)
    lat,fw=B['lat'],B['fw']
    for g in range(15):
        vorn=g in(0,1,2,7,8,9); aus=lat if vorn else -lat
        r,s=(B['knie'][0 if g<3 else 1],aus) if g<6 else (fw,lat) if g in(6,13,14) else (aus,fw)
        a=ach[g]; r=r-a*(r@a); r=r/max(np.linalg.norm(r),1e-6); t=np.cross(a,r); t=t*(1 if t@s>=0 else -1); ref[g],seit[g]=r,t
    phi=np.arctan2((N*seit[L]).sum(-1),(N*ref[L]).sum(-1)); ph=np.round(phi/(np.pi/4)).astype(int)%8
    t=np.clip((T*16).astype(int),0,15)
    # seitlicher Abstand von der Gliedachse im Bild -> Stoffrand
    C,R,_=S.bild(P,B['R'],DIRS[d]); cx=z.OX+(np.arange(W)+.5-AX)*CELL; cy=z.OY+(np.arange(H)+.5-AY)*CELL; qx,qy=(cx[None]-C[K,0])/R[K],(cy[:,None]-C[K,1])/R[K]
    ax2=np.stack([ach[:,0]*np.cos(DIRS[d])-ach[:,1]*np.sin(DIRS[d]),(ach[:,0]*np.sin(DIRS[d])+ach[:,1]*np.cos(DIRS[d]))*.75-ach[:,2]],1); n=np.linalg.norm(ax2,axis=1,keepdims=True); kurz=n[:,0]<.22; ax2=ax2/np.maximum(n,1e-6)
    lg=np.abs(qx*ax2[L,1]-qy*ax2[L,0]); lg=np.where(kurz[L],np.hypot(qx,qy)*.88,lg); rand=lg>KERN[L]
    # gemalte Stoffgrenzen übernehmen
    saum=np.isin(L,(6,0,3))&(gm==7); bund=(L==6)&(gm==3); ueber=np.isin(L,(0,3))&(gm==2); auf=np.isin(L,(9,12))&(gm==2); nackt=np.isin(L,(8,11))&(gm==1)&(T>.6)
    o=L+1; o[ueber]=7; t[ueber]=0; rand[ueber|saum|bund]=False; ph[ueber]=np.round(np.arctan2((N@lat),(N@fw))/(np.pi/4)).astype(int)[ueber]%8
    o[saum]=15; t[saum]=0; o[bund]=15; t[bund]=8; o[nackt]+=1; t[nackt]=0; rand[nackt]=False
    o[auf]-=1; t[auf]=15; rand[auf]=False
    schuh=np.isin(L,(2,5)); u=np.where(gm==5,1,np.where(gm==6,3,0)); u[q['sole']]=2; u[gm==3]=4; t[schuh]=u[schuh]; ph[schuh]=0; rand[schuh]=False
    ph[np.isin(L,(9,12))]=0; t[np.isin(o,(10,13))]=0
    # vor dem Kopf?
    hd=B['hd']; co,si=np.cos(DIRS[d]),np.sin(DIRS[d]); hx,hy=hd[0]*co-hd[1]*si,hd[0]*si+hd[1]*co; hz=(hy*.8+hd[2]*.6)*SC; X,Y=AX+hx*1.5,AY+(hy*.75-hd[2])*1.5
    nah=np.hypot(np.arange(W)[None]+.5-X,np.arange(H)[:,None]+.5-Y)<20; vk=nah&(q['Z']>hz+1.2*SC)&np.isin(L,(0,1,2,3,4,5,7,8,9,10,11,12))
    vk=cv2.morphologyEx(vk.astype(np.uint8),cv2.MORPH_OPEN,np.ones((2,2),np.uint8))>0
    # Einzelpunkte in der Stufe glätten
    nb=np.stack([np.roll(sh,(a,b),(0,1)) for a in(-1,0,1) for b in(-1,0,1) if a or b],-1); allein=(nb==sh[...,None]).sum(-1)==0; sh=np.where(allein,np.median(nb,-1).astype(int),sh)
    n,lab,st,_=cv2.connectedComponentsWithStats(on.astype(np.uint8),connectivity=8)
    for k in range(1,n):
        if st[k,4]<6: on[lab==k]=False
    v=((o<<4|t)<<8)|(ph<<5|sh<<3|rand.astype(int)<<2|fr.astype(int)<<1|vk.astype(int)); return np.where(on,v,0).astype(np.uint16),(int(np.round(X))-AX,int(np.round(Y))-AY)
def einzel(f,a,b,t,src,d):
    key=a==b and a in posen.POSE; pose=posen.POSE[a] if key else (wege.ALL[a] if a==b else wege.mix(a,b,t)); return stoff(f,pose,d,src)
def _job(src):
    """alle Bilder, die aus einem gemalten Bogen entstehen (Bogen nur einmal laden), beide Körper"""
    cv2.setNumThreads(1); G=[]
    for d in range(16):
        for i,(a,b,t,s) in enumerate(wege.FRAMES):
            if s==src:
                for f in 'mw': G.append((f,i,d,*einzel(f,a,b,t,src,d)))
    return src,G
if __name__=='__main__':
    if sys.argv[1]=='alles':
        import functools
        sp.prep=functools.lru_cache(2)(sp.prep); V={f:np.zeros((len(wege.FRAMES),16,H,W),np.uint16) for f in 'mw'}; A={f:np.zeros((len(wege.FRAMES),16,2),np.int16) for f in 'mw'}
        Q=sorted({q for *_,q in wege.FRAMES},key=lambda q:-sum(x[3]==q for x in wege.FRAMES))
        with Pool(2) as p:
            for n,(src,G) in enumerate(p.imap_unordered(_job,Q)):
                for f,i,d,v,k in G: V[f][i,d]=v; A[f][i,d]=k
                print(n+1,len(Q),src,flush=True)
        for f in 'mw': np.savez_compressed(f'koerper_{f}.npz',v=V[f],a=A[f])
        print('fertig')
