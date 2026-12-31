"""Small original paintings and one photograph, rendered as brush strokes. python3 tools/gen_pictures.py"""
import numpy as np, os
from PIL import Image, ImageDraw, ImageFilter
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','textures','pictures'); os.makedirs(OUT,exist_ok=True)
W,H=768,576
def strokes(im,seed,sizes=((46,900),(22,2600),(10,7000),(5,9000)),angle=None):
    r=np.random.default_rng(seed); a=np.asarray(im.filter(ImageFilter.GaussianBlur(3)),float); out=Image.new('RGB',im.size,tuple(int(v) for v in a.mean((0,1)))); d=ImageDraw.Draw(out)
    g=np.gradient(a.mean(2))
    for s,n in sizes:
        for _ in range(n):
            x,y=int(r.integers(0,W)),int(r.integers(0,H)); c=a[y,x]*r.uniform(.88,1.12)+r.normal(0,5,3); t=np.arctan2(g[1][y,x],-g[0][y,x]) if abs(g[0][y,x])+abs(g[1][y,x])>.6 else (angle if angle is not None else r.uniform(0,3.14)); t+=r.normal(0,.25); l=s*r.uniform(.8,1.8)
            d.line([(x-np.cos(t)*l/2,y-np.sin(t)*l/2),(x+np.cos(t)*l/2,y+np.sin(t)*l/2)],fill=tuple(int(np.clip(v,0,255)) for v in c),width=max(1,int(s*.35)))
    return out
def sky(top,bot,h):
    im=Image.new('RGB',(W,H)); p=np.zeros((H,W,3)); t=np.clip(np.arange(H)/h,0,1)[:,None,None]; p[:]=np.array(top)*(1-t)+np.array(bot)*t; return Image.fromarray(p.astype(np.uint8))
def save(im,n): im.save(f'{OUT}/{n}.webp',quality=88)
im=sky((60,72,80),(150,140,118),300); d=ImageDraw.Draw(im); d.rectangle([0,300,W,H],fill=(38,56,60))
for i in range(40): y=300+i*7; d.line([(0,y),(W,y+(i%5)*3)],fill=(60+i,80+i,82+i),width=2)
d.polygon([(330,320),(470,320),(450,352),(350,352)],fill=(40,26,20)); d.polygon([(398,140),(398,310),(320,300)],fill=(168,150,118)); d.polygon([(406,170),(406,308),(470,300)],fill=(130,114,92)); save(strokes(im,1,angle=0),'sea')
im=sky((40,48,56),(120,104,84),330); d=ImageDraw.Draw(im); d.rectangle([0,360,W,H],fill=(30,40,44))
r=np.random.default_rng(5); x=0
while x<W:
    w=int(r.integers(40,90)); h=int(r.integers(80,190)); d.rectangle([x,360-h,x+w,362],fill=tuple(int(v) for v in r.integers(30,64,3))); [d.rectangle([x+8+16*k,360-h+20+24*j,x+15+16*k,360-h+32+24*j],fill=(210,150,70)) for k in range(w//18) for j in range(h//30) if r.random()<.35]; x+=w
for k in range(26): d.line([(k*31,370),(k*31+4,470+(k*37)%90)],fill=(150,104,52),width=3)
save(strokes(im,2),'harbor')
im=Image.new('RGB',(W,H),(150,136,104)); d=ImageDraw.Draw(im); d.ellipse([270,190,500,380],fill=(52,46,44)); d.ellipse([440,130,550,240],fill=(44,40,40)); d.polygon([(540,170),(610,190),(540,205)],fill=(170,120,50)); d.polygon([(290,300),(120,400),(300,350)],fill=(40,36,36)); d.line([(360,378),(350,470)],fill=(90,60,40),width=8); d.line([(400,378),(405,470)],fill=(90,60,40),width=8); d.line([(80,474),(690,462)],fill=(70,50,34),width=16); save(strokes(im,3),'bird')
# the photograph: grey, soft, a white border
im=Image.new('L',(W,H),150); d=ImageDraw.Draw(im); d.rectangle([0,0,W,210],fill=178); d.rectangle([0,205,W,330],fill=120)
d.polygon([(380,60),(700,60),(730,120),(350,120)],fill=62); d.rectangle([372,120,708,340],fill=88); [d.line([(372,y),(708,y)],fill=74,width=2) for y in range(130,340,14)]; d.rectangle([500,190,590,340],fill=36)
d.polygon([(0,340),(W,325),(W,H),(0,H)],fill=134); d.polygon([(420,400),(600,396),(630,470),(400,476)],fill=70); d.polygon([(432,408),(590,404),(614,460),(414,466)],fill=48); [d.line([(440+i*30,408),(430+i*36,464)],fill=30,width=3) for i in range(6)]; d.ellipse([500,430,520,444],outline=150,width=3); d.polygon([(0,486),(W,500),(W,H),(0,H)],fill=60); [d.line([(i*50,500+(i*13)%30),(i*50+60,502+(i*13)%30)],fill=110,width=2) for i in range(16)]
for x,h,s in((180,190,1.),(275,232,1.2)):
    y=480; d.rectangle([x-22*s,y-h*.62,x+22*s,y-h*.28],fill=54); d.rectangle([x-19*s,y-h*.3,x-3,y],fill=40); d.rectangle([x+3,y-h*.3,x+19*s,y],fill=40); d.ellipse([x-17*s,y-h*.86,x+17*s,y-h*.62],fill=196); d.pieslice([x-20*s,y-h*.92,x+20*s,y-h*.64],180,360,fill=46)
d.line([(255,340),(205,372)],fill=54,width=14)
im=im.filter(ImageFilter.GaussianBlur(1.6)); a=np.asarray(im,float)+np.random.default_rng(1).normal(0,9,(H,W)); yy,xx=np.mgrid[0:H,0:W]; a*=1-.35*(((xx/W-.5)**2+(yy/H-.5)**2)*2)
c=np.stack([a*1.02,a*.95,a*.82],2); c[:26]=c[-26:]=[214,204,182]; c[:,:26]=c[:,-26:]=[214,204,182]; save(Image.fromarray(np.clip(c,0,255).astype(np.uint8)),'boathouse_photo')
# the inquest photograph: eleven in their good coats, and one at a small machine
im=Image.new('L',(W,H),120); d=ImageDraw.Draw(im); d.rectangle([0,0,W,300],fill=96); [d.line([(x,0),(x,300)],fill=84,width=3) for x in range(0,W,64)]; d.rectangle([0,430,W,H],fill=66)
for i in range(11):
    back=i%2; x=70+i*52; y=250-back*46; d.polygon([(x-30,y+190),(x-24,y+44),(x+24,y+44),(x+30,y+190)],fill=38+back*10); d.ellipse([x-16,y,x+16,y+42],fill=188-back*14); d.pieslice([x-18,y-6,x+18,y+32],180,360,fill=40+(i*17)%50)
x=694; d.polygon([(x-32,470),(x-22,330),(x+22,330),(x+34,470)],fill=50); d.ellipse([x-22,284,x+10,328],fill=190); d.pieslice([x-24,278,x+12,316],180,360,fill=60); d.rectangle([x-62,398,x-22,414],fill=24); [d.line([(x-42,414),(x-42+k,486)],fill=24,width=3) for k in(-22,0,22)]
im=im.filter(ImageFilter.GaussianBlur(1.8)); a=np.asarray(im,float)+np.random.default_rng(2).normal(0,9,(H,W)); yy,xx=np.mgrid[0:H,0:W]; a*=1-.35*(((xx/W-.5)**2+(yy/H-.5)**2)*2)
c=np.stack([a*1.02,a*.95,a*.82],2); c[:26]=c[-26:]=[214,204,182]; c[:,:26]=c[:,-26:]=[214,204,182]; save(Image.fromarray(np.clip(c,0,255).astype(np.uint8)),'ferry')

# "View of the Strand": a bad sunset, with a window cleaned in the bottom left-hand corner
im=sky((128,70,52),(214,150,72),330); d=ImageDraw.Draw(im); d.ellipse([470,250,560,340],fill=(236,190,110)); d.rectangle([0,330,W,H],fill=(74,56,58))
for i in range(30): y=336+i*8; d.line([(380-i*6,y),(660+i*4,y+2)],fill=(180-i*3,116-i*2,70),width=2)
d.polygon([(0,300),(90,280),(210,350),(330,430),(360,H),(0,H)],fill=(48,38,38)); im=strokes(im,8)
d=ImageDraw.Draw(im); d.polygon([(22,286),(300,276),(322,420),(310,552),(40,560),(16,430)],fill=(70,62,52)); d.polygon([(30,470),(312,462),(306,548),(44,554)],fill=(104,84,58))
d.rectangle([96,286,108,474],fill=(30,28,28))
for i in range(8): x=104+i*7; y=462-i*24; d.polygon([(100,y),(100+88-i*6,y-10),(100+88-i*6,y-2),(100,y+10)],fill=(134-i*7,104-i*6,70-i*4))
for i in range(7):
    if i!=3: x=182-i*6; y=452-i*24; d.line([(x,y),(x+2,y-52)],fill=(28,26,26),width=4)
d.line([(186,402),(146,262+20)],fill=(28,26,26),width=5)
d.polygon([(150,500),(230,488),(246,522),(166,536)],fill=(38,40,52)); d.polygon([(226,490),(300,476),(304,488),(236,512)],fill=(34,32,34)); d.polygon([(230,508),(298,522),(294,534),(228,524)],fill=(30,28,30)); d.ellipse([122,496,156,528],fill=(206,172,146)); d.ellipse([118,494,142,520],fill=(80,66,54)); d.line([(168,496),(196,464),(226,452)],fill=(40,42,54),width=11); d.ellipse([222,444,238,458],fill=(210,176,148)); d.ellipse([206,452,216,462],fill=(224,210,150)); d.ellipse([256,440,296,456],fill=(26,24,24)); d.rectangle([266,430,286,448],fill=(26,24,24))
a=np.asarray(im.filter(ImageFilter.GaussianBlur(.8)),float)+np.random.default_rng(4).normal(0,5,(H,W,3)); save(Image.fromarray(np.clip(a,0,255).astype(np.uint8)),'understain')
