"""einzelne Bilder rechnen und mit Board zeigen: python3 test4.py 'method:0,2,5' 'tuck>method@.5:0,4'"""
import sys,numpy as np,cv2,posen,wege,tricks,zwischen as z,sprites as sp
from bauen import W,H,AX,AY
PAL=[['#12306e','#1758a8','#1f86d8','#5cb6f2'],['#8a4a3a','#c47a58','#eba982','#eba982'],['#5e1020','#8e1722','#bb2026','#db4038'],['#161c40','#222b5c','#303c7c','#46569c'],['#7c7f98','#bcbfd0','#f2f1ee','#f2f1ee'],['#a8641c','#eaa62c','#eaa62c','#eaa62c'],['#141021','#33344f','#747a9c','#747a9c'],['#7c7f98','#bcbfd0','#f2f1ee','#f2f1ee']]
bgr=lambda h:(int(h[5:7],16),int(h[3:5],16),int(h[1:3],16))
def color(v,bg=(200,200,200)):
    o=np.zeros((*v.shape,3),np.uint8); o[:]=bg
    for m in range(8):
        for j in range(4): o[v==m*4+j]=bgr(PAL[m][j])
    o[v==99]=bgr('#141021'); return o
def board(im,brd,hd,AX=AX,AY=AY,after=False):
    """einfaches Board wie im Spiel"""
    def P(q): p=tricks.on(brd,*q); wx=p[0]*np.cos(hd)-p[1]*np.sin(hd); wy=p[0]*np.sin(hd)+p[1]*np.cos(hd); return (int(round(AX+wx*1.5)),int(round(AY+(wy*.75-p[2])*1.5)))
    t=[P((s*(9.3+3.2*np.cos(np.radians(-90+k*30))),s*3.3*np.sin(np.radians(-90+k*30)),max(0,abs(9.3+3.2*np.cos(np.radians(-90+k*30)))-9)*.42)) for s in(1,-1) for k in range(7)]
    a=np.array(t); area=sum(int(a[i][0]*a[(i+1)%14][1]-a[i][1]*a[(i+1)%14][0]) for i in range(14)); wh=[P((f,s,-2.1)) for f in(7.6,-7.6) for s in(2.5,-2.5)]
    def w():
        for q in wh: cv2.rectangle(im,(q[0]-2,q[1]-2),(q[0]+1,q[1]+1),(33,16,20),-1); cv2.rectangle(im,(q[0]-1,q[1]-1),q,(216,233,242),-1)
    if area>0: w()
    for d in((1,0),(-1,0),(0,1),(0,-1)): cv2.fillPoly(im,[a+np.array(d)],(33,16,20))
    cv2.fillPoly(im,[a],(80,58,59) if area>0 else (160,60,200))
    if area<=0: w()
def one(a,b,t,src,d):
    key=a==b and a in posen.POSE; pose=posen.POSE[a] if key else (wege.ALL[a] if a==b else wege.mix(a,b,t)); return z.grid(*z.warp(src,d,pose,key,posen.DECK.get(a))),pose
TH={}
def th(src,h):
    if (src,h) not in TH:
        v=[one(src,src,0,src,d)[0] for d in range(h,16,2)]
        for k,q in z.Q.items(): g=np.concatenate([gl[gm==k] for gm,gl,_ in v]); TH[src,h,k]=np.quantile(g,q) if len(g) else np.zeros(len(q))
        TH[src,h]=1
    return {k:TH[src,h,k] for k in range(8)}
def bild(a,b,t,d,board_=True):
    if a==b: src=wege.QUELLE[a]
    else: src=wege.QUELLE[a] if t<=.5 else wege.QUELLE[b]
    (gm,gl,fr),pose=one(a,b,t,src,d); v=sp.finish(gm,gl,th(src,d%2)); base=np.zeros((H,W,3),np.uint8); base[:]=(200,200,200); f=posen.full(pose,posen.DECK.get(a)); 
    brd=f['brd']; hinten=False
    c=color(v); on=v>=0; base[on&~fr]=c[on&~fr]
    if board_ and brd[2]>-50: board(base,brd,d*np.pi/8)
    base[on&fr]=c[on&fr]; return base
if __name__=='__main__':
    rows=[]
    for a in sys.argv[2:]:
        n,ds=a.split(':'); ds=[int(x) for x in ds.split(',')]; t=0
        if '@' in n: n,t=n.split('@'); A,B=n.split('>'); t=float(t)
        else: A=B=n
        rows.append(np.hstack([bild(A,B,t,d) for d in ds]))
    w=max(r.shape[1] for r in rows); rows=[np.pad(r,((0,0),(0,w-r.shape[1]),(0,0)),constant_values=200) for r in rows]
    im=np.vstack(rows); cv2.imwrite(sys.argv[1],cv2.resize(im,None,fx=3,fy=3,interpolation=cv2.INTER_NEAREST))
