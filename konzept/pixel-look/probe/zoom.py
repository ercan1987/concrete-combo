import numpy as np,cv2,sys
from sprites import paint
Z=np.load('idx.npz')
def crop(k,i): 
    p=paint(Z[f'{k}_{i}']); q=np.full((*p.shape[:2],3),(158,144,150),np.uint8); m=p[...,3]>0; q[m]=p[m][:,:3]; return q[4:104,12:92]
rows=[a.split(':') for a in sys.argv[1:]]
g=np.vstack([np.hstack([crop(k,int(i)) for i in v]) for k,v in rows]); cv2.imwrite('z.png',np.repeat(np.repeat(g,6,0),6,1))
