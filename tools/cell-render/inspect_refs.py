"""Measure refs in a rendered cell against their real meshes. Run on a scene.blend from
render_cell.py:

    blender --background <out>/scene.blend --python tools/cell-render/inspect_refs.py -- <command> ...

Commands (FormIDs may be given as hex alone, e.g. 000D7D):
  boxes FK [FK ...]       world-space box of each ref's visible mesh and of its collision
  column X,Y              everything a ray straight down at (X, Y) meets: height, surface normal,
                          which ref, visible or collision; then what is overhead of each floor
  near X,Y,Z R            refs whose box comes within R of the point, with base EditorID, group,
                          box, and whether the mesh brought collision

Why: ObjectBounds are a base record's box, not its shape. A shelf's bounds include its end
panels, so "inside the bounds" passed a key that lay buried in one (2026-12-20). Measure the mesh.
Collision objects live in K: collections that are never evaluated: use matrix_basis for them.
"""
import bpy, json, sys
from pathlib import Path
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

args = sys.argv[sys.argv.index('--') + 1:]
S = json.loads((Path(bpy.data.filepath).parent / 'scene.json').read_text(encoding='utf-8'))
M = {c['model']: c for c in bpy.data.collections if c.name.startswith('M:') and 'model' in c}
K = {c['model']: c for c in bpy.data.collections if c.name.startswith('K:') and 'model' in c}
refs = {r['formkey']: r for r in S['refs']}

def out(s):
    print('[inspect] ' + s, flush=True)

def ref_matrix(r):
    rx, ry, rz = r['rot']
    return (Matrix.Translation(Vector(r['pos'])) @ Matrix.Rotation(-rx, 4, 'X') @ Matrix.Rotation(-ry, 4, 'Y')
            @ Matrix.Rotation(-rz, 4, 'Z') @ Matrix.Scale(r['scale'], 4))

def world_points(r, which):
    coll = (M if which == 'vis' else K).get(r.get('model') or '')
    if not coll:
        return []
    W = ref_matrix(r); pts = []
    for o in coll.objects:
        mw = o.matrix_world if which == 'vis' else o.matrix_basis
        pts += [W @ mw @ v.co for v in o.data.vertices]
    return pts

def box(pts):
    return [min(p[i] for p in pts) for i in range(3)], [max(p[i] for p in pts) for i in range(3)]

def fmt(b):
    lo, hi = b
    return 'x %.1f..%.1f  y %.1f..%.1f  z %.1f..%.1f' % (lo[0], hi[0], lo[1], hi[1], lo[2], hi[2])

def find(fk):
    if fk in refs:
        return refs[fk]
    hits = [r for k, r in refs.items() if k.upper().startswith(fk.upper() + ':')]
    if len(hits) != 1:
        raise SystemExit(f'{fk}: {len(hits)} refs match')
    return hits[0]

cmd = args[0]
if cmd == 'boxes':
    for fk in args[1:]:
        r = find(fk)
        out(f"{r['formkey']} {r['base_edid']} ({r['group']}) at {[round(x, 2) for x in r['pos']]} rot {[round(x, 3) for x in r['rot']]}")
        for which in ('vis', 'col'):
            pts = world_points(r, which)
            out(f"   {which}: {fmt(box(pts)) if pts else 'none'}")
elif cmd in ('column', 'near'):
    # one soup of everything, remembering which ref and layer each face came from
    verts, polys, owner = [], [], []
    for r in S['refs']:
        if r['kind'] != 'mesh' or r['disabled']:
            continue
        for which in ('vis', 'col'):
            coll = (M if which == 'vis' else K).get(r['model'])
            if not coll:
                continue
            W = ref_matrix(r)
            for o in coll.objects:
                mw = o.matrix_world if which == 'vis' else o.matrix_basis
                b = len(verts); verts += [W @ mw @ v.co for v in o.data.vertices]
                for p in o.data.polygons:
                    polys.append([b + i for i in p.vertices]); owner.append((r, which))
    if cmd == 'column':
        x, y = (float(v) for v in args[1].split(','))
        bvh = BVHTree.FromPolygons(verts, polys, all_triangles=False)
        o = Vector((x, y, 1e5))
        while True:
            loc, n, idx, d = bvh.ray_cast(o, Vector((0, 0, -1)))
            if loc is None:
                break
            r, which = owner[idx]
            out(f"z {loc.z:8.1f}  normal z {n.z:+.2f}  {which}  {r['formkey']} {r['base_edid']}")
            o = loc + Vector((0, 0, -0.05))
    else:
        x, y, z = (float(v) for v in args[1].split(',')); R = float(args[2])
        seen = set()
        for r in S['refs']:
            if r['kind'] != 'mesh' or r['disabled'] or r['formkey'] in seen:
                continue
            pts = world_points(r, 'vis')
            if not pts:
                continue
            lo, hi = box(pts)
            dx = max(lo[0] - x, 0, x - hi[0]); dy = max(lo[1] - y, 0, y - hi[1]); dz = max(lo[2] - z, 0, z - hi[2])
            if (dx * dx + dy * dy + dz * dz) ** 0.5 <= R:
                seen.add(r['formkey'])
                col = 'collision' if K.get(r['model']) and K[r['model']].objects else 'NO collision'
                out(f"{r['formkey'][:6]} {r['base_edid'][:36]:36} {r['group']:10} {fmt((lo, hi))}  {col}")
else:
    raise SystemExit(f'unknown command {cmd}')
