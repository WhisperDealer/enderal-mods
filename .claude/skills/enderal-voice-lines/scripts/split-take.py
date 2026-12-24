# split-take.py <whole take> <outdir> <Line ID stem, e.g. A74> <number of responses>
# Cut one continuous read into <stem>_1.wav ... at the middle of its longest pauses.
import sys,re,subprocess,pathlib
src,out,stem,n=sys.argv[1],pathlib.Path(sys.argv[2]),sys.argv[3],int(sys.argv[4])
out.mkdir(parents=True,exist_ok=True)
log=subprocess.run(['ffmpeg','-nostdin','-hide_banner','-i',src,'-af','silencedetect=n=-42dB:d=0.25','-f','null','-'],capture_output=True,text=True).stderr
h,m,s=re.search(r'Duration: (\d+):(\d+):([\d.]+)',log).groups(); total=int(h)*3600+int(m)*60+float(s)
gaps=[(float(d),float(e)) for e,d in re.findall(r'silence_end: ([\d.]+) \| silence_duration: ([\d.]+)',log)]
gaps=sorted((g for g in gaps if g[1]-g[0]>0.5 and g[1]<total-0.5),reverse=True)
if len(gaps)<n-1: sys.exit(f'only {len(gaps)} pauses for {n} responses')
if len(gaps)>=n and gaps[n-2][0]-gaps[n-1][0]<0.15: print('WARNING: the pauses are close in length; check the cuts by transcript')
cuts=[0]+sorted(e-d/2 for d,e in gaps[:n-1])+[total]
for i in range(n):
    f=out/f'{stem}_{i+1}.wav'
    subprocess.run(['ffmpeg','-nostdin','-loglevel','error','-y','-i',src,'-ss',f'{cuts[i]:.3f}','-to',f'{cuts[i+1]:.3f}','-ar','44100','-ac','1',str(f)],check=True)
    print(f'{f.name} {cuts[i]:.2f}-{cuts[i+1]:.2f}s')
