# render-with-ours.py <their cell RecordData.yaml> <our override RecordData.yaml> <outdir> [ref FormKey to look at]
# An override of ours lists only our refs, so rendering it shows an empty room. This merges both and renders.
import sys,re,shutil,subprocess,tempfile,pathlib
if len(sys.argv)<4: sys.exit('usage: render-with-ours.py <their cell yaml> <our cell yaml> <outdir> [FormKey]')
root=pathlib.Path(__file__).resolve().parents[4]
theirs,ours=(pathlib.Path(p).resolve() for p in sys.argv[1:3])
plugin=next(p for p in ours.parents if (p/'spriggit-meta.json').exists())
read=lambda p:p.read_text(encoding='utf-8').replace('\r\n','\n')
def groups(t):
    m=re.search(r'^(Persistent|Temporary):\n',t,re.M)
    if not m: sys.exit('a cell without refs')
    parts=re.split(r'^(Persistent|Temporary):\n',t[m.start():],flags=re.M)
    # the cell's own fields after its refs (MajorFlags) end the block: refs appended behind them are lost
    return t[:m.start()],{k:re.split(r'^(?=[A-Za-z])',v,flags=re.M)[0] for k,v in zip(parts[1::2],parts[2::2])}
head,a=groups(read(theirs)); _,b=groups(read(ours))
mine=set(re.findall(r'^  FormKey: (.+)$',''.join(b.values()),re.M))
def keep(block): return ''.join(r for r in re.split(r'(?m)^(?=- MutagenObjectType: )',block) if r and re.search(r'^  FormKey: (.+)$',r,re.M).group(1) not in mine)
end=lambda s:s if not s or s.endswith('\n') else s+'\n'
text=head+''.join(f'{g}:\n'+end(keep(a.get(g,'')))+end(b.get(g,'')) for g in('Persistent','Temporary') if g in a or g in b)
with tempfile.TemporaryDirectory() as tmp:
    t=pathlib.Path(tmp)
    for n in('spriggit-meta.json','RecordData.yaml'): shutil.copy(plugin/n,t/n)
    for g in('Npcs','Statics','Activators'):
        if (plugin/g).is_dir(): shutil.copytree(plugin/g,t/g)
    d=t/'cell'; d.mkdir(); (d/'RecordData.yaml').write_text(text,encoding='utf-8',newline='\n')
    cmd=[sys.executable,str(root/'tools/cell-render/render_cell.py'),str(d/'RecordData.yaml'),'--out',str(pathlib.Path(sys.argv[3]).resolve()),'--show-disabled']
    if len(sys.argv)>4: cmd+=['--look-at',sys.argv[4]]
    sys.exit(subprocess.run(cmd).returncode)
