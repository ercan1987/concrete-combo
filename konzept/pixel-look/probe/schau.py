import numpy as np,cv2,sys
from sprites import paint
def sheet(rows,f=3,box=(6,104,8,96)):
    o=np.vstack([np.hstack([x[box[0]:box[1],box[2]:box[3]] for x in r]) for r in rows]); p=paint(o); q=np.full((*o.shape,3),(158,144,150),np.uint8); m=p[...,3]>0; q[m]=p[m][:,:3]; return np.repeat(np.repeat(q,f,0),f,1)
