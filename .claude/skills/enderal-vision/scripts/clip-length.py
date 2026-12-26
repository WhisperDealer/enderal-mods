# clip-length.py <name filter, e.g. idledrinkpotion> : length in seconds of the matching character animations.
# Reads Skyrim - Animations.bsa and E - Meshes.bsa through bsab (paths from .claude/config/tools.json).
import sys,struct,json,subprocess,tempfile,pathlib
root=pathlib.Path(__file__).resolve().parents[4]
cfg=json.loads((root/'.claude/config/tools.json').read_text(encoding='utf-8-sig'))
def find(o,k):
    if isinstance(o,dict):
        if o.get(k): return o[k]
        for v in o.values():
            r=find(v,k)
            if r: return r
bsab,data=find(cfg,'bsab'),pathlib.Path(find(cfg,'gameDataDir'))
if len(sys.argv)!=2: sys.exit('usage: clip-length.py <name filter>')
n=0
with tempfile.TemporaryDirectory() as tmp:
    for a in ('Skyrim - Animations.bsa','E - Meshes.bsa'):
        out=pathlib.Path(tmp)/a[:6].strip(); out.mkdir(exist_ok=True)
        subprocess.run([bsab,'-e','-o','-f',f'*actors\\character\\animations\\*{sys.argv[1]}*.hkx',str(data/a),str(out)],capture_output=True)
        for f in sorted(out.rglob('*.hkx')):
            b=f.read_bytes(); n+=1; found=None
            for o in range(0,len(b)-16,4):     # hkaAnimation: type, duration, transform tracks, float tracks
                t,d,tr,fl=struct.unpack_from('<ifii',b,o)
                if t in(3,5) and .1<d<120 and 20<tr<200 and 0<=fl<50: found=d; break
            print(f'{found:.2f} s' if found else 'length not found',f.name,f'({a})')
if not n: sys.exit('no clip matches')
