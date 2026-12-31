"""Real grain, weave and mortar in the game's own colours.
Takes CC0 photo textures from Poly Haven, and keeps the average colour and the big soft stains of the painted ones
made by gen_textures.py (read from git commit BASE, so this can be run twice). Needs api.polyhaven.com and dl.polyhaven.org.
    python3 -I tools/photo_textures.py [name...]"""
import io,json,os,subprocess,sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image,ImageFilter
BASE='8a51ed9'
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE=os.environ.get('PH_CACHE','/tmp/polyhaven')
# name: (Poly Haven id, repeats in one tile, turned a quarter, size, how much of the painted stains to keep, contrast)
T={
'floor_wood':('wood_floor',1,0,2048,.45,1.25),'floor_grey':('weathered_planks',1,0,1024,.4,1.),
'wood_dark':('wood_table_worn',1,1,1024,.3,1.1),'wood_mid':('oak_veneer_01',1,0,1024,.3,1.3),'wood_pale':('plywood',2,1,1024,.3,1.1),
'plaster_cream':('white_plaster_02',2,0,1024,1.,1.),'plaster_green':('painted_plaster_wall',1,0,1024,1.,1.2),'plaster_blue':('plastered_wall',1,0,1024,1.,1.2),
'concrete':('concrete_wall_008',1,0,1024,.8,1.2),'brick':('red_brick_03',1,0,2048,.3,1.),'cobble':('cobblestone_floor_08',1,0,2048,.3,1.),
'leather_ox':('leather_red_02',1,0,1024,1.,1.),'leather_black':('leather_red_02',1,0,1024,1.,1.),'leather_brown':('brown_leather',1,0,1024,1.,1.),
'velvet_ox':('velour_velvet',3,0,1024,1.,1.),'velvet_green':('velour_velvet',3,0,1024,1.,1.),'linen':('rough_linen',3,0,1024,1.,1.),
'wool_grey':('poly_wool_herringbone',2,0,1024,1.,1.),'wool_navy':('poly_wool_herringbone',2,0,1024,1.,1.),'wool_brown':('poly_wool_herringbone',2,0,1024,1.,1.),
'paint_green':('green_metal_rust',1,0,1024,.5,1.)}
def curl(u,f):
    if not os.path.exists(f): subprocess.run(['curl','-fsS','--retry','3','-m','90','-o',f,u],check=True)
def photo(i):
    os.makedirs(CACHE,exist_ok=True); j=f'{CACHE}/{i}.json'; curl('https://api.polyhaven.com/files/'+i,j); d=json.load(open(j)); o={}
    for part,names in (('albedo',('diffuse','diff','col_1','col_01','coll1')),('normal',('nor_gl',)),('rough',('rough',))):
        k=[x for x in d if x.lower() in names]
        if not k: raise SystemExit(f'{i}: no {part} in {list(d)}')
        o[part]=f'{CACHE}/{i}_{part}.jpg'; curl(d[k[0]]['2k']['jpg']['url'],o[part])
    return o
def old(n,p): return Image.open(io.BytesIO(subprocess.run(['git','-C',ROOT,'show',f'{BASE}:assets/textures/{n}/{p}.webp'],check=True,capture_output=True).stdout)).convert('RGB')
def tiled(f,rep,turn,size):
    k=size//rep; a=np.asarray(Image.open(f).convert('RGB').resize((k,k),Image.LANCZOS)).astype(np.float32)/255
    if turn: a=np.rot90(a)
    return np.tile(a,(rep+1,rep+1,1))[:size,:size] if k*rep!=size else np.tile(a,(rep,rep,1))
def soft(im,size):
    """The painted texture's big shapes only, wrapped so it still tiles."""
    s=128; a=np.asarray(im.resize((s,s),Image.LANCZOS)); a=np.tile(a,(3,3,1))
    b=Image.fromarray(a).filter(ImageFilter.GaussianBlur(4)).resize((size*3,size*3),Image.BICUBIC).crop((size,size,size*2,size*2))
    return np.asarray(b).astype(np.float32)/255
def make(n):
    i,rep,turn,size,keep,con=T[n]; f=photo(i)
    if size%rep: size-=size%rep
    a=tiled(f['albedo'],rep,turn,size)**2.2; o=old(n,'albedo'); m=(np.asarray(o).astype(np.float32)/255)**2.2; mean=m.mean((0,1)); mean=np.maximum(mean,1e-4)
    lum=a@np.array([.2126,.7152,.0722],np.float32); r=(np.maximum(lum,.004)/lum.mean())**con
    # A third of the photo's own changes of hue, the rest is the game's.
    hue=(a/np.maximum(lum,.004)[...,None])/(a.mean((0,1))/lum.mean()); hue=np.clip(hue,.5,2)**.35
    st=np.clip((soft(o,size)**2.2)/mean,.3,3)**keep
    c=mean*r[...,None]*hue*st; c*=mean.mean()/c.mean()
    d=f'{ROOT}/assets/textures/{n}/'
    Image.fromarray((np.clip(c,0,1)**(1/2.2)*255).astype(np.uint8)).save(d+'albedo.webp',quality=86,method=5)
    v=tiled(f['normal'],rep,0,size)*2-1
    if turn: v=np.rot90(v).copy(); v[...,0],v[...,1]=-v[...,1].copy(),v[...,0].copy()
    v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-4)
    Image.fromarray(((v*.5+.5)*255).astype(np.uint8)).save(d+'normal.webp',quality=90,method=5)
    q=tiled(f['rough'],rep,turn,size)[...,0]; w=np.asarray(old(n,'rough')).astype(np.float32)[...,0].mean()/255
    q=np.clip(w+(q-q.mean())*.9,.05,1)
    Image.fromarray((q*255).astype(np.uint8)).convert('RGB').save(d+'rough.webp',quality=86,method=5)
    return n
if __name__=='__main__':
    names=sys.argv[1:] or list(T)
    for i in sorted({T[n][0] for n in names}): photo(i)
    with ProcessPoolExecutor(3) as p:
        for n in p.map(make,names): print(n,flush=True)
