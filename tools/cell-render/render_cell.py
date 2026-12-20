"""Render an interior cell from its Spriggit YAML in headless Blender.

Gives a session eyes on a room without the Creation Kit or a game launch: reads every placed ref
in a cell's RecordData.yaml, resolves each base record to its .nif across the plugin's master
trees, pulls the meshes and their diffuse textures out of Enderal's BSAs into a cache, and renders
PNGs in Blender (Workbench engine, PyNifly importer).

    py tools/cell-render/render_cell.py "<cell RecordData.yaml>" [--out DIR] [--cut Z] [--look-at FORMKEY ...]

Views written to --out (default reference/renders/<cell EditorID>/):
    plan.png            top-down orthographic section, everything above --cut clipped away,
                        with a 256-unit coordinate grid labelled in game units
    iso_NE/NW/SE/SW.png cut-away dollhouse views from the four diagonals (back faces culled,
                        refs whose origin lies above --cut hidden)
    look_<hex>.png      for each --look-at ref: a view from 250 units in front of it, at eye height
    navmesh.png         the plan with the cell's navmesh triangles drawn over it (if it has one)
    scene.json          everything the Blender side was given, including unresolved refs

Paths come from .claude/config/tools.json (gameDataDir, bsab, blender). Assets are cached under
reference/render-cache/ (gitignored) and only extracted once.
"""
import argparse, json, os, re, subprocess, sys, math
from pathlib import Path

try:
    import yaml
    Loader = getattr(yaml, 'CSafeLoader', yaml.SafeLoader)
except ImportError:
    sys.exit('PyYAML is required: py -m pip install pyyaml')

REPO = Path(__file__).resolve().parents[2]
CACHE = REPO / 'reference' / 'render-cache'

# Base-record groups whose records carry a world model.
MODEL_GROUPS = ['Statics', 'MoveableStatics', 'Furniture', 'Containers', 'Doors', 'Activators',
                'TalkingActivators', 'MiscItems', 'Books', 'Lights', 'Florae', 'Trees',
                'Ingredients', 'Ingestibles', 'Weapons', 'Armors', 'Keys', 'SoulGems',
                'Ammunitions', 'IdleMarkers', 'Scrolls', 'AddonNodes']

# Archive precedence, lowest first: a later archive overwrites an earlier one in the cache.
ARCHIVES = ['Skyrim - Meshes0.bsa', 'Skyrim - Meshes1.bsa',
            'Skyrim - Textures0.bsa', 'Skyrim - Textures1.bsa', 'Skyrim - Textures2.bsa',
            'Skyrim - Textures3.bsa', 'Skyrim - Textures4.bsa', 'Skyrim - Textures5.bsa',
            'Skyrim - Textures6.bsa', 'Skyrim - Textures7.bsa', 'Skyrim - Textures8.bsa',
            '_ResourcePack.bsa', 'E - Meshes.bsa', 'E - Textures1.bsa', 'E - Textures2.bsa',
            'E - Update.bsa']

# Texture suffixes that are not the diffuse map. Workbench shows base colour only.
NON_DIFFUSE = re.compile(r'_(n|msn|m|s|g|e|p|em|sk|b|bl|rim)\.dds$', re.I)


def load_tools():
    p = REPO / '.claude' / 'config' / 'tools.json'
    if not p.exists():
        p = REPO / '.claude' / 'config' / 'tools.example.json'
    return json.loads(p.read_text(encoding='utf-8-sig'))


FK_SUFFIX = re.compile(r'(?:^| - )([0-9A-Fa-f]{6}_.+)$')


def fk_suffix(name):
    """'<EditorID> - <hex>_<plugin>' -> '<hex>_<plugin>'. Split on the hex, not on ' - ': plugin
    names contain ' - ' too ('EAM SE - Enderal Apothecarii Monastery.esp')."""
    m = FK_SUFFIX.search(name)
    return m.group(1) if m else name


def master_trees(cell_yaml: Path):
    """ModKey -> serialized tree, in load order (later wins), for the plugin owning this cell."""
    plugin_root = next(p for p in cell_yaml.parents if (p / 'spriggit-meta.json').exists())
    header = yaml.load((plugin_root / 'RecordData.yaml').read_text(encoding='utf-8'), Loader=Loader)
    own = header['ModKey']
    masters = [m['Master'] for m in header['ModHeader'].get('MasterReferences', [])]

    fixed = {'Skyrim.esm': REPO / 'reference/base/Skyrim',
             'Update.esm': REPO / 'reference/base/Update',
             'Enderal - Forgotten Stories.esm': REPO / 'reference/base/EnderalFS'}
    known = dict(fixed)
    for meta in list((REPO / 'reference' / 'mods').glob('**/spriggit-meta.json')) + \
                list((REPO / 'src').glob('*/*/spriggit-meta.json')):
        try:
            mk = json.loads(meta.read_text(encoding='utf-8-sig'))['ModKey']
        except Exception:
            continue
        known.setdefault(mk, meta.parent)
    known[own] = plugin_root

    order = []
    for m in ['Skyrim.esm', 'Update.esm'] + masters + [own]:
        if m in known and m not in [o[0] for o in order]:
            order.append((m, known[m]))
        elif m not in known:
            print(f'  warning: no serialized tree for master {m}; its bases will be unresolved')
    return order


def index_bases(trees, wanted):
    """FormKey -> {'model','edid','group','light'} for the wanted FormKeys. Later trees win."""
    by_suffix = {}
    for fk in wanted:
        hexid, mk = fk.split(':', 1)
        by_suffix[f'{hexid}_{mk}.yaml'.lower()] = fk
    found = {}
    for mk, root in trees:
        for g in MODEL_GROUPS + ['Npcs']:
            d = root / g
            if not d.is_dir():
                continue
            for entry in os.scandir(d):
                key = fk_suffix(entry.name.lower())
                fk = by_suffix.get(key)
                if fk is None:
                    continue
                rec = yaml.load(Path(entry.path).read_text(encoding='utf-8'), Loader=Loader)
                info = {'group': g, 'edid': rec.get('EditorID', ''), 'model': None, 'source': mk}
                model = find_model(rec)
                if model:
                    info['model'] = model.replace('/', '\\').lower()
                if g == 'Lights':
                    info['light'] = {'radius': rec.get('Radius', 300), 'color': rec.get('Color', '#00FFFFFF')}
                found[fk] = info
    return found


def find_model(rec):
    for key in ('Model', 'WorldModel'):
        v = rec.get(key)
        if isinstance(v, dict):
            if 'File' in v:
                return v['File']
            for sub in v.values():  # Armor: WorldModel -> Male/Female -> Model -> File
                if isinstance(sub, dict):
                    m = sub.get('Model', sub)
                    if isinstance(m, dict) and 'File' in m:
                        return m['File']
    return None


def parse_vec(s, n=3):
    if s is None:
        return [0.0] * n
    return [float(x) for x in str(s).split(',')]


def cell_layers(cell_yaml: Path, trees):
    """Every serialized copy of this cell, in load order: the master that defines it, each master
    that overrides it, then the plugin itself. An override cell holds only the refs it touches,
    so the room is the union of the layers, a later copy of a ref replacing an earlier one."""
    suffix = fk_suffix(cell_yaml.parent.name)
    layers = []
    for mk, root in trees:
        cells = root / 'Cells'
        if not cells.is_dir():
            continue
        for block in cells.iterdir():
            for sub in block.iterdir() if block.is_dir() else []:
                for d in sub.iterdir() if sub.is_dir() else []:
                    if fk_suffix(d.name) == suffix:
                        if (d / 'RecordData.yaml').exists():
                            layers.append((mk, d / 'RecordData.yaml'))
    if not any(p.resolve() == cell_yaml for _, p in layers):
        layers.append(('?', cell_yaml))
    return layers


def parse_cell(layers):
    refs_by_fk, navs_by_fk, cell = {}, {}, None
    for mk, path in layers:
        c = yaml.load(path.read_text(encoding='utf-8'), Loader=Loader)
        cell = c
        for r in c.get('Persistent') or []:
            refs_by_fk[r['FormKey']] = (mk, r)
        for r in c.get('Temporary') or []:
            refs_by_fk[r['FormKey']] = (mk, r)
        for nm in c.get('NavigationMeshes') or []:
            navs_by_fk[nm['FormKey']] = nm
    refs = []
    for mk, r in refs_by_fk.values():
        pl = r.get('Placement') or {}
        flags = (r.get('SkyrimMajorRecordFlags') or []) + (r.get('MajorFlags') or [])
        refs.append({
            'formkey': r['FormKey'], 'edid': r.get('EditorID', ''), 'base': r.get('Base'),
            'type': r.get('MutagenObjectType'),
            'pos': parse_vec(pl.get('Position')), 'rot': parse_vec(pl.get('Rotation')),
            'scale': float(r.get('Scale', 1.0)),
            'disabled': 'InitiallyDisabled' in flags,
            'radius': r.get('Radius'),
            'enable_parent': (r.get('EnableParent') or {}).get('Reference'),
            'opposite': 'SetEnableStateToOppositeOfParent' in ((r.get('EnableParent') or {}).get('Flags') or []),
            'layer': mk,
        })
    # A child's initial state follows its enable parent (inverted with the Opposite flag). Parents
    # outside this cell are taken as enabled.
    by_fk = {r['formkey']: r for r in refs}
    def disabled(r, depth=0):
        p = by_fk.get(r['enable_parent'])
        if p is None or depth > 16:
            return r['disabled']
        pd = disabled(p, depth + 1)
        return r['disabled'] or (not pd if r['opposite'] else pd)
    for r in refs:
        r['disabled'] = disabled(r)
    navs = []
    for nm in navs_by_fk.values():
        data = nm.get('Data') or {}
        verts = [parse_vec(v) for v in data.get('Vertices') or []]
        tris = []
        for t in data.get('Triangles') or []:
            tris.append([int(x) for x in str(t['Vertices']).split(',')] if 'Vertices' in t else None)
        navs.append({'formkey': nm['FormKey'], 'vertices': verts, 'triangles': [t for t in tris if t]})
    return cell, refs, navs


def bsab_extract(tools, archive, patterns, dest):
    """Extract every file matching one of the patterns (archive-relative paths) from one BSA."""
    # Several -f filters narrow one another, so a batch goes as one case-insensitive alternation.
    exe = tools['bsab']
    Path(dest).mkdir(parents=True, exist_ok=True)  # bsab will not create it
    chunk, size = [], 0
    def run(ch):
        rx = '(?i)^(' + '|'.join(re.escape(p) for p in ch) + ')$'
        subprocess.run([exe, '-e', '-o', '-i', '--regex', rx, archive, str(dest)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for p in patterns:
        chunk.append(p); size += len(p) * 2 + 1
        if size > 20000:
            run(chunk); chunk, size = [], 0
    if chunk:
        run(chunk)


def list_archive(tools, archive):
    cache = CACHE / 'listings' / (Path(archive).name + '.txt')
    if not cache.exists():
        cache.parent.mkdir(parents=True, exist_ok=True)
        out = subprocess.run([tools['bsab'], '-l', archive], capture_output=True, text=True,
                             encoding='utf-8', errors='replace').stdout
        cache.write_text(out, encoding='utf-8')
    names = set()
    for line in cache.read_text(encoding='utf-8').splitlines():
        line = line.strip().lower().replace('/', '\\')
        if line.endswith(('.nif', '.dds')):
            names.add(line)
    return names


LOOSE_ROOTS = []


def mod_loose_roots(tools, trees):
    """MO2 mod folders that ship a non-Enderal master of this plugin: their loose meshes and
    textures win over Enderal's archives, as they do in game."""
    roots = []
    mods = Path(tools.get('modsDir') or '')
    if not mods.is_dir():
        return roots
    base = {'Skyrim.esm', 'Update.esm', 'Enderal - Forgotten Stories.esm'}
    for mk, _ in reversed(trees):
        if mk in base:
            continue
        for d in mods.iterdir():
            if (d / mk).exists():
                roots.append(d)
    return roots


def ensure_assets(tools, rel_paths, kind):
    """Make sure each archive-relative path ('meshes\\...') exists under CACHE/data, extracting
    from the highest-precedence archive that holds it. Returns the set that could not be found."""
    data = CACHE / 'data'
    missing = {p for p in rel_paths if not (data / p).exists()}
    if not missing:
        return set()
    # Loose files (a mod's, then Data's) beat every archive.
    for p in sorted(missing):
        for root in LOOSE_ROOTS:
            lp = root / p
            if lp.exists():
                (data / p).parent.mkdir(parents=True, exist_ok=True)
                (data / p).write_bytes(lp.read_bytes())
                break
    missing = {p for p in missing if not (data / p).exists()}
    owner = {}
    for a in ARCHIVES:
        ap = Path(tools['gameDataDir']) / a
        if not ap.exists():
            continue
        if kind == 'mesh' and 'textures' in a.lower():
            continue
        if kind == 'tex' and 'meshes' in a.lower():
            continue
        names = list_archive(tools, str(ap))
        for p in missing:
            if p in names:
                owner[p] = a  # later archive wins
    by_archive = {}
    for p, a in owner.items():
        by_archive.setdefault(a, []).append(p)
    for a, ps in by_archive.items():
        print(f'  extracting {len(ps)} {kind} file(s) from {a}')
        bsab_extract(tools, str(Path(tools['gameDataDir']) / a), ps, data)
    return {p for p in missing if not (data / p).exists()}


TEX_RE = re.compile(rb'(?i)(?:data\\)?(textures\\[\x20-\x7e]+?\.dds)')


def textures_of(nif: Path):
    out = set()
    for m in TEX_RE.finditer(nif.read_bytes()):
        t = m.group(1).decode('ascii').lower().replace('/', '\\')
        if not NON_DIFFUSE.search(t):
            out.add(t)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('cell', type=Path, help='the cell RecordData.yaml')
    ap.add_argument('--out', type=Path)
    ap.add_argument('--cut', type=float, help='section height (game units); default: auto')
    ap.add_argument('--look-at', nargs='*', default=[], help='ref FormKeys or EditorIDs to frame')
    ap.add_argument('--show-disabled', action='store_true', help='also draw InitiallyDisabled refs')
    ap.add_argument('--show-fx', action='store_true', help='also draw effect meshes (effects\\, fx*.nif); they render opaque')
    ap.add_argument('--res', type=int, default=1600)
    ap.add_argument('--no-textures', action='store_true')
    args = ap.parse_args()

    tools = load_tools()
    blender = tools.get('blender') or r'C:\Program Files\Blender Foundation\Blender 4.5\blender.exe'
    if not Path(blender).exists():
        sys.exit(f'Blender not found at {blender}; set "blender" in .claude/config/tools.json')

    cell_yaml = args.cell.resolve()
    print(f'cell: {cell_yaml.parent.name}')
    trees = master_trees(cell_yaml)
    layers = cell_layers(cell_yaml, trees)
    cell, refs, navs = parse_cell(layers)
    print(f'  layers: ' + ', '.join(mk for mk, _ in layers))
    print(f'  {len(refs)} refs, {len(navs)} navmesh(es)')
    global LOOSE_ROOTS
    LOOSE_ROOTS = mod_loose_roots(tools, trees) + [Path(tools['gameDataDir'])]
    bases = index_bases(trees, {r['base'] for r in refs if r['base']})

    meshes, unresolved = set(), []
    for r in refs:
        b = bases.get(r['base'])
        r['base_edid'] = b['edid'] if b else ''
        r['group'] = b['group'] if b else ''
        r['light'] = b.get('light') if b else None
        m = b['model'] if b else None
        if r['type'] == 'PlacedNpc':
            r['model'] = None; r['kind'] = 'npc'
        elif not m:
            r['model'] = None; r['kind'] = 'nomodel'
            unresolved.append(r)
        elif re.search(r'(^|\\)marker', m) or '\\markers\\' in m:
            r['model'] = None; r['kind'] = 'marker'
        elif not args.show_fx and (m.startswith('effects\\') or re.search(r'(^|\\)fx[^\\]*\.nif$', m)):
            r['model'] = None; r['kind'] = 'fx'
        else:
            r['model'] = 'meshes\\' + m if not m.startswith('meshes\\') else m
            r['kind'] = 'mesh'
            meshes.add(r['model'])

    print(f'  {len(meshes)} distinct meshes, {len(unresolved)} refs without a model')
    lost_meshes = ensure_assets(tools, meshes, 'mesh')
    for r in refs:
        if r.get('model') in lost_meshes:
            r['kind'] = 'missing'
    if lost_meshes:
        print(f'  {len(lost_meshes)} mesh(es) not found in any archive: ' + ', '.join(sorted(lost_meshes)[:8]))

    if not args.no_textures:
        texs = set()
        for m in meshes - lost_meshes:
            texs |= textures_of(CACHE / 'data' / m)
        lost_tex = ensure_assets(tools, texs, 'tex')
        print(f'  {len(texs)} diffuse textures, {len(lost_tex)} not found')

    # Section height: by default, just under the lowest ceiling-ish layer. Take the floor as the
    # 10th percentile of mesh-ref z and cut 230 units above it (under a Sun Temple ceiling).
    zs = sorted(r['pos'][2] for r in refs if r['kind'] == 'mesh')
    floor_z = zs[len(zs) // 10] if zs else 0.0
    cut = args.cut if args.cut is not None else floor_z + 230.0

    looks = []
    for want in args.look_at:
        hit = next((r for r in refs if r['formkey'].lower().startswith(want.lower())
                    or (r['edid'] and r['edid'].lower() == want.lower())), None)
        if hit is None:
            print(f'  warning: --look-at {want} matches no ref')
        else:
            looks.append(hit['formkey'])

    # Absolute: Blender resolves a relative render path against its own working directory, not
    # ours, and a relative --out once wrote the PNGs to C:\reference at the drive root.
    out = (args.out or (REPO / 'reference' / 'renders' / (cell.get('EditorID') or cell_yaml.parent.name))).resolve()
    out.mkdir(parents=True, exist_ok=True)
    scene = {
        'own': layers[-1][0],
        'cell': cell.get('EditorID'), 'data_root': str(CACHE / 'data'), 'out': str(out),
        'cut': cut, 'floor_z': floor_z, 'res': args.res, 'show_disabled': args.show_disabled,
        'textures': not args.no_textures, 'looks': looks, 'refs': refs, 'navmeshes': navs,
        # refs whose base has no model: lights, markers, decal TextureSets; mostly by design
        'unresolved': [{'formkey': r['formkey'], 'base': r['base'], 'base_edid': r['base_edid'], 'group': r['group']} for r in unresolved],
        # meshes a ref names that no archive or loose folder holds: real holes in the render
        'missing_meshes': sorted(lost_meshes),
    }
    (out / 'scene.json').write_text(json.dumps(scene, indent=1), encoding='utf-8')
    print(f'  section cut at z={cut:.0f} (floor ~{floor_z:.0f})')

    bl_script = Path(__file__).with_name('blender_render.py')
    print('rendering in Blender...')
    proc = subprocess.run([blender, '--background', '--factory-startup',
                           '--python', str(bl_script), '--', str(out / 'scene.json')],
                          capture_output=True, text=True, encoding='utf-8', errors='replace')
    log = out / 'blender.log'
    log.write_text(proc.stdout + '\n' + proc.stderr, encoding='utf-8')
    for line in proc.stdout.splitlines():
        if line.startswith('[cell-render]'):
            print('  ' + line[14:])
    if proc.returncode != 0 or not (out / 'plan.png').exists():
        sys.exit(f'Blender failed (exit {proc.returncode}); see {log}')
    print(f'done: {out}')


if __name__ == '__main__':
    main()
