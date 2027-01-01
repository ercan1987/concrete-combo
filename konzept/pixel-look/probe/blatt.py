import cv2,numpy as np
def cand(im):
    h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); m=(h[...,0]>97)&(h[...,0]<109)&(h[...,1]>150)&(h[...,2]>120)
    n,l,st,ce=cv2.connectedComponentsWithStats(cv2.dilate(m.astype(np.uint8),np.ones((5,5),np.uint8)))
    return [(ce[i][0],ce[i][1],st[i,4]) for i in range(1,n) if 250<st[i,4]<2600 and st[i,2]<70 and st[i,3]<70]
def track(d,N=56):
    I=[cv2.imread(f'/tmp/px/{d}_{f:03d}.png') for f in range(N)]; C=[cand(i) for i in I]; P=[None]*N
    s=max((f for f in range(20,40) if C[f]),key=lambda f:max(c[2] for c in C[f])); P[s]=max(C[s],key=lambda c:c[2]-abs(c[0]-640)*.5)[:2]
    for rng,st in((range(s+1,N),-1),(range(s-1,-1,-1),1)):
        for f in rng:
            q=P[f+st]; r=P[f+2*st] if 0<=f+2*st<N and P[f+2*st] else q; q=(q[0]+.6*(q[0]-r[0]),q[1]+.6*(q[1]-r[1])); k=[c for c in C[f] if np.hypot(c[0]-q[0],c[1]-q[1])<95]; P[f]=min(k,key=lambda c:np.hypot(c[0]-q[0],c[1]-q[1])-c[2]*.02)[:2] if k else P[f+st]
    return I,P
if __name__=='__main__':
    rows=[]
    for d in range(8):
        I,P=track(d); r=[]
        for f in (6,10,14,26,29,31,33,35,38,41,44,47,50):
            x,y=int(P[f][0]),int(P[f][1]); pad=cv2.copyMakeBorder(I[f],140,180,140,140,cv2.BORDER_REPLICATE); r.append(pad[y+140-50:y+140+130,x+140-64:x+140+64])
        rows.append(np.hstack(r))
    cv2.imwrite('/home/claude/konzept/probe/s2.png',np.vstack(rows[:4])); cv2.imwrite('/home/claude/konzept/probe/s3.png',np.vstack(rows[4:]))
