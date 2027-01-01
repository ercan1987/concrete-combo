"""Spiel-Darstellung nachgestellt: Körperdaten + Kleidung -> Bild (zum Prüfen ohne Godot)"""
import numpy as np,cv2,sys,koerper as KO,posen,wege,figuren as F,test4 as T,skater as S
KON=F.hx('#141021')
def ramp(h,hell=1.3,dunkel=.42):
    c=np.array(F.hx(h),float)[::-1]/255; import colorsys
    hh,s,v=colorsys.rgb_to_hsv(*c); o=[]
    for k,(dv,ds,dh) in enumerate(((dunkel,1.1,.6),(.68,1.06,.3),(1.,1.,0),(hell,.82,-.25))):
        z=.69 if dh>0 else .14; d=((z-hh+.5)%1-.5)*min(.22,abs(dh)*.2); o.append(tuple(int(255*x) for x in colorsys.hsv_to_rgb((hh+d)%1,min(1,s*ds),min(1,v*dv+(.02 if dh>0 else .03))))[::-1])
    return o
def kleid(**k):
    """einfaches Testkleid: (Glied,t,φ)->(Farbname, Rand sichtbar)"""
    return k
def bild(v,slot,R,brd=None,d=0,s=1.,bg=(70,130,60)):
    """slot(o,t,ph)->(Farbindex, Stoff?) ; R: Liste von Rampen"""
    o,t=v>>12,(v>>8)&15; ph,sh,rd,fb,fh=(v>>5)&7,(v>>3)&3,(v>>2)&1,(v>>1)&1,v&1; on=o>0; c,st=slot(o,t,ph); on=on&((rd==0)|st); im=np.zeros((*v.shape,3),np.uint8); im[:]=bg
    P=np.array([R[i] for i in range(len(R))],np.uint8)
    def lage(m):
        k=np.zeros_like(m); 
        for a,b in((0,1),(0,-1),(1,0),(-1,0)): k|=np.roll(m,(a,b),(0,1))
        return k&~on
    hi=on&(fb==0); ob=lage(on&(fb==1)); un=lage(on)&~ob; im[un]=KON; im[hi]=P[c,sh][hi]
    if brd is not None: T.board(im,(*(np.array(brd[:3])*s),*brd[3:]),d*np.pi/8,KO.AX,KO.AY)
    vo=on&(fb==1); im[ob]=KON; im[vo]=P[c,sh][vo]; return im
FARB=['#eba982','#bb2026','#303c7c','#f2f1ee','#eaa62c','#33344f','#168a8c']; RR=[ramp(x) for x in FARB]
def hoodie(o,t,ph):
    c=np.zeros_like(o); c[np.isin(o,(7,8,9,11,12))]=1; c[np.isin(o,(1,2,4,5))]=2; c[(o==15)&(t<8)]=3; c[(o==15)&(t>=8)]=2; sch=np.isin(o,(3,6)); c[sch]=3; c[sch&(t==1)]=4; c[sch&(t==2)]=4; c[sch&(t==3)]=5; c[sch&(t==4)]=2; return c,np.ones(o.shape,bool)
def top(o,t,ph):
    c=np.zeros_like(o); c[o==7]=6; c[(o==7)&(t<5)]=0; c[np.isin(o,(1,4))]=5; c[np.isin(o,(2,5))&(t<2)]=5; c[np.isin(o,(2,5))&(t>11)]=3; c[(o==15)&(t<8)]=5; c[(o==15)&(t>=8)]=5; sch=np.isin(o,(3,6)); c[sch]=4; c[sch&(t==2)]=3; c[np.isin(o,(9,12))&(t>11)&(t<15)]=1
    st=np.isin(o,(1,4))|((np.isin(o,(2,5)))&(t<2)); return c,st
def ringel(o,t,ph):
    c,st=hoodie(o,t,ph); k=np.isin(o,(7,8,9,11,12)); c[k&((t//2)%2==0)]=3; c[np.isin(o,(1,4))&(ph==2)]=4; c[np.isin(o,(2,5))&(ph==2)]=4; c[(o==7)&(ph==0)&(t>7)&(t<13)]=4; return c,st
if __name__=='__main__':
    f=sys.argv[1][0]; rows=[]
    for a in sys.argv[3:]:
        k,ds=a.split(':'); src=wege.QUELLE[k]; brd=posen.full(wege.ALL[k],posen.DECK.get(k))['brd']; sl=S.STATUR[f]['s']; r=[]
        for i,d in enumerate(ds.split(',')): v,_=KO.einzel(f,k,k,0.,src,int(d)); r+=[bild(v,s,RR,brd,int(d),sl) for s in(((hoodie,top,ringel)[i%3] if len(sys.argv[1])<2 else top),)]
        rows.append(np.hstack(r))
    im=np.vstack([r[30:] for r in rows]); cv2.imwrite(sys.argv[2],cv2.resize(im,None,fx=2,fy=2,interpolation=0)); print(im.shape)
