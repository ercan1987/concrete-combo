"""idx16.npz -> Atlas mit Farbnummern (beschnitten, dicht gepackt) + Tabelle fürs Spiel"""
import numpy as np, cv2, json, wege
Z=np.load('idx16.npz'); M=3; NAMES=list(wege.ALL); W=2048
spr=[]; key={}
for fi,(a,b,t,_) in enumerate(wege.FRAMES):
    for d in range(16):
        v=Z[f'{a}|{b}|{t:.4f}|{d}']; ys,xs=np.where(v>=0); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; spr.append((fi*16+d,v[y0:y1,x0:x1],x0,y0))
box=[None]*len(spr); x=y=sh=0; out=np.zeros((4096,W),np.int16)-1; seen={}
for n,v,ox,oy in sorted(spr,key=lambda q:-q[1].shape[0]):
    h,w=v.shape[0]+2*M,v.shape[1]+2*M; k=(v.shape,v.tobytes())
    if k in seen: px,py=seen[k]
    else:
        if x+w>W: x=0; y+=sh; sh=0
        px,py=x,y; out[y+M:y+M+v.shape[0],x+M:x+M+v.shape[1]]=v; x+=w; sh=max(sh,h); seen[k]=(px,py)
    box[n]=[px,py,w,h,int(ox-M),int(oy-M)]
H=y+sh; out=out[:H]; num=np.where(out==99,32,out); g=np.zeros((H,W,4),np.uint8); g[...,2]=np.where(num<0,0,num*7); g[...,3]=np.where(num<0,0,255); cv2.imwrite('kai_modern.png',g,[cv2.IMWRITE_PNG_COMPRESSION,9])
json.dump({'posen':NAMES,'wege':[[NAMES.index(a),NAMES.index(b),n] for a,b,n in wege.WEGE],'ansichten':16,'box':[int(v) for b in box for v in b]},open('kai_modern.json','w'),separators=(',',':'))
print('Atlas',W,H,'Bilder',len(spr),'verschiedene',len(seen))
