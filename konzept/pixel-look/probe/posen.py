"""Posen für den Look „Modern“ (erwachsene Proportionen), gleiche Koordinaten wie das Spiel-Skelett:
f = Fahrtrichtung, s = Zehenseite, u = oben; Deck liegt auf u = 5. Werte in Skelett-Pixeln."""
import numpy as np, cv2, sys
from puppe import caps, render, COL
V=lambda *a: np.array(a,float); Z=V(0,0,1)
TH,SH,AU,AL,TORSO=8.9,8.9,6.4,6.2,10.6
def ik(a,t,l1,l2,hint):
    d=min(max(np.linalg.norm(t-a),.01),l1+l2-.05); n=(t-a)/max(np.linalg.norm(t-a),1e-6); x=(l1*l1-l2*l2+d*d)/(2*d); h=np.sqrt(max(0,l1*l1-x*x))
    b=hint-n*np.dot(hint,n); b/=max(np.linalg.norm(b),1e-6); return a+n*x+b*h
# hip: Hüfte; bend: (vor in Fahrtrichtung, vor zur Zehenseite); yaw: Oberkörper zur Nose gedreht (Grad); hf/hb: Hand relativ zur Schulter (f,s,u)
# ff/bf: Fuß (f,s,u); tf/tb: Zehen hoch (+) / runter (-); look: Blick (f,s,u)
RIDE=dict(hip=(-.6,-1.6,17.6),bend=(.10,.30),yaw=-22,hf=(7,2.2,-5.5),hb=(-7.5,1.5,-5),ff=(7.2,.4,5),bf=(-7.2,.4,5),look=(1,.25,-.10))
POSE=dict(
 ride=RIDE,
 push1=dict(RIDE,hip=(1.2,-.6,18.4),bend=(.30,.18),yaw=-62,bf=(3.0,5.2,2.2),hf=(-3.5,3.5,-8),hb=(5,3.5,-7),look=(1,.1,-.05),bd=(1,.15)),
 push2=dict(RIDE,hip=(1.5,-.2,17.4),bend=(.36,.18),yaw=-62,bf=(-3.5,5.4,.3),hf=(2,4,-8.5),hb=(-1,2,-9),look=(1,.1,-.05),bd=(1,.15)),
 push3=dict(RIDE,hip=(1.8,0,16.8),bend=(.46,.14),yaw=-60,bf=(-13.5,5.0,1.2),hf=(6.5,4,-5),hb=(-6.5,1,-5.5),look=(1,.1,-.02),bd=(1,.1),tb=-.7),
 push4=dict(RIDE,hip=(1.0,-.6,17.8),bend=(.30,.2),yaw=-52,bf=(-10.5,2.6,9.0),hf=(5,4,-6.5),hb=(-4.5,1,-7),look=(1,.1,-.05),bd=(1,.3),tb=-.8),
 crouch=dict(RIDE,hip=(-1.2,-4.2,12.4),bend=(.18,.78),yaw=-14,hf=(4.5,3.5,-9),hb=(-6.5,-1,-7.5),look=(1,.45,-.25)),
 pop=dict(RIDE,hip=(-2.2,-1.0,21.6),bend=(.06,.16),yaw=-16,ff=(8.6,1.0,14.2),bf=(-9.4,.2,5.6),hf=(7.5,1.5,5.5),hb=(-8,1,3.5),look=(1,.3,-.25),tf=.25,tb=-.5),
 tuck=dict(RIDE,hip=(-.6,-3.2,18.6),bend=(.10,.52),yaw=-12,ff=(7.6,.6,9.6),bf=(-7.6,.6,9.6),hf=(8.5,1.5,2.0),hb=(-8.5,1,3.5),look=(1,.5,-.45)),
 kick=dict(RIDE,hip=(-1.6,-1.6,22.0),bend=(.0,.30),yaw=-6,ff=(13.0,-3.0,13.5),bf=(-6.4,.8,11.2),hf=(6.5,2.0,6.5),hb=(-9.5,1,1.5),look=(.9,.55,-.5),tf=.1,tb=-.25),
 flip=dict(RIDE,hip=(-.4,-3.4,23.4),bend=(.06,.50),yaw=-6,ff=(8.8,.9,15.2),bf=(-8.8,.9,15.4),hf=(8.8,1.5,4.5),hb=(-8.8,1.5,5.0),look=(.8,.6,-.7)),
 fall=dict(RIDE,hip=(-.6,-1.6,21.4),bend=(.06,.28),yaw=-14,ff=(7.6,.5,6.6),bf=(-7.6,.5,6.6),hf=(8.5,1.0,1.5),hb=(-8.5,.5,2.5),look=(1,.35,-.35)),
 land=dict(RIDE,hip=(-.8,-4.4,12.6),bend=(.06,.60),yaw=-12,hf=(8.5,2.5,-2.5),hb=(-8.5,2,-2.0),look=(1,.4,-.2)),
)
def body(p):
    S=[]; y=np.radians(p['yaw']); lat=V(np.cos(y),np.sin(y),0); fw=V(-np.sin(y),np.cos(y),0)
    hc=V(*p['hip']); up=V(p['bend'][0],p['bend'][1],1); up/=np.linalg.norm(up)
    hl=V(np.cos(y*.45),np.sin(y*.45),0); ch=hc+up*TORSO; nk=ch+up*1.6
    for s,sg,hint in(('f',1,lat*.45),('b',-1,lat*.45)):
        hp=hc+hl*sg*2.3; ft=V(*p[s+'f']); d=V(.28,1,0) if s=='f' else V(.05,1,0)
        if s=='b' and 'bd' in p: d=V(p['bd'][0],p['bd'][1],0)
        d/=np.linalg.norm(d); d=d+Z*p.get('t'+s,0); d/=np.linalg.norm(d)
        an=ft+Z*2.3-d*.4; kn=ik(hp,an,TH,SH,fw*1.0+hint+V(.25,0,0))
        S+=caps(hp,kn,3.15,2.75,'jean')+caps(kn,an,2.75,2.95,'jean')
        S+=caps(ft-d*1.5+Z*1.2,ft+d*3.3+Z*.9,1.75,1.45,'shoe',14)+caps(ft-d*1.6-Z*.2,ft+d*3.4-Z*.2,1.25,1.15,'sole',14)
    for o in(-1,-.33,.33,1): S+=caps(hc+hl*o*1.5+up*.8,ch+lat*o*2.9-up*.4,3.0,2.9,'red')
    S+=caps(hc-hl*1.9-up*.9,hc+hl*1.9-up*.9,3.15,3.15,'white',8)
    for s,sg in(('f',1),('b',-1)):
        sh=ch+lat*sg*4.6-up*.6; h=sh+V(*p['h'+s]); el=ik(sh,h,AU,AL,-fw*.7-Z*.6+lat*sg*.35)
        d=h-el; h=el+d/np.linalg.norm(d)*AL
        S+=caps(sh,el,2.25,1.95,'red')+caps(el,el+(h-el)*.84,1.95,1.75,'redd')+caps(el+(h-el)*.95,h+(h-el)/AL*.9,1.35,1.25,'skin',6)
    S+=caps(nk-up,nk+up*1.6,1.45,1.35,'skin',6)
    for a in np.linspace(0,2*np.pi,20): S+=[(nk+np.cos(a)*lat*2.7+np.sin(a)*fw*2.3+up*.3,.85,'phone')]
    lk=V(*p['look']); lk/=np.linalg.norm(lk); hd=nk+up*4.4+lk*.5; r=np.cross(lk,Z); r/=np.linalg.norm(r); hu=np.cross(r,lk)
    S+=[(hd,3.35,'skin'),(hd+lk*1.1-hu*1.1,2.7,'skin'),(hd+hu*1.3-lk*1.2,3.7,'hair'),(hd+hu*2.1+lk*.4,3.0,'hair'),(hd-lk*1.9-hu*.4,3.1,'hair')]
    rng=np.random.default_rng(4)
    for i in range(18):
        v=rng.normal(size=3); v=v[0]*r+abs(v[1])*hu+v[2]*lk; v/=np.linalg.norm(v); v-=lk*.55; v/=np.linalg.norm(v); S+=caps(hd+hu*1.2+v*2.6,hd+hu*1.2+v*5.4,1.25,.25,'hair',8)
    for s in(-1,1): S+=[(hd+lk*3.35+r*s*1.25+hu*.1,.5,'eye')]
    S+=[(hd+lk*3.85-hu*.8,.45,'skin')]
    return S
DIR=[i*np.pi/4 for i in range(8)]
CELL=(480,720); ORG=(240,600); SC=11.0
DIR2=[(i+.5)*np.pi/4 for i in range(8)]      # Zwischen-Ansichten (zusammen 16)
def sheet(key,dirs=None):
    b=body(POSE[key]); t=[render(b,d,SC,*CELL,ORG) for d in (dirs or DIR)]; return np.vstack([np.hstack(t[:4]),np.hstack(t[4:])])
if __name__=='__main__':
    for k in (sys.argv[1:] or POSE): cv2.imwrite(f'ref_{k}.png',sheet(k))
