"""Trace whether an interior's navmesh joins two spots, from the cell's YAML. Needs no Creation Kit.

    py .claude/skills/ck-check/scripts/mesh-route.py "<cell RecordData.yaml>" chair=289.9,235.2,0 bed=270,-430,0 [--body 44]

Every spot is joined to the first one. For each it prints how far the spot is from the mesh, and the
narrowest shared triangle edge on the widest route. That edge is only an UPPER limit on the free width: a route
can be tighter than it, so "ok" means joined, not proven walkable. The Creation Kit's test_path settles it.
Exit code 1 when a spot is over 40 units off the mesh, not joined, or the edge is narrower than the body.
"""
import argparse
import heapq
import math
import pathlib
import re
import sys

ap = argparse.ArgumentParser()
ap.add_argument('cell')
ap.add_argument('spots', nargs='+', help='name=X,Y,Z')
ap.add_argument('--body', type=float, default=44)
a = ap.parse_args()
text = pathlib.Path(a.cell).read_text(encoding='utf-8-sig').replace('\r\n', '\n')
block = re.search(r'^NavigationMeshes:\n.*?(?=^\S(?<!-))', text, re.S | re.M)
if not block:
    sys.exit('the cell has no navmesh')
V, T = [], []
for mesh in re.split(r'^- FormKey: ', block.group(0), flags=re.M)[1:]:
    base = len(V)
    verts = re.search(r'^    Vertices:\n((?:    - .+\n)+)', mesh, re.M).group(1)
    V += [tuple(map(float, l[6:].split(','))) for l in verts.splitlines()]
    T += [tuple(base + int(x) for x in t.split(',')) for t in re.findall(r'^    - Vertices: (.+)$', mesh, re.M)]
print(f'{len(V)} vertices, {len(T)} triangles')


def seg(p, q, r):
    """distance from p to the segment qr, in plan"""
    dx, dy = r[0] - q[0], r[1] - q[1]
    n = dx * dx + dy * dy
    k = max(0, min(1, ((p[0] - q[0]) * dx + (p[1] - q[1]) * dy) / n)) if n else 0
    return math.hypot(p[0] - q[0] - k * dx, p[1] - q[1] - k * dy)


def off(p, t):
    """how far p is from triangle t: plan distance, plus height where floors are stacked"""
    c = [V[i] for i in t]
    side = [(c[i][0] - p[0]) * (c[i - 2][1] - p[1]) - (c[i][1] - p[1]) * (c[i - 2][0] - p[0]) for i in range(3)]
    flat = 0 if min(side) >= 0 or max(side) <= 0 else min(seg(p, c[i], c[i - 1]) for i in range(3))
    low, high = min(v[2] for v in c), max(v[2] for v in c)
    return math.hypot(flat, max(0, low - p[2], p[2] - high))


edges = {}
for n, t in enumerate(T):
    for i in range(3):
        edges.setdefault(frozenset((t[i], t[i - 1])), []).append(n)
joined = {n: [] for n in range(len(T))}
for e, ts in edges.items():
    if len(ts) == 2:
        w = math.dist(*(V[i] for i in e))
        joined[ts[0]].append((ts[1], w))
        joined[ts[1]].append((ts[0], w))

spots = {}
for s in a.spots:
    name, xyz = s.split('=')
    p = tuple(map(float, xyz.split(',')))
    if len(p) != 3:
        sys.exit(f'{name}: give X,Y,Z')
    spots[name] = min((off(p, t), n) for n, t in enumerate(T))
first = next(iter(spots))
best, queue = {spots[first][1]: math.inf}, [(-math.inf, spots[first][1])]
while queue:
    w, n = heapq.heappop(queue)
    for m, edge in joined[n]:
        new = min(-w, edge)
        if new > best.get(m, 0):
            best[m] = new
            heapq.heappush(queue, (-new, m))
fail = False
for name, (d, n) in spots.items():
    w = best.get(n)
    bad = d > 40 or w is None or w < a.body
    fail |= bad
    how = 'the start' if name == first else 'NOT JOINED' if w is None else 'same triangle' if w == math.inf else f'narrowest edge {w:.1f}'
    print(f'{"FAIL" if bad else "ok  "} {name}: {d:.1f} from the mesh, {how}')
sys.exit(1 if fail else 0)
