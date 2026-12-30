"""Every sound, synthesised. Original, CC0. python3 tools/gen_audio.py -> assets/audio/*.ogg (loops) and *.wav (one-shots)"""
import numpy as np, os, subprocess, wave
from scipy import signal as sg
from multiprocessing import Pool
SR=44100; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','audio'); os.makedirs(OUT,exist_ok=True)
rng=np.random.default_rng(7)
def T(s): return np.arange(int(s*SR))/SR
def noise(s): return rng.standard_normal(int(s*SR))
def filt(x,lo=None,hi=None,o=2):
    if lo and hi: return sg.sosfilt(sg.butter(o,[lo,hi],'band',fs=SR,output='sos'),x)
    return sg.sosfilt(sg.butter(o,lo or hi,'high' if lo else 'low',fs=SR,output='sos'),x)
def norm(x,p=.8): return x/np.max(np.abs(x)+1e-9)*p
def verb(x,s=1.2,mix=.25,dark=3500):
    ir=noise(s)*np.exp(-T(s)*5/s); ir=filt(ir,hi=dark); ir/=np.sqrt((ir**2).sum()); w=sg.fftconvolve(x,ir)[:len(x)+int(s*SR)]; d=np.pad(x,(0,len(w)-len(x))); return d*(1-mix)+w*mix
def save(n,x,p=.8,loop=False):
    x=norm(x,p); a=(np.clip(x,-1,1)*32767).astype(np.int16); a=a if a.ndim==2 else a[:,None]; f=f'{OUT}/{n}.wav'
    with wave.open(f,'wb') as w: w.setnchannels(a.shape[1]);w.setsampwidth(2);w.setframerate(SR);w.writeframes(a.tobytes())
    if loop: subprocess.run(['ffmpeg','-y','-loglevel','error','-i',f,'-c:a','libvorbis','-q:a','4',f[:-4]+'.ogg'],check=True); os.remove(f)
def seam(x,s=1.5):
    n=int(s*SR);w=np.linspace(0,1,n); w=w if x.ndim==1 else w[:,None]; y=x[n:].copy(); y[-n:]=y[-n:]*np.sqrt(1-w)+x[:n]*np.sqrt(w); return y
def drops(s,rate,lo,hi,amp=.4):
    y=np.zeros(int(s*SR))
    for t in rng.uniform(0,s-.1,int(rate*s)): f=rng.uniform(lo,hi);d=T(.05);i=int(t*SR);y[i:i+len(d)]+=np.sin(2*np.pi*f*d*(1+d*4))*np.exp(-d*rng.uniform(90,220))*rng.random()**3*amp
    return y
def rain(kind):
    S=21; o=[]
    for ch in range(2):
        a=filt(noise(S),*( (900,7000) if kind=='street' else (250,2600) if kind=='window' else (400,4500)))*.13; m=1+.18*np.sin(2*np.pi*T(S)/7+ch)
        o.append(a*m+drops(S,{'street':160,'window':60,'roof':240}[kind],*((900,3400) if kind!='roof' else (260,1500)),.5)+filt(noise(S),hi=140)*.12)
    save('rain_'+kind,seam(np.stack(o,1)),.5,True)
def sea():
    S=26;o=[]
    for ch in range(2):
        e=.35+.65*np.maximum(0,np.sin(2*np.pi*T(S)/8+ch*.7))**2; o.append(filt(noise(S),hi=700)*e*.5+filt(noise(S),600,3000)*e**3*.12+drops(S,6,180,520,.6))
    save('sea',seam(np.stack(o,1)),.6,True)
def hum(n,f,extra=0): 
    S=12;t=T(S);x=sum(np.sin(2*np.pi*f*k*t+k)*a for k,a in((1,.5),(2,.3),(3,.18),(5,.08)))*(1+.05*np.sin(2*np.pi*t/3))+filt(noise(S),hi=500)*.4*extra; save(n,seam(x),.4,True)
def clock():
    x=np.zeros(SR*8)
    for i in range(8):
        d=T(.05);c=filt(rng.standard_normal(len(d)),1800,6000)*np.exp(-d*160)+np.sin(2*np.pi*(1900 if i%2 else 1500)*d)*np.exp(-d*200)*.4; x[i*SR:i*SR+len(d)]+=c
    save('clock',verb(x,.4,.2)[:SR*8],.35,True)
def hit(n,modes,dec,s=1.,ns=.3,nlo=200,nhi=6000,p=.8,v=.2):
    t=T(s);x=sum(a*np.sin(2*np.pi*f*t+rng.uniform(0,6))*np.exp(-t*dec*(1+f/2500)) for f,a in modes)+filt(noise(s),nlo,nhi)*np.exp(-t*dec*4)*ns; save(n,verb(x,.7,v),p)
def shots():
    for i in range(3):
        t=T(.22); save(f'step_wood_{i}',filt(noise(.22),70,900)*np.exp(-t*38)+np.sin(2*np.pi*(78+i*9)*t)*np.exp(-t*30)*.7,.5); save(f'step_stone_{i}',filt(noise(.18),900,5200)*np.exp(-T(.18)*60)+.3*filt(noise(.18),80,300)*np.exp(-T(.18)*40),.4); save(f'step_wet_{i}',filt(noise(.3),500,6500)*np.exp(-T(.3)*(16+i*3))*(1+np.sin(T(.3)*300))*.5,.4)
    x=np.zeros(int(.7*SR))
    for a in(.02,.14,.24,.38,.5): d=T(.09);i=int(a*SR);x[i:i+len(d)]+=filt(rng.standard_normal(len(d)),2500,8000)*np.sin(np.pi*d/.09)*rng.uniform(.5,1)
    save('scribble',x,.35); save('page',filt(noise(.45),1200,9000)*np.sin(np.pi*T(.45)/.45)**2*(1+.6*np.sin(T(.45)*90)),.4)
    save('sniff',filt(noise(.6),700,4200)*np.sin(np.pi*T(.6)/.6)**1.5,.35); save('pick_up',filt(noise(.16),200,3000)*np.exp(-T(.16)*30),.4); save('put_down',filt(noise(.14),90,900)*np.exp(-T(.14)*45),.5)
    hit('metal_hit',[(311,1),(742,.8),(1290,.6),(2210,.4),(3411,.2)],7,1.1,.8); hit('metal_big',[(92,1),(171,.9),(263,.6),(514,.5),(921,.3)],4,1.8,1.); hit('panel_off',[(140,1),(233,.8),(402,.6),(1190,.3)],5,1.5,1.4); hit('open',[(410,.3),(860,.2)],25,.3,1.); hit('pin_set',[(2900,1),(4300,.5)],60,.15,.4,1500,9000,.5,.05); hit('pin_slip',[(1500,.6)],70,.12,.6,900,6000,.4,.05); hit('bell',[(2093,1),(4190,.5),(6280,.25),(2101,.6)],3.2,2.2,.05,p=.5)
    x=np.concatenate([np.zeros(200)]+[filt(rng.standard_normal(2200),1500,7000)*np.exp(-np.arange(2200)/260) for _ in range(4)]); save('pin_drop',x,.5)
    a=filt(noise(.5),1000,6000)*np.exp(-T(.5)*50); a[int(.13*SR):]+=(filt(noise(.5),200,2500)*np.exp(-T(.5)*24))[:len(a)-int(.13*SR)]*1.6; save('lock_open',verb(a,.5,.2),.7)
    t=T(1.8); save('hatch',verb(filt(noise(1.8),50,600)*np.exp(-np.abs(t-.9)*4)+np.sin(2*np.pi*(180+40*np.sin(t*9)+70*t)*t)*.12*np.sin(np.pi*t/1.8)+np.where(t>1.45,filt(noise(1.8),40,400)*np.exp(-(t-1.45)*16)*3,0),1.2,.3),.85)
    save('car_door',verb(filt(noise(.5),50,1400)*np.exp(-T(.5)*22),.6,.2),.7); save('glass',verb(sum(np.pad(np.sin(2*np.pi*f*T(.4))*np.exp(-T(.4)*18),(int(d*SR),SR-int(d*SR)))[:int(1.4*SR)] for f,d in zip(rng.uniform(2500,9000,40),rng.uniform(0,.5,40)))[:int(1.3*SR)]+filt(noise(1.4),2500,12000)[:int(1.3*SR)]*np.exp(-T(1.3)*12)*2,.6,.2),.7)
    for i in range(3):
        t=T(.42);x=filt(noise(.42),500+i*90,4200)*(.55+.45*sg.sawtooth(2*np.pi*(46+i*5)*t))*np.sin(np.pi*t/.42)**.6+filt(noise(.42),80,260)*.8*np.sin(np.pi*t/.42); save(f'saw_{i}',x,.6)
    t=T(.5); save('wet',filt(noise(.5),150,1500)*np.exp(-t*9)*(1+.8*np.sin(t*140*(1-t))),.6); save('steam',filt(noise(2.2),1500,11000)*np.minimum(1,T(2.2)*6)*np.exp(-T(2.2)*1.3),.5)
    t=T(.32); b=np.tanh(3*sg.sawtooth(2*np.pi*np.cumsum(260-280*t)/SR)); b=filt(b,350,2200)*np.sin(np.pi*t/.32)**.7+filt(noise(.32),600,2500)*.15*np.sin(np.pi*t/.32); save('bark',verb(np.concatenate([b,np.zeros(5000),b*.9]),.5,.2),.7)
    save('piano_note',verb(piano(60,3.),1.4,.3),.7); x=np.zeros(4*SR)
    for i in range(6): d=T(.12);j=int(i*.62*SR);x[j:j+len(d)]+=(np.sin(2*np.pi*1180*d)*np.exp(-d*50)+filt(rng.standard_normal(len(d)),700,3000)*np.exp(-d*90))
    save('knock_pipe',verb(x,1.2,.35,1800),.5); t=T(1.3); save('creak',filt(sg.sawtooth(2*np.pi*np.cumsum(60+30*np.sin(t*5)+22*np.sin(t*13))/SR),300,1600)*np.sin(np.pi*t/1.3)**2*rng.uniform(.4,1),.35); save('metronome',filt(noise(.06),900,3500)*np.exp(-T(.06)*120),.4); t=T(3.); save('chair_creak',verb(np.pad(filt(sg.sawtooth(2*np.pi*np.cumsum(38+14*np.sin(t[:SR]*4))/SR),250,900)*np.sin(np.pi*t[:SR])**2,(0,SR)),1.5,.4,1200),.3)
    # murmured syllables for the unvoiced dialogue: vowels through two formants
    V=((700,1150),(480,1700),(320,2200),(430,850),(560,1500),(380,1050))
    for name,f0 in(('low',88),('mid',128),('high',192)):
        for i,(a,b) in enumerate(V):
            s=.13+.02*(i%3);t=T(s);src=sg.sawtooth(2*np.pi*np.cumsum(f0*(1+.05*np.sin(t*14+i)-.4*t))/SR)+.12*rng.standard_normal(len(t)); y=filt(src,a*.8,a*1.25)+.55*filt(src,b*.88,b*1.14); save(f'voice_{name}_{i}',filt(y,hi=2600)*np.sin(np.pi*t/s)**.6,.35)
def mf(m): return 440*2**((m-69)/12)
def piano(m,s,v=.7):
    f=mf(m);t=T(s);x=np.zeros(len(t))
    for k in range(1,11):
        fk=f*k*np.sqrt(1+.0004*k*k)
        if fk<9000: x+=np.sin(2*np.pi*fk*t+k)*np.exp(-t*(.9+.55*k+f/900))/k**(1.5-.45*v)
    x+=filt(rng.standard_normal(len(t)),300,2200)*np.exp(-t*90)*.12; return x*np.minimum(1,t*500)*np.minimum(1,(s-t)*20)*v
def bass(m,s,v=.8):
    f=mf(m);t=T(s);x=sum(np.sin(2*np.pi*f*k*t*(1+.002*np.exp(-t*8)))*np.exp(-t*(1.6+k*1.3))*a for k,a in((1,1),(2,.55),(3,.3),(4,.14),(5,.08))); return (x+filt(rng.standard_normal(len(t)),200,1200)*np.exp(-t*70)*.2)*np.minimum(1,t*220)*np.minimum(1,(s-t)*16)*v
def vibes(m,s,v=.5):
    f=mf(m);t=T(s);return (np.sin(2*np.pi*f*t)*np.exp(-t*1.1)+.35*np.sin(2*np.pi*f*4*t)*np.exp(-t*5))*(1+.22*np.sin(2*np.pi*4.6*t))*np.minimum(1,t*400)*np.minimum(1,(s-t)*12)*v
def horn(m,s,v=.5):
    f=mf(m);t=T(s);vib=1+.006*np.sin(2*np.pi*5*t)*np.minimum(1,t*1.5);ph=2*np.pi*np.cumsum(f*vib*(1-.03*np.exp(-t*20)))/SR;x=sg.sawtooth(ph);x=filt(x,hi=min(1500,f*3.2))+filt(noise(s)[:len(t)],800,2600)*.05;return x*np.minimum(1,t*9)*np.minimum(1,(s-t)*5)*v
def song(name,bpm,bars,chords,mel=None,comp='piano',seed=1,walk=True,swing=.64,urgent=False):
    """Three stems: bass, brushes, top. The game thins them out one at a time."""
    r=np.random.default_rng(seed);b=60/bpm;L=int(bars*4*b*SR);S={k:np.zeros((L+SR*4,2)) for k in('bass','brush','top')}
    def put(k,x,t,pan=0): i=int(max(0,t)*SR); S[k][i:i+len(x)]+=np.stack([x*(1-pan)*.7,x*(1+pan)*.7],1)[:len(S[k])-i]
    for bar in range(bars):
        root,kind=chords[bar%len(chords)]; nx=chords[(bar+1)%len(chords)][0]; iv={'m7':(0,3,7,10,14),'7':(0,4,7,10,13),'M7':(0,4,7,11,14),'h':(0,3,6,10,13),'m6':(0,3,7,9,14)}[kind]; t0=bar*4*b
        if walk:
            ns=[root,root+iv[1],root+iv[2],nx+r.choice([-1,1])]
            for q,n in enumerate(ns): put('bass',bass(n-12 if n>45 else n,b*1.02,.7+.2*r.random()),t0+q*b+r.normal(0,.006))
        else:
            put('bass',bass(root-12 if root>45 else root,b*2.8,.8),t0); 
            if r.random()<.6: put('bass',bass((root-12 if root>45 else root)+7,b*1.1,.5),t0+b*(2+swing))
        for q in range(4):
            sw=filt(noise(b*.9),1800,7500)*np.sin(np.pi*np.linspace(0,1,int(b*.9*SR)))**2*.09; put('brush',sw,t0+q*b,.25)
            if q%2: tp=T(.09); put('brush',filt(r.standard_normal(len(tp)),1200,6000)*np.exp(-tp*55)*.28,t0+q*b,.2)
            for o in((0,) if q%2==0 else (0,swing)): d=T(.35); put('brush',(filt(r.standard_normal(len(d)),6000,12000)*np.exp(-d*14))*(.09 if not urgent else .16),t0+(q+o)*b,-.3)
        fn=piano if comp=='piano' else vibes
        for at in ([swing,2+swing] if r.random()<.5 else [0+.02,1+swing]):
            v=.2+.1*r.random()
            for j,n in enumerate(iv[1:4+(r.random()<.5)]): put('top',fn(root+12+n+(12 if root+12+n<53 else 0),b*(1.1 if comp=='piano' else 2.4),v),t0+at*b+j*.007,-.2+.1*j)
        if mel is not None and (bar//2)%2==mel:
            sc=[root+24+i for i in iv]+[root+36]; k=int(r.integers(1,4)); t=r.choice([0,swing,1])
            while t<3.4: d=r.choice([.5,1,1.5,2.]); put('top',horn(sc[k]-(12 if sc[k]>76 else 0),b*d*.95,.13),t0+t*b,.3); k=int(np.clip(k+r.choice([-2,-1,-1,1,2]),0,5)); t+=d+r.choice([0,0,.5])
    for k,x in S.items():
        w=np.stack([verb(x[:,c],1.6,.16 if k!='bass' else .05)[:len(x)] for c in(0,1)],1); w[:SR*4]+=w[L:L+SR*4]; save(f'music_{name}_{k}',w[:L],{'bass':.55,'brush':.22,'top':.5}[k],True)
A=dict(
 parlor=lambda:song('parlor',66,16,[(41,'m7'),(46,'7'),(39,'M7'),(44,'M7'),(38,'h'),(43,'7'),(36,'m6'),(36,'m7')],1,'piano',3,False),
 title=lambda:song('title',54,16,[(36,'m7'),(44,'M7'),(38,'h'),(43,'7')],0,'vibes',5,False),
 night=lambda:song('night',84,24,[(38,'m7'),(38,'m6'),(43,'m7'),(43,'m6'),(46,'7'),(45,'7'),(38,'m7'),(45,'7')],1,'vibes',8,True),
 morgue=lambda:song('morgue',60,16,[(40,'h'),(45,'7'),(38,'m6'),(46,'M7')],None,'vibes',11,False),
 urgent=lambda:song('urgent',132,16,[(36,'m7'),(36,'m6'),(41,'m7'),(43,'7')],None,'piano',13,True,urgent=True),
 obituary=lambda:song('obituary',50,8,[(41,'M7'),(40,'h'),(38,'m7'),(43,'7')],None,'piano',17,False),
 court=lambda:song('court',72,16,[(43,'m7'),(36,'7'),(41,'M7'),(46,'7')],None,'piano',19,False),
 tide=lambda:song('tide',76,16,[(38,'m6'),(38,'m7'),(43,'h'),(45,'7')],None,'vibes',23,True),
 shots=shots,sea=sea,clock=clock,rw=lambda:rain('window'),rs=lambda:rain('street'),rr=lambda:rain('roof'),neon=lambda:hum('neon',100),fridge=lambda:hum('cold_hum',50,1),boiler=lambda:hum('boiler',37,2))
def go(k): A[k](); return k
if __name__=='__main__':
    import sys
    with Pool(4) as p:
        for k in p.imap_unordered(go,sys.argv[1:] or list(A)): print(k,end=' ',flush=True)
