"""Sculpts every person from data/people/<id>.json -> assets/models/people/<id>_<pose>.glb
Distance fields -> mesh -> armature + expression shapes. Usage: python3 tools/gen_people.py [id ...]
Replace a glb with a better one freely: keep the nodes `body`, `head_mesh`, `hair_mesh`, `hand_mesh_l`, `hand_mesh_r`, the bones, and the shape names."""
import numpy as np, json, os, sys, math, zlib
from skimage.measure import marching_cubes
from scipy import ndimage as nd
HERE=os.path.dirname(os.path.abspath(__file__)); DATA=HERE+'/../data/people'; OUT=HERE+'/../assets/models/people'
F=np.float32
def hexc(h): return np.array([(int(h[i:i+2],16)/255)**2.2 for i in (1,3,5)],F)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def ell(P,c,r):
    q=(P-np.array(c,F))/np.array(r,F); k0=np.linalg.norm(q,axis=-1); k1=np.linalg.norm(q/np.array(r,F),axis=-1); return k0*(k0-1)/np.maximum(k1,1e-6)
def cap(P,a,b,ra,rb=None):
    a=np.array(a,F);b=np.array(b,F);rb=ra if rb is None else rb;ba=b-a;t=np.clip(((P-a)@ba)/(ba@ba+1e-9),0,1);return np.linalg.norm(P-a-t[...,None]*ba,axis=-1)-(ra+(rb-ra)*t)
def rbox(P,c,h,r): q=np.abs(P-np.array(c,F))-np.array(h,F)+r; return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def grid(lo,hi,s):
    ax=[np.arange(l,h+s,s,dtype=F) for l,h in zip(lo,hi)]; return np.stack(np.meshgrid(*ax,indexing='ij'),-1)
def noise3(P,f,seed):
    r=np.random.default_rng(seed); g=r.random((16,16,16)).astype(F); q=(P*f)%16
    return nd.map_coordinates(g,[q[...,0],q[...,1],q[...,2]],order=1,mode='grid-wrap')
def deci(v,f,k):
    import bpy
    me=bpy.data.meshes.new('d'); me.from_pydata(v.tolist(),[],f.tolist()); ob=bpy.data.objects.new('d',me); bpy.context.scene.collection.objects.link(ob)
    m=ob.modifiers.new('d','DECIMATE'); m.ratio=k; e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    a=np.empty(len(e.vertices)*3,F); e.vertices.foreach_get('co',a); t=np.empty(len(e.loop_triangles)*3,np.int32); e.loop_triangles.foreach_get('vertices',t)
    bpy.data.objects.remove(ob); return a.reshape(-1,3),t.reshape(-1,3)
def mesh(D,lo,s,k=.14):
    v,f,n,_=marching_cubes(D,0,spacing=(s,)*3); a,b,c=v[f[:,0]],v[f[:,1]],v[f[:,2]]; f=f if np.einsum('ij,ij->i',a,np.cross(b,c)).sum()>0 else f[:,::-1]; return deci((v+np.array(lo)).astype(F),f,k)  # outward winding
def crisp(v,f,paint,n=3):
    """Splits edges that cross a colour border, so a collar has an edge instead of teeth."""
    for _ in range(n):
        c=paint(v); e=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); es=np.sort(e,1); u,inv=np.unique(es,axis=0,return_inverse=True); inv=inv.reshape(-1)
        cut=(np.abs(c[u[:,0]]-c[u[:,1]]).max(1)>.03)&(np.linalg.norm(v[u[:,0]]-v[u[:,1]],axis=1)>.0018); idx=np.full(len(u),-1); idx[cut]=len(v)+np.arange(cut.sum()); v=np.concatenate([v,(v[u[cut,0]]+v[u[cut,1]])/2]).astype(F)
        m=idx[inv].reshape(3,-1).T; out=[]
        for k in range(8):
            sel=((m>=0)@np.array([1,2,4]))==k; t=f[sel]; q=m[sel]
            if not len(t): continue
            A,B,C=t.T; x,y,z=q.T
            tri={0:[(A,B,C)],1:[(A,x,C),(x,B,C)],2:[(A,B,y),(A,y,C)],4:[(A,B,z),(z,B,C)],3:[(A,x,C),(x,y,C),(x,B,y)],6:[(A,B,z),(z,B,y),(z,y,C)],5:[(A,x,z),(x,B,z),(z,B,C)],7:[(A,x,z),(x,B,y),(z,y,C),(x,y,z)]}[k]
            out+= [np.stack(w,1) for w in tri]
        f=np.concatenate(out)
    return v,f
def norms(v,f):
    n=np.zeros_like(v);a=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
    for i in range(3): np.add.at(n,f[:,i],a)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)

# ---------------------------------------------------------------- head (centimetres, eyes at y=.55)
def head_sdf(P,L):
    g=L.get; m=lambda x:np.stack([np.abs(P[...,0]),P[...,1],P[...,2]],-1)
    Q=m(0); w=g('width',1.);jw=g('jaw',1.);age=g('age',.4);fat=g('fat',.0);ch=g('chin',1.);ck=g('cheek',1.);nl=g('nose',1.);nw=g('nose_w',1.);br=g('brow',.45 if g('sex')=='f' else 1.); soft=1. if g('sex')=='f' else 0.
    d=ell(P,(0,4.2,-1.4),(7.5*w,8.4,9.4)); d=smin(d,ell(P,(0,-1.6,2.0),(6.2*w,8.2,6.7)),2.5)
    d=smin(d,ell(P,(0,-6.9,2.3),(5.3*w*jw,3.9,5.3)),2.2); d=smin(d,cap(Q,(5.6*w*jw,-4.2,-.6),(3.0*jw,-8.6,3.6),1.6,1.5),1.8)
    d=smin(d,ell(P,(0,-9.2*(.94+.06*ch),5.9+.5*ch),(2.5*jw,1.7,1.75)),1.8)
    d=smin(d,ell(Q,(4.5*w,-1.9,4.9),(2.2+fat*.5,1.45+fat*.7,2.1*ck)),1.8)
    if fat>0: d=smin(d,ell(Q,(4.4,-5.6,3.4),(2.8*fat+.5,2.9*fat+.5,3.*fat+.5)),2.5); d=smin(d,ell(P,(0,-10.6,1.5),(4.6,2.2*fat+.4,4.6)),2.4)
    d=smin(d,cap(Q,(.6,2.15,7.55+.35*br),(4.7*w,2.5,5.9),.75*br+.25),1.1)
    d=smax(d,-ell(Q,(3.2,.5,8.95),(2.0-.1*soft,1.15-.1*soft,1.95-.25*soft)),1.15)
    if age>.3: d=smax(d,-ell(P,(0,-1.9,30),(0,0,0.01)) if False else d,.01)
    n=cap(P,(0,1.7,7.35),(0,-2.7*nl,9.5+.7*nl),.62*nw,.88*nw); n=smin(n,ell(P,(0,-2.95*nl,9.75+.7*nl),(1.05*nw,.92,1.05)),.7); n=smin(n,ell(Q,(1.28*nw,-3.3*nl,8.75+.2*nl),(.82,.78,1.05)),.55)
    n=smax(n,-ell(Q,(.62*nw,-4.05*nl,9.2+.3*nl),(.36,.42,.62)),.25); d=smin(d,n,.75)
    d=smin(d,ell(P,(0,-5.75,6.5),(3.3,1.9,1.75)),1.4)
    lp=g('lips',1.); u=np.abs(P[...,0]); arch=lambda h,z,c:np.stack([P[...,0],P[...,1]-h+.055*u*u*c,P[...,2]-z+.105*u*u],-1)
    d=smin(d,ell(arch(-5.28,7.98,.5),(0,0,0),(2.55,.42*lp,.62)),.32); d=smin(d,ell(arch(-6.2,7.95,-.35),(0,0,0),(2.1,.5*lp,.66)),.36)
    slit=ell(np.stack([P[...,0],P[...,1]+5.72+.02*u*u,P[...,2]+.09*u*u],-1),(0,0,7.9),(2.45,.13,1.5)); d=smax(d,-slit,.12)
    d=smax(d,-cap(P,(0,-4.1,9.0),(0,-4.8,8.7),.16),.35); d=smax(d,-ell(P,(0,-7.35,8.6),(1.7,.35,.8)),.8)
    e=ell(Q,(7.55*w,-.5,-1.0),(.75,3.0,1.75)); e=smax(e,-ell(Q,(8.35*w,-.3,-.75),(.5,2.15,1.1)),.4); e=smin(e,ell(Q,(7.6*w,-.7,.35),(.45,.7,.5)),.4); d=smin(d,e,.5)
    if age>.2:
        d=smax(d,-cap(Q,(1.95,-3.5,8.35),(3.35,-6.6,6.95),.1+.13*age,.08),.55+.2*age); d=smax(d,-cap(Q,(1.9,-1.2,7.75),(4.0,-1.35,6.4),.12*age,.06),.6)
        if age>.5:
            d=smin(d,ell(Q,(3.1,-.95,7.15),(1.25,.45,.5)),.5); d=smax(d,-cap(Q,(3.1,-7.0,6.2),(3.35,-9.2,4.6),.16*age,.1),.7)
    d=smin(d,cap(P,(0,-6,-2.2),(0,-19,-3.6),5.0*g('neck',1.),5.6*g('neck',1.)),1.8)
    d=smin(d,cap(Q,(4.6,-7,-2.2),(1.6,-17.5,1.5),1.0,.8),1.6)
    if g('sex')=='m': d=smin(d,ell(P,(0,-12.6,2.2),(.9,1.1,1.0)),1.)
    if age>.35:
        fr=ss(3.4,4.4,P[...,1])*ss(8.6,7,P[...,1])*ss(3,6,P[...,2]); d=d+fr*.055*age*np.sin(P[...,1]*4.6+.12*P[...,0]**2*.3)
        cf=ss(4.6,5.6,Q[...,0])*ss(3.2,4.6,P[...,2])*ss(2.2,.8,np.abs(P[...,1]-.3)); d=d+cf*.05*age*np.sin((P[...,1]-.3)*6)
    return d
EYE=(3.2,.55,6.85); ER=1.27
def crook(v,L):
    """Pushes a finished head out of true. Eye centres barely move, so eyeballs still fit."""
    k=L.get('crook',.6); r=np.random.default_rng(zlib.crc32(L['id'].encode())); a=r.uniform(.5,1,5)*np.sign(r.uniform(-1,1,5))*k
    x,y,z=v.T; o=v.copy(); f=ss(3,7,z); low=ss(-1.5,-8.5,y)
    o[:,0]+=a[0]*.6*low*ss(-13.5,-10,y)+a[1]*.5*f*np.exp(-((y+2.2)**2)/5)*np.exp(-x*x/5)
    o[:,1]+=a[2]*.13*x*f*np.exp(-((y+5.7)**2)/3.5)+a[3]*.1*x*f*np.exp(-((y-3.1)**2)/1.6)
    o[:,2]+=a[4]*.07*x*ss(-9.5,-6,y)*ss(8,0,y)*ss(0,4,z)*ss(1.,3.,np.abs(np.abs(x)-3.2)+np.abs(y-.5))
    return o
def jaww(p):
    """How much each point belongs to the jaw."""
    x,y,z=np.abs(p[:,0]),p[:,1],p[:,2]; line=-5.72-.02*x*x
    front=ss(6.2,7.2,z)*ss(3.0,2.2,x); hard=(y<line).astype(float); soft=ss(-3.2,-7.2,y)*ss(-3.5,1.5,z)*ss(-13.5,-10.2,y)
    return soft*(1-front)+hard*front*ss(-13.5,-10.2,y)
def shapes(p):
    x,y,z=p.T; ax=np.abs(x); s=np.sign(x); o={}; Z=np.zeros_like(p)
    face=ss(2.5,5,z)
    w=jaww(p); a=math.radians(11); q=p-np.array([0,-1.5,-.5]); r=np.stack([q[:,0],q[:,1]*math.cos(a)-q[:,2]*math.sin(a)*1.0,q[:,1]*math.sin(a)*1+q[:,2]*math.cos(a)],1)
    r=np.stack([q[:,0],q[:,1]*math.cos(a)-q[:,2]*math.sin(a),q[:,1]*math.sin(a)+q[:,2]*math.cos(a)],1); o['jaw']=(r-q)*w[:,None]
    mc=np.exp(-((ax-2.5)**2+(y+5.7)**2)/3.2)*face; ckk=np.exp(-((ax-4.2)**2+(y+2.6)**2)/5)*face
    d=Z.copy(); d[:,0]=s*(.62*mc+.12*ckk); d[:,1]=.6*mc+.42*ckk; d[:,2]=-.25*mc+.22*ckk; o['smile']=d
    d=Z.copy(); d[:,1]=-.55*mc; d[:,0]=-s*.15*mc; o['frown_mouth']=d
    m2=np.exp(-(ax**2/5+(y+5.72)**2/1.1))*ss(6,7.4,z); d=Z.copy(); d[:,1]=-(y+5.72)*.42*m2; d[:,2]=-.35*m2; o['press']=d
    d=Z.copy(); d[:,0]=-x*.28*m2; d[:,2]=.5*m2; o['round']=d
    b=np.exp(-((y-2.9)**2)/3.2)*ss(6,4.2,ax)*face; inn=np.exp(-(ax-1.3)**2/2.2); ot=np.exp(-(ax-4)**2/2.5)
    d=Z.copy(); d[:,1]=.75*b; o['brow_up']=d
    d=Z.copy(); d[:,1]=-.42*b*(.4+inn); d[:,0]=-s*.28*b*inn; d[:,2]=.12*b*inn; o['brow_down']=d
    d=Z.copy(); d[:,1]=b*(.75*inn-.25*ot); d[:,0]=-s*.14*b*inn; o['brow_worry']=d
    nk=np.exp(-((y+12.6)**2)/3)*np.exp(-x**2/3)*ss(0,2,z); d=Z.copy(); d[:,1]=1.1*nk; d[:,2]=.15*nk; o['swallow']=d
    return o
def head_color(p,n,L):
    x,y,z=p.T; ax=np.abs(x); base=hexc(L.get('skin','#c89a7c')); c=np.tile(base,(len(p),1)); age=L.get('age',.4); fl=L.get('ruddy',.5)
    def mix(col,w): nonlocal c; w=np.clip(w,0,1)[:,None]; c=c*(1-w)+np.array(col,F)*w
    red=base*np.array([1.05,.62,.55]); dark=base*np.array([.55,.42,.42]); f=ss(2,5,z)
    mix(red,.55*fl*np.exp(-((ax-4.4)**2+(y+2.6)**2)/5)*f); mix(red,.6*fl*np.exp(-(ax**2+(y+3)**2)/2.6)*ss(8,9.4,z)); mix(red,.4*np.exp(-((ax-7.8)**2)/1.5)*ss(3,1,z))
    mix(dark,(.42+.25*age)*np.exp(-((ax-3.1)**2/3+(y-.5)**2/1.5))*f); mix(dark,.3*age*np.exp(-((ax-2.9)**2/2.4+(y+1.1)**2/.35))*f)
    lipc=hexc(L['lipstick']) if 'lipstick' in L else base*np.array([.82,.46,.45])
    lw=np.exp(-(np.maximum(0,np.abs(y+5.72+.02*ax**2)-.3)**2)/.12)*ss(2.7,2.1,ax)*ss(6.6,7.3,z+.09*ax*ax); mix(lipc,lw*(.9 if 'lipstick' in L else .75))
    mix(np.array([.02,.005,.005]),np.exp(-((y+5.72+.02*ax**2)/.13)**2)*ss(2.5,2.2,ax)*ss(8.35-.11*0,7.7,z+.105*ax*ax)*(z>5)*(ax<2.5))
    if L.get('stubble',0): mix(base*np.array([.42,.42,.46]),L['stubble']*.7*ss(-3.6,-5.8,y)*ss(-13,-10.5,y)*ss(-1,2.5,z)*(1-lw)+L['stubble']*.5*np.exp(-((y+4.7)**2)/.5)*ss(3,2,ax)*f*(1-lw))
    c*=(1+.10*noise3(p,.55,3)-.05)[:,None]*(1+.10*noise3(p,2.1,4)-.05)[:,None]
    if L.get('freckles'): mix(base*.55,L['freckles']*(noise3(p,3.3,9)>.72)*np.exp(-((y+1.6)**2)/5)*f*.6)
    if 'wound' in L and L['wound']:
        r=np.sqrt((x+6.4)**2+((y-3.8)*.9)**2+((z-3.6)*.8)**2)+.9*noise3(p,1.3,5)-.45; mix(hexc('#3a0808'),ss(2.2,.8,r)); mix(hexc('#5a1210'),.8*ss(.6,0,np.abs(x+6.3+.2*np.sin(y))-.35)*(y<4)*(y>-9)*ss(-1,2,z)*ss(6,4,z)); mix(hexc('#4a3040'),.5*ss(4.2,2.2,r))
    if L.get('dead'): g=c.mean(1,keepdims=True); c=c*.45+g*np.array([.98,.97,.86])*.62
    return c
def hair_sdf(P,L):
    st=L.get('hair','short'); w=L.get('width',1.); x,y,z=P[...,0],P[...,1],P[...,2]; ax=np.abs(x)
    if st=='bald': return None
    th=L.get('hair_thick',.7); an=np.arctan2(x,z+1.4)
    # combed clumps follow the parting
    part=L.get('part',2.); fl=np.sin((x-part)*2.1+y*.35+np.sin(z*.6)*1.2)*.16+np.sin((x-part)*4.7+z*.5)*.07
    d=ell(P,(0,4.4,-1.6),(7.5*w+th,8.4+th*1.25,9.4+th))+fl
    hl=L.get('hairline',7.2); front=hl+.9-.028*x*x+1.0*np.exp(-((x-part)/.9)**2)-1.1*np.exp(-((np.abs(x-part*.4)-3.6)/1.5)**2)*(L.get('sex')=='f')+.3*np.sin(x*3.1+part)
    face=np.where(z>-.2,(front-y)*.75,-9.); side=np.where(z>-.2,-9.,(-3.2 if st in('short','sides','slick') else -5.5)-y)
    burn=np.where((z>-.2)&(z<2.6)&(ax>5.6),-3.0-y,9.); face=np.minimum(face,np.maximum(burn,(z-2.4+.18*np.maximum(y,0)))) if st!='sides' else np.where(z>-.2,z-1.7+.12*np.maximum(0,y),-9.)
    d=smax(d,np.maximum(face,side),.5)
    if st=='sides': d=smax(d,(y-3.8-.0*z),.8)
    if st=='slick': d=smin(d,ell(P,(0,8.8,1.2),(5.5*w,3.6,6.5))+fl,1.8); d=smax(d,(front-y)*.8*np.where(z>1,1,0)-np.where(z>1,0,9),.5)
    if st=='bun': d=smin(d,ell(P,(0,6.5,-11.6),(3.6,3.4,2.9))+np.sin(np.arctan2(y-6.5,x)*7+z*2)*.13,.6)
    if st=='topbun': d=smin(d,ell(P,(0,13.6,-3.4),(3.4,2.9,3.4))+np.sin(np.arctan2(z+3.4,x)*8+y*2)*.13,.6)
    if st in('bob','long','waves'):
        ln={'bob':-8.5,'long':-15,'waves':-10.5}[st]; q=np.stack([x,np.clip(y,ln,4.2),z],-1); wv=(np.sin(y*.95+an*2)*.45 if st=='waves' else 0)
        curt=np.hypot(x/(7.75*w+wv+.05*np.maximum(-y,0)),(z+1.6)/(9.9+wv*.5))*8.8-8.8; curt=np.maximum(np.abs(curt+.5)-.85,np.maximum(y-5,ln-y)); curt=np.maximum(curt,(z-(2.6 if st!='bob' else 3.4)+.02*y*y*0))
        d=smin(d,curt+np.sin(an*21)*.12+fl*.4,1.1)
    if st=='curls':
        s=1.65; q=P/s; cell=np.floor(q); fr=q-cell-.5; r=noise3(cell,1.0,11)*.45; ball=(np.linalg.norm(fr,axis=-1)-.42-r*.4)*s; shell=np.maximum(ell(P,(0,4.6,-1.6),(8.6*w,9.6,10.5)),np.maximum(face,np.where(z>-.2,-9.,-5-y))); d=smin(d,np.maximum(ball,shell),.5)
    if st=='fringe': d=smin(d,np.maximum(np.abs(ell(P,(0,4.4,-1.4),(7.7*w,8.8,9.9)))-.5,np.maximum(np.maximum(3.2-y,z*-1+4.5),y-9)),.5)
    return d
def brow_sdf(P,L):
    Q=np.stack([np.abs(P[...,0]),P[...,1],P[...,2]],-1); t=L.get('brow_thick',.42); h=2.55+L.get('brow_h',0); br=.32*L.get('brow',1.)
    d=np.minimum(cap(Q,(1.15,h-.1,8.35+br),(3.3,h+.55,7.85+br),t,t*.85),cap(Q,(3.3,h+.55,7.85+br),(5.1,h-.1,6.35+br),t*.85,t*.3)); return d+np.sin(Q[...,0]*9+Q[...,1]*7)*.05
def facial_sdf(P,L,H):
    x,y,z=P[...,0],P[...,1],P[...,2]; ax=np.abs(x); d=None
    if L.get('moustache'): d=np.minimum(cap(np.stack([ax,y,z],-1),(.35,-4.6,9.0),(2.9,-5.35,7.6),.52,.22),9)+np.sin(x*8)*.05
    if L.get('beard'):
        m=np.maximum(np.maximum(H-.75-.5*noise3(P,1.2,2),y+4.6+.25*np.maximum(0,2.6-ax)*np.where(y>-7.3,1.2,0)),np.maximum(-1.5-z,-12.5-y)); lips=ell(P,(0,-5.8,8.6),(2.5,1.15,1.6)); m=smax(m,-lips,.3); d=m if d is None else smin(d,m,.3)
    return d

# ---------------------------------------------------------------- hands (centimetres; wrist at origin, fingers along -Y, palm faces +Z of hand space)
def hand_mesh(L,curl,side):
    lo=(-7,-21,-7);s=.21;P=grid(lo,(7,3,7),s); k=1.08*L.get('hand',1.); P=P/k; fat=1+L.get('fat',0)*.25; kn=L.get('knuckle',0.)
    d=rbox(P,(0,-5.6,0),(3.9*fat,4.4,1.35),1.25); d=smin(d,cap(P,(0,3.5,-.2),(0,-1.5,0),2.55*fat,2.7),1.4); d=smin(d,ell(P,(2.4,-3.6,.9),(1.7,2.6,1.35)),1.)
    Ls=[(2.9,-9.4,7.2,.86),(.98,-9.9,8.1,.88),(-.95,-9.7,7.5,.84),(-2.75,-9.0,6.0,.74)]
    tips=[]
    for i,(x,y,l,r) in enumerate(Ls):
        a=curl[i] if isinstance(curl,(list,tuple)) else curl; r=r*fat; p=np.array([x,y,-.15]);ang=.12+a*.55; sp=(x)*.022
        for j,(f,rr) in enumerate(((.46,1.),(.3,.93),(.24,.84))):
            q=p+np.array([sp*l*f*2,-math.cos(ang)*l*f,math.sin(ang)*l*f]); d=smin(d,cap(P,p,q,r*rr,r*rr*.93),.42 if j==0 else .16)
            if j==0 and kn: d=smin(d,ell(P,p+np.array([0,.1,-.55]),(.8,.8,.5*kn)),.4)
            p=q;ang+=a*(.95 if j==0 else .7)
        tips.append((p,ang,r))
    tc=L.get('_thumb',.4); a=np.array([3.2,-3.6,.7]);b=a+np.array([2.0-tc*1.2,-3.0,.9+tc*1.0]);c=b+np.array([.35-tc*1.3,-2.7,.4+tc*.7]); d=smin(d,cap(P,a,b,1.15*fat,1.0),.8); d=smin(d,cap(P,b,c,.98,.74),.2)
    v,f=mesh(d*k,lo,s,.2); base=hexc(L.get('skin','#c89a7c')); col=np.tile(base,(len(v),1)); q=v/k
    red=base*np.array([1.0,.6,.55])
    for p,ang,r in tips+[(c,1.2,.8)]:
        w=np.exp(-((q-p)**2).sum(1)/1.6)[:,None]*.4; col=col*(1-w)+red*w
        nn=np.array([0,-math.sin(ang)*0,-1.]) ; bk=np.array([0,-math.sin(ang),-math.cos(ang)]); np_=p+bk*r*.72; m=(((q-np_)**2).sum(1)<(r*.62)**2)[:,None]*.75; nc=hexc(L['nails']) if 'nails' in L else base*np.array([1.05,.85,.8]); col=col*(1-m)+nc*m
    for x,y,l,r in Ls: w=np.exp(-(((q-np.array([x,y+.2,-1.1]))**2).sum(1))/1.1)[:,None]*(.35+.4*kn); col=col*(1-w)+red*w
    if L.get('dead'): col=col*.4+col.mean(1,keepdims=True)*.6
    for mk in L.get('marks_'+('l' if side>0 else 'r'),[]):
        
        if 'band' in mk: m=(q[:,1]>mk['band'][0])&(q[:,1]<mk['band'][1]); col[m]=col[m]*np.array(mk['mul']); continue
        ct=np.array(mk['at']); col[((q-ct)**2).sum(1)<mk['r']**2]=hexc(mk['c'])
    v=v.copy(); v[:,0]*=side; f=f if side>0 else f[:,::-1]
    return v/100,f,col

# ---------------------------------------------------------------- bodies (metres)
def mir(a): return (-a[0],a[1],a[2])
def pose(name,h,L):
    s=h/1.76
    P={'stand':dict(pel=(0,.95,0),chest=(0,1.27,.0),neck=(0,1.47,-.02),head=(0,1.635,.02),sh=(.185,1.415,-.02),el=(.255,1.15,-.05),wr=(.235,.91,.05),hip=(.09,.92,0),kn=(.105,.5,.02),an=(.11,.09,-.02))}
    P['clasp']=dict(P['stand'],el=(.265,1.15,.0),wr=(.055,1.0,.205)); P['clip']=dict(P['stand'],el=(.25,1.15,-.02),wr=(.235,.91,.05),el_o=(-.245,1.14,.0),wr_o=(-.1,1.1,.23))
    P['cross']=dict(P['stand'],el=(.25,1.19,.06),wr=(-.09,1.22,.19),el_o=(-.25,1.17,.06),wr_o=(.09,1.16,.215)); P['pockets']=dict(P['stand'],el=(.285,1.16,-.07),wr=(.2,.93,.06))
    P['sit_low']=dict(pel=(0,.52,0),chest=(0,.83,-.03),neck=(0,1.02,-.03),head=(0,1.185,.025),sh=(.185,.965,-.03),el=(.25,.72,.05),wr=(.075,.635,.27),hip=(.09,.5,.02),kn=(.12,.52,.47),an=(.12,.09,.45))
    P['sit']=P['sit_low']; P['sit_knees']=dict(P['sit_low'],chest=(0,.8,.09),neck=(0,.97,.15),head=(0,1.11,.235),sh=(.19,.93,.13),el=(.25,.7,.33),wr=(.07,.56,.52),kn=(.19,.52,.46),an=(.19,.09,.44))
    P['type']=dict(P['sit_low'],el=(.23,.72,.05),wr=(.09,.74,.3)); P['slump']=dict(pel=(0,.52,.02),chest=(0,.82,-.12),neck=(0,1.01,-.17),head=(.045,1.16,-.1),sh=(.185,.94,-.16),el=(.3,.68,-.08),wr=(.36,.5,.14),hip=(.09,.5,.04),kn=(.17,.5,.48),an=(.15,.09,.52),el_o=(-.27,.68,-.04),wr_o=(-.12,.6,.22))
    p=P[name]; return {k:np.array(v,float)*s for k,v in p.items()},s
def body(L,pname):
    J,s=pose(pname,L.get('h',1.72),L); S={}
    for k in('sh','el','wr','hip','kn','an'): S[k+'_l']=J[k]; S[k+'_r']=J.get(k+'_o',np.array(mir(J[k])))
    fem=L.get('sex')=='f'; fat=L.get('fat',0.); b=L.get('build',1.); o=L['outfit']; kind=o['kind']; sit=pname.startswith('sit') or pname in('slump','type')
    lo=np.array([-.52,-.02,-.36]);hi=np.array([.52,J['neck'][1]+.12,.68 if sit else .42]);st=.0068;P=grid(lo,hi,st); x,y,z=P[...,0],P[...,1],P[...,2]
    pel,ch,nk=J['pel'],J['chest'],J['neck']; up=(nk-pel);up/=np.linalg.norm(up); mid=pel*.55+ch*.45
    wst=(.128 if fem else .15)*b+fat*.075; chw=(.155 if fem else .178)*b+fat*.03; hpw=(.168 if fem else .15)*b+fat*.05
    lk=(1.0 if kind in('dress','shirt','vest') else 1.09)
    d=ell(P,pel,(hpw*lk,.15,(.125+fat*.05)*lk)); d=smin(d,ell(P,mid+np.array([0,0,fat*.05]),(wst*lk,.17,(.108+fat*.09)*lk)),.09); d=smin(d,ell(P,ch,(chw*lk,.185,.118*b*lk+fat*.03)),.07)
    if fem: d=smin(d,np.minimum(ell(P,ch+np.array([.07,-.03,.085]),(.066,.07,.058)),ell(P,ch+np.array([-.07,-.03,.085]),(.066,.07,.058))),.05)
    for q in'lr': d=smin(d,cap(P,nk-np.array([0,.03,0]),S['sh_'+q],.05,.05*b*lk),.05)
    a=None
    for q in'lr':
        slv=1.12 if kind!='vest' else .95; A=smin(cap(P,S['sh_'+q],S['el_'+q],.06*b*slv,.05*b*slv),cap(P,S['el_'+q],S['wr_'+q],.05*b*slv,(.041 if kind not in('coat','labcoat') else .048)*slv),.022)
        w=S['wr_'+q];e=S['el_'+q];u=(w-e)/np.linalg.norm(w-e); A=np.maximum(A,(P-w)@u+.012); a=A if a is None else np.minimum(a,A)
    legs=None
    for q in'lr':
        G=smin(cap(P,S['hip_'+q],S['kn_'+q],.092*b+fat*.03,.066*b),cap(P,S['kn_'+q],S['an_'+q],.066*b,.052),.03); G=np.maximum(G,S['an_'+q][1]-.01-y); legs=G if legs is None else smin(legs,G,.02)
    top=smin(d,a,.03)
    skirt=None
    if kind in('dress','coat','labcoat','apron','robe'):
        ln=o.get('length',.42)*s
        if sit:
            K=(S['kn_l']+S['kn_r'])/2; q=np.stack([np.maximum(np.abs(x)-.09,0),y,z],-1); skirt=smin(cap(q,(0,pel[1],0),(0,K[1]+.005,K[2]),.105,.088),cap(q,(0,K[1],K[2]+.005),(0,ln+.05,K[2]+.02),.09,.1),.04); skirt=np.maximum(skirt,ln-y) if kind!='coat' else skirt
        else:
            t=np.clip((pel[1]-y)/(pel[1]-ln),0,1); an=np.arctan2(x,z); R=(hpw+.012)*lk*(1+t*(.42 if kind in('dress','robe') else .2)); RZ=(.135+fat*.05)*lk*(1+t*(.55 if kind in('dress','robe') else .3)); f=1+.045*t*np.sin(an*9+1.3*np.sin(an*2)); skirt=(np.hypot(x/(R*f),z/(RZ*f))-1)*RZ; skirt=np.maximum(skirt,np.maximum(y-pel[1]-.05,ln-y))
            if kind!='dress' and kind!='robe': skirt=np.maximum(skirt,-(np.hypot(x/(R*f-.02),z/(RZ*f-.02))-1)*RZ) if False else skirt
        top=smin(top,skirt,.05)
    # folds gather at joints and run across limbs
    seed=zlib.crc32(L['id'].encode())&255; W=P+.05*np.stack([noise3(P,7,seed),noise3(P,7,seed+1),noise3(P,7,seed+2)],-1)
    rd=np.abs(noise3(W*np.array([1,1.9,1],F),13,seed)-.5)*2; r2=np.abs(noise3(W*np.array([1,.35,1],F),17,seed+5)-.5)*2
    jd=np.minimum.reduce([np.linalg.norm(P-S[k],axis=-1) for k in S if k[:2] in('el','kn','hi')]+[np.linalg.norm(P-mid,axis=-1)]); amp=.0035+.0085*np.exp(-(jd/.1)**2); fold=(rd**1.5)*amp*2
    if skirt is not None: fold=np.where(y<pel[1],(r2**1.4)*.012,fold)
    V0=o.get('v',.0); fr=(z>ch[2]+.02); yb=ch[1]-.12*s+V0; xv=np.maximum(0,(y-yb))*.42
    jac=kind in('suit','coat','labcoat','jacket'); inV=fr&(y>yb)&(np.abs(x)<xv)&(y<nk[1]+.02); lap=fr&(y>yb-.01)&(np.abs(x)>=xv)&(np.abs(x)<xv+.045*(1-.35*(y-yb)/.3))&(y<nk[1]+.0)
    top=top+fold
    if jac: top=top+.014*ss(-.004,.006,(xv-np.abs(x)))*fr*(y>yb)*(y<nk[1]+.02)-.006*lap; seam=fr&(np.abs(x-.004)<.004)&(y<=yb); top=np.where(seam,top+.006,top)
    col_r=np.linalg.norm(np.stack([x-nk[0],(z-nk[2])*1.0],-1),axis=-1); collar=np.maximum(np.abs(col_r-.068)-.008,np.abs(y-(nk[1]+.012)-(.0-.25*(z-nk[2])))-.026); top=np.minimum(top,collar) if o.get('collar',True) else top
    out=[]
    v,f=mesh(top,lo,st)
    def paint(v):
        c=np.tile(hexc(o['color']),(len(v),1)); X,Y_,Z=v.T; shirt=hexc(o.get('shirt','#b9b2a0'))
        fr=(Z>ch[2]+.02);xv=np.maximum(0,(Y_-yb))*.42; inV=fr&(Y_>yb)&(np.abs(X)<xv)
        cr=np.hypot(X-nk[0],Z-nk[2]); isc=(cr<.079)&(Y_>nk[1]-.03)
        if jac:
            c[inV]=shirt; c[isc]=shirt
            if 'tie' in o: c[inV&(np.abs(X)<.014+.05*np.clip(nk[1]-.03-Y_,0,.22))]=hexc(o['tie']); c[isc&(np.abs(X)<.017)&(Z>nk[2]+.05)]=hexc(o['tie'])
            for i in range(o.get('buttons',2)): c[((X-.02)**2+(Y_-(yb-.03-i*.1))**2<.0085**2)&fr]=hexc(o.get('button_c','#0c0b0a'))
        elif 'collar_c' in o: c[isc]=hexc(o['collar_c'])
        if kind=='apron' or 'apron' in o: m=(Z>.0)&(np.abs(X)<.15+.05*(Y_<pel[1]))&(Y_<ch[1]+.06); c[m]=hexc(o.get('apron','#b8b09c'))
        if kind=='vest': m=np.minimum(np.linalg.norm(v-S['sh_l'],axis=1),np.linalg.norm(v-S['sh_r'],axis=1))
        if o.get('tie') and not jac: c[fr&(np.abs(X)<.014+.05*np.clip(nk[1]-.03-Y_,0,.3))&(Y_>ch[1]-.16)&(Y_<nk[1])]=hexc(o['tie'])
        if 'vest_c' in o:
            dv=np.minimum.reduce([np.abs(X)]); arm=np.minimum.reduce([cap(v,S['sh_'+q],S['el_'+q],.0) for q in'lr']+[cap(v,S['el_'+q],S['wr_'+q],.0) for q in'lr']); c[(arm>.085)&~(inV)&(Y_>pel[1]-.06)&(Y_<nk[1]-.03)]=hexc(o['vest_c'])
        if o.get('hem_wet'): w=ss(ln+.2,ln+.02,Y_)[:,None]; c=c*(1-.6*w)
        return c
    v,f=crisp(v,f,paint); c=paint(v)
    out.append(('cloth',v,f,c))
    if kind not in('dress','robe') or not sit:
        lg=legs+(rd**1.5)*(.004+.008*np.exp(-(jd/.09)**2))*2; lo2=lo.copy(); m=int(max(2,(pel[1]+.06-lo[1])/st)); v,f=mesh(lg[:,:m,:],lo,st); lc=hexc(o.get('legs','#1a1b1e')) if not o.get('bare_legs') else hexc(L['skin']); out.append(('cloth' if not o.get('bare_legs') else 'skin',v,f,np.tile(lc,(len(v),1))))
    elif sit: 
        v,f=mesh(legs[:,:int(ln/st)+6,:],lo,st); out.append(('cloth',v,f,np.tile(hexc(o.get('legs','#2a2422')),(len(v),1))))
    # shoes
    for q in'lr':
        if L.get('no_foot_'+q): continue
        a_=S['an_'+q]; lo3=a_+np.array([-.08,-.1*s-.0,-.1]); lo3[1]=-.012; Q=grid(lo3,a_+np.array([.08,.07,.24]),.004); tw=np.array([.012 if q=='l' else -.012,0,0])
        D=smin(cap(Q,a_+np.array([0,.02,0]),(a_[0],.05,a_[2]-.005),.043,.045),ell(Q,(a_[0]+tw[0],.036,a_[2]+.115),(.046,.036,.075)),.05); D=smin(D,ell(Q,(a_[0],.045,a_[2]+.04),(.04,.045,.1)),.03); D=smax(D,-Q[...,1]+.004,.004)
        if L.get('barefoot'):
            for i,(tx,tz,tr) in enumerate(((-.03,.186,.015),(-.008,.19,.0115),(.01,.183,.011),(.026,.173,.0105),(.039,.16,.01))): D=smin(D,ell(Q,(a_[0]+(tx if q=='l' else -tx),.016,a_[2]+tz-.0),(tr,tr*.9,.024)),.006)
        else: sole=np.maximum(np.maximum(ell(Q,(a_[0]+tw[0]*.6,.01,a_[2]+.07),(.053,.05,.142)),Q[...,1]-.016),-Q[...,1]); D=np.minimum(D,sole)
        v,f=mesh(D,lo3,.004); out.append((('foot_'+q) if L.get('barefoot') else 'cloth',v,f,np.tile(hexc(L['skin'] if L.get('barefoot') else o.get('shoes','#120d0b')),(len(v),1))*(.62 if L.get('dead') and L.get('barefoot') else 1)))
    if L.get('dead'):
        out=[(m,v,f,c*.6+c.mean(1,keepdims=True)*.4 if m!='cloth' else c) for m,v,f,c in out]
    return J,S,s,out
def basis(y,zhint):
    y=y/np.linalg.norm(y); z=zhint-(zhint@y)*y; z/=np.linalg.norm(z); x=np.cross(y,z); return np.stack([x,y,z],1)

def build(pid,L,pname,out):
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True); L=dict(L,id=pid)
    conv=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)   # game (y up, +z front) -> blender
    J,S,s,parts=body(L,pname); hs=1.05*L.get('head',1.)/100
    arm=bpy.data.armatures.new('rig'); ao=bpy.data.objects.new('Rig',arm); bpy.context.scene.collection.objects.link(ao); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
    B={}
    def bone(n,a,b,p=None):
        e=arm.edit_bones.new(n); e.head=Vector((a[0],-a[2],a[1])); e.tail=Vector((b[0],-b[2],b[1]))
        if (e.tail-e.head).length<.02: e.tail=e.head+Vector((0,0,.05))
        if p: e.parent=arm.edit_bones[p]
        B[n]=(np.array(a,float),np.array(b,float))
    bone('hips',J['pel'],J['pel']+np.array([0,.1,0])); bone('chest',J['pel']+np.array([0,.12*s,0]),J['neck'],'hips'); bone('neck',J['neck'],J['head']-np.array([0,.04,0]),'chest'); bone('head',J['head']-np.array([0,.06,.02]),J['head']+np.array([0,.1,-.02]),'neck')
    for q in'lr': bone('arm_'+q,S['sh_'+q],S['el_'+q],'chest'); bone('fore_'+q,S['el_'+q],S['wr_'+q],'arm_'+q); d=S['wr_'+q]-S['el_'+q]; bone('hand_'+q,S['wr_'+q],S['wr_'+q]+d/np.linalg.norm(d)*.08,'fore_'+q)
    for q in'lr': bone('thigh_'+q,S['hip_'+q],S['kn_'+q],'hips'); bone('shin_'+q,S['kn_'+q],S['an_'+q],'thigh_'+q)
    bpy.ops.object.mode_set(mode='OBJECT')
    for i,n in enumerate(('person_skin','person_cloth','person_hair')): bpy.data.materials.new(n)
    def add(name,mat,v,f,c,weights=None,keys=None,parent_bone=None):
        me=bpy.data.meshes.new(name); me.from_pydata(conv(v).tolist(),[],f.tolist()); me.materials.append(bpy.data.materials[mat]); at=me.color_attributes.new('Color','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.concatenate([np.clip(c,0,1),np.ones((len(c),1))],1).astype(F).ravel())
        me.color_attributes.active_color=at; me.color_attributes.render_color_index=0; me.polygons.foreach_set('use_smooth',[True]*len(f)); ob=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(ob); ob.parent=ao
        for bn,w in weights.items():
            g=ob.vertex_groups.new(name=bn); w=np.round(w,2)
            for val in np.unique(w):
                if val>0: g.add(np.nonzero(w==val)[0].tolist(),float(val),'REPLACE')
        ob.modifiers.new('rig','ARMATURE').object=ao
        if keys:
            ob.shape_key_add(name='Basis')
            for kn,dv in keys.items():
                k=ob.shape_key_add(name=kn); k.data.foreach_set('co',conv(v+dv).astype(F).ravel()); k.value=0
        return ob
    # body weights
    for mat in('cloth','skin','foot_l','foot_r'):
        ps=[p for p in parts if p[0]==mat]
        if not ps: continue
        n=0;fs=[]
        for p in ps: fs.append(p[2]+n); n+=len(p[1])
        v=np.concatenate([p[1] for p in ps]);f=np.concatenate(fs);c=np.concatenate([p[3] for p in ps]); W={}
        seg={'hips':cap(v,J['pel']-np.array([0,.02,0]),J['pel'],.13),'chest':cap(v,J['pel']+np.array([0,.2*s,0]),J['neck']-np.array([0,.08,0]),.13)}
        for q in'lr': seg['arm_'+q]=cap(v,S['sh_'+q]+(S['el_'+q]-S['sh_'+q])*.2,S['el_'+q],.055); seg['fore_'+q]=cap(v,S['el_'+q],S['wr_'+q],.05); h_,k_,a_=S['hip_'+q],S['kn_'+q],S['an_'+q]; seg['thigh_'+q]=cap(v,h_+(k_-h_)*.22,k_,.08); seg['shin_'+q]=np.minimum(cap(v,k_+(a_-k_)*.08,a_,.06),cap(v,a_-np.array([0,.05,0]),a_+np.array([0,-.05,.13]),.045))
        E={k:np.exp(-np.maximum(d,-.02)/.022) for k,d in seg.items()}; T=sum(E.values())+1e-9; W={k:e/T for k,e in E.items()}
        add({'cloth':'body','skin':'legs'}.get(mat,'mesh_'+mat),'person_'+('cloth' if mat=='cloth' else 'skin'),v,f,c,W)
    H=J['head']; to=lambda p:p*hs+H
    tilt=L.get('tilt')
    P=grid((-10.5,-19,-13),(10.5,14,12.5),.27); D=head_sdf(P,L); v,f=mesh(D,(-10.5,-19,-13),.27,.32); keep=v[:,1]>-18.7; n=norms(v,f); c=head_color(v,n,L); ks={k:d*hs for k,d in shapes(v).items()}
    nw=ss(-9,-15,v[:,1])*ss(3.,-2.,v[:,2]+0*v[:,1]); nw=np.maximum(nw,ss(-12.5,-15.5,v[:,1])); add('head_mesh','person_skin',to(crook(v,L)),f,c,{'head':1-nw,'neck':nw},ks)
    hv=[];hf=[];hc=[];n0=0; hcol=hexc(L.get('hair_c','#2a1d14'))
    lo=(-11.5,-17,-16);G=grid(lo,(11.5,18,12.5),.34); hd=hair_sdf(G,L)
    P2=grid((-7,-1,3),(7,6,11),.11)
    for D_,l_,s_,cc in((hd,lo,.34,hcol),(brow_sdf(P2,L),(-7,-1,3),.11,hexc(L.get('brow_c',L.get('hair_c','#2a1d14')))*.8)):
        if D_ is None or D_.min()>0: continue
        v,f=mesh(D_,l_,s_,.2); hv.append(v);hf.append(f+n0);hc.append(np.tile(cc,(len(v),1))*(1+.25*noise3(v,.4,6)-.12)[:,None]);n0+=len(v)
    if L.get('moustache') or L.get('beard'):
        P3=grid((-8,-13,-3),(8,-2,11),.16); fd=facial_sdf(P3,L,head_sdf(P3,L)); v,f=mesh(fd,(-8,-13,-3),.16); hv.append(v);hf.append(f+n0);hc.append(np.tile(hexc(L.get('beard_c',L.get('hair_c','#2a1d14'))),(len(v),1)));n0+=len(v)
    if hv: v=np.concatenate(hv); add('hair_mesh','person_hair',to(crook(v,L)),np.concatenate(hf),np.concatenate(hc),{'head':np.ones(len(v))},{k:d*hs for k,d in shapes(v).items() if k!='swallow'})
    for q,sd in(('l',1),('r',-1)):
        cu=L.get('curl_'+q,L.get('curl',.45)); L['_thumb']=.5; v,f,c=hand_mesh(L,cu,sd); wr=S['wr_'+q];d=wr-S['el_'+q]; u=d/np.linalg.norm(d); palm={'stand':(-sd,0,.25),'pockets':(-sd,0,.2),'clasp':(-sd*.25,.1,-1),'sit_low':(0,-1,-.1),'sit':(0,-1,-.1),'type':(0,-1,0),'sit_knees':(-sd*.7,-.6,.2),'slump':(0,-.3,1),'cross':(-sd*.0,.0,-1),'clip':(-1,0,.2) if q=='l' else (0,.9,-.6)}[pname]
        bend=L.get('bend',{}).get(q,0.); R=basis(-u,np.array(palm,float)); v=v*s@R.T+wr; add('hand_mesh_'+q,'person_skin',v,f,c,{'hand_'+q:np.ones(len(v))})
    os.makedirs(out,exist_ok=True); meta=bpy.data.objects.new('eyes',None)
    bpy.ops.export_scene.gltf(filepath=f'{out}/{pid}_{pname}.glb',export_yup=True,export_animations=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_morph_normal=False,export_skins=True,export_texcoords=False,export_try_sparse_sk=True)
    return dict(head=[float(a) for a in H],hs=hs,eye=[a*hs for a in EYE],er=ER*hs)
def one(a):
    pid,pn=a; L=json.load(open(f'{DATA}/{pid}.json')); m=build(pid,L['look'],pn,OUT); json.dump(m,open(f'{OUT}/{pid}_{pn}.json','w')); return f'{pid}_{pn}'
if __name__=='__main__':
    from multiprocessing import Pool
    ids=sys.argv[1:] or sorted(f[:-5] for f in os.listdir(DATA)); jobs=[(i,p) for i in ids for p in json.load(open(f'{DATA}/{i}.json')).get('poses',[])]
    with Pool(3,maxtasksperchild=1) as p:
        for r in p.imap_unordered(one,jobs): print(r,end=' ',flush=True)
