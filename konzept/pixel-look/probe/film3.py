"""/tmp/ts (--trickshow) -> MP4 mit Namen: je Seite acht Tricks, erst in Echtzeit, dann halb so schnell"""
import cv2,numpy as np,subprocess,re,sys,os
from PIL import Image,ImageDraw,ImageFont
G='/home/claude/concrete-combo/godot/'; F=ImageFont.truetype(G+'assets/fonts/PixelifySans.ttf',34); F2=ImageFont.truetype(G+'assets/fonts/PixelifySans.ttf',26)
d=open(G+'scripts/autoload/data.gd').read(); N=dict(re.findall(r'\["(\w+)", "(?:flip|grab|grind|lip)", "([^"]+)"',d)); N.update(dict(re.findall(r'"id": "(\w+)"[^}]*?"n": "([^"]+)"',d)))
N.update(sp_mctwist='McTwist',sp_christ='Christ Air',sp_rocketchrist='Rocket Christ',sp_darkslide='Darkslide',sp_onefoot='One-Foot Invert',manual='Manual',nosemanual='Nose Manual',spin='Spin',sturz_hart='Sturz mit Rolle',sturz_sitz='Sturz benommen')
P=[('Flips',8,64,'kickflip heelflip shove impossible hardflip treflip ollienorth olliesouth'),('Flips',8,64,'varial laser bigspin doublekick bodyvarial varialheel sp_mctwist spin'),
('Grabs',8,76,'method indy melon nosegrab tailgrab crossbone japan stalefish'),('Grabs',8,76,'mute benihana madonna rocket judo stiffy airwalkg tweak'),('Grabs',8,76,'roastbeef seatbelt crail delmar saran sp_christ sp_rocketchrist'),
('Grinds',6,60,'fiftyfifty nosegrind fiveo boardslide lipslide crooked smith feeble'),('Grinds und Manuals',6,60,'noseslide bluntslide railstand sp_darkslide manual nosemanual'),
('Lip-Tricks',2,50,'invert gymnast sp_onefoot nosestall tailstall blunttofakie disaster axlestall')]
W,H=1920,1080; BG=(33,16,20)
def page(t,ids):
    im=Image.new('RGB',(W,H),(20,16,33)); dr=ImageDraw.Draw(im)
    for i,k in enumerate(ids):
        x,y=i%4*480,i//4*520; n=N.get(k,k); w=dr.textlength(n,font=F); dr.text((x+240-w/2,y+478),n,font=F,fill=(255,209,102))
    w=dr.textlength(t,font=F2); return np.array(im)[...,::-1].copy()
out='/home/claude/konzept/Kai alle Tricks.mp4'
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r','60','-i','-','-c:v','libx264','-crf','27','-preset','slow','-pix_fmt','yuv420p','-movflags','+faststart',out],stdin=subprocess.PIPE); n=0
for pi,(t,a,b,ids) in enumerate(P):
    ids=ids.split(); base=page(t,ids); fr=[]
    for f in range(a,b):
        im=base.copy()
        for i,k in enumerate(ids):
            c=cv2.imread(f'/tmp/ts/{k}_{f:03d}.png')
            if c is None: c=last[i]
            else: c=c[10:245]
            if f==a: last=([None]*8 if i==0 else last)
            last[i]=c; x,y=i%4*480+20,i//4*520+8; im[y:y+470,x:x+440]=cv2.resize(c,None,fx=2,fy=2,interpolation=cv2.INTER_NEAREST)
        fr.append(im)
    for im in fr+[x for g in fr for x in(g,g)]: p.stdin.write(im.tobytes()); n+=1
    cv2.imwrite(f'/tmp/f{pi}.png',cv2.resize(fr[int(len(fr)*.45)],(960,540),interpolation=cv2.INTER_AREA))
p.stdin.close(); p.wait(); print(n/60,'s',os.path.getsize(out)/1e6,'MB',[k for q in P for k in q[3].split() if k not in N])
