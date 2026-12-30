"""Generates every surface texture. Original, procedural, CC0. Usage: python3 tools/gen_textures.py [name ...]
Each material is a folder: albedo.webp, normal.webp, rough.webp. Swap any of them for a better one, same names."""
import numpy as np, sys, os, zlib
from PIL import Image
from scipy import ndimage as nd
from multiprocessing import Pool
N=1024
OUT=os.path.join(os.path.dirname(__file__),'..','assets','textures')
Y,X=np.mgrid[0:N,0:N]/N

def fbm(rng,freq=4,oct=6,gain=.5,sx=1,sy=1):
    """Tileable noise shaped in frequency space."""
    out=np.zeros((N,N));a=1
    for o in range(oct):
        f=freq*2**o
        gx,gy=max(1,int(f*sx)),max(1,int(f*sy))
        if gx>=N or gy>=N: break
        g=rng.random((gy,gx))
        z=nd.zoom(np.pad(g,3,mode='wrap'),(N/gy,N/gx),order=3,mode='grid-wrap',grid_mode=True)
        oy,ox=int(3*N/gy),int(3*N/gx)
        z=z[oy:oy+N,ox:ox+N]
        out+=a*z[:N,:N];a*=gain
    out-=out.min();return out/out.max()

def strokes(rng,n=5000,L=(30,110),W=(4,14),angle=None,spread=.5):
    """Field of overlapping brush marks: each stroke is one value with bristle streaks along it."""
    f=np.full((N,N),.5)
    for i in range(n):
        l=rng.uniform(*L);w=rng.uniform(*W)
        a=rng.uniform(0,np.pi) if angle is None else angle+rng.normal(0,spread)
        cx,cy=rng.uniform(0,N,2);r=int(l/2+w)+1
        xs=np.arange(int(cx)-r,int(cx)+r);ys=np.arange(int(cy)-r,int(cy)+r)
        gx,gy=np.meshgrid(xs-cx,ys-cy)
        u=gx*np.cos(a)+gy*np.sin(a);v=-gx*np.sin(a)+gy*np.cos(a)
        m=np.clip(1.5-np.maximum(np.abs(u)/(l/2),0)**4-np.abs(v/(w/2))**3,0,1)
        br=.5+.5*np.sin(v*rng.uniform(1.2,2.2)+rng.uniform(0,6))
        val=rng.random()*.8+br*.2
        iy,ix=np.ix_(ys%N,xs%N)
        f[iy,ix]=f[iy,ix]*(1-m*.75)+val*m*.75
    return f

def hexc(h): return np.array([int(h[i:i+2],16)/255 for i in (1,3,5)])
def ramp(t,*cols):
    t=np.clip(t,0,1)*(len(cols)-1);i=np.minimum(t.astype(int),len(cols)-2);f=(t-i)[...,None]
    c=np.array([hexc(x) for x in cols]);return c[i]*(1-f)+c[i+1]*f
def normal(h,s):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*s*N/256;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*s*N/256
    n=np.dstack([-dx,dy,np.ones_like(h)]);n/=np.linalg.norm(n,axis=2,keepdims=True);return n*.5+.5
def save(name,al,h,r,s=2.):
    d=os.path.join(OUT,name);os.makedirs(d,exist_ok=True)
    f=lambda a:Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8))
    f(al).save(d+'/albedo.webp',quality=88);f(normal(h,s)).save(d+'/normal.webp',quality=90);f(np.repeat(r[...,None],3,2)).save(d+'/rough.webp',quality=80)
def mul(c,k): return c*k[...,None]

def wood(rng,cols,planks=0,rough=(.35,.6),gap=.004,scr=.3):
    warp=fbm(rng,2,3)*.12
    if planks:
        pi=np.floor(X*planks);off=rng.random(planks)[pi.astype(int)]
    else: pi=np.zeros_like(X);off=0
    grain=fbm(rng,6,6,.62,sx=10,sy=.35);g2=.5+.5*np.sin((X*18+warp*22+off*31)*2*np.pi*1)
    base=np.roll(grain,137,0)*.6+g2*.22+strokes(rng,3500,(60,220),(3,10),np.pi/2,.08)*.35
    base=(base-base.min())/np.ptp(base)
    c=ramp(base,*cols);h=base*.25
    if planks:
        tint=.78+.4*rng.random(planks)[pi.astype(int)];c=mul(c,tint)
        fx=(X*planks)%1;ed=np.minimum(fx,1-fx)/planks
        seam=np.clip(ed/gap,0,1)
        end=(Y+off)%1;e2=np.clip(np.minimum(end,1-end)/gap/.8,0,1);seam=seam*e2
        c=mul(c,.25+.75*seam);h=h+seam*.5
    wear=fbm(rng,3,5);r=rough[0]+(rough[1]-rough[0])*(.6*wear+.4*base)
    return c,h,r

def m_wood_dark(r): save('wood_dark',*wood(r,('#1a0f0a','#3a2114','#5b3620','#6d4529')),1.2)
def m_wood_mid(r): save('wood_mid',*wood(r,('#3a2415','#6b4526','#8d6238','#a27547')),1.2)
def m_wood_pale(r): save('wood_pale',*wood(r,('#6d5538','#9a7d55','#b59a70','#c5ad86'),rough=(.55,.85)),1.2)
def m_floor_wood(r): save('floor_wood',*wood(r,('#22140d','#462a19','#664227','#7a5231'),8,(.28,.62)),1.8)
def m_floor_grey(r): save('floor_grey',*wood(r,('#26231f','#47413a','#645c52','#7a7164'),7,(.6,.92),.006),2.2)
def plaster(r,cols,stain=.5):
    s=strokes(r,4500,(30,120),(8,26));f=fbm(r,3,6);b=.55*f+.45*s;c=ramp(b,*cols)
    drip=fbm(r,5,5,.55,sx=3,sy=.4);d=np.clip((drip-.55)*3,0,1)*stain;c=mul(c,1-.4*d)
    cr=np.abs(fbm(r,4,5)-.5);crack=np.clip(cr/.004,0,1);c=mul(c,.7+.3*crack)
    return c,b*.35+crack*.12,.72+.2*f-.2*d
def m_plaster_green(r): save('plaster_green',*plaster(r,('#39443c','#56645a','#6d7a6c','#83907f')),1.4)
def m_plaster_cream(r): save('plaster_cream',*plaster(r,('#7d6f57','#a39476','#b9ab8c','#c9bd9f')),1.2)
def m_plaster_blue(r): save('plaster_blue',*plaster(r,('#2c3a44','#435763','#566c78','#6b808a')),1.4)
def m_wallpaper(r):
    c,h,ro=plaster(r,('#2b3b38','#36493f','#3f5449','#4a6052'),.25)
    u=(X*4)%1;v=(Y*4+np.floor(X*4)*.5)%1;du,dv=u-.5,v-.5;rad=np.hypot(du,dv*.8);an=np.arctan2(dv*.8,du)
    petal=rad-(.17+.07*np.cos(an*6));leaf=np.minimum(np.abs(np.abs(du)-.32-.05*np.sin(v*6.28)),9)
    m=np.clip(-petal*60,0,1)*np.clip((rad-.05)*60,0,1)*np.clip(np.abs(petal+.035)*90,.3,1);m=np.maximum(m,np.clip(1.2-leaf*70,0,1))
    m*=.45+.55*fbm(r,20,3);g=ramp(strokes(r,2500,(20,50),(4,9)),'#7d6a3c','#a08a52','#b9a368')
    c=c*(1-m[...,None]*.7)+g*m[...,None]*.7;save('wallpaper',c,h+m*.06,ro-.22*m,1)
def m_wallpaper_red(r):
    c,h,ro=plaster(r,('#3a1513','#4e1d19','#5b241e','#6a2d25'),.2)
    s=np.clip(np.sin(X*2*np.pi*12)*4,0,1)*(.5+.5*fbm(r,20,3));c=mul(c,.82+.3*s);save('wallpaper_red',c,h,ro-.15*s,1)
def tiles(r,nx,cols,grout,rough,ny=None,var=.12,gap=.035,brick=False,bump=.6,edge=.05):
    ny=ny or nx;yy=Y*ny;row=np.floor(yy).astype(int);xx=(X*nx+(row%2)*.5*brick)%nx;col=np.floor(xx).astype(int)
    fx,fy=xx%1,yy%1;asp=nx/ny
    ed=np.minimum(np.minimum(fx,1-fx),np.minimum(fy,1-fy)*asp);ed=ed+(fbm(r,30,3)-.5)*edge
    t=np.clip((ed-gap)/.04,0,1);k=r.random((ny,nx))[row,col]
    b=.6*fbm(r,4,6)+.4*strokes(r,4000,(20,80),(6,16));c=ramp(b*.65+k*.35,*cols);c=mul(c,1-var+2*var*k)
    g=mul(np.ones((N,N,3))*hexc(grout),.7+.6*fbm(r,30,4));c=c*t[...,None]+g*(1-t[...,None])
    return c,t*bump+b*.12+k*.1*t,np.where(t>.5,rough[0]+(rough[1]-rough[0])*b,.92)
def m_tile_white(r): save('tile_white',*tiles(r,8,('#8f968f','#b4bab0','#c6cabd','#cfd2c4'),'#4d4a42',(.12,.4),ny=16,brick=True,edge=.01,gap=.02),1.6)
def m_tile_floor(r):
    c,h,ro=tiles(r,6,('#7f7f74','#9d9c8e','#b2af9f'),'#2e2b26',(.2,.55),edge=.012,gap=.018)
    k=(np.floor(X*6)+np.floor(Y*6))%2;c=mul(c,np.where(k>0,.24,.95));save('tile_floor',c,h,ro,1.3)
def m_brick(r): save('brick',*tiles(r,4,('#35191300'[:7],'#5a2c20','#74402d','#80503a'),'#3b3732',(.75,.95),ny=12,brick=True,var=.22,bump=.8),2.6)
def m_cobble(r):
    pts=r.random((260,2));tree=[];from scipy.spatial import cKDTree as T
    p=np.concatenate([pts+[i,j] for i in(-1,0,1) for j in(-1,0,1)]);d,i=T(p).query(np.dstack([X,Y]).reshape(-1,2),2)
    d=d.reshape(N,N,2);e=(d[...,1]-d[...,0]);k=r.random(260)[i[:,0].reshape(N,N)%260];t=np.clip(e/.022,0,1)**.6
    b=fbm(r,6,6);c=ramp(b*.6+k*.4,'#15181b','#23282c','#32383c','#40464a');c=mul(c,.35+.65*t);pud=np.clip((fbm(r,3,3)-.52)*7,0,1)
    h=t*(1-pud*.8)+b*.1*(1-pud);save('cobble',mul(c,1-.45*pud),h,np.clip(.5-.2*k-.42*pud+.2*b,.04,1),2.6)
def m_concrete(r):
    b=.7*fbm(r,4,7,.6)+.3*strokes(r,3000,(40,140),(10,30));p=np.clip((fbm(r,60,2)-.72)*8,0,1);st=np.clip((fbm(r,3,4)-.55)*4,0,1)
    save('concrete',mul(ramp(b,'#2f3130','#4a4c49','#61625d','#73736c'),(1-.4*p)*(1-.3*st)),b*.3-p*.2,.85-.45*st,1.8)
def m_stone_wet(r):
    c,h,ro=tiles(r,3,('#191f1f','#2a3331','#3b4643','#48524c'),'#0d1010',(.15,.5),ny=5,brick=True,var=.25,edge=.09,bump=.9)
    a=np.clip((fbm(r,5,5)-.5)*4,0,1);c=c*(1-a[...,None]*.5)+hexc('#26351f')*a[...,None]*.5;save('stone_wet',c,h,ro*.8,3)
def metal(r,cols,rough,scr=1.,rust=0):
    b=.5*fbm(r,4,6)+.5*strokes(r,3500,(40,160),(3,10));sc=np.zeros((N,N))
    for _ in range(int(220*scr)):
        x,y=r.uniform(0,N,2);a=r.uniform(0,np.pi);l=r.uniform(20,220);t=np.arange(0,l);sc[(y+t*np.sin(a)).astype(int)%N,(x+t*np.cos(a)).astype(int)%N]=r.random()
    c=ramp(b,*cols);c=np.clip(mul(c,1+.35*sc),0,1);ro=rough[0]+(rough[1]-rough[0])*b-.1*sc;h=b*.08-sc*.05
    if rust:
        m=np.clip((fbm(r,4,7,.6)-.62+rust*.3)*6,0,1);rc=ramp(fbm(r,12,5),'#2e130a','#5f2a12','#8a4520','#a8632f');c=c*(1-m[...,None])+rc*m[...,None];ro=ro*(1-m)+.9*m;h=h+m*.15*fbm(r,40,3)
    return c,h,ro
def m_iron(r): save('iron',*metal(r,('#17191b','#26292b','#34383a','#404446'),(.35,.7)),1.2)
def m_iron_rust(r): save('iron_rust',*metal(r,('#1c1c1c','#2c2d2d','#3d3e3d'),(.45,.8),1,.3),1.8)
def m_steel(r): save('steel',*metal(r,('#6c7173','#858b8d','#9ba0a1','#adb1b1'),(.18,.42)),.7)
def m_brass(r): save('brass',*metal(r,('#5b4118','#8a6828','#b08a3c','#c9a454'),(.2,.5)),.8)
def m_enamel_white(r): save('enamel_white',*metal(r,('#a3a79b','#b9bcae','#c8cabb'),(.12,.3),.5,.025),.6)
def m_paint_car(r): save('paint_car',*metal(r,('#0c1f22','#112b2f','#17373b'),(.1,.28),.6),.3)
def m_paint_green(r): save('paint_green',*metal(r,('#1f3329','#2a4436','#355443'),(.25,.5),.8,.2),.8)
def cloth(r,cols,th=128,rough=(.8,.98),fold=.4,twill=False):
    w=np.sin(X*np.pi*2*th+(Y*np.pi*2*th if twill else 0))*np.sin(Y*np.pi*2*th)
    b=.45*fbm(r,3,5)+.45*strokes(r,3500,(30,120),(8,22))+.1*(w*.5+.5);return ramp(b,*cols),w*.06+b*fold*.4,rough[0]+(rough[1]-rough[0])*b
def m_velvet_ox(r): save('velvet_ox',*cloth(r,('#2a0d0d','#4a1716','#642321','#7b322c'),160),1.2)
def m_velvet_green(r): save('velvet_green',*cloth(r,('#101f1a','#1d362c','#2a4a3c','#37594a'),160),1.2)
def m_linen(r): save('linen',*cloth(r,('#90886f','#b0a88d','#c3bca2','#cfc9b2'),128),1.4)
def m_wool_grey(r): save('wool_grey',*cloth(r,('#1c1e21','#2d3034','#3c4045','#494e53'),110,twill=True),1.5)
def m_wool_brown(r): save('wool_brown',*cloth(r,('#231a13','#3a2c20','#4f3e2d','#5f4d39'),110,twill=True),1.5)
def m_wool_navy(r): save('wool_navy',*cloth(r,('#0e141d','#182231','#223043','#2d3d51'),110,twill=True),1.5)
def m_rubber(r): save('rubber',*cloth(r,('#0d0d0e','#161718','#202122'),90,(.55,.8),.1),.8)
def m_leather_ox(r): leather(r,'leather_ox',('#1f0c09','#3c1812','#57251b','#6d3426'))
def m_leather_brown(r): leather(r,'leather_brown',('#1c1009','#3a2314','#573820','#70492c'))
def m_leather_black(r): leather(r,'leather_black',('#0a0a0b','#151517','#202124','#2d2e31'))
def leather(r,n,cols):
    from scipy.spatial import cKDTree as T
    pts=r.random((9000,2));p=np.concatenate([pts+[i,j] for i in(-1,0,1) for j in(-1,0,1)]);d,_=T(p).query(np.dstack([X,Y]).reshape(-1,2),2);d=d.reshape(N,N,2)
    e=np.clip((d[...,1]-d[...,0])/.004,0,1);b=.5*fbm(r,3,6)+.5*strokes(r,3000,(30,120),(8,24));c=ramp(b,*cols);w=np.clip((fbm(r,3,4)-.6)*3,0,1)
    save(n,mul(c,(.75+.25*e)*(1+.5*w)),e*.25+b*.2,.32+.3*b-.08*w,1.1)
def m_paper(r):
    b=.6*fbm(r,5,7,.62)+.4*fbm(r,90,2);f=np.clip((fbm(r,3,4)-.6)*3,0,1);save('paper',mul(ramp(b,'#b8a983','#d3c6a2','#e0d5b6','#e9e0c6'),1-.22*f),b*.06,.85+.1*b,.8)
def m_rug(r):
    u,v=np.abs(X-.5)*2,np.abs(Y-.5)*2;e=np.maximum(u,v);p=np.sin(u*24)*np.sin(v*24)+np.cos((u+v)*30)*.6+np.cos((u-v)*30)*.6
    c,h,ro=cloth(r,('#2c0f10','#4c1c1a','#63291f'),200);gold=ramp(fbm(r,30,3),'#6d5a33','#957d4a');blue=ramp(fbm(r,30,3),'#141f2b','#22323f')
    m=(p>.55)&(e<.72);b=(e>.74)&(e<.93);b2=b&(np.sin((X+Y)*2*np.pi*20)*np.sin((X-Y)*2*np.pi*20)>.2);ln=((e>.725)&(e<.745))|((e>.925)&(e<.945))
    c[b]=blue[b];c[m|b2|ln]=gold[m|b2|ln];c=mul(c,.65+.6*strokes(r,5000,(20,60),(4,10)));save('rug',c,h,np.full((N,N),.95),1.2)
def m_soot(r): save('soot',*tiles(r,4,('#0c0b0a','#161413','#211e1b'),'#090808',(.8,.98),ny=12,brick=True),2)
def m_marble(r):
    v=np.abs(fbm(r,2,7,.62)-.5);v=np.clip(v/.05,0,1);b=fbm(r,4,5);save('marble',mul(ramp(b,'#8d8a80','#a9a69a','#bbb8ab'),.55+.45*v),b*.02,.15+.15*b,.4)
def m_skin(r):
    b=.5*fbm(r,24,5)+.5*strokes(r,9000,(14,44),(4,11));save('skin',ramp(b,'#b9b3b0','#d8d4d2','#f2efec','#ffffff'),b*.3+.2*fbm(r,120,2),.42+.25*b,.7)
def m_stroke(r):
    b=strokes(r,6500,(30,110),(6,20));save('stroke',np.repeat(b[...,None],3,2),b*.3,.5+.4*b,1)
def m_hair(r):
    b=fbm(r,10,6,.7,sx=12,sy=.4)*.6+strokes(r,6000,(80,260),(2,6),np.pi/2,.06)*.4;b=(b-b.min())/np.ptp(b);save('hair',np.repeat((.35+.65*b)[...,None],3,2),b,.35+.3*b,2.4)

ALL={k[2:]:v for k,v in list(globals().items()) if k.startswith('m_')}
def run(n): ALL[n](np.random.default_rng(zlib.crc32(n.encode())));return n
if __name__=='__main__':
    names=sys.argv[1:] or list(ALL)
    with Pool(4) as p:
        for n in p.imap_unordered(run,names): print(n,end=' ',flush=True)
