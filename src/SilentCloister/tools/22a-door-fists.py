# Writes Sound/FX/MasterTomes/TSC_DoorFists.wav: fists on a heavy wooden door, for the bathhouse vision (22).
# Made from nothing but numpy, so it is ours. SureAI's own knock (_00E_MQ07a_DoorBangM) names a wav that is in no archive.
import numpy as np, wave, pathlib
R=44100; rng=np.random.default_rng(7)
def thump(level,pitch):
    t=np.arange(int(.32*R))/R
    body=np.sin(2*np.pi*(pitch*t+18*(1-np.exp(-t*40))/40))*np.exp(-t*17)
    panel=.5*np.sin(2*np.pi*pitch*2.7*t)*np.exp(-t*30)+.25*np.sin(2*np.pi*pitch*4.3*t)*np.exp(-t*45)
    n=rng.standard_normal(t.size); n=np.convolve(n,np.ones(24)/24,'same')*np.exp(-t*70)*1.6
    rattle=.12*rng.standard_normal(t.size)*np.exp(-((t-.05)/.03)**2)
    return level*(body+panel+n+np.convolve(rattle,np.ones(6)/6,'same'))
out=np.zeros(int(3.3*R))
at=0.0
for burst,gap in((5,.20),(4,.17),(6,.15)):
    for i in range(burst):
        s=int((at+rng.uniform(-.015,.015)+.02)*R); w=thump(rng.uniform(.7,1),rng.uniform(78,96)); out[s:s+w.size]+=w[:max(0,out.size-s)]; at+=gap
    at+=.18
out=np.tanh(out*1.1); out*=.85/np.abs(out).max(); out[-2000:]*=np.linspace(1,0,2000)
p=pathlib.Path(__file__).resolve().parents[1]/'Sound/FX/MasterTomes/TSC_DoorFists.wav'
with wave.open(str(p),'wb') as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((out*32767).astype('<i2').tobytes())
print(p.name,round(out.size/R,2),'s')
