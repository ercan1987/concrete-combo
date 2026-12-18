"""Erzeugt die kachelbaren Boden-Texturen (assets/art/materials/*.png) mit denselben Formeln wie die HTML5-Version.
Die PNGs können danach auch frei in einem Grafikprogramm bemalt werden."""
import math, os
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'godot/assets/art/materials')
M=0xFFFFFFFF
def hash2(x,y):
    a=((int(x)&M)*374761393)&M; b=((int(y)&M)*668265263)&M; h=(a+b)&M
    h=((h^(h>>13))*1274126177)&M; return (h^(h>>16))/4294967296
def add(c,v): return [c[0]+v,c[1]+v,c[2]+v]
def slab(x,y,S,base,n,seam=34):
    lx,ly=x%S,y%S; v=hash2(x//S,y//S)*10-5; c=[base[0]+v+n*5,base[1]+v+n*5,base[2]+v+n*6]
    if lx==0 or ly==0: c=add(c,-seam)
    elif lx==1 or ly==1: c=add(c,16)
    elif lx==S-1 or ly==S-1: c=add(c,-12)
    elif (lx+ly)%S==S//2 and hash2(x//S,y//S+7)>0.7: c=add(c,-7)
    return c
def concrete(x,y,n): return slab(x,y,32,[88,96,120],n)
def smooth(x,y,n): return slab(x,y,48,[132,140,160],n,24)
def asphalt(x,y,n):
    c=[64,70,88];h=hash2(x*3+1,y*7+2)
    if h>0.965: c=add(c,20)
    elif h<0.04: c=add(c,-12)
    return add(c,n*5)
def tiles(x,y,n):
    S=24;tx,ty=x//S,y//S; return slab(x,y,S,[176,178,196] if (tx+ty)&1 else [156,160,182],n,30)
def planks(x,y,n):
    row=y//8; v=hash2(row,(x+row*37)//64); c=[120+v*22,84+v*14,62+v*8]
    if y%8==0: c=add(c,-30)
    elif y%8==1: c=add(c,12)
    if (x+row*37)%64==0: c=add(c,-24)
    return add(c,n*6)
def wood(x,y,n):
    col=x//8; v=hash2(col,(y+col*29)//72); c=[146+v*20,100+v*14,72+v*8]
    if x%8==0: c=add(c,-30)
    elif x%8==1: c=add(c,12)
    if (y+col*29)%72==0: c=add(c,-22)
    return add(c,n*6)
def grass(x,y,n):
    h=hash2(x,y*3); c=[58,112,74]
    if h>0.72: c=[76,136,84]
    elif h<0.2: c=[44,92,62]
    if hash2(x>>2,y>>2)>0.86: c=add(c,10)
    if hash2(x,y)>0.996: c=[220,230,140]
    return c
def pavers(x,y,n): return slab(x,y,20,[116,112,140],n,30)
def gravel(x,y,n):
    h=hash2(x,y); c=[110,108,116]
    if h>0.8: c=[132,130,140]
    elif h<0.25: c=[88,86,96]
    if hash2(x+7,y)>0.975: c=[160,158,166]
    return c
def snow(x,y,n):
    c=[214+n*8,226+n*7,244]
    if hash2(x>>3,y>>3)>0.8: c=add(c,-8)
    if hash2(x,y)>0.988: c=[255,255,255]
    if hash2(x>>1,y)>0.995: c=[180,196,226]
    return c
def ice(x,y,n):
    c=[150+n*10,204+n*8,232]
    if (x*2+y)%53<1: c=[226,246,255]
    if (x+y*3)%71<1: c=[120,176,214]
    return c
def metal(x,y,n):
    c=slab(x,y,32,[84,90,106],n,30); px,py=x%8,y%8
    if (px==2 and py==2) or (px==6 and py==6): c=add(c,26)
    elif (px==3 and py==3) or (px==7 and py==7): c=add(c,-16)
    return c
def water(x,y,n):
    # periodische Variante der Wellenformel (Periode 256), damit die Kachel nahtlos ist
    k=2*math.pi/256; w=math.sin(x*k*6+y*k*2)+math.sin(y*k*9-x*k*3)
    c=[30,86,150]
    if w>1.45: c=[110,186,232]
    elif w>1.1: c=[60,134,196]
    elif w<-1.2: c=[22,66,124]
    return c
def lava(x,y,n):
    k=2*math.pi/256; w=math.sin(x*k*3+y*k*2)*math.sin(y*k*4-x*k*1)
    c=[232,92,30]
    if w>0.4: c=[255,196,70]
    elif w<-0.3: c=[130,32,20]
    if hash2(x>>2,y>>2)>0.92: c=[60,22,20]
    return c
def void(x,y,n):
    c=[14,16,34]
    if hash2(x,y)>0.996: c=[255,220,120]
    elif hash2(x>>1,y)>0.998: c=[255,90,90]
    if x%40==0: c=[22,24,46]
    return c
def court(x,y,n): return slab(x,y,64,[58,96,140],n,12)
def carpet(x,y,n): return [120,46,74] if ((x>>2)+(y>>2))&1 else [108,40,66]
def convE(x,y,n):
    c=[54,56,66]
    if ((x>>2)+(y>>3))%4==0: c=[90,92,104]
    if y%16==0 or y%16==15: c=[230,190,60]
    return c
SIZES={'concrete':(256,256),'smooth':(288,288),'asphalt':(256,256),'tiles':(240,240),'planks':(256,256),'wood':(256,288),'grass':(256,256),
 'pavers':(240,240),'gravel':(256,256),'snow':(256,256),'ice':(256,256),'metal':(256,256),'water':(256,256),'lava':(256,256),'void':(240,240),
 'court':(256,256),'carpet':(256,256),'convE':(256,256)}
for name,(w,h) in SIZES.items():
    f=globals()[name]; im=Image.new('RGB',(w,h)); px=im.load()
    for y in range(h):
        for x in range(w):
            c=f(x,y,hash2(x,y)); px[x,y]=tuple(max(0,min(255,int(v))) for v in c)
    im.save(os.path.join(OUT,name+'.png')); print(name)
