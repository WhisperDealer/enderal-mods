"""Render each Bestiary entry's creature from Enderal's own meshes, as the original mod's art is:
the in-game model on a transparent background, 720x720.

For every entry in data/entries.json: find the NPC named in `render`, resolve its skin (the
NPC's own, else its race's) to the body meshes, extract them and their textures from the BSAs
with tools/cell-render's helpers, render in headless Blender, and write
interface/creatures/<category>/<creature>/<variant>.dds (DXT5, no mipmaps, like the original's).

PNG copies and a contact sheet go to reference/renders/bestiary/ for review.

    py src/Bestiary/tools/02-render-creatures.py                 all entries
    py src/Bestiary/tools/02-render-creatures.py "snow wolf"     some, by variant id

The creatures stand in their bind pose unless posed. An entry may tune its shot in entries.json:
    "shot": {"azimuth": -35, "elevation": 8, "zoom": 1.0}
and give it a pose, as [bone, world axis, degrees] turns applied in order (parents first):
    "pose": [["NPC UpperArm.R", "y", 55], ["NPC UpperArm.L", "y", -55]]
An actor faces +y with its right arm along +x, so "y" swings a sideways arm down (+ for the
right arm, - for the left) and "x" bends a hanging limb forward.
"""
import argparse
import importlib.util
import io
import json
import pathlib
import re
import struct
import subprocess
import sys

from PIL import Image

HERE = pathlib.Path(__file__).parent
sys.path.insert(0, str(HERE))
import records  # noqa: E402

REPO = records.REPO
MOD = HERE.parent
OUT = REPO / 'reference' / 'renders' / 'bestiary'
SIZE = 720        # the finished picture, as the original mod's
RENDER = 1440     # rendered larger, then cropped to the creature and scaled down
MARGIN = 44       # clear border inside the finished picture
# The menu does not draw the picture centred on its diamond frame. Measured on Basenderal at
# 1920x1080 (2027-01-01, two screenshots): the 720 px canvas is drawn at about 0.9 scale with
# its centre 30 px right of and 18 px below the diamond's. The creature is placed off the
# canvas centre by that much, in canvas pixels, so it lands on the diamond.
NUDGE = (-33, -20)

spec = importlib.util.spec_from_file_location('render_cell', REPO / 'tools' / 'cell-render' / 'render_cell.py')
render_cell = importlib.util.module_from_spec(spec)
spec.loader.exec_module(render_cell)

TEX_RE = re.compile(rb'(?i)(?:data\\)?(textures\\[\x20-\x7e]+?\.dds)')


def body_meshes(data, npc_fk, race=None):
    """Archive-relative mesh paths of the armor addons that dress this NPC's race, or the race given."""
    worn = None if race else records.resolved(data, npc_fk, 'WornArmor')
    race = race or records.resolved(data, npc_fk, 'Race')
    skin = worn or data['races'][race]['Skin']
    addons = [data['armor_addons'][a] for a in data['armors'][skin]['Armature']]
    fitting = [a for a in addons if race == a['Race'] or race in a['AdditionalRaces']]
    if not fitting:
        # Enderal's size-variant races are often missing from the addon's race list; the
        # engine then falls back through the race's armor race. The addon written for this
        # skin is the last one.
        fitting = addons[-1:]
        print(f"    note: no addon lists the race; using {fitting[0]['EditorID']}")
    return ['meshes\\' + a['Model'].lower().replace('/', '\\') for a in fitting if a['Model']]


def write_dds(im, path):
    """DXT5 with the header the original mod's images have. Pillow's own header (no mipmap
    count, a row pitch in place of the data size, a bit count on a compressed format) made
    the game's loader draw nothing: the entry opened with an empty frame."""
    buf = io.BytesIO()
    im.save(buf, 'DDS', pixel_format='DXT5')
    raw = bytearray(buf.getvalue())
    data = len(raw) - 128
    if raw[84:88] != b'DXT5' or data != (SIZE // 4) ** 2 * 16:
        sys.exit(f'{path}: unexpected DDS from Pillow')
    struct.pack_into('<I', raw, 8, 0xA1007)     # caps, height, width, pixel format, mipmap count, linear size
    struct.pack_into('<I', raw, 20, data)       # linear size
    struct.pack_into('<II', raw, 24, 1, 1)      # depth, mipmap count
    struct.pack_into('<I', raw, 88, 0)          # RGB bit count
    path.write_bytes(raw)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('variants', nargs='*')
    args = ap.parse_args()

    tools = render_cell.load_tools()
    blender = tools.get('blender') or r'C:\Program Files\Blender Foundation\Blender 4.5\blender.exe'
    if not pathlib.Path(blender).exists():
        sys.exit(f'Blender not found at {blender}; set "blender" in .claude/config/tools.json')
    data = records.load()
    by_editor = {n['EditorID']: fk for fk, n in data['npcs'].items()}
    entries = json.loads((MOD / 'data' / 'entries.json').read_text(encoding='utf-8'))['entries']
    if args.variants:
        unknown = set(args.variants) - {e['variant'] for e in entries}
        if unknown:
            sys.exit(f'no such variant: {sorted(unknown)}')
        entries = [e for e in entries if e['variant'] in args.variants]

    cache = render_cell.CACHE / 'data'
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = []
    for e in entries:
        print(f"{e['variant']}: {e.get('race') or e['render']}")
        if 'race' in e:         # a form only the player takes
            meshes = body_meshes(data, None, next(k for k, r in data['races'].items() if r['EditorID'] == e['race']))
        else:
            meshes = body_meshes(data, by_editor[e['render']])
        lost = render_cell.ensure_assets(tools, meshes, 'mesh')
        if lost:
            sys.exit(f"  mesh not found in any archive: {sorted(lost)}")
        textures = set()
        for m in meshes:
            for t in TEX_RE.finditer((cache / m).read_bytes()):
                textures.add(t.group(1).decode('ascii').lower().replace('/', '\\'))
        lost = render_cell.ensure_assets(tools, sorted(textures), 'tex')
        if lost:
            print(f'    textures not found: {sorted(lost)}')
        jobs.append({'variant': e['variant'], 'meshes': meshes, 'shot': e.get('shot', {}), 'pose': e.get('pose', []),
                     'png': str(OUT / f"{e['variant']}.png")})

    job_file = OUT / 'jobs.json'
    job_file.write_text(json.dumps({'data_root': str(cache), 'size': RENDER, 'jobs': jobs}, indent=1),
                        encoding='utf-8')
    proc = subprocess.run([blender, '--background', '--factory-startup', '--python',
                           str(HERE / 'blender_creature.py'), '--', str(job_file)],
                          capture_output=True, text=True, encoding='utf-8', errors='replace')
    (OUT / 'blender.log').write_text(proc.stdout + '\n' + proc.stderr, encoding='utf-8')
    for line in proc.stdout.splitlines():
        if line.startswith('[bestiary]'):
            print('  ' + line[11:])
    if proc.returncode != 0:
        sys.exit(f"Blender failed (exit {proc.returncode}); see {OUT / 'blender.log'}")

    by_variant = {e['variant']: e for e in entries}
    for job in jobs:
        png = pathlib.Path(job['png'])
        if not png.exists():
            sys.exit(f"no render for {job['variant']}; see {OUT / 'blender.log'}")
        im = Image.open(png).convert('RGBA')
        if im.size != (RENDER, RENDER):
            sys.exit(f'{png}: {im.size}, expected {RENDER}x{RENDER}')
        # Centre on what was actually drawn. The camera is aimed at the model's middle, but in
        # perspective the near side is drawn larger, so the picture sat off-centre in the menu.
        box = im.getchannel('A').point(lambda a: 255 if a > 8 else 0).getbbox()
        if box is None:
            sys.exit(f'{png}: the render is empty')
        cut = im.crop(box)
        scale = (SIZE - 2 * MARGIN) / max(cut.size)
        cut = cut.resize((max(1, round(cut.width * scale)), max(1, round(cut.height * scale))),
                         Image.LANCZOS)
        im = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
        im.paste(cut, ((SIZE - cut.width) // 2 + NUDGE[0], (SIZE - cut.height) // 2 + NUDGE[1]))
        im.save(png)
        covered = sum(im.getchannel('A').histogram()[9:]) / (SIZE * SIZE)
        if covered < 0.05:
            sys.exit(f"{png}: only {covered:.1%} of the picture is drawn; the render is empty")
        e = by_variant[job['variant']]
        dds = MOD / 'interface' / 'creatures' / e['category'] / e['creature'] / f"{e['variant']}.dds"
        dds.parent.mkdir(parents=True, exist_ok=True)
        write_dds(im, dds)
        print(f"  {dds.relative_to(MOD)}  ({covered:.0%} covered)")

    # Contact sheet of everything rendered so far, on the menu's dark background.
    pngs = sorted(OUT.glob('*.png'))
    pngs = [p for p in pngs if p.name != 'contact-sheet.png']
    cols = min(4, len(pngs))
    cell = 360
    sheet = Image.new('RGBA', (cols * cell, -(-len(pngs) // cols) * cell), (30, 30, 30, 255))
    for i, p in enumerate(pngs):
        tile = Image.new('RGBA', (cell, cell), (30, 30, 30, 255))
        tile.alpha_composite(Image.open(p).convert('RGBA').resize((cell, cell)))
        sheet.paste(tile, ((i % cols) * cell, (i // cols) * cell))
    sheet.convert('RGB').save(OUT / 'contact-sheet.png')
    print(f"contact sheet: {OUT / 'contact-sheet.png'}")


if __name__ == '__main__':
    main()
