"""Write a finished navmesh, such as one made in the Creation Kit, into a cell's Spriggit YAML.

    py tools/navmesh-gen/import_navmesh.py "<cell RecordData.yaml>" <mesh.json> --navmesh 93F --door 801

The JSON holds vertices, triangles, links (the neighbour across edges 0-1, 1-2 and 2-0, or -1) and
door_triangle. The mesh keeps the FormID given here, so nothing else in the plugin has to change.
"""
import argparse, json, re
from pathlib import Path
from navmesh_gen import build_grid, install, navmesh_yaml   # noqa: F401  (build_grid is used by navmesh_yaml)

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument('cell', type=Path); ap.add_argument('mesh', type=Path)
ap.add_argument('--navmesh', required=True); ap.add_argument('--door', required=True)
args = ap.parse_args()
cell = args.cell.resolve(); M = json.loads(args.mesh.read_text(encoding='utf-8'))
root = next(p for p in cell.parents if (p / 'spriggit-meta.json').exists())
plugin = json.loads((root / 'spriggit-meta.json').read_text(encoding='utf-8-sig'))['ModKey']
cell_fk = re.search(r'([0-9A-Fa-f]{6})_' + re.escape(plugin), cell.parent.name).group(1).upper() + ':' + plugin

V, T, L = M['vertices'], M['triangles'], M['links']
for t, tri in enumerate(T):
    if not all(0 <= v < len(V) for v in tri):
        raise SystemExit(f'triangle {t} uses a vertex that does not exist')
    for e, n in enumerate(L[t]):
        if n >= 0 and (t not in L[n] or not {tri[e], tri[(e + 1) % 3]} <= set(T[n])):
            raise SystemExit(f'triangle {t} edge {e} and triangle {n} do not link to each other')
seen, todo = {M['door_triangle']}, [M['door_triangle']]
while todo:
    for n in L[todo.pop()]:
        if n >= 0 and n not in seen:
            seen.add(n); todo.append(n)
if len(seen) != len(T):
    raise SystemExit(f'{len(T) - len(seen)} triangles cannot be reached from the door')

ext = max(max(v[i] for v in V) - min(v[i] for v in V) for i in (0, 1))
nav_fk, door_fk = (f'{int(x, 16):06X}:{plugin}' for x in (args.navmesh, args.door))
install(cell, navmesh_yaml(M, nav_fk, cell_fk, door_fk, max(1, min(16, round(ext / 300)))), nav_fk, door_fk, M['door_triangle'])
print(f'written: NAVM {nav_fk} ({len(T)} triangles, door triangle {M["door_triangle"]})')
