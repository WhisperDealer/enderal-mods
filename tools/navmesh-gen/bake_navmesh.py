"""Bake a navmesh for an interior from its collision, inside Blender. Run by navmesh_gen.py as:
    blender --background <scene.blend> --python bake_navmesh.py -- <config.json>

The scene.blend comes from tools/cell-render, which imports each mesh's Havok collision into a
`K:<model>` collection. Here every ref that the game treats as static (statics, furniture,
containers, doors, activators) contributes its collision, transformed into the cell, to one BVH.
Loose clutter (misc items, books, ingredients, weapons...) is left out: it is dynamic and actors
push it aside. NPCs and markers have no collision.

Then, in the manner of Recast:
  1. SAMPLE every `sample` units in x and y: cast a ray straight down through the whole room and
     keep every surface it crosses whose slope is walkable and which has `height` units of head
     room above it. A column can hold several of these (the ground floor under the loft, the loft).
  2. LINK each surface to its four neighbours when the step between them is at most `step` and
     nothing stands between them at knee, waist and head height (thin walls have no thickness to
     sample, so this is what stops the mesh leaking through one).
  3. ERODE by the agent's radius: drop every surface closer than `radius` to an unwalkable one.
  4. MESH a lattice of `square`-unit squares, two triangles each, wound like SureAI's. A square
     is kept when all the samples under it are walkable and linked to one another.
  5. KEEP what the door's arrival point reaches.
Writes the vertices, triangles, edge links and door triangle as JSON.
"""
import bpy, bmesh, json, math, sys, collections
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

C = json.loads(open(sys.argv[sys.argv.index('--') + 1], encoding='utf-8').read())
S = json.loads(open(C['scene'], encoding='utf-8').read())
SAMPLE = C.get('sample', 8.0)
SQUARE = int(round(C.get('square', 16.0) / SAMPLE))      # samples per square side
HEIGHT = C.get('height', 110.0)
RADIUS = C.get('radius', 12.0)          # grid erosion: ledges and unlinked neighbours
BODY = C.get('body', 24.0)              # actor radius, tested against collision by horizontal rays
# Above the floor it stands on. Nothing below 40: at 20 a ray from a stair tread meets the riser
# of the step after next, and the stairs closed. 12 apart, so a table top (a slab ~10 thick at
# 50-65) cannot pass between two rays. Lower things are left to the vertical head-room test.
BODY_HEIGHTS = tuple(C.get('body_heights', (40.0, 52.0, 64.0, 76.0, 90.0)))
# Furniture's own clearance. 0 leaves furniture out of the body test. Within APPROACH_RANGE of a spot
# where an NPC uses a piece (`approach`: beside a bed, in front of a bench) FURNITURE_NEAR applies
# instead, so the mesh still runs up to it.
FURNITURE_BODY = C.get('furniture_body', 0.0)
FURNITURE_NEAR = C.get('furniture_near', 16.0)
APPROACH = [a['at'] for a in C.get('approach', [])]
APPROACH_RANGE = C.get('approach_range', 80.0)
BODY_DIRS = 16
STEP = C.get('step', 30.0)
MIN_NZ = math.cos(math.radians(C.get('max_slope', 50.0)))
DYNAMIC = {'MiscItems', 'Books', 'Ingredients', 'Ingestibles', 'Weapons', 'Armors', 'Keys',
           'SoulGems', 'Ammunitions', 'Scrolls', 'Lights'}

def log(m):
    print('[navmesh] ' + m, flush=True)

def ref_matrix(r):
    rx, ry, rz = r['rot']
    R = Matrix.Rotation(-rx, 4, 'X') @ Matrix.Rotation(-ry, 4, 'Y') @ Matrix.Rotation(-rz, 4, 'Z')
    return Matrix.Translation(Vector(r['pos'])) @ R @ Matrix.Scale(r['scale'], 4)

# ---------------------------------------------------------------- the collision soup
KCOLL = {c['model']: c for c in bpy.data.collections if c.name.startswith('K:') and 'model' in c}
verts, polys = [], []
body_polys = []      # the same faces minus Furniture's: the body test keeps clear of everything else
used, nocol = 0, set()
lo = Vector((1e9, 1e9, 1e9)); hi = -lo
for r in S['refs']:
    if r['kind'] != 'mesh' or r['disabled'] or r['group'] in DYNAMIC:
        continue
    kc = KCOLL.get(r['model'])
    if kc is None or not kc.objects:
        nocol.add(r['model'])
        continue
    M = ref_matrix(r)
    for o in kc.objects:
        # matrix_basis, not matrix_world: a K: collection is in no view layer, so Blender never
        # evaluates its objects and their matrix_world is stale (identity). They have no parent.
        W = M @ o.matrix_basis
        base = len(verts)
        for v in o.data.vertices:
            p = W @ v.co
            verts.append(p)
            lo = Vector(map(min, lo, p)); hi = Vector(map(max, hi, p))
        for pg in o.data.polygons:
            polys.append([base + i for i in pg.vertices])
            if r['group'] != 'Furniture':
                body_polys.append(polys[-1])
    used += 1
bvh = BVHTree.FromPolygons(verts, polys, all_triangles=False)
# Furniture (chairs, beds, benches, crafting stations) is what NPCs walk UP to: SureAI's meshes run
# right to it, and a body-width ring round it cut Adrian off from the alchemy lab and the reading
# table's chair. It still blocks head room and links, so nothing walks through a bench. `furniture_body`
# gives it a ring of its own, narrower where the piece is used.
bvh_body = BVHTree.FromPolygons(verts, body_polys, all_triangles=False)
log(f'collision from {used} refs: {len(polys)} faces; {len(nocol)} meshes have none')

# ---------------------------------------------------------------- 1. sample surfaces
x0, y0 = math.floor(lo.x / SAMPLE) * SAMPLE, math.floor(lo.y / SAMPLE) * SAMPLE
nx, ny = int((hi.x - x0) / SAMPLE) + 2, int((hi.y - y0) / SAMPLE) + 2
DOWN, UP = Vector((0, 0, -1)), Vector((0, 0, 1))
spans = {}          # (i, j) -> list of heights, low to high
for i in range(nx):
    for j in range(ny):
        x, y = x0 + i * SAMPLE, y0 + j * SAMPLE
        o = Vector((x, y, hi.z + 10)); found = []
        while True:
            loc, nrm, idx, d = bvh.ray_cast(o, DOWN)
            if loc is None:
                break
            if abs(nrm.z) >= MIN_NZ:
                up_hit = bvh.ray_cast(loc + Vector((0, 0, 2)), UP, HEIGHT)[0]
                if up_hit is None:
                    found.append(loc.z)
            o = loc + Vector((0, 0, -0.5))
        if found:
            # one surface per 4 units of height (a floor's two faces, a rug on a tile)
            found.sort(); keep = []
            for z in found:
                if not keep or z - keep[-1] > 4:
                    keep.append(z)
                else:
                    keep[-1] = max(keep[-1], z)
            spans[(i, j)] = keep

# Close hairline cracks. Kit floor pieces often leave a gap of a few units between their collision
# (floor tiles against a connector strip); an actor steps over it, a ray falls through it. An empty
# sample whose two opposite neighbours both have a floor at about the same height gets one too,
# if there is head room there.
def has_near(zs, z):
    return any(abs(a - z) <= STEP for a in zs)
added = 0
for (i, j) in [(i, j) for i in range(nx) for j in range(ny)]:
    here = spans.get((i, j), [])
    for di, dj in ((1, 0), (0, 1)):
        a, b = spans.get((i - di, j - dj)), spans.get((i + di, j + dj))
        if not a or not b:
            continue
        for za in a:
            zb = min(b, key=lambda z: abs(z - za))
            if abs(zb - za) > STEP / 2 or has_near(here, max(za, zb)):
                continue
            z = max(za, zb); p = Vector((x0 + i * SAMPLE, y0 + j * SAMPLE, z))
            if bvh.ray_cast(p + Vector((0, 0, 2)), UP, HEIGHT)[0] is not None:
                continue
            q0 = Vector((x0 + (i - di) * SAMPLE, y0 + (j - dj) * SAMPLE, z + STEP + 4))
            q1 = Vector((x0 + (i + di) * SAMPLE, y0 + (j + dj) * SAMPLE, z + STEP + 4))
            if bvh.ray_cast(q0, q1 - q0, (q1 - q0).length)[0] is not None:
                continue
            here = sorted(here + [z]); added += 1
    if here:
        spans[(i, j)] = here
nspan = sum(len(v) for v in spans.values())
log(f'{nx} x {ny} samples, {nspan} walkable surfaces ({added} filled across cracks)')

# ---------------------------------------------------------------- 2. link neighbours
def clear_between(a, b, za, zb):
    pa = Vector((x0 + a[0] * SAMPLE, y0 + a[1] * SAMPLE, 0)); pb = Vector((x0 + b[0] * SAMPLE, y0 + b[1] * SAMPLE, 0))
    base = max(za, zb)
    for dz in (STEP + 4, 60, HEIGHT - 10):
        p, q = pa.copy(), pb.copy(); p.z = q.z = base + dz
        if bvh.ray_cast(p, q - p, (q - p).length)[0] is not None:
            return False
        if bvh.ray_cast(q, p - q, (q - p).length)[0] is not None:
            return False
    return True

N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
links = collections.defaultdict(set)      # (i, j, k) -> {(i2, j2, k2)}
for (i, j), zs in spans.items():
    for di, dj in ((1, 0), (0, 1)):
        other = spans.get((i + di, j + dj))
        if not other:
            continue
        for k, z in enumerate(zs):
            best = None
            for k2, z2 in enumerate(other):
                if abs(z2 - z) <= STEP and (best is None or abs(z2 - z) < abs(other[best] - z)):
                    best = k2
            if best is not None and clear_between((i, j), (i + di, j + dj), z, other[best]):
                a, b = (i, j, k), (i + di, j + dj, best)
                links[a].add(b); links[b].add(a)

# ---------------------------------------------------------------- 3. erode
allspans = [(i, j, k) for (i, j), zs in spans.items() for k in range(len(zs))]
dist = {}
q = collections.deque()
for s in allspans:
    if len(links[s]) < 4:
        dist[s] = 0; q.append(s)
while q:
    s = q.popleft()
    for t in links[s]:
        if t not in dist:
            dist[t] = dist[s] + 1; q.append(t)
need = max(0, math.ceil((RADIUS - SAMPLE / 2) / SAMPLE))
kept = {s for s in allspans if dist.get(s, 99) >= need}
log(f'eroded by {RADIUS} ({need} samples): {len(kept)} of {len(allspans)} surfaces kept')

# The body test. Grid erosion only sees what a vertical ray or a ray along a grid line meets, so a
# table top overhanging the floor, a brace lying diagonally at knee height, or a wall panel exactly
# on a grid line slipped through, and an NPC walked into the miniature's table and caught on the
# braces by the alchemy lab (in game, 2026-12-20). Here every remaining surface casts BODY_DIRS
# horizontal rays of length BODY at each of BODY_HEIGHTS; anything they meet is too close.
DIRS = [Vector((math.cos(2 * math.pi * k / BODY_DIRS), math.sin(2 * math.pi * k / BODY_DIRS), 0)) for k in range(BODY_DIRS)]
def body_clear(s):
    p0 = Vector((x0 + s[0] * SAMPLE, y0 + s[1] * SAMPLE, spans[(s[0], s[1])][s[2]]))
    furniture = FURNITURE_BODY
    if any(math.hypot(p0.x - a[0], p0.y - a[1]) <= APPROACH_RANGE and abs(p0.z - a[2]) <= 48 for a in APPROACH):
        furniture = min(furniture, FURNITURE_NEAR)
    for h in BODY_HEIGHTS:
        p = p0 + Vector((0, 0, h))
        for d in DIRS:
            if bvh_body.ray_cast(p, d, BODY)[0] is not None:
                return False
            if furniture and bvh.ray_cast(p, d, furniture)[0] is not None:
                return False
    return True
before_body = len(kept)
kept = {s for s in kept if body_clear(s)}
log(f'body test ({BODY} at {", ".join(str(int(h)) for h in BODY_HEIGHTS)}; furniture {FURNITURE_BODY}'
    + (f', {FURNITURE_NEAR} at {len(APPROACH)} approach spots' if FURNITURE_BODY and APPROACH else '')
    + f'): {len(kept)} of {before_body} surfaces clear')

def height(s):
    return spans[(s[0], s[1])][s[2]]

# ---------------------------------------------------------------- 4. the lattice
vid, V = {}, []
def vert(s):
    if s not in vid:
        vid[s] = len(V); V.append((x0 + s[0] * SAMPLE, y0 + s[1] * SAMPLE, height(s)))
    return vid[s]

T = []
cornered = set()      # ((i, j), corner span) used by a square already built at (i, j)
for (i, j), zs in spans.items():
    if i % SQUARE or j % SQUARE:
        continue
    for k in range(len(zs)):
        start = (i, j, k)
        if start not in kept:
            continue
        # walk the square's samples, each one linked to one already taken
        got = {(i, j): start}; frontier = [start]
        while frontier:
            s = frontier.pop()
            for t in links[s]:
                if t in kept and i <= t[0] <= i + SQUARE and j <= t[1] <= j + SQUARE and (t[0], t[1]) not in got:
                    got[(t[0], t[1])] = t; frontier.append(t)
        if len(got) != (SQUARE + 1) ** 2:
            continue
        corners = [got[(i, j)], got[(i + SQUARE, j)], got[(i + SQUARE, j + SQUARE)], got[(i, j + SQUARE)]]
        if any(((i, j), c) in cornered for c in corners):
            continue      # the same patch of floor reached from a second surface in one column
        cornered.update(((i, j), c) for c in corners)
        a, b = vert(got[(i, j)]), vert(got[(i + SQUARE, j)])
        c, d = vert(got[(i + SQUARE, j + SQUARE)]), vert(got[(i, j + SQUARE)])
        T.append((a, b, c)); T.append((a, c, d))     # counter-clockwise from above, as SureAI's

def edge_links(T):
    owner = {}
    for ti, (a, b, c) in enumerate(T):
        for e, (u, v) in enumerate(((a, b), (b, c), (c, a))):
            owner.setdefault(frozenset((u, v)), []).append((ti, e))
    L = [[-1, -1, -1] for _ in T]
    for key, us in owner.items():
        if len(us) == 2:
            (t1, e1), (t2, e2) = us
            L[t1][e1] = t2; L[t2][e2] = t1
        elif len(us) > 2:
            raise SystemExit(f'an edge is shared by {len(us)} triangles')
    return L

L = edge_links(T)

# ---------------------------------------------------------------- 5. keep what the door reaches
def tri_z_at(t, x, y):
    (ax, ay, az), (bx, by, bz), (cx, cy, cz) = (V[t[0]], V[t[1]], V[t[2]])
    den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
    if abs(den) < 1e-9:
        return None
    l1 = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / den
    l2 = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / den
    l3 = 1 - l1 - l2
    if min(l1, l2, l3) < -1e-6:
        return None
    return l1 * az + l2 * bz + l3 * cz

def find_tri(p, reach=0.0, dz=48.0, among=None):
    best, bd = None, 1e18
    for ti, t in enumerate(T):
        if among is not None and ti not in among:
            continue
        z = tri_z_at(t, p[0], p[1])
        if z is not None and abs(z - p[2]) <= dz:
            return ti, 0.0
        if reach:
            cx = sum(V[v][0] for v in t) / 3; cy = sum(V[v][1] for v in t) / 3; cz = sum(V[v][2] for v in t) / 3
            d = math.hypot(cx - p[0], cy - p[1])
            if d < bd and abs(cz - p[2]) <= dz:
                best, bd = ti, d
    if best is not None and bd <= reach:
        return best, bd
    return None, bd

door, dd = find_tri(C['arrival'], reach=64)
if door is None:
    raise SystemExit(f"no walkable triangle within 64 of the door's arrival point {C['arrival']}")
seen = {door}; q = collections.deque([door])
while q:
    t = q.popleft()
    for n in L[t]:
        if n >= 0 and n not in seen:
            seen.add(n); q.append(n)
dropped = len(T) - len(seen)

# every piece, for the debug view: component id per triangle (0 = the door's)
comp = [-1] * len(T); cid = 0
for st in [door] + list(range(len(T))):
    if comp[st] >= 0:
        continue
    comp[st] = cid; qq = collections.deque([st])
    while qq:
        t = qq.popleft()
        for n in L[t]:
            if n >= 0 and comp[n] < 0:
                comp[n] = cid; qq.append(n)
    cid += 1
json.dump({'vertices': V, 'triangles': T, 'component': comp}, open(C['out'].replace('.json', '-all.json'), 'w'))
log(f'{cid} separate pieces before the door cut')

# renumber
order = sorted(seen)
newt = {t: n for n, t in enumerate(order)}
usedv = sorted({v for t in order for v in T[t]})
newv = {v: n for n, v in enumerate(usedv)}
V2 = [V[v] for v in usedv]
T2 = [tuple(newv[v] for v in T[t]) for t in order]
T, V = T2, V2
L = edge_links(T)
door = newt[door]
log(f'{len(T)} triangles on {len(V)} vertices reachable from the door; {dropped} unreachable dropped')

problems = []
for spot in C.get('reach', []):
    t, d = find_tri(spot['at'], reach=spot.get('within', 40.0), dz=spot.get('dz', 48.0))
    if t is None:
        problems.append(f"{spot['what']} at {spot['at']}: nearest reachable triangle {d:.0f} away")
    else:
        log(f"reaches {spot['what']} ({d:.0f} from it)")
for p in problems:
    log('NOT REACHED: ' + p)

json.dump({'vertices': V, 'triangles': T, 'links': L, 'door_triangle': door,
           'problems': problems, 'no_collision': sorted(nocol),
           'params': {'sample': SAMPLE, 'square': SQUARE * SAMPLE, 'height': HEIGHT, 'radius': RADIUS, 'body': BODY, 'step': STEP}},
          open(C['out'], 'w', encoding='utf-8'))
log('wrote ' + C['out'])
