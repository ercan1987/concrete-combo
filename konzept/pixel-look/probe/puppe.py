"""Gelenkpunkte (poses.json) -> schattierte 3D-Puppe in Kai-Farben, aus 8 Richtungen. Projektion wie im Spiel: x, y - z."""
import json, numpy as np, cv2, sys
P=json.load(open('/home/claude/konzept/probe/poses.json'))
COL={'hair':(0xd2,0x86,0x1e),'skin':(0x7a,0xa8,0xf0),'red':(0x2c,0x2c,0xb4),'redd':(0x22,0x22,0x8c),'jean':(0x6e,0x3e,0x2c),'shoe':(0xe6,0xee,0xf0),'sole':(0x30,0xb0,0xe6),'phone':(0x3a,0x2c,0x2c),'white':(0xee,0xee,0xee)}
def adult(j):
    """Spielfigur hat großen Kopf und kurze Beine – für den Look „Modern“ Beine und Rumpf strecken, Kopf verkleinern."""
    return {k:np.array(v,float) for k,v in j.items() if isinstance(v,list) and not isinstance(v[0],list)}
def caps(a,b,ra,rb,c,n=26):
    return [(a+(b-a)*t, ra+(rb-ra)*t, c) for t in np.linspace(0,1,n)]
def body(j):
    J=adult(j); S=[]; lk=J['look']; fw=J['fwd']; lat=J['lat']; up=J['up']
    z=np.array([0,0,1.])
    for s in 'bf':
        hp,kn,ft=J['hp_'+s],J['kn_'+s],J[s+'f']; an=ft+z*2.0
        S+=caps(hp,kn,3.5,3.0,'jean')+caps(kn,an,3.0,3.1,'jean')
        d=fw
        S+=caps(ft-d*1.3+z*1.3,ft+d*3.0+z*1.0,1.9,1.6,'shoe',12)+caps(ft-d*1.3-z*0.1,ft+d*3.0-z*0.1,1.5,1.4,'sole',12)
    hc,ch=J['hc'],J['chest']
    for o in (-1,0,1):
        S+=caps(hc+lat*o*1.6+up*1.0,ch+lat*o*2.6,3.2,3.3,'red')
    S+=caps(hc-lat*2+up*-0.6,hc+lat*2+up*-0.6,3.3,3.3,'white',8)
    for s in 'bf':
        sh,el,h=J['sh_'+s],J['el_'+s],J['h'+s]
        S+=caps(sh,el,2.5,2.2,'red')+caps(el,el+(h-el)*0.85,2.2,1.9,'redd')+[(h,1.8,'skin')]
    nk=J['neck']; S+=caps(nk-up*1.0,nk+up*2,1.7,1.6,'skin',6)
    for a in np.linspace(0,2*np.pi,18): S+=[(nk+np.cos(a)*lat*3.0+np.sin(a)*fw*2.6+up*0.3,1.0,'phone')]
    hd=nk+up*5.6; right=np.cross(lk,z)
    S+=[(hd,4.1,'skin'),(hd+lk*1.2-z*1.0,3.3,'skin')]
    S+=[(hd+z*1.6-lk*1.4,4.4,'hair'),(hd+z*2.6+lk*0.6,3.7,'hair'),(hd-lk*2.2-z*0.6,3.8,'hair')]
    rng=np.random.default_rng(4)
    for i in range(16):
        v=rng.normal(size=3); v[2]=abs(v[2]); v=v/np.linalg.norm(v); v=v-lk*0.5; v/=np.linalg.norm(v)
        S+=caps(hd+z*1.6+v*3.2,hd+z*1.6+v*6.4,1.5,0.3,'hair',8)
    face=[(hd+lk*4.1+right*s*1.5-z*0.3,0.62,'eye') for s in(-1,1)]+[(hd+lk*4.6-z*1.1,0.5,'skin')]
    return S+face
COL['eye']=(0x28,0x14,0x14)
def render(S,hd,s=12,W=480,H=700,o=(240,600)):
    c,sn=np.cos(hd),np.sin(hd); zb=np.full((H,W),-1e9,np.float32); im=np.full((H,W,3),216,np.uint8)
    L=np.array([-0.45,0.35,0.82]); L/=np.linalg.norm(L)
    for p,r,col in S:
        x,y,z=p; wx=x*c-y*sn; wy=x*sn+y*c; X=o[0]+wx*s; Y=o[1]+(wy*0.75-z)*s; R=r*s; 
        x0,x1=int(max(0,X-R)),int(min(W,X+R+1)); y0,y1=int(max(0,Y-R)),int(min(H,Y+R+1))
        if x1<=x0 or y1<=y0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)); dx,dy=(gx-X)/R,(gy-Y)/R; q=1-dx*dx-dy*dy; m=q>0
        nz=np.sqrt(np.clip(q,0,1)); d=(wy*0.8+z*0.6)*s+nz*R; sub=zb[y0:y1,x0:x1]; m&=d>sub
        # Normale: Bildachse -> Welt (Kamera 45° von vorn oben)
        nx=dx; ny=dy*0.6+nz*0.8; nzw=-dy*0.8+nz*0.6
        li=np.clip(nx*L[0]+ny*L[1]+nzw*L[2],0,1); sh=0.55+0.55*li
        cc=np.clip(np.array(COL[col])[None,None]*sh[...,None],0,255).astype(np.uint8)
        im[y0:y1,x0:x1][m]=cc[m]; sub[m]=d[m]
    return im
def sheet(keys,hds,s=12,cell=(480,700),o=(240,610)):
    return np.vstack([np.hstack([render(body(P[k]),hd,s,*cell,o) for (k,hd) in row]) for row in [list(zip(keys[i:i+4],hds[i:i+4])) for i in range(0,len(keys),4)]])
if __name__=='__main__':
    D=[i*np.pi/4 for i in range(8)]
    for k in sys.argv[1:]:
        cv2.imwrite(f'/home/claude/konzept/probe/ref_{k}.png',sheet([k]*8,D))
