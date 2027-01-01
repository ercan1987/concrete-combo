"""/tmp/px (--pxtest) -> MP4: alle acht Richtungen in Echtzeit (2x), halb so schnell (1x), dann Kurvenfahrt"""
import cv2,numpy as np,subprocess
N=112; W,H=880,480; BG=(33,16,20)
def cell(n): return cv2.imread(f'/tmp/px/{n}.png')[10:250]
def grid(f):
    g=np.vstack([np.hstack([cell(f'{d}_{f:03d}') for d in r]) for r in((0,1,2,3),(4,5,6,7))]); g[:,[220,440,660]]=BG; g[240]=BG; return g
G=[grid(f) for f in range(N)]
K=[]
for f in range(200):
    a=np.full((H,W,3),BG,np.uint8); a[:,220:660]=cv2.resize(cell(f'k_{f:03d}'),None,fx=2,fy=2,interpolation=cv2.INTER_NEAREST); K.append(a)
seq=G+G+[x for g in G for x in(g,g)]+K
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r','60','-i','-','-c:v','libx264','-crf','16','-preset','slow','-pix_fmt','yuv420p','-movflags','+faststart','/home/claude/konzept/Kai fluessige Bewegung.mp4'],stdin=subprocess.PIPE)
for s in seq: p.stdin.write(s.tobytes())
p.stdin.close(); p.wait(); print(len(seq)/60,'s')
strip=np.vstack([np.hstack([cell(f'{d}_{f:03d}')[20:235,20:200] for f in F]) for d,F in((0,range(44,84,4)),(3,range(44,84,4)))]+[np.hstack([cell(f'k_{f:03d}')[20:235,20:200] for f in range(20,200,18)])]); cv2.imwrite('s2.png',strip)
