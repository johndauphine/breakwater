"""Synthesize short, original game cues. Run from the project root with NumPy and SciPy."""
import numpy as np
from scipy import signal
from scipy.io import wavfile
from pathlib import Path
rng=np.random.default_rng(3546)
rate=32000
dir=Path(__file__).parent
def noise(n,low,high):
    wave=signal.sosfilt(signal.butter(3,[low,high],btype="bandpass",fs=rate,output="sos"),rng.standard_normal(n))
    return wave/np.std(wave)
def sound(name,a):
    a*=np.minimum(1,np.arange(len(a),0,-1)/200)
    wavfile.write(dir/(name+'.wav'),rate,np.int16(np.clip(a,-1,1)*30232))
t=np.arange(2*rate)/rate
thud=np.sin(2*np.pi*(42*t+4*(1-np.exp(-54*t))))*np.exp(-t*6.9)
boom=thud*1.5+noise(t.size,27,115)*np.exp(-t*3.4)*.66+noise(t.size,190,1000)*np.exp(-t*7.3)*.42+noise(t.size,2200,10900)*np.exp(-t*64.)*.98
boom=np.tanh(boom*1.1)
result=boom*.82
for ms,gain in ((54,.32),(87,.22),(146,.26),(212,.17),(363,.11),(566,.068)):
    j=round(ms*rate*.001)
    result[j:]+=gain*signal.sosfilt(signal.butter(3,4300*np.exp(-.003*ms),fs=rate,output='sos'),boom[:-j])
for j in range(45):
    i=int(rng.uniform(.22,1.4)*rate)
    x=t[:int(.1*rate)]
    result[i:i+len(x)]+=(noise(x.size,1800,6900)*.06+np.sin(x*rng.uniform(4000,9200))*.035)*np.exp(-x*165)*np.exp(-t[i])
sound("blast",np.tanh(result*1.32))
t=np.arange(round(.245*rate))/rate
x=noise(t.size,900,4000)*np.exp(-t*169)*.37
for f,m in ((275,.45),(1207,.33),(1875,.22),(3023,.13),(3980,.082)):
    x+=np.sin(t*2*np.pi*f)*np.exp(-t*rng.uniform(17,86))*m
sound("clink",np.tanh(x))
