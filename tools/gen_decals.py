"""Stains, cracks, scuffs: the marks a building gets. Grey and brown only, and faint: none of them may be taken for blood."""
import numpy as np, os
from PIL import Image
from scipy.ndimage import gaussian_filter as G
O=os.path.join(os.path.dirname(__file__),'..','assets','textures','decals'); os.makedirs(O,exist_ok=True)
N=384; Y,X=np.mgrid[0:N,0:N]/(N-1.); U=X*2-1; V=Y*2-1
def nz(seed,*s):
    r=np.random.default_rng(seed); o=0
    for i,k in enumerate(s):
        n=G(r.normal(size=(N,N)),k,mode='wrap'); o=o+n/n.std()*.6**i
    return o/np.sqrt(sum(.36**i for i in range(len(s))))
def edge(p=2.): return np.clip((1-np.maximum(abs(U),abs(V))**4)*p,0,1)
def save(n,a,c): a=np.clip(a*edge(3),0,1); im=np.zeros((N,N,4)); im[...,:3]=np.array(c)/255.; im[...,3]=a; Image.fromarray((im*255).astype('uint8')).save(f'{O}/{n}.webp',quality=88)
def ring(seed,r=.62):
    d=np.hypot(U,V)+nz(seed,46,20,8)*.09; return np.exp(-((d-r)/.035)**2)*.5+np.clip((r-d)*4,0,1)*.22+np.exp(-((d-r*.72)/.03)**2)*.2
save('damp',ring(1)+ring(5,.45)*.6,(78,62,38)); save('ring',ring(9,.7),(84,66,40))
def crack(seed):
    r=np.random.default_rng(seed); a=np.zeros((N,N)); q=[(N*.5,4.,np.pi/2,1.,330)]
    while q:
        x,y,t,w,l=q.pop()
        for _ in range(int(l)):
            t+=r.normal(0,.17); t+=(np.pi/2-t)*.02; x+=np.cos(t); y+=np.sin(t); w*=.9965
            if not(1<x<N-2 and 1<y<N-2): break
            a[int(y),int(x)]=max(a[int(y),int(x)],w)
            if r.random()<.012 and l>60: q.append((x,y,t+r.choice([-1,1])*r.uniform(.5,1.1),w*.7,l*.4))
    return a
c=crack(4); save('crack',np.clip(G(c,.7)*2.6,0,.75)+G(c,5)*1.4,(38,32,26))
s=np.zeros((N,N)); r=np.random.default_rng(7)
for i in range(46):
    x=r.uniform(.05,.8);y=r.beta(2,2);l=r.uniform(.04,.22); s+=np.exp(-((Y-y-(X-x)*r.uniform(-.2,.2))/.004)**2)*(X>x)*(X<x+l)*r.uniform(.2,.6)
save('scuff',G(s,1.)*.8+np.clip(nz(3,30,9)*.12,0,1)*Y,(30,26,22))
d=np.zeros((N,N))
for i in range(22): x=r.uniform(.08,.92);l=r.uniform(.25,.95); d+=np.exp(-((X-x-nz(1,60)*.004)/r.uniform(.006,.018))**2)*np.clip((l-Y)*3,0,1)*r.uniform(.1,.35)
save('drip',d,(58,50,36))
w=np.clip(1-np.hypot(U,V),0,1)**.7*(.5+.32*nz(11,14,5,2)); save('worn',np.clip(w,0,1)*.55,(44,38,32))
save('grime',np.clip(1-np.hypot(U,V),0,1)**1.3*(.55+.2*nz(13,18,6)),(40,34,26))
save('dustline',np.clip(Y*1.1-.25+nz(15,40,9)*.12,0,1)*.42,(52,46,36))
