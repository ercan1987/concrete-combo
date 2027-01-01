from blatt import *
from PIL import Image
F=[[] for _ in range(56)]
for d in range(8):
    I,P=track(d); P=np.array(P,float); S=P.copy()
    for _ in range(3): S[1:-1]=(S[:-2]+S[1:-1]*2+S[2:])/4
    for f in range(56):
        x,y=int(S[f][0]),int(S[f][1]); pad=cv2.copyMakeBorder(I[f],200,220,200,200,cv2.BORDER_REPLICATE); F[f].append(pad[y+200-60:y+200+140,x+200-90:x+200+90])
fr=[]
for f in range(4,56):
    g=np.vstack([np.hstack(F[f][:4]),np.hstack(F[f][4:])]); g[:, [180,360,540]]=(33,16,20); g[200]=(33,16,20); fr.append(Image.fromarray(g[...,::-1]))
pal=Image.fromarray(np.vstack([np.array(fr[i]) for i in (6,24,31,36,50)])).quantize(255,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
q=[a.quantize(palette=pal,dither=Image.Dither.NONE) for a in fr]
q[0].save('/home/claude/konzept/Kai neuer Look im Spiel.gif',save_all=True,append_images=q[1:],duration=[40]*(len(q)-1)+[500],loop=0,optimize=False); print(q[0].size)
