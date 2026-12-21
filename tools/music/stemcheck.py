import sys, numpy as np, songs as S, mixdown as M, engine as E
from scipy import signal
i=int(sys.argv[1]); st={}
song,mix=S.TRACKS[i][2]()
y,l=M.process(song,stems=st,**mix)
tot=sum(st.values())
def band(x,lo,hi):
    f,P=signal.welch(x.mean(1),E.SR,nperseg=8192); m=(f>=lo)&(f<hi); return 10*np.log10(P[m].sum()+1e-20)
print("%-14s %7s %7s %7s %7s %7s"%("stem","rms","<120","120-500","500-3k",">3k"))
for k,v in sorted(st.items()):
    print("%-14s %7.1f %7.1f %7.1f %7.1f %7.1f"%(k,20*np.log10(np.sqrt((v**2).mean())+1e-9),band(v,30,120),band(v,120,500),band(v,500,3000),band(v,3000,16000)))
