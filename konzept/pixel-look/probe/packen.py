"""idx16.npz -> Sprite-Seiten (WebP verlustfrei, Graustufe = Farbnummer + 1, +64 = vor dem Board) + Tabelle fürs Spiel"""
import numpy as np, cv2, json, os, posen, wege
Z=np.load('idx16.npz'); Z={k:Z[k] for k in Z.files}; M=3; NAMES=list(wege.ALL); W=H=2048; spr=[]
def code(v):
    fr=v>=200; c=np.where(fr,v-200,v); n=np.where(c==99,33,c+1); return np.where(v<0,0,n+64*fr).astype(np.uint8)
for fi,(a,b,t,_) in enumerate(wege.FRAMES):
    for d in range(16):
        v=Z[f'{a}|{b}|{t:.4f}|{d}']; ys,xs=np.where(v>=0); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; spr.append((fi*16+d,code(v[y0:y1,x0:x1]),x0,y0))
box=[None]*len(spr); pages=[np.zeros((H,W),np.uint8)]; x=y=sh=0; seen={}
for n,v,ox,oy in sorted(spr,key=lambda q:(-q[1].shape[0],-q[1].shape[1])):
    h,w=v.shape[0]+2*M,v.shape[1]+2*M; k=(v.shape,v.tobytes())
    if k not in seen:
        if x+w>W: x=0; y+=sh; sh=0
        if y+h>H: pages.append(np.zeros((H,W),np.uint8)); x=y=sh=0
        pages[-1][y+M:y+M+v.shape[0],x+M:x+M+v.shape[1]]=v; seen[k]=(len(pages)-1,x,y); x+=w; sh=max(sh,h)
    box[n]=[*seen[k],w,h,int(ox-M),int(oy-M)]
pages[-1]=pages[-1][:y+sh]; size=0
for i,p in enumerate(pages):
    f=f'kai_modern_{i}.webp'; cv2.imwrite(f,cv2.cvtColor(p,cv2.COLOR_GRAY2BGR),[cv2.IMWRITE_WEBP_QUALITY,101]); size+=os.path.getsize(f); os.replace(f,f'kai_modern_{i}.bin')
brd=[]
for a,b,t,_ in wege.FRAMES:
    p=posen.full(wege.ALL[a],posen.DECK.get(a)) if a==b else posen.full(wege.mix(a,b,t))
    if a!=b and a in wege.ALT and b in wege.ALT: p=dict(brd=np.array(posen.DECK.get(a,(0,0,5,0,0,0)))*(1-t)+np.array(posen.DECK.get(b,(0,0,5,0,0,0)))*t)
    brd+=[round(float(v),2) for v in p['brd']]
json.dump({'posen':NAMES,'wege':[[NAMES.index(a),NAMES.index(b),n] for a,b,n in wege.WEGE],'ansichten':16,'seiten':len(pages),'blick':json.load(open('blick.json')),'brd':brd,'box':[int(v) for b in box for v in b]},open('kai_modern.json','w'),separators=(',',':'))
print('Seiten',len(pages),'Bilder',len(spr),'verschiedene',len(seen),'Größe %.1f MB'%(size/1e6))
