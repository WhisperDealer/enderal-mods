# takes-page.py <folder of takes> <out.html> [name=note]... : a local page with a player per take
import sys,html,pathlib
notes=dict(a.split('=',1) for a in sys.argv[3:])
takes=sorted(p for p in pathlib.Path(sys.argv[1]).resolve().iterdir() if p.suffix in('.mp3','.wav'))
if not takes: sys.exit('no takes found')
rows=[f'<section><b>{html.escape(p.stem)}</b> {html.escape(notes.get(p.stem,""))}<audio controls preload=none src="{p.as_uri()}"></audio></section>' for p in takes]
out=pathlib.Path(sys.argv[2]).resolve()
out.write_text('<!doctype html><meta charset=utf-8><title>Takes</title><style>body{font:16px sans-serif;max-width:800px;margin:2em auto}audio{width:100%;display:block;margin:.4em 0 1.4em}</style>'+'\n'.join(rows),encoding='utf-8')
print(len(takes),'takes ->',out)
