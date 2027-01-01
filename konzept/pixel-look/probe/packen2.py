"""Baukasten -> Spieldateien in godot/assets/figur: koerper_<m|w>_<n>.bin (WebP verlustfrei, R/G = 16 Bit je Punkt), teile/<art>_<name>.bin,
`python3 packen2.py teile` packt nur die Köpfe/Hüte/Rückenteile neu (braucht keine koerper_*.npz).
figur.json (Posen, Wege, Blick, Board-Lagen, Zahlen) und figur_tab.bin (je Körper und Bild 12 Zahlen, danach je Bild Kopf- und Rumpfhaltung; int32, zlib)"""
import numpy as np,cv2,json,os,zlib,sys,posen,wege,koerper as K,koepfe as KO,skater as S
Z='/home/claude/concrete-combo/godot/assets/figur/'; os.makedirs(Z+'teile',exist_ok=True); B=np.load('kopfbuch.npz'); NF=len(wege.FRAMES); M=1; PW=PH=2048; CAM=np.array([0,.8,.6])
def webp(f,a):
    cv2.imwrite('/tmp/_p.webp',np.stack([np.zeros_like(a[...,0]),a[...,1],a[...,0]],-1),[cv2.IMWRITE_WEBP_QUALITY,101]); os.replace('/tmp/_p.webp',f); return os.path.getsize(f)
if 'teile' in sys.argv:
    print('Teile %.2f MB'%(sum(webp(Z+f'teile/{a}_{n}.bin',np.load(f'teile/{a}_{n}.npy')) for a,n in KO.TEILE if os.path.exists(f'teile/{a}_{n}.npy'))/1e6)); sys.exit()
ZUERST=set('ride ride2 crouch push1 push2 push3 push4 land fall tuck pop cheer cheer2'.split())
tab=[]; seiten={}; summe=0
for f in 'mw':
    D=np.load(f'koerper_{f}.npz'); V,A=D['v'],D['a']; T=np.zeros((NF*16,12),np.int32); spr=[]; s=S.STATUR[f]['s']
    for i,(a,b,t,src) in enumerate(wege.FRAMES):
        key=a==b and a in posen.POSE; pose=posen.POSE[a] if key else (wege.ALL[a] if a==b else wege.mix(a,b,t)); Q=K.koerper(pose,f); o=160; r=Q['P'][o:o+104].reshape(4,26,3); hc,ch=r[:,0].mean(0),r[:,-1].mean(0); brust=hc+(ch-hc)*.62; fw,hd=Q['fw'],Q['hd']; brd=np.array(posen.full(pose,posen.DECK.get(a))['brd'][:3])*s
        for d in range(16):
            c,si=np.cos(d*np.pi/8),np.sin(d*np.pi/8); R=np.array([[c,-si,0],[si,c,0],[0,0,1]]); bw,hw,ww=R@brust,R@hd,R@brd; n=i*16+d; T[n,7:9]=A[i,d]; T[n,9]=round(bw[0]*1.5); T[n,10]=round((bw[1]*.75-bw[2])*1.5)
            T[n,11]=int((R@fw)@CAM<.05)+2*int(ww@CAM>hw@CAM+1.5)
            v=V[i,d]; ys,xs=np.nonzero(v); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; spr.append((n,v[y0:y1,x0:x1],x0,y0,a in ZUERST and b in ZUERST))
    pages=[np.zeros((PH,PW),np.uint16)]; x=y=sh=0; seen={}
    for n,v,ox,oy,z in sorted(spr,key=lambda q:(not q[4],-q[1].shape[0],-q[1].shape[1])):
        h,w=v.shape[0]+2*M,v.shape[1]+2*M; k=(v.shape,v.tobytes())
        if k not in seen:
            if x+w>PW: x=0; y+=sh; sh=0
            if y+h>PH: pages.append(np.zeros((PH,PW),np.uint16)); x=y=sh=0
            pages[-1][y+M:y+h-M,x+M:x+w-M]=v; seen[k]=(len(pages)-1,x,y); x+=w; sh=max(sh,h)
        T[n,:7]=[*seen[k],w,h,ox-M-K.AX,oy-M-K.AY]
    pages[-1]=pages[-1][:y+sh]
    for i,p in enumerate(pages): summe+=webp(Z+f'koerper_{f}_{i}.bin',np.stack([p>>8,p&255],-1).astype(np.uint8))
    seiten[f]=len(pages); tab.append(T.ravel()); print(f,'Seiten',len(pages),'%.1f MB'%(summe/1e6))
i=B['i'].reshape(-1); ri=B['ri'].reshape(-1); tab.append(np.stack([i,ri],1).astype(np.int32).ravel()); roh=np.concatenate(tab).astype('<i4').tobytes(); open(Z+'figur_tab.bin','wb').write(zlib.compress(roh,9))
t=0
for a,n in KO.TEILE: t+=webp(Z+f'teile/{a}_{n}.bin',np.load(f'teile/{a}_{n}.npy'))
brd=[]
for a,b,tt,_ in wege.FRAMES:
    p=posen.full(wege.ALL[a],posen.DECK.get(a)) if a==b else posen.full(wege.mix(a,b,tt))
    if a!=b and a in wege.ALT and b in wege.ALT: p=dict(brd=np.array(posen.DECK.get(a,(0,0,5,0,0,0)))*(1-tt)+np.array(posen.DECK.get(b,(0,0,5,0,0,0)))*tt)
    brd+=[round(float(v),2) for v in p['brd']]
NAMES=list(wege.ALL)
json.dump({'posen':NAMES,'wege':[[NAMES.index(a),NAMES.index(b),n] for a,b,n in wege.WEGE],'ansichten':16,'bilder':NF,'seiten':seiten,'statur':{f:S.STATUR[f]['s'] for f in 'mw'},'roh':len(roh),'blick':json.load(open('blick.json')),'brd':brd,
 'kopf':[KO.CW,KO.CH,KO.CX,KO.CY,KO.SPALTEN]},open(Z+'figur.json','w'),separators=(',',':'))
print('Teile',len(KO.TEILE),'%.2f MB'%(t/1e6),'Tabelle %.2f MB'%(os.path.getsize(Z+'figur_tab.bin')/1e6))
