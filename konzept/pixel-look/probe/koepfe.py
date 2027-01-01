"""Baukasten-Köpfe: jedes Teil (Gesicht, Frisur, Kopfbedeckung, Brille, Bart, Hals) wird aus Kugeln in allen vorkommenden Kopfhaltungen gerastert.
Alle Teile haben dieselbe Aufteilung (Sammelbuch kopfbuch.npz), das Spiel legt sie nach Tiefe übereinander.
Bildpunkt: R = Farbplatz (0-15) << 4 | Stufe (0-3) << 2 | 2 = belegt | 1 = hinter dem Körper ; G = Tiefe (128 = Kopfmitte, 8 je Einheit)
python3 koepfe.py buch | python3 koepfe.py zeig aus.png haar [hut] | python3 koepfe.py alles"""
import numpy as np,cv2,sys,json,os,posen,wege,tricks
from puppe import caps
V=lambda *a: np.array(a,float)
CW,CH,CX,CY=48,48,24,26; SPALTEN=16; N=6; PX=1.5
HAAR,HAUT,HUT,HUT2,BRI,GLAS,HALS,HALS2,BART,IRIS,STRAHN,DUNKEL,WEISS=range(13)
L0=V(-.5,.35,.80); L0/=np.linalg.norm(L0)
AIR=set('kick flip tuck tuck2 fall fall2 pop heel scoop star hard north south imp pirou hecht one split invert dark casper'.split())|set(tricks.GRABS); AIR|={k+'_t' for k in AIR}|{'tweak','roastbeef','seatbelt','crail','delmar','rchrist'}
def kopfachsen(p):
    frei='upv' in p; up=V(*p['upv']) if frei else V(p['bend'][0],p['bend'][1],1); up/=np.linalg.norm(up); Z=V(0,0,1); ho=up if frei and up[2]<.25 else Z
    lk=V(*p['look']); lk/=np.linalg.norm(lk); r=np.cross(lk,ho)
    if np.linalg.norm(r)<.15: ho=Z; r=np.cross(lk,ho)
    r/=np.linalg.norm(r); return lk,r,np.cross(r,lk)
def rumpfachsen(p):
    frei='upv' in p; y=np.radians(p['yaw']); lat=V(np.cos(y),np.sin(y),0); up=V(*p['upv']) if frei else V(p['bend'][0],p['bend'][1],1); up/=np.linalg.norm(up); lat=lat-up*(lat@up); lat/=np.linalg.norm(lat); fw=np.cross(up,lat)
    return fw,-lat,up                                  # vorne, rechts (wie beim Kopf: r = vorne × oben), oben
def drehungen(ax):
    M=[]; F=[]
    for a,b,t,_ in wege.FRAMES:
        p=wege.ALL[a] if a==b else wege.mix(a,b,t); q=np.stack(ax(p),1); fl=(a in AIR)*(1-t)+(b in AIR)*t>.5
        for d in range(16): c,s=np.cos(d*np.pi/8),np.sin(d*np.pi/8); M.append(np.array([[c,-s,0],[s,c,0],[0,0,1]])@q); F.append(fl)
    return np.array(M),np.array(F)
def sammeln(R,f,grad):
    """Sammelbuch: wenige Haltungen, so dass jede vorkommende höchstens `grad` Grad daneben liegt"""
    Z=[]; FL=[]
    for q in np.unique(f):
        X=R[f==q]; left=np.ones(len(X),bool); rng=np.random.default_rng(1)
        while left.any():
            i=np.nonzero(left)[0]; best=None
            for j in rng.choice(i,min(60,len(i)),replace=False):
                k=np.einsum('ij,kij->k',X[j],X[i])>1+2*np.cos(np.radians(grad))
                if best is None or k.sum()>best[0]: best=(k.sum(),i[k],j)
            left[best[1]]=False; Z.append(X[best[2]]); FL.append(q)
    Z,FL=np.array(Z),np.array(FL); idx=np.zeros(len(R),int)
    for q in np.unique(f): i=np.nonzero(f==q)[0]; zi=np.nonzero(FL==q)[0]; idx[i]=zi[np.einsum('aij,bij->ab',R[i],Z[zi]).argmax(1)]
    return Z,FL,idx
def raster(S,M,n=N,w=CW,h=CH,cx=CX,cy=CY):
    """Kugeln (Ort in Kopfachsen, Radius, Farbplatz) -> Plätze, Stufen, Tiefe, Ort je Zelle"""
    hw,hh=w*n,h*n; zb=np.full((hh,hw),-1e9,np.float32); K=np.full((hh,hw),-1,np.int32); LI=np.zeros((hh,hw),np.float32); px=PX*n
    if not S: return None
    P=np.array([x[0] for x in S])@M.T; R=np.array([x[1] for x in S]); sl=np.array([x[2] for x in S]); ver=np.array([x[3] if len(x)>3 else 0. for x in S])
    for k in range(len(R)):
        X=cx*n+P[k,0]*px; Y=cy*n+(P[k,1]*.75-P[k,2])*px; r=R[k]*px; x0,x1,y0,y1=int(max(0,X-r)),int(min(hw,X+r+1)),int(max(0,Y-r)),int(min(hh,Y+r+1))
        if x1<=x0 or y1<=y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); dx,dy=(gx-X)/r,(gy-Y)/r; q=1-dx*dx-dy*dy; nz=np.sqrt(np.clip(q,0,1)); d=P[k,1]*.8+P[k,2]*.6+nz*R[k]; sub=zb[y0:y1,x0:x1]; m=(q>0)&(d>sub)
        li=dx*L0[0]+(dy*.6+nz*.8)*L0[1]+(-dy*.8+nz*.6)*L0[2]; sub[m]=d[m]; K[y0:y1,x0:x1][m]=k; LI[y0:y1,x0:x1][m]=li[m]+ver[k]
    on=K>=0; C=lambda q: q.reshape(h,n,w,n).mean((1,3)); cov=C(on.astype(np.float32)); voll=cov>.42; pl=np.where(on,sl[K],-1); cnt=np.stack([C((pl==s).astype(np.float32)) for s in range(13)]); slot=np.where(voll,cnt.argmax(0),-1)
    li=C(np.where(on,LI,0))/np.maximum(cov,1e-6); ed=C(((cv2.dilate(zb,np.ones((5,5)))-zb>1.15)&on).astype(np.float32))>.40; stufe=np.digitize(li,[.20,.46,.80]); stufe[ed]=np.maximum(stufe[ed]-2,0)
    tief=C(np.where(on,zb,0))/np.maximum(cov,1e-6)
    # hinter dem Körper: unterhalb des Kinns und weiter weg als die Körperachse
    low=-(P@M[:,2]); ax=-M[:,2]; hint=(low>2.6)&((P[:,1]*.8+P[:,2]*.6)-low*(ax[1]*.8+ax[2]*.6)<-.6); hh_=C(np.where(on,hint[K],False).astype(np.float32))>.5*cov
    return slot,stufe,tief,hh_&voll
def zugewandt(M,grad=17):
    """Gesicht etwas zur Kamera heben (wie gemalt), je mehr es ohnehin zu ihr schaut; kopfüber unverändert"""
    if M[2,2]<.35: return M
    k=np.clip(M[1,0]*1.15+.15,0,1)*np.radians(grad); lk,r,hu=M.T; return np.stack([lk*np.cos(k)+hu*np.sin(k),r,hu*np.cos(k)-lk*np.sin(k)],1)
def kodieren(r):
    if r is None: return np.zeros((CH,CW,2),np.uint8)
    slot,st,t,h=r; on=slot>=0; return np.stack([np.where(on,slot<<4|st<<2|2|h.astype(int),0),np.where(on,np.clip(np.round(128+t*8),1,255),0)],-1).astype(np.uint8)
# ---------- Bausteine: Achsen a = vorne, b = rechts, c = oben (Kopfmitte = 0) ----------
P=V
def ring(c,ra,rb,n=30,lo=0,hi=2*np.pi): return [P(ra*np.cos(t),rb*np.sin(t),c) for t in np.linspace(lo,hi,n)]
def kette(pts,rad,slot,n=10):
    S=[]
    for (a,b),(ra,rb) in zip(zip(pts,pts[1:]),zip(rad,rad[1:])): S+=caps(np.array(a,float),np.array(b,float),ra,rb,slot,n)
    return S
def spiegel(f): return [x for s in(-1,1) for x in f(s)]
def schale(r,slot,ab=-9,bis=9,vorn=99,n=420,seed=3,dicke=1.1):
    """Haarschale: viele kleine Kugeln auf dem Schädel (Ellipsoid), Bereich c in [ab,bis], a<vorn"""
    S=[]; rl=np.random.default_rng(seed+11).uniform(-.30,.10,64)
    for i in range(n):
        u=1-2*(i+.5)/n; ph=i*2.39996; q=P(np.sqrt(1-u*u)*np.cos(ph),np.sqrt(1-u*u)*np.sin(ph),u)
        p=P(q[0]*r*1.02-.35,q[1]*r*.96,q[2]*r+.55)
        if ab<p[2]<bis and p[0]<(vorn(p) if callable(vorn) else vorn): S.append((p,dicke,slot,rl[int((np.arctan2(q[1],q[0]+.45)+np.pi)*3.4)%64] if slot==HAAR else 0.))
    return S
def straehnen(ang,start,laenge,slot,r0=1.15,r1=.5,weg=0.,flug=False,ra=3.1,rb=2.95,heb=0.,seed=0,zack=0.,n=8):
    """hängende Strähnen rund um den Kopf; ang in Grad (0 = vorne)"""
    S=[]; g=np.random.default_rng(seed)
    for i,a in enumerate(ang):
        t=np.radians(a); o=P(np.cos(t),np.sin(t),0); L=(laenge(a) if callable(laenge) else laenge)+g.uniform(-zack,zack); p0=P(-.35+ra*np.cos(t),rb*np.sin(t),start)
        h=g.uniform(-.22,.12)
        if flug: f1=g.uniform(.75,1.15); p1=p0+o*(L*.34*f1+.5)+P(-.3,0,-L*.34+heb); p2=p1+o*(L*.34*f1)+P(-.5,0,-L*.10*g.uniform(-.6,1.4)+heb)
        else: p1=p0+o*(.35+weg)+P(0,0,-L*.55); p2=p1+o*(weg*.4-.1)+P(0,0,-L*.45)
        S+=[(*x,h) for x in caps(p0,p1,r0,(r0+r1)/2+.15,slot,n)+caps(p1,p2,(r0+r1)/2+.15,r1,slot,n)]
    return S
STIRN=lambda p: 1.15+.62*(p[2]-.9)                    # Haaransatz: unter der Stirn kein Haar vorne
def kappe(slot,r=3.62,ab=.9,**k): return schale(r,slot,ab=ab,vorn=lambda p: 9 if p[2]>2.9 else STIRN(p),**k)
# ---- Frisuren: f(flug, hut) ; hut=True: Variante unter einer Mütze ----
def h_stachel(fl,hut):
    S=kappe(HAAR,ab=-1.2 if not hut else -1.2)
    if hut: return [s for s in S if s[0][2]<1.6]+straehnen(range(100,261,20),.6,2.2,HAAR,r1=.3,flug=fl)+straehnen([-62,62],1.2,2.4,HAAR,r0=.9,r1=.3)
    g=np.random.default_rng(4)
    for i in range(34):
        u=g.uniform(.15,1); ph=i*2.4; q=P(np.sqrt(1-u*u)*np.cos(ph),np.sqrt(1-u*u)*np.sin(ph),u); v=q+P(-.55,0,.1 if not fl else .5); v/=np.linalg.norm(v); b=P(-.35,0,.55)+q*3.3; S+=caps(b,b+v*(2.5 if q[0]<.4 else 1.9),1.15,.2,HAAR,7)
    S+=straehnen([-58,-36,-12,14,40,60],3.5,1.9,HAAR,r0=1.1,r1=.25,ra=2.6)
    b=P(-3.4,0,2.2); S+=[(b,.9,DUNKEL)]
    for dy,dz in((-1.3,.9),(-.4,1.9),(.7,1.5),(1.3,.2),(0,-.5)): S+=caps(b+P(-.5,0,.1),b+P(-3.0,dy*1.5,dz+(1.4 if fl else 0)),1.0,.2,HAAR,7)
    return S
def h_pferd(fl,hut):
    S=kappe(HAAR,ab=-1.0,dicke=1.0); S=[s for s in S if s[0][2]<1.6] if hut else S; S+=spiegel(lambda s: kette([P(2.3,s*2.4,1.9),P(2.1,s*3.0,-.6),P(1.7,s*3.0,-3.0)],(1.0,.8,.3),HAAR))
    b=P(-3.2,0,3.4) if not hut else P(-3.9,0,-.6); S+=[(b,1.25,STRAHN)]
    if hut: pts=[b,b+P(-2.2,0,-.6),b+P(-3.2,0,-4),b+P(-2.6,0,-7)] if not fl else [b,b+P(-2.8,0,1),b+P(-5.5,0,1.8),b+P(-8,0,1.2)]
    else: pts=[b+P(-.3,0,.6),b+P(-2.7,0,1.9),b+P(-5,0,-.8),b+P(-5.3,0,-5),b+P(-4.3,0,-8.6)] if not fl else [b+P(-.3,0,.6),b+P(-2.2,0,3.0),b+P(-4.6,0,3.6),b+P(-6.8,0,2.2),b+P(-8.6,0,2.6)]
    for o in(-.7,0,.7): S+=kette([p+P(0,o*(i>0),0) for i,p in enumerate(pts)],((1.2,1.7,1.7,1.2,.3) if len(pts)==5 else (1.2,1.5,1.2,.3)),HAAR,9)
    return S
def h_locs(fl,hut):
    S=kappe(HAAR,ab=-1.4); S=[s for s in S if s[0][2]<1.6] if hut else S; S+=straehnen(list(range(66,296,16))+[56,304],1.6,lambda a:5.6+(a%3)*.6,HAAR,r0=1.1,r1=.75,weg=.35,flug=fl,heb=.5)
    if not hut:
        for i in range(-3,4): S+=kette([P(2.2,i*.9,3.2),P(-.6,i*1.25,4.5),P(-3.2,i*1.1,3.2)],(.95,1.0,.95),HAAR,8)
    return S
def h_bob(fl,hut):
    S=kappe(HAAR,r=3.85,ab=-1.6); S=[s for s in S if s[0][2]<1.7] if hut else S; S+=straehnen(range(50,311,13),1.5,4.9,HAAR,r0=1.35,r1=1.0,weg=.25,flug=fl,heb=-.15)
    return S+(straehnen([-40,-24,-8,8,24,40],3.6,1.9,HAAR,r0=1.1,r1=.5,ra=2.75) if not hut else straehnen([-30,-10,12,32],1.5,1.1,HAAR,r0=.9,r1=.5,ra=3.3))
def h_kurz(fl,hut):
    S=kappe(HAAR,ab=-1.0,dicke=1.0); 
    if hut: return [s for s in S if s[0][2]<1.6]
    return S+straehnen([-50,-28,-6,16,38],3.7,1.2,HAAR,r0=1.1,r1=.4,ra=2.5,weg=.2)+[(P(x,y,z),1.2,HAAR) for x,y,z in((1.6,-1.2,3.9),(.6,1,4.3),(-.8,-.6,4.4),(1.9,.9,3.7))]
def h_buzz(fl,hut):
    S=[(p,.62,s) for p,_,s,*_r in kappe(HAAR,r=3.5,ab=-.8)]; return [s for s in S if s[0][2]<1.6] if hut else S
def h_glatze(fl,hut): return []
def h_iro(fl,hut):
    S=[(p,.55,s) for p,_,s,*_r in kappe(HAAR,r=3.45,ab=.2)]
    if hut: return [s for s in S if s[0][2]<1.6]
    for i,t in enumerate(np.linspace(-.55,2.5,13)):
        d=P(np.cos(t+.25),0,np.sin(t+.25)); b=P(-.35,0,.55)+d*3.2; 
        for y in(-.35,.35): S+=caps(b+P(0,y,0),b+d*(3.5+.5*(i%2))+P(-.9 if not fl else -1.6,y*.6,0),1.15,.45,HAAR if i%4 else STRAHN,8)
    return S
def h_lang(fl,hut):
    S=kappe(HAAR,r=3.75,ab=-1.6); S=[s for s in S if s[0][2]<1.7] if hut else S; S+=straehnen(range(56,305,12),1.5,lambda a:9.0 if 110<a<250 else 7.6,HAAR,r0=1.25,r1=.7,weg=.12,flug=fl,heb=.1,zack=.5,n=12)
    return S+(spiegel(lambda s: kette([P(1.2,0,4.2),P(2.6,s*1.8,2.9),P(2.3,s*3.0,0)],(1.1,1.1,.9),HAAR)) if not hut else [])
def h_afro(fl,hut):
    S=[]; g=np.random.default_rng(7); R=5.6 if not hut else 4.3
    for i in range(230):
        u=1-2*(i+.5)/230; ph=i*2.39996; q=P(np.sqrt(1-u*u)*np.cos(ph),np.sqrt(1-u*u)*np.sin(ph),u); p=P(-1.0,0,1.5)+q*(R-1.1+g.uniform(-.25,.25)); 
        if p[0]<2.0+.9*max(0,p[2]-2.2) and p[2]>-3.4 and not(hut and p[2]>1.7): S.append((p,1.35,HAAR))
    return S+([(P(-.6,0,1.5),4.3,HAAR)] if not hut else [(P(-1.3,0,-.4),3.5,HAAR)])
def h_zoepfe(fl,hut):
    S=kappe(HAAR,ab=-1.0); S=[s for s in S if s[0][2]<1.6] if hut else S+straehnen([-40,-20,0,20,40],3.6,1.5,HAAR,r0=1.05,r1=.35,ra=2.6)
    def z(s):
        b=P(-1.2,s*3.3,-.6); q=[(b,.95,STRAHN)]
        for i in range(7): p=b+(P(-.25*i,s*(.55+.12*i),-1.0*i-.5) if not fl else P(-.9*i,s*(.9+.55*i),.55*i-.05*i*i)); q.append((p,1.3-.07*i,HAAR))
        q.append((q[-1][0]+(P(0,0,-1) if not fl else P(-.7,s*.5,.1)),.75,STRAHN)); return q+[(q[-1][0]+(P(0,0,-1) if not fl else P(-.8,s*.5,0)),.8,HAAR)]
    return S+spiegel(z)
def h_dutt(fl,hut):
    S=kappe(HAAR,ab=-1.2,dicke=1.0); 
    if hut: return [s for s in S if s[0][2]<1.6]+[(P(-4.0,0,-1.2),1.8,HAAR)]
    return S+[(P(-2.2,0,4.3),1.5,STRAHN),(P(-2.6,0,5.6),2.2,HAAR),(P(-2.0,.7,6.2),1.2,HAAR),(P(-3.3,-.6,6.3),1.2,HAAR)]
def h_ohren(fl,hut):
    S=kappe(HAAR,ab=-1.2,dicke=1.0); S=[s for s in S if s[0][2]<1.6] if hut else S+straehnen([-40,-18,4,26],3.6,1.6,HAAR,r0=1.05,r1=.35,ra=2.6)+spiegel(lambda s: [(P(-.6,s*2.5,4.3),1.2,STRAHN),(P(-.7,s*3.1,5.3),2.0,HAAR),(P(-.2,s*3.4,6.0),1.0,HAAR)])
    return S+spiegel(lambda s: kette([P(1.9,s*2.8,1.4),P(1.8,s*3.1,-2.2)],(.8,.3),HAAR))
def h_vokuhila(fl,hut):
    S=kappe(HAAR,ab=-1.2); S=[s for s in S if s[0][2]<1.6] if hut else S+straehnen([-48,-24,0,24,48],3.8,1.4,HAAR,r0=1.15,r1=.4,ra=2.5,weg=.3)
    return S+straehnen(range(112,249,13),.6,5.4,HAAR,r0=1.2,r1=.45,weg=.3,flug=fl,heb=.2,zack=.5)
def h_scheitel(fl,hut):
    S=[(p,.6,s) for p,_,s,*_r in kappe(HAAR,r=3.45,ab=-.8)]
    if hut: return [s for s in S if s[0][2]<1.6]
    for i,x in enumerate(np.linspace(2.5,-2.9,9)): S+=kette([P(x,-1.9,3.2),P(x+.3,.2,4.8-.12*(x-0)**2*.3),P(x+.5,2.5,3.5),P(x+.5,3.7,1.3+(.9 if fl else 0))],(1.0,1.35,1.2,.4),HAAR if i!=1 else STRAHN,7)
    return S
def h_wellen(fl,hut):
    S=kappe(HAAR,r=3.8,ab=-1.5); S=[s for s in S if s[0][2]<1.7] if hut else S
    for i,a in enumerate(range(52,309,16)):
        t=np.radians(a); o=P(np.cos(t),np.sin(t),0); p=P(-.35,0,1.4)+o*3.1
        for k in range(7): q=p+o*(.35*np.sin(k*1.5+i)+.3+(.75*k if fl else .05*k))+P(0,0,-1.0*k*(.35 if fl else 1)); S.append((q,1.35-.07*k,HAAR if (i+k)%9 else STRAHN))
    return S+(spiegel(lambda s: kette([P(.9,s*.3,4.3),P(2.7,s*1.9,2.8),P(2.4,s*3.0,.2)],(1.2,1.2,1.0),HAAR)) if not hut else [])
def h_pilz(fl,hut):
    S=kappe(HAAR,r=3.95,ab=-.2); S=[s for s in S if s[0][2]<1.7] if hut else S; return S+[x for a in range(0,360,15) for x in straehnen([a],3.0 if not hut else 1.5,(1.7 if min(a,360-a)<60 else 3.4) if not hut else 1.5,HAAR,r0=1.25,r1=1.0,ra=2.95,rb=3.0,weg=.2)]
def h_zopf(fl,hut):
    S=kappe(HAAR,ab=-1.1); S=[s for s in S if s[0][2]<1.6] if hut else S+straehnen([-46,-24,-2,20],3.7,1.8,HAAR,r0=1.05,r1=.35,ra=2.6); b=P(-3.7,0,-.3)
    for i in range(9): S.append((b+(P(-.45-.12*i,.35*np.sin(i*2.2),-.92*i) if not fl else P(-1.15*i,.35*np.sin(i*2.2),.35*i-.05*i*i)),1.45-.07*i,HAAR))
    return S+[(S[-1][0]+(P(0,0,-1.0) if not fl else P(-1,0,0)),.8,STRAHN)]
def h_struppig(fl,hut):
    S=kappe(HAAR,r=3.7,ab=-1.3); S=[s for s in S if s[0][2]<1.7] if hut else S; g=np.random.default_rng(9)
    S+=straehnen(range(60,301,17),1.3,3.6,HAAR,r0=1.25,r1=.35,weg=.7,flug=fl,zack=.9,seed=2)
    return S+([] if hut else straehnen([-60,-40,-20,0,20,40,60],3.8,2.0,HAAR,r0=1.15,r1=.25,ra=2.5,weg=.35,zack=.5,seed=5)+[x for i in range(9) for x in caps(P(-.4,0,1)+P(*(g.normal(size=2)*1.4),3.2),P(-.4,0,1)+P(*(g.normal(size=2)*2.2),5.0),1.1,.3,HAAR,6)])
HAARE=dict(stachel=h_stachel,struppig=h_struppig,kurz=h_kurz,scheitel=h_scheitel,buzz=h_buzz,iro=h_iro,vokuhila=h_vokuhila,pilz=h_pilz,afro=h_afro,locs=h_locs,bob=h_bob,wellen=h_wellen,lang=h_lang,pferd=h_pferd,zopf=h_zopf,zoepfe=h_zoepfe,dutt=h_dutt,ohren=h_ohren)
# ---- Kopfbedeckungen (zudeckend: Haare nehmen die Mützen-Variante) ----
def dom(slot,r=3.8,ab=1.0,n=460,dicke=1.1,hoch=1.): return [(p*P(1,1,1)+P(0,0,(p[2]-ab)*(hoch-1)),q,s) for p,q,s,*_r in schale(r,slot,ab=ab,n=n,dicke=dicke)]+[(P(-.35,0,1.2+(hoch-1)*1.4),r-.75,slot)]
def schirm(slot,sg,laenge=3.4,c=1.15): return [x for b in np.linspace(-2.7,2.7,10) for x in caps(P(sg*3.2-.3,b,c),P(sg*(3.3+laenge*(1-.10*abs(b)**1.55))-.3,b*.92,c-.45),.7,.6,slot,9)]
def m_cap(fl): return dom(HUT)+schirm(HUT2,1)+[(P(-.3,0,4.9),.6,HUT2)]
def m_caph(fl): return dom(HUT)+schirm(HUT2,-1,c=.9)+[(P(-.3,0,4.9),.6,HUT2)]
def m_trucker(fl): return [(p,r,HUT2 if p[0]>.6 else HUT) for p,r,_ in dom(HUT,r=4.05,hoch=1.15)]+schirm(HUT,1,3.8)
def m_beanie(fl): return dom(HUT,r=4.0,ab=1.9,hoch=1.15)+[(p,1.0,HUT2) for c in(.9,1.8) for p in ring(c,4.0-.35,3.85)]
def m_pudel(fl): return m_beanie(fl)+[(P(-.4,0,6.3),1.75,HUT2)]
def m_bucket(fl): return dom(HUT,r=3.9,ab=1.3)+[(p,.75,HUT) for k in range(5) for p in ring(1.3-.5*k,3.7+.55*k,3.6+.55*k,40)]+[(p,.5,HUT2) for p in ring(1.9,4.15,4.0,36)]
def m_helm(fl): return dom(HUT,r=4.25,ab=.3,hoch=1.05)+[(p,.6,HUT2) for p in ring(.3,4.35,4.2,40)]+spiegel(lambda s: kette([P(.3,s*3.9,.2),P(1.2,s*2.9,-2.9)],(.45,.4),DUNKEL))+[(P(1.5*np.cos(t)-.3,s*(1.4),1.0+4.35*np.sin(t)) ,.42,DUNKEL) for s in(-1,1) for t in np.linspace(.9,1.9,6)]
def m_stirnband(fl): return [(p,.95,HUT) for p in ring(1.75,3.75,3.6,36)]
def m_bandana(fl): return dom(HUT,r=3.85,ab=1.2,dicke=.8)+[(P(1.2*np.cos(t)-.3+(1.9*np.cos(t)),3.0*np.sin(t),2.6+(i%2)*.9),.5,HUT2) for i,t in enumerate(np.linspace(0,6.28,14))]+spiegel(lambda s: kette([P(-3.9,0,.8),P(-5.4,s*.9,-.4 if not fl else 1.6),P(-6.4,s*1.3,-2.4 if not fl else 2.4)],(.9,.8,.3),HUT))
def m_kapuze(fl): return [(p,r,HUT) for p,r,_,*_r in schale(4.7,HUT,ab=-3.6,vorn=lambda p: 1.7+.25*p[2],n=520,dicke=.9)]+[(P(-3.4,0,4.0),1.9,HUT),(P(-4.6,0,3.6),1.1,HUT)]+[(P(1.6+.12*np.cos(t),3.9*np.sin(t),.4+4.3*np.cos(t)),.75,HUT2) for t in np.linspace(-2.35,2.35,30)]
def m_krone(fl): return [(p,.8,HUT) for c in(2.5,3.3,4.0) for p in ring(c,3.9,3.75,40)]+[x for t in np.linspace(0,6.28,8)[:-1] for x in caps(P(3.9*np.cos(t)-.1,3.75*np.sin(t),4.4),P(4.3*np.cos(t)-.1,4.1*np.sin(t),7.2),.95,.35,HUT,6)+[(P(4.3*np.cos(t)-.1,4.1*np.sin(t),7.4),.65,HUT2)]]
def m_hase(fl): return [(p,.55,HUT) for p in [P(-.6,3.9*np.cos(t),.7+3.9*np.sin(t)) for t in np.linspace(0,np.pi,24)]]+spiegel(lambda s: kette([P(-.5,s*1.6,4.4),P(-.8,s*2.3,7.6),P(-1.3-(1.4 if fl else 0),s*2.9,10.8)],(1.0,1.45,.7),HUT)+kette([P(.3,s*1.75,5.6),P(-.1,s*2.35,8.4)],(.55,.75),HUT2))
def m_katze(fl): return [(p,.5,HUT) for p in [P(-.4,3.8*np.cos(t),.7+3.8*np.sin(t)) for t in np.linspace(0,np.pi,24)]]+spiegel(lambda s: caps(P(.3,s*2.9,4.0),P(.1,s*4.2,7.8),2.1,.3,HUT,10)+caps(P(1.5,s*3.0,4.3),P(1.0,s*3.9,6.8),1.15,.25,HUT2,7))
def m_hoerner(fl): return spiegel(lambda s: kette([P(1.4,s*2.6,3.4),P(1.8,s*4.6,5.0),P(1.5,s*4.5,8.6)],(1.4,1.1,.25),HUT))
def m_schein(fl): return [(p,.6,HUT) for p in ring(7.2,2.9,2.8,34)]
def m_cowboy(fl): return [(p,.7,HUT) for k in range(8) for p in [P((3.2+.55*k)*np.cos(t)-.3,(3.1+.5*k)*np.sin(t),1.6+.045*k*k*abs(np.sin(t))**3) for t in np.linspace(0,6.28,46)]]+[(P(-.3+x,y,2.0+z),1.5,HUT) for z in(0,1.2,2.4,3.3) for x in(-1.7,0,1.7) for y in(-1.5,1.5)]+[(p,.5,HUT2) for p in ring(2.4,3.5,3.3,34)]
def m_zylinder(fl): return [(p,.6,HUT) for k in range(4) for p in ring(1.9,3.3+.6*k,3.2+.6*k,42)]+[(p,.9,HUT) for c in np.arange(2.4,7.8,.8) for p in ring(c,2.6+.03*c,2.5+.03*c,28)]+[(P(-.2,0,7.4),2.4,HUT)]+[(p,.95,HUT2) for p in ring(2.9,2.85,2.75,30)]
def m_wikinger(fl): return dom(HUT,r=3.95,ab=1.1)+[(p,.65,HUT2) for p in ring(1.2,4.1,3.95,36)]+spiegel(lambda s: kette([P(-.3,s*3.9,2.2),P(-.1,s*6.2,3.0),P(.1,s*7.3,6.2)],(1.2,1.0,.25),WEISS))
def m_party(fl): return [x for t in np.linspace(0,6.28,16) for x in caps(P(2.7*np.cos(t)+.3,2.7*np.sin(t),4.3),P(.1,0,10.4),.65,.35,HUT if int(t*2.55)%2 else HUT2,8)]+[(P(.1,0,10.8),1.2,WEISS)]
def m_kopfh(fl): return [(p,.62,HUT) for p in [P(-.3,4.1*np.cos(t),.6+4.2*np.sin(t)) for t in np.linspace(-.05,np.pi+.05,26)]]+spiegel(lambda s: [(P(-.3,s*3.9,-.2),1.6,HUT),(P(-.3,s*4.6,-.2),1.1,HUT2)])
HUETE=dict(cap=(m_cap,1),caph=(m_caph,1),trucker=(m_trucker,1),beanie=(m_beanie,1),pudel=(m_pudel,1),bucket=(m_bucket,1),helm=(m_helm,1),kapuze=(m_kapuze,1),bandana=(m_bandana,1),stirnband=(m_stirnband,0),kopfhoerer=(m_kopfh,0),cowboy=(m_cowboy,1),zylinder=(m_zylinder,1),wikinger=(m_wikinger,1),party=(m_party,0),krone=(m_krone,0),hase=(m_hase,0),katze=(m_katze,0),hoerner=(m_hoerner,0),schein=(m_schein,0))
# ---- Brillen und Masken ----
def buegel(slot): return spiegel(lambda s: caps(P(3.0,s*2.5,.25),P(-.3,s*3.55,.35),.35,.35,slot,10))
def g_brille(fl): return buegel(BRI)+spiegel(lambda s: [(P(3.55+.1*np.cos(t),s*1.35+1.05*np.cos(t)*s,.1+1.0*np.sin(t)),.34,BRI) for t in np.linspace(0,6.28,16)])+[(P(3.75,0,.3),.35,BRI)]
def g_sonne(fl): return buegel(BRI)+spiegel(lambda s: [(P(3.5-.25*abs(y),s*(1.4+y),.15+z),.62,GLAS) for y in(-.7,0,.7) for z in(-.35,.35)])+[(P(3.8,0,.45),.4,BRI)]
def g_schmal(fl): return buegel(BRI)+[(P(3.75-.14*y*y,y,.25),.72,GLAS) for y in np.linspace(-2.5,2.5,15)]
def g_herz(fl): return buegel(BRI)+spiegel(lambda s: [(P(3.6,s*1.45-.55,.55),.72,GLAS),(P(3.6,s*1.45+.55,.55),.72,GLAS),(P(3.65,s*1.45,-.2),.75,GLAS),(P(3.6,s*1.45,-.75),.4,GLAS)])
def g_ski(fl,c=2.55): return [(p,.62,BRI) for p in ring(c-.1,4.0,3.85,36)]+[(P(2.9+.95*np.cos(b),3.0*np.sin(b),c),1.3,GLAS) for b in np.linspace(-1.2,1.2,15)]+[(P(2.75+.9*np.cos(b),3.1*np.sin(b),c+s*1.15),.5,BRI) for s in(-1,1) for b in np.linspace(-1.2,1.2,15)]
def g_skiauf(fl): return g_ski(fl,.25)
def g_klappe(fl): return [(P(3.55,1.35,.1),1.0,BRI),(P(3.65,1.35,-.3),.8,BRI)]+[(P(3.55*np.cos(t)-.1,3.4*np.sin(t),1.0-.9*np.sin(t)*.9),.32,BRI) for t in np.linspace(0,6.28,40)]
def g_maske(fl): return [(P(-.1+3.5*np.cos(t),3.05*np.sin(t),c),.8,BRI) for c in(-1.3,-2.2,-3.0) for t in np.linspace(-1.15,1.15,16)]+[(P(2.9,0,-2.0),1.5,BRI)]+spiegel(lambda s: caps(P(1.4,s*2.9,-1.1),P(-.2,s*3.4,.1),.3,.3,WEISS,7))
def g_bandit(fl): return [(P(-.2+3.55*np.cos(t),3.2*np.sin(t),c),.8,BRI) for c in(-1.0,-1.9,-2.8) for t in np.linspace(-1.9,1.9,24)]+[(P(3.0-.35*k,0,-3.2-.75*k),1.25-.2*k,BRI) for k in range(4)]+[(P(3.45*np.cos(t),3.1*np.sin(t),-1.9),.45,GLAS) for t in np.linspace(-1,1,7)]
def g_cyber(fl): return [(P(3.3*np.cos(t)+.25,3.35*np.sin(t),.25+z),.55,GLAS) for z in(-.35,.35) for t in np.linspace(-1.3,1.3,22)]+spiegel(lambda s: [(P(-.1,s*3.6,.25),1.0,BRI)]+caps(P(1.2,s*3.3,.3),P(-.1,s*3.6,.3),.6,.6,BRI,5))
BRILLEN=dict(brille=g_brille,sonne=g_sonne,schmal=g_schmal,herz=g_herz,ski=g_ski,skiauf=g_skiauf,cyber=g_cyber,klappe=g_klappe,maske=g_maske,bandit=g_bandit)
# ---- Bärte ----
def b_stoppel(fl): return [(P(-.25+3.05*np.cos(t),2.75*np.sin(t),c),.55,BART) for c in(-1.9,-2.7,-3.3) for t in np.linspace(-1.5,1.5,22)]
def b_schnurr(fl): return spiegel(lambda s: kette([P(3.65,0,-1.15),P(3.35,s*1.3,-1.3),P(2.9,s*1.9,-.9)],(.6,.6,.3),BART,6))
def b_kinn(fl): return [(P(3.0,0,-3.0),.95,BART),(P(2.9,0,-3.9),.7,BART),(P(3.1,.5,-2.8),.6,BART),(P(3.1,-.5,-2.8),.6,BART)]+b_schnurr(fl)
def b_voll(fl): return [(P(-.2+2.85*np.cos(t),2.75*np.sin(t),c),1.0,BART) for c in(-1.4,-2.2,-3.0) for t in np.linspace(-1.7,1.7,22) if c<-1.5 or abs(t)>.55]+[(P(1.7,0,-3.3),1.9,BART)]+spiegel(lambda s: caps(P(3.3,0,-1.25),P(2.9,s*1.5,-1.45),.65,.6,BART,6))
def b_lang(fl): return b_voll(fl)+[(P(2.0-.1*k+(.5*k if fl else 0),0,-3.6-.9*k*(1 if not fl else .5)),2.1-.3*k,BART) for k in range(6)]
def b_kotelett(fl): return spiegel(lambda s: kette([P(.9,s*3.1,.6),P(1.2,s*3.0,-1.4),P(1.9,s*2.4,-2.4)],(.7,.9,.8),BART,8))
BAERTE=dict(stoppel=b_stoppel,schnurr=b_schnurr,kinn=b_kinn,voll=b_voll,lang=b_lang,kotelett=b_kotelett)
# ---- Hals ----
def n_kopfh(fl): return [(P(-.5+2.9*np.cos(t),3.1*np.sin(t),-4.7-.25*np.cos(t)),.75,HALS) for t in np.linspace(.75,6.28-.75,26)]+spiegel(lambda s: [(P(1.9,s*2.3,-5.0),1.35,HALS),(P(2.7,s*2.5,-5.0),.95,HALS2)])
def n_kette(fl): return [(P(-.3+(2.6+.6*np.cos(t))*np.cos(t),2.7*np.sin(t),-4.9-1.1*max(0,np.cos(t))),.42,HALS) for t in np.linspace(0,6.28,36)]+[(P(3.0,0,-6.6),.8,HALS2)]
def n_schal(fl): return [(P(-.3+2.7*np.cos(t),2.75*np.sin(t),c),1.15,HALS if int(t*3.2)%3 else HALS2) for c in(-4.1,-5.0) for t in np.linspace(0,6.28,26)]+kette([P(-2.4,-1.6,-4.6),P(-4.0,-2.2,-6.8 if not fl else -3.6),P(-4.4,-2.3,-9.6 if not fl else -2.4)] if not fl else [P(-2.4,-1.6,-4.4),P(-5.2,-2.0,-3.4),P(-8.4,-2.2,-2.6)],(1.1,1.2,1.0),HALS,9)
def n_tuch(fl): return [(P(-.3+2.5*np.cos(t),2.6*np.sin(t),-4.5-.9*max(0,np.cos(t))),.95,HALS) for t in np.linspace(0,6.28,26)]+[(P(2.4,0,-5.4),1.2,HALS),(P(2.5,0,-6.4),.8,HALS)]
def n_kragen(fl): return [(P(-.3+2.75*np.cos(t),2.85*np.sin(t),c),.85,HALS) for c in(-3.4,-4.2,-5.0) for t in np.linspace(.25,6.03,30)]+[(P(-.3+2.75*np.cos(t),2.85*np.sin(t),-3.0),.45,HALS2) for t in np.linspace(.25,6.03,30)]
def n_kapuze(fl): return [(P(-1.6+2.6*np.cos(t),3.0*np.sin(t),c),1.2,HALS) for c in(-4.0,-5.0) for t in np.linspace(1.3,4.98,18)]+[(P(-3.9,0,-4.6),1.9,HALS),(P(-4.2,0,-5.8),1.3,HALS)]
HAELSE=dict(kopfhoerer=n_kopfh,kette=n_kette,tuch=n_tuch,schal=n_schal,kragen=n_kragen,kapuze=n_kapuze)
# ---- Rücken (Rumpfachsen: a = vorne, b = rechts, c = oben; 0 = Brustmitte) ----
RUE,RUE2=HALS,HALS2
def r_rucksack(fl): return [(P(-4.3-.5*(1-abs(c)/5),b,c-.5),1.7,RUE) for c in np.linspace(-4,2.6,6) for b in np.linspace(-1.9,1.9,5)]+[(P(-6.1,b,c),.9,RUE2) for c in(-3.6,-2.4) for b in np.linspace(-1.5,1.5,5)]+[(P(-4.6,b,3.3),.8,RUE2) for b in(-.6,0,.6)]+spiegel(lambda s: kette([P(-3.4,s*2.2,3.6),P(.3,s*2.5,3.9),P(2.9,s*2.3,1.2),P(1.6,s*3.0,-2.6),P(-2.6,s*2.6,-3.6)],(.6,.6,.6,.55,.5),RUE2,9))
def r_umhang(fl):
    S=[]
    for b in np.linspace(-1,1,13):
        pts=[P(-2.0,b*3.6,3.6),P(-3.6,b*4.2,.5),P(-4.8,b*4.9,-3.5),P(-5.4,b*5.4,-8.0)] if not fl else [P(-2.0,b*3.6,3.6),P(-4.6,b*4.2,2.0),P(-8.0,b*4.9,1.6+.6*np.cos(b*5)),P(-11.6,b*5.3,2.6+1.0*np.cos(b*5))]
        S+=[(*x,-.18 if int(abs(b)*6.5)%2 else .06) for x in kette(pts,(.8,.85,.9,.8),RUE,9)]+[(pts[-1],.75,RUE2)]
    return S+[(P(-.3+2.6*np.cos(t),3.2*np.sin(t),4.0),.7,RUE) for t in np.linspace(0,6.28,26)]+[(P(2.5,0,3.7),.8,RUE2)]
def r_fluegel(fl):
    def f(s):
        S=[]; h=1.0 if fl else -.2
        for i in range(7): S+=kette([P(-3.2,s*1.3,1.6-.25*i),P(-4.6,s*(4.6+.1*i),3.8+h*2.2-.9*i),P(-5.0,s*(8.6-.55*i),3.2+h*4.2-1.9*i)],(1.0,1.0,.45),RUE if i%3 else RUE2,8)
        return S
    return spiegel(f)
def r_fleder(fl):
    def f(s):
        S=[]; h=1.0 if fl else 0.
        for i,(y,z) in enumerate(((9.4,6.0),(8.8,2.2),(7.0,-1.0),(4.6,-2.6))): S+=kette([P(-3.2,s*1.2,1.5),P(-4.4,s*4.6,4.6+h*1.4),P(-5.0,s*y,z+h*2.6)],(.7,.6,.35),RUE2,10)
        for u in np.linspace(0,1,9):
            for v in np.linspace(.15,.95,7): p=P(-4.3,s*(1.6+v*(3.2+3.9*(1-.45*u))),1.0+v*3.2*(1-u)-u*2.6*v+h*2.0*v); S.append((p,.75,RUE))
        return S
    return spiegel(f)
def r_jetpack(fl): return spiegel(lambda s: [(P(-4.6,s*1.7,c),1.5,RUE) for c in np.linspace(-3.4,2.6,8)]+[(P(-4.6,s*1.7,3.7),1.0,RUE2),(P(-4.6,s*1.7,-4.6),1.15,DUNKEL)]+([(P(-4.6,s*1.7,-5.8-.8*i),1.2-.22*i,WEISS if i<1 else RUE2) for i in range(5)] if fl else []))+[(P(-4.0,0,c),.8,RUE2) for c in(-1.5,1.2)]
def r_gitarre(fl): return [(P(-4.4,-1.6+x,-3.0+z),1.5,RUE) for x,z in((-.9,-1.2),(.9,-1.2),(-.9,.6),(.9,.6),(0,-.3),(-.5,2.0),(.7,2.0))]+[(P(-5.6,-1.4,-2.8),1.0,DUNKEL)]+caps(P(-4.9,-1.1,-.2),P(-4.6,2.4,8.4),.75,.65,RUE2,14)+[(P(-4.6,2.8,9.2),.95,DUNKEL)]+[(P(2.6*np.cos(t)-.3,3.1*np.sin(t),.6-3.0*np.sin(t)),.5,DUNKEL) for t in np.linspace(-1.9,1.9,22)]
RUECKEN=dict(rucksack=r_rucksack,umhang=r_umhang,fluegel=r_fluegel,fleder=r_fleder,jetpack=r_jetpack,gitarre=r_gitarre)
# ---- Gesicht ----
def gesicht(w):
    S=[(P(0,0,0),3.35,HAUT),(P(1.15,0,-1.2),2.8 if not w else 2.55,HAUT),(P(3.75,0,-.55),.5,HAUT)]+spiegel(lambda s: [(P(-.35,s*3.3,-.35),.85,HAUT),(P(1.15,s*(1.45 if not w else 1.15),-2.35),1.45 if not w else 1.3,HAUT)])+[(P(2.0,0,-2.45),1.5,HAUT)]
    return S+[(*x,-.45) for x in caps(P(-.7,0,-2.4),P(-1.1,0,-4.0),1.7 if not w else 1.45,1.6 if not w else 1.35,HAUT,8)]
AUSDRUCK=('normal','grinsen','cool','muede','staunen')
def gesichtszuege(r,M,w,aus,fl):
    """Augen, Brauen, Mund punktgenau setzen"""
    slot,st,t,h=r; cam=V(0,.8,.6)
    # Gesicht hell und ruhig, nur Hals und Kanten dunkler (sonst wirkt der Schatten wie ein Bart)
    q=slot==HAUT; ho=np.arange(CH)[:,None]; kinn=CY+((M@V(1.6,0,-3.9))[1]*.75-(M@V(1.6,0,-3.9))[2])*PX; st[q]=np.where(st[q]>=1,2,1); st[q&(ho>kinn)]=np.minimum(st[q&(ho>kinn)],1)
    def zelle(p): q=M@p; return int(np.floor(CX+q[0]*PX)),int(np.floor(CY+(q[1]*.75-q[2])*PX)),q
    vor=(M[:,0]@cam)
    for s in(-1,1):
        n=V(.93,s*.36,.05); 
        if (M@n)@cam<.18: continue
        x,y,q=zelle(P(3.3,s*1.42,.05)); z=(q@cam)+.6
        def setz(xx,yy,sl,stf):
            if 0<=xx<CW and 0<=yy<CH and slot[yy,xx]==HAUT: slot[yy,xx]=sl; st[yy,xx]=stf; t[yy,xx]=max(t[yy,xx],z)
        if aus=='muede' : setz(x,y+1,DUNKEL,0)
        elif aus=='staunen': setz(x,y-1,WEISS,2); setz(x,y,DUNKEL,0); setz(x,y+1,IRIS,2)
        else: setz(x,y,DUNKEL,0); setz(x,y+1,IRIS,2)
        rechts=(M@V(0,s*1.,0))[0]; a=1 if rechts>0 else -1
        if w and aus!='muede': setz(x+a,y-1 if aus=='cool' else y,DUNKEL,1)
        if aus=='cool': setz(x,y-1,HAAR,0); setz(x+a,y-2,HAAR,0)
        elif aus!='staunen' and not w: setz(x,y-2,HAAR,0); setz(x+a,y-2,HAAR,0)
        elif w: setz(x,y-2,HAAR,1)
    if vor>.15:
        x,y,q=zelle(P(3.45,0,-1.95)); B=dict(normal=((0,0),),grinsen=((-1,-1),(0,0),(1,-1)),cool=((0,0),(1,0)),muede=((0,0),),staunen=((0,0),(0,1)))[aus]
        for dx,dy in B:
            xx,yy=x+dx,y+dy
            if 0<=xx<CW and 0<=yy<CH and slot[yy,xx]==HAUT: st[yy,xx]=0
    return r
def teil(art,name):
    """-> Funktion(flug) -> Kugeln"""
    if art=='haar': return lambda f: HAARE[name](f,False)
    if art=='haarhut': return lambda f: HAARE[name](f,True)
    return dict(hut=lambda f: HUETE[name][0](f),brille=lambda f: BRILLEN[name](f),bart=lambda f: BAERTE[name](f),hals=lambda f: HAELSE[name](f),ruecken=lambda f: RUECKEN[name](f))[art]
def bogen(art,name,M,FL):
    Z=[]
    for m,f in zip(M,FL):
        m=zugewandt(m) if art!='ruecken' else m
        if art=='gesicht': g,a=name.split('_'); r=gesichtszuege(raster(gesicht(g=='w'),m),m,g=='w',a,f)
        else: r=raster(teil(art,name)(bool(f)),m)
        Z.append(kodieren(r))
    while len(Z)%SPALTEN: Z.append(np.zeros((CH,CW,2),np.uint8))
    return np.vstack([np.hstack(Z[i:i+SPALTEN]) for i in range(0,len(Z),SPALTEN)])
def zusammen(teile,R,bg=(70,130,60)):
    """Teile nach Tiefe übereinander (wie im Spiel) -> Bild; R: Farbplatz -> 4 Farben (BGR)"""
    T=np.stack(teile); d=np.where(T[...,0]&2,T[...,1],0); i=d.argmax(0); v=np.take_along_axis(T[...,0],i[None],0)[0]; on=(v&2)>0; h,w=v.shape; im=np.zeros((h,w,3),np.uint8); im[:]=bg
    k=np.zeros_like(on)
    for a,b in((0,1),(0,-1),(1,0),(-1,0)): k|=np.roll(on,(a,b),(0,1))
    im[k&~on]=(0x21,0x10,0x14); im[on]=np.array(R,np.uint8)[v[on]>>4,(v[on]>>2)&3]; return im
TEILE=[('gesicht',f'{g}_{a}') for g in 'mw' for a in AUSDRUCK]+[('haar',k) for k in HAARE]+[('haarhut',k) for k in HAARE]+[('hut',k) for k in HUETE]+[('brille',k) for k in BRILLEN]+[('bart',k) for k in BAERTE]+[('hals',k) for k in HAELSE]+[('ruecken',k) for k in RUECKEN]
def _backen(t):
    B=np.load('kopfbuch.npz'); r=t[0]=='ruecken'; b=bogen(*t,B['RM' if r else 'M'],B['RF' if r else 'F']); np.save(f'teile/{t[0]}_{t[1]}.npy',b); return '_'.join(t)
if __name__=='__main__':
    c=sys.argv[1]
    if c=='buch':
        R,f=drehungen(kopfachsen); Z,FL,i=sammeln(R,f,13); print('Kopfhaltungen',len(Z)); R2,f2=drehungen(rumpfachsen); Z2,F2,i2=sammeln(R2,f2,17); print('Rumpfhaltungen',len(Z2))
        np.savez('kopfbuch.npz',M=Z,F=FL,i=i.reshape(-1,16),RM=Z2,RF=F2,ri=i2.reshape(-1,16))
    elif c=='alles':
        from multiprocessing import Pool
        os.makedirs('teile',exist_ok=True); w=[t for t in TEILE if len(sys.argv)<3 or t[0] in sys.argv[2:] or t[1] in sys.argv[2:]]
        with Pool(2) as p:
            for n in p.imap_unordered(_backen,w): print(n,end=' ',flush=True)
    elif c=='zeig':
        from anzeige import ramp
        art=sys.argv[3]; hut=sys.argv[4] if len(sys.argv)>4 and sys.argv[4]!='-' else None
        FARB={HAAR:'#8a4a24',HAUT:'#eba982',HUT:'#bb2026',HUT2:'#f2c02e',BRI:'#26283a',GLAS:'#43e0ea',HALS:'#3b3f58',HALS2:'#c9cede',BART:'#7a3f1e',IRIS:'#3aa0ff',STRAHN:'#f2f1ee',DUNKEL:'#1a1626',WEISS:'#f2f1ee'}; RR=[ramp(FARB[k]) for k in range(13)]
        def dreh(az,neig):
            a=np.radians(neig); lk=V(np.cos(a),0,np.sin(a)); r=np.cross(lk,V(0,0,1)); r/=np.linalg.norm(r); hu=np.cross(r,lk); c,s=np.cos(az),np.sin(az); return np.array([[c,-s,0],[s,c,0],[0,0,1]])@np.stack([lk,r,hu],1)
        MM=[(dreh(k*np.pi/8,-5),0) for k in((0,2,4,6,9,12) if len(sys.argv)<6 else (1,3,4,5,10))]+[(dreh(3*np.pi/8,-28),1),(dreh(7*np.pi/8,-28),1)]; names={'haar':HAARE,'hut':HUETE,'brille':BRILLEN,'bart':BAERTE,'hals':HAELSE,'ruecken':RUECKEN,'gesicht':[f'{g}_{a}' for g in 'mw' for a in AUSDRUCK]}[art]; rows=[]
        for n in names:
            r=[]
            for m,f in MM:
                t=[]; m=zugewandt(m)
                if art=='gesicht': t=[kodieren(gesichtszuege(raster(gesicht(n[0]=='w'),m),m,n[0]=='w',n[2:],f)),kodieren(raster(HAARE['bob' if n[0]=='w' else 'kurz'](f,False),m))]
                else:
                    t=[kodieren(gesichtszuege(raster(gesicht(False),m),m,False,'normal',f))]
                    h=HAARE[n](bool(f),bool(hut)) if art=='haar' else HAARE['struppig'](bool(f),art=='hut' and HUETE[n][1]==1); t.append(kodieren(raster(h,m)))
                    if art!='haar': t.append(kodieren(raster(teil(art,n)(bool(f)),m)))
                    elif hut: t.append(kodieren(raster(HUETE[hut][0](bool(f)),m)))
                r.append(zusammen(t,RR))
            r=np.hstack(r); cv2.putText(r,n,(1,9),0,.3,(255,255,255),1); rows.append(r)
        h=(len(rows)+1)//2; rows+=[np.zeros_like(rows[0])]*(2*h-len(rows)); im=np.hstack([np.vstack(rows[:h]),np.vstack(rows[h:])]); cv2.imwrite(sys.argv[2],cv2.resize(im,None,fx=int(sys.argv[5]) if len(sys.argv)>5 else 2,fy=int(sys.argv[5]) if len(sys.argv)>5 else 2,interpolation=0)); print(im.shape)
