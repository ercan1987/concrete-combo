"""Bildschirm-Ausschnitte der Trick-Bögen -> src/<pose>.png (1390 breit, 1721 hoch). Aufruf: pose=ende[,ende2]"""
import cv2,glob,sys,numpy as np
T='/tmp/claude-tool-results/b5d510ce-65dd-5a30-8416-8e1eff2911cf/mcp-remote-browser-blob-*'
for a in sys.argv[1:]:
    k,v=a.split('='); p=[cv2.imread(glob.glob(T+x+'.*')[0]) for x in v.split(',')]
    if len(p)==2: im=np.vstack(p)[3:1724]
    else:
        im=p[0]; g=im.mean(2).mean(1); t=next(i for i in range(8) if g[i]>150); b=next(i for i in range(1,9) if g[-i]>190); im=im[t:im.shape[0]-b+1]; im=cv2.resize(im,(1390,1721),interpolation=cv2.INTER_CUBIC)
    im[:3]=im[4]; im[-3:]=im[-5]; cv2.imwrite(f'src/{k}.png',im); print(k,im.shape,end=' ')
