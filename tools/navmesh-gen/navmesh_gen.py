"""Generate an interior's navmesh from its collision and write it into the cell's Spriggit YAML.

    py tools/navmesh-gen/navmesh_gen.py "<cell RecordData.yaml>" --navmesh 00093F --door 000801
        --arrival X,Y,Z [--reach "name=X,Y,Z" ...] [--write]

  1. tools/cell-render builds the cell in Blender, with each mesh's Havok collision.
  2. bake_navmesh.py samples that collision and builds the mesh (see its docstring).
  3. With --write, the NAVM goes into the cell YAML in place of the old one, in the same shape
     06-navmesh.ps1 writes: Found on every triangle, Door + Found on the door triangle, one
     DoorTriangles entry, the NavmeshGrid, and a NavigationDoorLink on the door ref.
  4. The cell is rendered again, so navmesh.png shows what was written.

--navmesh and --door take a hex FormID of the cell's own plugin. --arrival is where the player
lands coming through that door (the OTHER door's TeleportDestination).
"""
import argparse, json, math, re, struct, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
DOOR_UNKNOWN = -460622861     # the same on all 34 door triangles in the Sun Temple's cells


def F(v):
    if abs(v) < 1e-7:
        v = 0.0
    s = f'{v:.6f}'.rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s


def build_grid(V, T, div):
    mn = [min(v[i] for v in V) for i in range(3)]
    mx = [max(v[i] for v in V) for i in range(3)]
    sx, sy = (mx[0] - mn[0]) / div, (mx[1] - mn[1]) / div
    lists = [[] for _ in range(div * div)]
    clamp = lambda n: max(0, min(div - 1, n))
    for ti, t in enumerate(T):
        xs = [V[k][0] for k in t]; ys = [V[k][1] for k in t]
        c0, c1 = clamp(math.floor((min(xs) - mn[0]) / sx)), clamp(math.floor((max(xs) - mn[0]) / sx))
        r0, r1 = clamp(math.floor((min(ys) - mn[1]) / sy)), clamp(math.floor((max(ys) - mn[1]) / sy))
        for row in range(r0, r1 + 1):
            for col in range(c0, c1 + 1):
                lists[row * div + col].append(ti)
    raw = b''.join(struct.pack('<I', len(l)) + b''.join(struct.pack('<H', t) for t in l) for l in lists)
    return mn, mx, sx, sy, raw.hex().upper()


def navmesh_yaml(M, nav_fk, cell_fk, door_fk, div):
    V, T, L, door = M['vertices'], M['triangles'], M['links'], M['door_triangle']
    if len(V) > 65000 or len(T) > 32000:
        raise SystemExit('the mesh is too large for 16-bit indices')
    mn, mx, sx, sy, hexgrid = build_grid(V, T, div)
    out = ['NavigationMeshes:', f'- FormKey: {nav_fk}', '  Data:', '    Parent:',
           '      MutagenObjectType: CellNavmeshParent', f'      Parent: {cell_fk}', '    Vertices:']
    out += [f'    - {F(v[0])}, {F(v[1])}, {F(v[2])}' for v in V]
    out.append('    Triangles:')
    for ti, (t, l) in enumerate(zip(T, L)):
        out += [f'    - Vertices: {t[0]}, {t[1]}, {t[2]}', f'      EdgeLink_0_1: {l[0]}',
                f'      EdgeLink_1_2: {l[1]}', f'      EdgeLink_2_0: {l[2]}', '      Flags:']
        if ti == door:
            out.append('      - Door')
        out.append('      - Found')
    out += ['    DoorTriangles:', f'    - TriangleBeforeDoor: {door}', f'      Unknown: {DOOR_UNKNOWN}',
            f'      Door: {door_fk}', f'    NavmeshGridDivisor: {div}', f'    MaxDistanceX: {F(sx)}',
            f'    MaxDistanceY: {F(sy)}', f'    Min: {F(mn[0])}, {F(mn[1])}, {F(mn[2])}',
            f'    Max: {F(mx[0])}, {F(mx[1])}, {F(mx[2])}', f'    NavmeshGrid: 0x{hexgrid}']
    return '\n'.join(out) + '\n'


def install(cell_path: Path, block, nav_fk, door_fk, door_tri):
    raw = cell_path.read_bytes().decode('utf-8')
    crlf = '\r\n' in raw
    text = raw.replace('\r\n', '\n')
    text = re.sub(r'(?ms)^NavigationMeshes:\n.*?(?=^(Persistent|Temporary):)', '', text, count=1)
    at = re.search(r'(?m)^Persistent:\n', text)
    if not at:
        raise SystemExit(f'{cell_path} has no Persistent group')
    text = text[:at.start()] + block + text[at.start():]
    text = re.sub(r'(?m)^  NavigationDoorLink:\n(?:    [^\n]*\n)+', '', text)
    dm = re.search(r'(?m)^  FormKey: ' + re.escape(door_fk) + r'\n(?:  [^\n]*\n)*?  TeleportDestination:\n(?:    [^\n]*\n)+', text)
    if not dm:
        raise SystemExit(f'door {door_fk} with a teleport not found in {cell_path}')
    text = text[:dm.end()] + f'  NavigationDoorLink:\n    NavMesh: {nav_fk}\n    TeleportMarkerTriangle: {door_tri}\n' + text[dm.end():]
    if text.count('NavigationDoorLink:') != 1 or len(re.findall(r'(?m)^NavigationMeshes:', text)) != 1:
        raise SystemExit(f'{cell_path} did not end up with exactly one navmesh and one door link')
    if crlf:
        text = text.replace('\n', '\r\n')
    cell_path.write_bytes(text.encode('utf-8'))


def vec(s):
    return [float(x) for x in s.split(',')]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('cell', type=Path)
    ap.add_argument('--navmesh', required=True, help='hex FormID of the NAVM (the cell plugin\'s own)')
    ap.add_argument('--door', required=True, help='hex FormID of the load door ref in this cell')
    ap.add_argument('--arrival', required=True, type=vec)
    ap.add_argument('--reach', nargs='*', default=[], help='name=X,Y,Z spots that must be reachable')
    ap.add_argument('--sample', type=float, default=8)
    ap.add_argument('--square', type=float, default=16)
    ap.add_argument('--height', type=float, default=110)
    ap.add_argument('--radius', type=float, default=12)
    ap.add_argument('--step', type=float, default=30)
    ap.add_argument('--body', type=float, default=24, help="actor radius kept clear of collision at knee, waist and chest")
    ap.add_argument('--body-heights', type=vec, default=[40, 52, 64, 76, 90], help='heights the body test casts its rays at, comma separated')
    ap.add_argument('--furniture-body', type=float, default=0, help='clearance round Furniture records; 0 leaves them out of the body test')
    ap.add_argument('--approach', nargs='*', default=[], help='name=X,Y,Z spots where an NPC uses a piece of furniture: only 16 units of furniture clearance within 80 of each')
    ap.add_argument('--grid', type=int, default=0, help='NavmeshGridDivisor; default ~300 units a square')
    ap.add_argument('--write', action='store_true', help='write the NAVM into the cell YAML')
    args = ap.parse_args()

    cell = args.cell.resolve()
    plugin_root = next(p for p in cell.parents if (p / 'spriggit-meta.json').exists())
    plugin = json.loads((plugin_root / 'spriggit-meta.json').read_text(encoding='utf-8-sig'))['ModKey']
    cell_fk = re.search(r'([0-9A-Fa-f]{6})_' + re.escape(plugin), cell.parent.name)
    if not cell_fk:
        raise SystemExit(f'{cell.parent.name} is not a cell of {plugin}')
    cell_fk = f'{cell_fk.group(1).upper()}:{plugin}'
    nav_fk = f'{int(args.navmesh, 16):06X}:{plugin}'
    door_fk = f'{int(args.door, 16):06X}:{plugin}'

    work = REPO / 'reference' / 'navmesh' / cell.parent.name.split(' - ')[0]
    work.mkdir(parents=True, exist_ok=True)
    py = sys.executable
    r = subprocess.run([py, str(REPO / 'tools/cell-render/render_cell.py'), str(cell), '--out', str(work / 'before')])
    if r.returncode:
        raise SystemExit('cell-render failed')

    def spots(given):
        return [{'what': n, 'at': vec(at)} for n, at in (s.split('=', 1) for s in given)]
    reach = spots(args.reach)
    cfg = {'scene': str(work / 'before' / 'scene.json'), 'out': str(work / 'navmesh.json'),
           'arrival': args.arrival, 'reach': reach, 'sample': args.sample, 'square': args.square,
           'height': args.height, 'radius': args.radius, 'step': args.step, 'body': args.body,
           'body_heights': args.body_heights, 'furniture_body': args.furniture_body, 'approach': spots(args.approach)}
    (work / 'config.json').write_text(json.dumps(cfg, indent=1), encoding='utf-8')
    tools = json.loads((REPO / '.claude/config/tools.json').read_text(encoding='utf-8-sig'))
    blender = tools.get('blender') or r'C:\Program Files\Blender Foundation\Blender 4.5\blender.exe'
    p = subprocess.run([blender, '--background', str(work / 'before' / 'scene.blend'), '--python',
                        str(HERE / 'bake_navmesh.py'), '--', str(work / 'config.json')],
                       capture_output=True, text=True, encoding='utf-8', errors='replace')
    (work / 'bake.log').write_text(p.stdout + '\n' + p.stderr, encoding='utf-8')
    for line in p.stdout.splitlines():
        if line.startswith('[navmesh]'):
            print(line[10:])
    if p.returncode or not (work / 'navmesh.json').exists():
        raise SystemExit(f'bake failed; see {work / "bake.log"}')
    M = json.loads((work / 'navmesh.json').read_text(encoding='utf-8'))
    if M['problems']:
        raise SystemExit('not written: ' + '; '.join(M['problems']))

    V = M['vertices']
    ext = max(max(v[0] for v in V) - min(v[0] for v in V), max(v[1] for v in V) - min(v[1] for v in V))
    div = args.grid or max(1, min(16, round(ext / 300)))
    block = navmesh_yaml(M, nav_fk, cell_fk, door_fk, div)
    if not args.write:
        print(f'dry run: {len(M["triangles"])} triangles; pass --write to put it in {cell.name}')
        return
    install(cell, block, nav_fk, door_fk, M['door_triangle'])
    print(f'written: NAVM {nav_fk} ({len(M["triangles"])} triangles, door triangle {M["door_triangle"]}, grid {div}x{div})')
    subprocess.run([py, str(REPO / 'tools/cell-render/render_cell.py'), str(cell), '--out', str(work / 'after')])


if __name__ == '__main__':
    main()
