# 19a-winter-sky.py <runs down at, seconds> [Lara's recording .wav]
# Makes Sound/FX/MasterTomes/TWW_WinterSky.wav for the last song (19): Enderal's "Song of the Winter Sky" (Lara, part 1:
# sound\voice\skyrim.esm\vt_lara\barddialog_barddialoguesha_0003bc15_1.wav in L - Voices.bsa) without the singing,
# and with the Koppophon running down at the end. The game has no instrumental of it.
# Needs torch, demucs 4.1, soundfile and numpy: run it with a venv's python. SureAI's music, edited: the result is
# gitignored, and must not be released before SureAI agrees. Without a recording, it reuses the last separation.
import sys,pathlib,numpy as np,soundfile as sf
D=5.0      # seconds the Koppophon takes to stop
root=pathlib.Path(__file__).resolve().parents[3]
work=root/'reference/voice-samples/last-song/song'; stem=work/'winter_sky_instrumental.wav'
out=root/'src/WritingOnTheWall/Sound/FX/MasterTomes/TWW_WinterSky.wav'
if len(sys.argv)<2: sys.exit('usage: 19a-winter-sky.py <runs down at, seconds> [recording]')
T=float(sys.argv[1])
if len(sys.argv)>2:
    import torch
    from demucs import pretrained
    from demucs.apply import apply_model
    x,sr=sf.read(sys.argv[2],dtype='float32',always_2d=True); x=x[:90*sr]
    m=pretrained.get_model('htdemucs'); assert sr==m.samplerate
    w=torch.from_numpy(np.repeat(x[:,:1],2,1).T.copy()); mu,sd=w.mean(),w.std()+1e-8
    with torch.no_grad(): o=apply_model(m,((w-mu)/sd)[None],split=True,overlap=.25,shifts=1,device='cpu')[0]*sd
    work.mkdir(parents=True,exist_ok=True)
    sf.write(stem,sum(o[i].mean(0) for i,s in enumerate(m.sources) if s!='vocals').numpy(),sr,subtype='PCM_16')
x,sr=sf.read(stem); assert x.ndim==1 and len(x)>(T+D)*sr
n=int(D*sr); u=np.arange(n)/n; a=int(T*sr)
y=np.concatenate([x[:a],np.interp(a+np.cumsum((1-u)**1.3),np.arange(len(x)),x)*np.minimum(1,(1-u)*3)])
out.parent.mkdir(parents=True,exist_ok=True); sf.write(out,y*.89/abs(y).max(),sr,subtype='PCM_16')
print(f'{out} {len(y)/sr:.1f} s')
