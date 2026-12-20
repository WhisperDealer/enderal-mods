"""Measure how far a cell's EXISTING navmesh keeps from collision: for every vertex on the mesh's
open boundary, the shortest horizontal distance to collision at knee, waist and chest height
(32 rays each). Use it on a SureAI room to calibrate bake_navmesh.py's --radius:
    blender --background <render dir>/scene.blend --python measure_clearance.py
"""
import bpy, json, math, sys
from pathlib import Path
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
blend = Path(bpy.data.filepath)
S = json.loads((blend.parent / 'scene.json').read_text(encoding='utf-8'))
DYNAMIC = {'MiscItems', 'Books', 'Ingredients', 'Ingestibles', 'Weapons', 'Armors', 'Keys', 'SoulGems', 'Ammunitions', 'Scrolls', 'Lights'}
K = {c['model']: c for c in bpy.data.collections if c.name.startswith('K:') and 'model' in c}
def ref_matrix(r):
    rx, ry, rz = r['rot']
    return Matrix.Translation(Vector(r['pos'])) @ Matrix.Rotation(-rx, 4, 'X') @ Matrix.Rotation(-ry, 4, 'Y') @ Matrix.Rotation(-rz, 4, 'Z') @ Matrix.Scale(r['scale'], 4)
verts, polys = [], []
for r in S['refs']:
    if r['kind'] != 'mesh' or r['disabled'] or r['group'] in DYNAMIC or r['model'] not in K: continue
    M = ref_matrix(r)
    for o in K[r['model']].objects:
        W = M @ o.matrix_basis; b = len(verts)
        verts += [W @ v.co for v in o.data.vertices]; polys += [[b + i for i in p.vertices] for p in o.data.polygons]
bvh = BVHTree.FromPolygons(verts, polys, all_triangles=False)
for nm in S['navmeshes']:
    V, T = nm['vertices'], nm['triangles']
    edges = {}
    for t in T:
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])):
            k = (min(a, b), max(a, b)); edges[k] = edges.get(k, 0) + 1
    bverts = {v for e, n in edges.items() if n == 1 for v in e}
    ds = []
    for vi in bverts:
        p = Vector(V[vi]); best = 999
        for h in (30, 60, 90):
            for k in range(32):
                a = 2 * math.pi * k / 32; d = Vector((math.cos(a), math.sin(a), 0))
                hit = bvh.ray_cast(p + Vector((0, 0, h)), d, 200)
                if hit[0] is not None: best = min(best, hit[3])
        if best < 999: ds.append(best)
    ds.sort()
    q = lambda f: ds[int(f * (len(ds) - 1))]
    print(f'[clearance] {nm["formkey"]}: {len(T)} triangles, {len(bverts)} boundary vertices, {len(ds)} with collision within 200')
    print(f'[clearance]   distance to collision: min {ds[0]:.1f}  p10 {q(.1):.1f}  p25 {q(.25):.1f}  median {q(.5):.1f}  p75 {q(.75):.1f}')
