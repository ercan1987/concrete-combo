"""Mila, Theo, Yuki, Bruno: Aussehen über Kais Körper. Hier: Farben, Statur, Kopf der Gliederpuppe und die Kopf-Vorlagen (16 Blickrichtungen × 2 Neigungen)."""
import numpy as np,cv2,sys
from puppe import caps,render,COL
V=lambda *a: np.array(a,float)
hx=lambda h:(int(h[5:7],16),int(h[3:5],16),int(h[1:3],16))
# Farbstufen je Werkstoff-Platz (wie RAMP im Spiel): 0 Haare 1 Haut 2 Oberteil 3 Hose 4 Schuhe 5 Akzent 6 Ausrüstung (dunkel) 7 Hemd
RAMP=dict(
 mila=[['#6e0f45','#b81f6c','#ec3f93','#ff86bd'],['#8a4a3a','#cf8560','#f4b48c','#f4b48c'],['#0b3d46','#0f6168','#168a8c','#35b5ae'],['#17151f','#25232f','#353342','#4d4a5c'],['#8a5a12','#c98a17','#f5bd2c','#ffe07a'],['#7c7f98','#bcbfd0','#f2f1ee','#f2f1ee'],['#141021','#2c2d3f','#565a72','#9aa0b8'],['#7c7f98','#bcbfd0','#f2f1ee','#f2f1ee']],
 theo=[['#140f16','#2b2024','#47343a','#6b5152'],['#4a2a20','#7d4c35','#a66b49','#a66b49'],['#123a2a','#1d5c3c','#2f8a55','#56b378'],['#5a4a2e','#85703f','#b09a5f','#cfbd86'],['#7c7f98','#bcbfd0','#f2f1ee','#f2f1ee'],['#9a3d12','#e0691f','#ff9440','#ff9440'],['#2a1a14','#4a3024','#6e4a34','#94694a'],['#7c7f98','#bcbfd0','#f2f1ee','#f2f1ee']],
 yuki=[['#6f76a0','#aab2d0','#e3e8f5','#ffffff'],['#9a5f55','#d99a80','#f9d3b6','#f9d3b6'],['#2f1560','#4a2390','#6c38c4','#9462e6'],['#1a1030','#2b1c50','#402c74','#5c4598'],['#0e6c80','#16a5b8','#43e0ea','#b4fbff'],['#0e6c80','#16a5b8','#43e0ea','#b4fbff'],['#141021','#2b2c44','#50547a','#8f95b8'],['#7c7f98','#c4c8dc','#ffffff','#ffffff']],
 bruno=[['#3c1a0e','#6b3217','#9a5226','#bd7440'],['#7e4430','#b87550','#e0a377','#f0bd94'],['#8c3a0c','#cc5f14','#f68a2c','#ffb25c'],['#2c3320','#434e2e','#5f6d40','#7f8f58'],['#14234e','#22397c','#3658b4','#5f86dc'],['#101a3c','#1d2c60','#2f4690','#4c69c0'],['#141021','#33344f','#747a9c','#a9afc8'],['#7c7f98','#bcbfd0','#f2f1ee','#f2f1ee']])
SKATER=list(RAMP)
NAMEN=['hair','skin','top','pants','shoe','acc','gear','shirt']
for f in RAMP:
    for n,r in zip(NAMEN,RAMP[f]): COL[f'{f}:{n}']=hx(r[2])
ring=lambda c,a,b,ra,rb,n=26,lo=0,hi=2*np.pi: [c+a*ra*np.cos(t)+b*rb*np.sin(t) for t in np.linspace(lo,hi,n)]
def kopf(f,hd,lk,r,hu,flug=False):
    """Kugeln des Kopfes: (Ort, Radius, Werkstoffname); flug=True: Haare fliegen hoch (Luft-Haltungen)"""
    S=[(hd,3.35,'skin'),(hd+lk*1.1-hu*1.1,2.7,'skin')]; P=lambda a,b,c: hd+lk*a+r*b+hu*c
    if f=='mila':
        S+=[(P(-1.0,0,1.2),3.65,'hair'),(P(.5,0,2.0),3.0,'hair'),(P(-1.9,0,-.5),3.0,'hair')]
        for s in(-1,1): S+=caps(P(2.1,s*2.5,1.9),P(1.7,s*3.0,-2.9),.95,.45,'hair',10)
        S+=[(P(-3.3,0,3.9),1.35,'shirt')]
        pts=[P(-3.6,0,4.4),P(-6.0,0,5.6),P(-8.2,0,2.6),P(-8.8,0,-2.2),P(-7.9,0,-6.2)] if not flug else [P(-3.6,0,4.4),P(-5.6,0,6.8),P(-7.8,0,7.2),P(-9.8,0,5.6),P(-11.6,0,5.9)]
        for (a,b),(ra,rb) in zip(zip(pts,pts[1:]),((1.5,2.2),(2.2,2.3),(2.3,1.7),(1.7,.4))): S+=caps(a,b,ra,rb,'hair',14)
    elif f=='theo':
        S+=[(P(-.9,0,1.3),3.65,'hair'),(P(.4,0,2.2),2.95,'hair'),(P(-1.9,0,-.3),3.1,'hair')]
        for i,a in enumerate(np.radians([62,84,106,128,150,172,194,216,238,260,282,298])):
            o=lk*np.cos(a)+r*np.sin(a); p0=P(-.7,0,2.0)+o*3.1
            p1,p2=(p0+o*1.3-hu*3.0,p0+o*1.5-hu*(5.6+.7*(i%2))) if not flug else (p0+o*2.5-hu*1.3,p0+o*(4.4+.6*(i%2))-hu*(1.4-.9*(i%3)))
            S+=caps(p0,p1,1.15,1.0,'hair',8)+caps(p1,p2,1.0,.75,'hair',8)
        for i in range(5): S+=caps(P(-.4,(i-2)*1.3,4.2),P(-2.6,(i-2)*1.6,4.7),1.0,.9,'hair',5)
        S+=[(p,.95,'acc') for p in ring(P(-.55,0,1.55),lk,r,3.75,3.55,34)]
    elif f=='yuki':
        S+=[(P(-.9,0,1.3),3.9,'hair'),(P(.5,0,2.3),3.2,'hair'),(P(-1.9,0,-.9),3.4,'hair')]
        for a in np.radians(range(52,310,18)):
            o=lk*np.cos(a)+r*np.sin(a); p0=P(-.5,0,.8)+o*3.0; S+=caps(p0,p0+o*(.9 if not flug else 2.3)-hu*(3.9 if not flug else 1.9),1.5,1.15,'hair',8)
        for s in(-1.9,-.6,.7,2.0): S+=caps(P(2.1,s,3.0),P(3.1,s*1.05,1.6),1.1,.7,'hair',5)
        S+=[(p,.62,'gear') for p in ring(P(-.5,0,2.5),lk,r,4.1,4.05,36)]
        S+=[(P(2.7+.9*np.cos(b),3.0*np.sin(b),2.75),1.35,'acc') for b in np.linspace(-1.25,1.25,15)]
    elif f=='bruno':
        S+=[(P(-.6,0,1.5),3.85,'acc'),(P(.3,0,2.2),3.3,'acc'),(P(-1.8,0,.3),3.1,'acc')]
        for b in np.linspace(-2.6,2.6,9): S+=caps(P(-3.6,b,.9),P(-7.0+.28*abs(b)**1.6,b*.95,.15),.75,.65,'acc',10)
        for a in np.radians(range(-100,101,10)):
            o=lk*np.cos(a)+r*np.sin(a); S+=caps(P(-.2,0,-1.4)+o*2.75,P(-.1,0,-3.0)+o*2.35,1.1,1.15,'hair',5)
        S+=[(P(1.6,0,-3.4),2.0,'hair'),(P(3.1,0,-2.0),.9,'hair')]+caps(P(3.15,-1.1,-1.35),P(3.15,1.1,-1.35),.6,.6,'hair',6)
        S+=[(P(3.5,0,-.7),.8,'skin')]
    for s in(-1,1): S+=[(P(3.35,s*1.25,.1),.5,'eye')]
    if f!='bruno': S+=[(P(3.85,0,-.8),.45,'skin')]
    return S
def bueste(f,neig,flug):
    """Kopf + Schultern, Blick in Fahrtrichtung f, Neigung in Grad (minus = nach unten)"""
    Z=V(0,0,1); a=np.radians(neig); lk=V(np.cos(a),0,np.sin(a)); r=np.cross(lk,Z); r/=np.linalg.norm(r); hu=np.cross(r,lk); S=[]
    w={'bruno':1.3,'theo':1.,'mila':.88,'yuki':.86}[f]; ch=V(0,0,-6.2); n=lambda c: c
    for o in np.linspace(-1,1,5): S+=caps(ch+V(-.3,o*3.0*w,-1.8),ch+V(0,o*3.1*w,-.2),3.0*w**.5,2.8*w**.5,'top',16)
    for s in(-1,1): S+=caps(ch+V(0,s*4.7*w,-.7),ch+V(-.3,s*6.0*w,-3.0),2.25*w,2.05*w,'skin' if f=='bruno' else 'top',20)
    if f in('mila','theo'): S+=[(ch+V(2.3+.3*k,0,1.6-k*1.6),1.15+.25*k,'shirt') for k in range(3)]
    S+=caps(ch+V(0,0,1),ch+V(.2,0,4),1.5*w**.5,1.4*w**.5,'skin',6)
    if f=='yuki': S+=[(p,.95,'top') for p in ring(ch+V(0,0,2.4),V(1,0,0),V(0,1,0),2.5,2.8,22)]
    return [(p,q,f'{f}:{c}' if c!='eye' else c) for p,q,c in S+kopf(f,V(0,0,0),lk,r,hu,flug)]
NEIG=(-3,-28); ZELLE=480
def ursprung(f,k):
    """Lage des Kopfmittelpunkts je Zelle (Figur mittig), dazu der Maßstab des Bogens"""
    S=bueste(f,NEIG[k],k==1); q=np.array([p for p,_,_ in S]); r=np.array([x for _,x,_ in S]); B=[]
    for i in range(16):
        d=i*np.pi/8; x=q[:,0]*np.cos(d)-q[:,1]*np.sin(d); y=(q[:,0]*np.sin(d)+q[:,1]*np.cos(d))*.75-q[:,2]; B.append(((x-r).min(),(x+r).max(),(y-r).min(),(y+r).max()))
    sc=round(min(22.,min(440/(b[1]-b[0]) for b in B),min(440/(b[3]-b[2]) for b in B)),2)
    return sc,[(int(round(ZELLE/2-(b[0]+b[1])/2*sc)),int(round(ZELLE/2-(b[2]+b[3])/2*sc))) for b in B],S
def vorlage(f,k):
    sc,O,S=ursprung(f,k); t=[render(S,i*np.pi/8,sc,ZELLE,ZELLE,O[i]) for i in range(16)]; return np.vstack([np.hstack(t[i:i+4]) for i in range(0,16,4)])
if __name__=='__main__':
    for f in SKATER:
        for k in(0,1): cv2.imwrite(f'vorlagen/kopf_{f}_{"ab"[k]}.jpg',vorlage(f,k),[1,92])
    cv2.imwrite('/tmp/kv.jpg',np.vstack([np.hstack([cv2.resize(cv2.imread(f'vorlagen/kopf_{f}_{q}.jpg'),(480,480),interpolation=3) for f in SKATER]) for q in 'ab']))
