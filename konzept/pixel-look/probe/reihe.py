import numpy as np,cv2,sys
from schau import sheet
import wege
Z=np.load('idx16.npz')
def seq(path,d):
    r=[]
    for a,b in zip(path[:-1],path[1:]):
        r.append(Z[f'{a}|{a}|0.0000|{d}'])
        for x,y,n in wege.WEGE:
            if (x,y)==(a,b): r+=[Z[f'{x}|{y}|{i/(n+1):.4f}|{d}'] for i in range(1,n+1)]
            elif (x,y)==(b,a): r+=[Z[f'{x}|{y}|{i/(n+1):.4f}|{d}'] for i in range(n,0,-1)]
    return r+[Z[f'{path[-1]}|{path[-1]}|0.0000|{d}']]
if __name__=='__main__':
    P=['ride','push1','push2','push3','push4','ride']; O=['ride','crouch','pop','kick','flip','fall','land','ride']
    rows=[]
    for path,d in((P,0),(P,3),(O,0),(O,3)):
        s=seq(path,d); h=(len(s)+1)//2; 
        for q in(s[:h],s[h:]):
            while len(q)<15: q=q+[np.full_like(q[0],-1)]
            rows.append(q[:15])
    cv2.imwrite('v1.png',sheet(rows[:4],2,(8,106,12,92))[:,:]); cv2.imwrite('v2.png',sheet(rows[4:],2,(8,106,12,92)))
