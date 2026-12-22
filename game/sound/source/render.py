"""Render BREAKWATER's original foley, exterior ambience and score.
Run with Python, NumPy and SciPy. The random seed makes the bank reproducible.
No recordings or third-party sound libraries are used.
"""
from pathlib import Path
import math
import struct
import wave
import numpy as np
from scipy import signal

ROOT=Path(__file__).resolve().parents[1]
R=44100
rng=np.random.default_rng(10242)
T=2*np.pi
def time(d): return np.arange(round(d*R))/R
def blank(d): return np.zeros_like(time(d))
def env(t,decay,attack=.00015):
    u=np.maximum(t,0)
    return (1-np.exp(-u/attack))*np.exp(-u/decay)
def tone(t,f0,f1,sweep):
    return np.sin(T*(f1*t+(f0-f1)*sweep*(1-np.exp(-t/sweep))))
def band(x,lo,hi,order=2):
    return signal.sosfilt(signal.butter(order,(lo,hi),'bandpass',fs=R,output='sos'),x,axis=0)
def noise(t,lo,hi):
    n=band(rng.normal(size=len(t)),lo,hi)
    return n/(np.std(n)+1e-9)
def push(dst,src,sec,level=1):
    i=round(R*sec)
    n=min(len(dst)-i,len(src))
    if n>0: dst[i:i+n]+=level*src[:n]
def sat(x,drive=1):
    return np.tanh(x*drive)
def ir(t,damping,delay=0):
    # An outdoor impulse return, diffuse at high frequencies, long in the lows.
    u=t-delay
    tail=noise(t,180,610)*env(u,damping,.03)
    tail+=noise(t,570,3800)*env(u,damping*.52,.016)*.82
    tail+=noise(t,3100,7500)*env(u,damping*.27,.012)*.32
    tail+=noise(t,75,156)*env(u,damping*1.25,.05)*.55
    return tail/np.linalg.norm(tail)
def echo(x,decay,amount,delay=.02):
    kernel=ir(time(min(decay*7+delay,len(x)/R)),decay,delay)
    return signal.fftconvolve(x,kernel)[:len(x)]*amount
def save(name,sound,rate=32000,peak=.87,loop=False):
    if not loop:
        sound=band(sound,32,rate*.448)
        n=min(len(sound)//5,round(R*.027))
        w=.5+.5*np.cos(np.linspace(0,np.pi,n))
        sound[-n:]*=w if sound.ndim==1 else w[:,None]
    if R!=rate:
        g=math.gcd(rate,R)
        sound=signal.resample_poly(sound,rate//g,R//g,axis=0,padtype='wrap' if loop else 'constant')
    sound*=peak/(np.abs(sound).max()+1e-9)
    pcm=np.round(sound*32767).astype('<i2')
    path=ROOT/(name+'.wav')
    with wave.open(str(path),'wb') as f:
        f.setsampwidth(2)
        f.setnchannels(sound.ndim)
        f.setframerate(rate)
        f.writeframes(pcm.tobytes())
    if loop:
        # WAV sample loop metadata. Godot auto-detects this on import.
        smpl=struct.pack('<15I',0,0,round(1e9/rate),60,0,0,0,1,0,1,0,0,len(sound)-1,0,0)
        packet=bytearray(path.read_bytes())+struct.pack('<4sI',b'smpl',len(smpl))+smpl
        struct.pack_into('<I',packet,4,len(packet)-8)
        path.write_bytes(packet)
    print('%-9s %.2f s, %.1f dB rms, %d K'%(name,len(sound)/rate,20*np.log10(np.sqrt(np.mean(sound*sound))),path.stat().st_size//1024))
def clack(freq=1,bright=1,decay=1):
    t=time(.145)
    n=noise(t,450,9000)*env(t,.0023*decay)*.48*bright
    n+=noise(t,250,1250)*env(t,.006*decay)*.34
    n+=noise(t,1810,5170)*env(t,.009*decay)*.21
    for f,g,d in [(263,.38,.007),(531,.18,.006),(1270,.14,.007),(3134,.097,.011),(5851,.068,.008)]:
        n+=np.sin(T*f*freq*t)*g*env(t,d*decay)
    return sat(n,1.5)
def report(far=False):
    t=time(1.12 if far else .87)
    x=np.zeros_like(t)
    # Short broadband pressure front followed by combustion noise and
    # lower recoil. A delayed, quieter mechanical action keeps the metal
    # transients separate from the report.
    push(x,clack(1.1),0,.07)
    s=t-.002
    n=noise(t,380,11700)
    crack=n*env(s,.007,.00004)*1.72
    crack+=noise(t,1150,5100)*env(s,.018,.00015)*.61
    crack+=noise(t,350,1860)*env(s,.034,.00028)*.64
    crack+=noise(t,112,765)*env(s,.038,.00032)*.745
    crack+=noise(t,59,238)*env(s,.058,.00051)*.56
    crack+=tone(s,447,89,.004)*env(s,.018)*.54
    crack+=tone(s,186,58,.016)*env(s,.048)*.25
    x+=sat(crack,1.5)
    x+=noise(t,2400,11500)*env(s,.012,.00004)*.27
    push(x,clack(.85,.53),.036,.24)
    push(x,clack(1.15,.62),.055,.135)
    push(x,clack(1.64,.64),.082,.056)
    x=band(x,86 if far else 44,7850 if far else 14900)
    def channel(i):
        y=x.copy()
        early=band(x,215,4360)
        for delay,vol,pan in [(.015,.17,1),(.035,.24,-1),(.071,.241,-1),(.087,.18,1),(.126,.189,1),(.202,.082,-1),(.281,.07,1)]:
            push(y,early,delay+.0019*pan*i,vol*(1.16 if far else .84)*(1+.17*pan*i))
        y+=echo(x,.195 if far else .145,.14 if far else .101,.039)
        y+=.219*noise(t,85,430)*env(t-.035,.132,.015)
        y+=.138*noise(t,238,1641)*env(t-.033,.106,.008)
        y+=.086*noise(t,1711,5170)*env(t-.04,.087,.012)
        return sat(y,1.44)
    if far: return band(channel(0),157,5600)
    return np.column_stack([channel(-1),channel(1)])
save('shot',report(False),44100,.90)
save('enemy',report(True),32000,.87)

def strike(seed):
    t=time(.42)
    x=noise(t,120,1250)*env(t,.013)*.63
    x+=noise(t,1100,12900)*env(t,.004)*.88
    x+=noise(t,1600,5100)*env(t-.012,.048,.01)*.135
    for i in range(15):
        push(x,clack(rng.uniform(1.2,2.5),.76,.21),rng.exponential(.043),rng.uniform(.018,.14))
    if seed==1:
        x+=tone(t,4421,921,.052)*env(t-.018,.033,.004)*.145
    return sat(x+echo(x,.08,.144),1.55)
for k in range(2): save(['impact','chip'][k],strike(k),32000)

t=time(.672)
x=tone(t,172,45,.048)*env(t,.13)*.87
x+=noise(t,68,510)*env(t,.093)*.575
x+=noise(t,650,4200)*env(t,.014)*.34
x+=noise(t,1600,2900)*env(t,.08)*.15
x+=tone(t,111,54,.017)*env(t-.193,.045)*.39
x+=np.sin(T*2756*t)*env(t-.09,.22,.024)*.032
save('damage',sat(x,1.34),32000)
t=time(.176)
x=noise(t,720,6100)*env(t,.005)*.46
for freq,amount in [(1480,.45),(1841,.37),(3513,.24),(4314,.17)]:
    x+=np.sin(T*freq*t)*env(t,.019)*amount
x+=tone(t,761,244,.005)*env(t,.027)*.76
push(x,clack(1.12,.7,.46),.025,.37)
save('hit',sat(x,1.4),32000)

def boots(land=False,jump=False):
    t=time(.485 if land else .363)
    x=noise(t,300,1500)*env(t,.027,.004)*.18
    x+=noise(t,54,225)*env(t,.043,.0029)*.456
    x+=tone(t,182,64,.017)*env(t,.05,.002)*.32
    x+=noise(t,1300,5400)*env(t,.049,.009)*.08
    x+=noise(t,401,3500)*env(t-.036,.053,.021)*.136
    x+=noise(t,71,235)*env(t-.066,.044,.007)*.24
    x+=noise(t,560,2300)*env(t-.12,.079,.023)*.065
    for i in range(18):
        push(x,clack(rng.uniform(.66,2.1),.63,.285),rng.uniform(.027,.149),rng.uniform(.019,.095))
    for when in [.134,.157,.172]:
        push(x,clack(rng.uniform(1.06,1.52),.63,.61),when,rng.uniform(.019,.052))
    if land:
        push(x,x.copy(),.068,.72)
        x+=tone(t,130,52,.027)*env(t,.103)*.806
    if jump: x=x[::-1].copy()
    return sat(x+echo(x,.063,.021),1.15)
for k in range(3): save(['step','grit','heel'][k],boots(),32000)
save('land',boots(True),32000)
save('jump',boots(jump=True)[3500:],32000)

def mag(events,slide):
    t=time(.52)
    x=blank(.52)
    for sec,amount,pitch,decay in events:
        push(x,clack(pitch,.87,decay),sec,amount)
        push(x,clack(pitch*1.61,.5,decay*.43),sec+.007,amount*.41)
    start,duration,target=slide
    mask=np.clip((t-start)/duration,0,1)
    curv=np.sin(np.pi*mask)
    x+=noise(t,275,4700)*curv**1.5*.121
    x+=noise(t,150,890)*curv*.086
    for i in range(19):
        push(x,clack(target*(.66+i/31),.37,.165),start+duration*(i/21)**.75,rng.uniform(.006,.049))
    x+=noise(t,516,1831)*env(t,.126,.014)*.047
    return sat(x+echo(x,.075,.124),1.48)
save('out',mag([(0,.61,1.28,.66),(.031,.34,1.45,.73),(.061,.73,.97,.7),(.168,.54,.65,.6),(.226,.36,.82,.73),(.302,.12,1.83,.93)],(.05,.133,1.3)),44100)
save('in',mag([(0,.34,.95,.57),(.053,.23,1.25,.72),(.134,.43,.82,.65),(.167,.96,.55,1.1),(.204,.49,1.22,.91),(.237,.19,1.46,.61)],(.027,.135,.74)),44100)
save('bolt',mag([(0,.62,1.48,.87),(.014,.36,1.21,.56),(.045,.71,1.03,.8),(.096,1.11,.94,1.21),(.107,.53,1.48,1.4),(.131,.39,.83,.72)],(.021,.087,2.17)),44100)
t=time(.57)
x=noise(t,1300,7500)*env(t,.015)*.145
for f,start in [(831.,0.),(1245.,.093)]:
    x+=np.sin(T*f*t+.24*np.sin(T*f*2*t))*env(t-start,.081,.002)
    x+=.22*np.sin(T*f*.5*t)*env(t-start,.114,.002)
save('confirm',x+echo(x,.079,.19),32000)

# Seamless coastal loop. Every carrier and envelope is periodic at the loop boundary.
def coast():
    n=16*24000
    t=np.arange(n)/n
    f=np.fft.rfftfreq(n,1/24000)
    def wash(a,b):
        amp=1./np.sqrt(1.+(f/b)**5)*np.minimum(f/a,1)**2
        ph=rng.uniform(0,T,len(f))
        x=np.fft.irfft(amp*np.exp(1j*ph))
        return x/np.std(x)
    def wavefront(center,attack,release):
        q=(t-center+.5)%1-.5
        return np.exp(-np.abs(q/np.where(q<0,attack,release))**1.7)
    gust=.67+.12*np.sin(T*t)+.19*np.cos(3*T*t+.51)+.079*np.sin(7*T*t)
    base=wash(43,148)*.188*gust+wash(123,327)*gust*.131
    hum=np.sin(T*1071*t)*.012+np.sin(T*1832*t)*.005
    def channel(side):
        y=base+wash(96,711)*gust*.128+wash(395,2510)*gust*.041+wash(740,5490)*gust*.019
        y+=hum+(.015*np.sin(T*6621*t+np.sin(T*t)*21.+side*.8))*wavefront(.59,.09,.19)
        y+=.014*np.sin(T*3790*t+np.sin(2*T*t)*11.+side*.4)*wavefront(.27,.065,.09)
        for center,gain in [(.06,.84),(.29,.69),(.534,1.),(.78,.8)]:
            center+=side*.014
            y+=wash(53,255)*wavefront(center,.039,.091)*gain*.21
            y+=wash(275,1310)*wavefront(center+.012,.022,.081)*gain*.125
            y+=wash(1520,7100)*wavefront(center+.021,.015,.055)*gain*.053
        return sat(y,.917)
    return np.column_stack([channel(-1),channel(1)])
R=24000
save('coast',coast(),24000,.74,True)
R=44100

# An original suspended-minor motif scored with additive brass, bowed glass
# and felted industrial percussion. The two outcomes quote the menu theme.
def freq(midi): return 440*2**((midi-69)/12)
def pad(k,d,attack,release,bright):
    t=time(d)
    hz=freq(k)
    y=np.zeros_like(t)
    mod=np.sin(T*.18*t+rng.uniform(0,T))
    for i in range(1,10):
        drift=rng.uniform(-.018,.018)
        y+=np.sin(T*(hz+drift)*i*t+rng.uniform(0,T)+mod*.19*i)*(1+.24*np.cos(T*.315*t+i))/i**(1.84-bright*.58)
    y*=np.minimum(1,t/attack)**1.4*np.minimum(1,np.maximum((d-t)/release,0))**1.65
    return y
def bell(k,d):
    t=time(d)
    hz=freq(k)
    y=np.zeros_like(t)
    for harmonic,volume,decay in [(1.,1.,.79),(2.006,.55,.49),(3.02,.23,.21),(5.084,.13,.14),(.5,.36,.54)]:
        y+=np.sin(T*hz*harmonic*t+.18*np.sin(T*1.997*hz*t))*env(t,decay,.005)*volume
    y+=noise(t,715,5110)*env(t,.061,.001)*.086
    return y
def drum(pitch=1.):
    t=time(1.57)
    y=tone(t,146*pitch,45*pitch,.046)*env(t,.277,.00065)
    y+=noise(t,53,238)*env(t,.271)*.61
    y+=noise(t,840,4780)*env(t,.114)*.165
    y+=noise(t,1930,6200)*env(t,.018)*.275
    return sat(y,1.7)
def score(kind):
    length={'title':8.7,'win':2.65,'loss':2.28}[kind]
    t=time(length)
    if kind=='title':
        stack=[(0,26,6.4,.37),(.21,33,6.5,.24),(.64,41,5.72,.105),(1.87,50,5.16,.16),(2.72,55,3.71,.085),(3.91,57,3.64,.09),(4.28,38,3.93,.155)]
        keys=[(.0,62,.186),(1.47,69,.149),(2.22,65,.172),(3.76,64,.157),(5.25,57,.185),(5.263,62,.092)]
        drums=[(.01,1.,.36),(2.22,1.25,.106),(3.747,.93,.21),(5.25,.786,.27)]
    elif kind=='win':
        stack=[(0,38,2.25,.338),(.03,45,2.32,.164),(.17,54,2.03,.146),(.33,64,1.93,.077)]
        keys=[(0,62,.29),(.147,69,.26),(.31,74,.244),(.31,78,.08)]
        drums=[(0,1.04,.42),(.31,1.23,.19)]
    else:
        stack=[(0,26,2.11,.43),(.07,33,1.96,.26),(.1,41,1.75,.24)]
        keys=[(0,57,.21),(.28,53,.247),(.59,50,.123)]
        drums=[(0,.95,.47)]
    dry=np.zeros_like(t)
    for start,k,v in keys: push(dry,bell(k,2.6),start,v)
    for start,p,v in drums: push(dry,drum(p),start,v)
    def channel(side):
        y=dry.copy()
        for start,k,d,v in stack:
            hz=side*(.017 if k<40 else .057)
            push(y,pad(k+hz,d,.86 if kind=='title' else .26,min(1.32,d*.52),.87),start,v)
        if kind=='title':
            y+=noise(t,180,2100)*np.exp(-((t-3.67)/.69)**2)*.042
            y+=noise(t,59,780)*np.exp(-((t-4.86)/.73)**2)*.062
            for n in range(11):
                push(y,clack(1.,.33,.36),1.51+n*.374,.037 if n%2 else .066)
        y+=echo(band(y,184,7320),.47,.27,.043)
        y*=np.minimum(1,np.maximum((length-t)/.62,0))**1.8
        return sat(y,1.32)
    return np.column_stack([channel(1),channel(-1)])
for name in ['title','win','loss']: save(name,score(name),24000,.79)
print('Total bytes',sum(f.stat().st_size for f in ROOT.glob('*.wav')))
