"""Trick-Posen ansehen (Puppe + Board), dazu Reichweite von Armen und Beinen prüfen: python3 vorschau.py method indy … [-d 0,2,5]"""
import sys,numpy as np,cv2,posen,tricks
from puppe import render,COL,caps
COL['grip']=(0x40,0x38,0x38); COL['wood']=(0x4a,0x82,0xb9)
def board(b):
    S=[]; 
    for f in np.linspace(-11.5,11.5,40):
        k=max(0,abs(f)-9)*.42; w=3.3 if abs(f)<9 else 3.3*np.sqrt(max(0,1-((abs(f)-9)/3)**2))
        for s in np.linspace(-w,w,8): S.append((tricks.on(b,f,s,k-.55),.55,'grip')); S.append((tricks.on(b,f,s,k-1.0),.55,'wood'))
    for f in(-7.6,7.6):
        for s in(-2.5,2.5): S.append((tricks.on(b,f,s,-2.6),1.0,'sole'))
    return S
if __name__=="__main__":
    for _k,(_s,_p) in tricks.NEBEN.items(): posen.POSE[_k]=_p
    a=sys.argv[1:]; dirs=[0,2,4,6,9,14]
    if '-d' in a: i=a.index('-d'); dirs=[int(x) for x in a[i+1].split(',')]; a=a[:i]+a[i+2:]
    rows=[]
    for k in (a or tricks.TRICK):
        p=posen.POSE[k]; S=posen.body(p)+board(p.get('brd',(0,0,5,0,0,0))); r=np.hstack([cv2.resize(render(S,d*np.pi/8,8,360,460,(180,390)),None,fx=.55,fy=.55,interpolation=cv2.INTER_AREA) for d in dirs]); cv2.putText(r,k,(4,16),0,.5,(0,0,0),1,cv2.LINE_AA); rows.append(r)
        if 'upv' in p:
            up=np.array(p['upv'],float); up/=np.linalg.norm(up); hc=np.array(p['hip'],float); ch=hc+up*posen.TORSO; y=np.radians(p['yaw']); lat=np.array([np.cos(y),np.sin(y),0]); lat-=up*(lat@up)*.85; lat/=np.linalg.norm(lat); m=[]
            for s,sg in(('f',1),('b',-1)):
                sh=ch+lat*sg*4.6-up*.6
                if 'H'+s in p: m.append('Hand %s %.1f/12.6'%(s,np.linalg.norm(np.array(p['H'+s])-sh)))
                m.append('Fuß %s %.1f/17.8'%(s,np.linalg.norm(np.array(p[s+'f'])+np.array(p['U'+s])*2.3-hc)))
            print(k,'  '.join(x for x in m if float(x.split()[2].split('/')[0])>float(x.split('/')[1])))
    h=(len(rows)+1)//2; 
    if len(rows)>4: rows+= [np.full_like(rows[0],216)]*(2*h-len(rows)); im=np.hstack([np.vstack(rows[:h]),np.vstack(rows[h:])])
    else: im=np.vstack(rows)
    cv2.imwrite('/tmp/vor.jpg',im,[1,88]); print(im.shape)
