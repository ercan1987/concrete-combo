"""Film zum Baukasten: /tmp/fi (--looktest <dir> film) und /tmp/ts3 (--trickshow … --looks=…) -> MP4"""
import cv2,numpy as np,subprocess,glob,os
from PIL import Image,ImageDraw,ImageFont
G='/home/claude/concrete-combo/godot/'; F=ImageFont.truetype(G+'assets/fonts/PixelifySans.ttf',26); W,H=1280,720
ids='heelflip method treflip boardslide benihana nosegrind bodyvarial japan'.split(); N=dict(heelflip='Heelflip',method='Method',treflip='360 Flip',boardslide='Boardslide',benihana='Benihana',nosegrind='Nosegrind',bodyvarial='Body Varial',japan='Japan')
ids=sorted(ids,key=lambda k:min(os.path.getmtime(f) for f in glob.glob(f'/tmp/ts3/{k}_*.png')))
out='/home/claude/konzept/Mein Skater Baukasten.mp4'
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r','30','-i','-','-c:v','libx264','-crf','23','-preset','slow','-pix_fmt','yuv420p','-movflags','+faststart',out],stdin=subprocess.PIPE); n=0
for f in sorted(glob.glob('/tmp/fi/film_*.png')): p.stdin.write(cv2.imread(f).tobytes()); n+=1
im=Image.new('RGB',(W,H),(20,16,33)); d=ImageDraw.Draw(im)
for i,k in enumerate(ids): x,y=i%4*320,i//4*356; d.text((x+160-d.textlength(N[k],font=F)/2,y+318),N[k],font=F,fill=(255,209,102))
base=np.array(im)[...,::-1].copy(); L={}
def seite(f):
    b=base.copy()
    for i,k in enumerate(ids):
        c=cv2.imread(f'/tmp/ts3/{k}_{f:03d}.png')
        if c is None: c=L[k]
        L[k]=c; c=c[20:222,10:210]; x,y=i%4*320+10,i//4*356+12; b[y:y+303,x:x+300]=cv2.resize(c,(300,303),interpolation=cv2.INTER_NEAREST)
    return b
for st in (2,1,1):
    for f in range(4,62,st): p.stdin.write(seite(f).tobytes()); n+=1
cv2.imwrite('/tmp/f8.png',seite(34)); p.stdin.close(); p.wait(); print(n/30,'s',os.path.getsize(out)/1e6,'MB',ids)
