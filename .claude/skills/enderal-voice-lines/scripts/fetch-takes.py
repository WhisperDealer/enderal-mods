# fetch-takes.py <session.jsonl> <outdir> <name>=<generationId>... : download finished takes, URLs read from the session log
import sys,re,urllib.request,pathlib
from concurrent.futures import ThreadPoolExecutor
log=open(sys.argv[1],encoding='utf-8').read().replace('\\\\','\\').replace('\\"','"')
urls={g:u for u,g in re.findall(r'"assetUrl":"(https://cms-toolkit-artifacts\.artlist\.io/[^"]+)","generationId":"([0-9a-f-]{36})"',log)}
out=pathlib.Path(sys.argv[2]); out.mkdir(parents=True,exist_ok=True)
def get(a):
    n,g=a.split('=')
    if g not in urls: return n+' NO URL'
    d=urllib.request.urlopen(urls[g],timeout=40).read(); (out/(n+'.mp3')).write_bytes(d); return f'{n} {len(d)}'
with ThreadPoolExecutor(6) as ex:
    for r in ex.map(get,sys.argv[3:]): print(r)
