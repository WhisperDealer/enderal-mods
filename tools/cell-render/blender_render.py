"""Blender side of render_cell.py. Run by it as:
    blender --background --factory-startup --addons io_scene_nifly --python blender_render.py -- scene.json
"""
import bpy, json, math, sys, addon_utils
from pathlib import Path
from mathutils import Matrix, Vector

def log(msg):
    print('[cell-render] ' + msg, flush=True)

# default_set puts it in preferences.addons, which PyNifly reads its texture paths from;
# --addons on the command line registers it without that entry.
addon_utils.enable('io_scene_nifly', default_set=True)

scene_path = Path(sys.argv[sys.argv.index('--') + 1])
S = json.loads(scene_path.read_text(encoding='utf-8'))
DATA = Path(S['data_root'])
OUT = Path(S['out'])
CUT = S['cut']

# ---------------------------------------------------------------- empty scene
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
sc = bpy.context.scene
bpy.context.preferences.filepaths.texture_directory = str(DATA)

def mat(name, rgba):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = rgba
    return m

# ---------------------------------------------------------------- import each mesh once
protos = {}      # model path -> collection
failed = []
models = sorted({r['model'] for r in S['refs'] if r['kind'] == 'mesh'})
for i, model in enumerate(models):
    before = set(bpy.data.objects)
    # Collision comes in too (bhk* objects), into a K: collection that is never rendered: the
    # navmesh baker (tools/navmesh-gen) walks on collision, as the game's actors do.
    try:
        bpy.ops.import_scene.pynifly(filepath=str(DATA / model), import_collisions=True,
                                     import_animations=False, create_bones=False,
                                     blender_xf=False, import_tris=False)
    except Exception:
        try:
            bpy.ops.import_scene.pynifly(filepath=str(DATA / model), import_collisions=False,
                                         import_animations=False, create_bones=False,
                                         blender_xf=False, import_tris=False)
        except Exception as e:
            failed.append((model, str(e).splitlines()[-1] if str(e) else repr(e)))
            continue
    new = [o for o in bpy.data.objects if o not in before]
    bpy.context.view_layer.update()
    # Blender truncates names at 63 characters, so a long mesh path cannot be the name: look a
    # collection up by its 'model' property instead.
    coll = bpy.data.collections.new(f'M:{i:04d}'); coll['model'] = model
    kcoll = bpy.data.collections.new(f'K:{i:04d}'); kcoll['model'] = model
    kcoll.use_fake_user = True   # nothing instances it, and an unused datablock is not saved
    keep, kols = [], []
    # The game ignores the transform of a nif's ROOT node; PyNifly applies it. Six meshes of one Undercity
    # room have one (ImpWoodbeam01/02/04: a quarter turn, so posts were drawn lying down). Take it out.
    roots = [o for o in new if o.parent is None and o.type == 'EMPTY']
    unroot = roots[0].matrix_world.inverted() if len(roots) == 1 else None
    for o in new:
        if o.type != 'MESH':
            continue
        mw = unroot @ o.matrix_world if unroot is not None else o.matrix_world.copy()
        if o.name.lower().startswith('bhk'):
            o.parent = None; o.matrix_world = mw; kols.append(o)
        elif not o.name.lower().startswith(('bsx', 'collision', 'editormarker')):
            o.parent = None
            o.matrix_world = mw
            keep.append(o)
    for o in new:
        for c in list(o.users_collection):
            c.objects.unlink(o)
    for o in new:
        if o not in keep and o not in kols:
            bpy.data.objects.remove(o, do_unlink=True)
    for o in kols:
        kcoll.objects.link(o)
    # Names that say which model an object came from (M0012.0, K0012.0) instead of PyNifly's
    # bhkCompressedMeshShape.047.
    for n, o in enumerate(kols):
        o.name = f'K{i:04d}.{n}'
    for n, o in enumerate(keep):
        o.name = f'M{i:04d}.{n}'
    for o in keep:
        coll.objects.link(o)
        # Workbench "Texture" colour shows the ACTIVE image node: make it the diffuse one.
        for slot in o.material_slots:
            m = slot.material
            if not (m and m.use_nodes):
                continue
            imgs = [n for n in m.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image]
            diffuse = [n for n in imgs if not n.image.filepath.lower().endswith(('_n.dds', '_msn.dds', '_m.dds', '_s.dds', '_g.dds', '_e.dds'))]
            if diffuse:
                m.node_tree.nodes.active = diffuse[0]
    if not keep:
        failed.append((model, 'no mesh geometry'))
        continue
    protos[model] = coll
log(f'imported {len(protos)}/{len(models)} meshes' + (f', {len(failed)} failed' if failed else ''))
for m, e in failed[:20]:
    log(f'  failed: {m}: {e}')

# ---------------------------------------------------------------- place refs
def ref_matrix(r):
    rx, ry, rz = r['rot']
    R = Matrix.Rotation(-rx, 4, 'X') @ Matrix.Rotation(-ry, 4, 'Y') @ Matrix.Rotation(-rz, 4, 'Z')
    return Matrix.Translation(Vector(r['pos'])) @ R @ Matrix.Scale(r['scale'], 4)

world = bpy.data.collections.new('Cell'); sc.collection.children.link(world)
overlay = bpy.data.collections.new('Overlay'); sc.collection.children.link(overlay)
npc_mat = mat('npc', (0.9, 0.15, 0.1, 1))
inst = {}        # formkey -> object
lo = Vector((1e9, 1e9, 1e9)); hi = -lo
for r in S['refs']:
    if r['disabled'] and not S['show_disabled']:
        continue
    if r['kind'] == 'mesh' and r['model'] in protos:
        e = bpy.data.objects.new(r['formkey'], None)
        e.instance_type = 'COLLECTION'
        e.instance_collection = protos[r['model']]
        e.matrix_world = ref_matrix(r)
        world.objects.link(e)
        inst[r['formkey']] = e
        for o in protos[r['model']].objects:
            for c in o.bound_box:
                p = e.matrix_world @ o.matrix_world @ Vector(c)
                lo = Vector(map(min, lo, p)); hi = Vector(map(max, hi, p))
    elif r['kind'] == 'npc':
        bpy.ops.mesh.primitive_cylinder_add(radius=22, depth=128, location=Vector(r['pos']) + Vector((0, 0, 64)))
        o = bpy.context.active_object; o.name = r['formkey']; o.data.materials.append(npc_mat)
        for c in list(o.users_collection): c.objects.unlink(o)
        world.objects.link(o); inst[r['formkey']] = o
        # a nose, so the heading is readable
        bpy.ops.mesh.primitive_cube_add(size=1)
        n = bpy.context.active_object
        n.scale = (8, 30, 8)
        n.matrix_world = ref_matrix(r) @ Matrix.Translation((0, 30, 110)) @ Matrix.Diagonal((8, 30, 8, 1))
        n.data.materials.append(npc_mat)
        for c in list(n.users_collection): c.objects.unlink(n)
        world.objects.link(n)
log(f'placed {len(inst)} refs; bounds x {lo.x:.0f}..{hi.x:.0f}  y {lo.y:.0f}..{hi.y:.0f}  z {lo.z:.0f}..{hi.z:.0f}')

# ---------------------------------------------------------------- render settings
sc.render.engine = 'BLENDER_WORKBENCH'
sc.render.resolution_x = sc.render.resolution_y = S['res']
sc.render.resolution_percentage = 100
sh = sc.display.shading
sh.light = 'STUDIO'
sh.color_type = 'TEXTURE' if S['textures'] else 'MATERIAL'
sh.show_cavity = True
sh.cavity_type = 'WORLD'
sh.show_object_outline = False
sc.render.film_transparent = False
if sc.world is None:
    sc.world = bpy.data.worlds.new('W')
sc.world.color = (0.08, 0.08, 0.1)
sc.view_settings.view_transform = 'Standard'

cam_data = bpy.data.cameras.new('cam'); cam = bpy.data.objects.new('cam', cam_data)
sc.collection.objects.link(cam); sc.camera = cam
cam_data.clip_end = 200000

def render(name):
    sc.render.filepath = str(OUT / name)
    bpy.ops.render.render(write_still=True)
    log(f'wrote {name}')

def set_hidden(pred):
    for fk, o in inst.items():
        o.hide_render = pred(fk)

refs_by_fk = {r['formkey']: r for r in S['refs']}

# ---------------------------------------------------------------- plan view with grid
cx, cy = (lo.x + hi.x) / 2, (lo.y + hi.y) / 2
span = max(hi.x - lo.x, hi.y - lo.y) * 1.08 + 200
grid_mat = mat('grid', (1.0, 0.75, 0.1, 1))
label_mat = mat('label', (1.0, 1.0, 1.0, 1))
edid_mat = mat('edid', (0.3, 1.0, 1.0, 1))
gz = CUT - 2

def add_text(body, loc, size, m, align='CENTER'):
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = body; cu.size = size
    cu.align_x = align; cu.align_y = 'CENTER'
    o = bpy.data.objects.new('t', cu); o.location = loc; o.data.materials.append(m)
    overlay.objects.link(o); return o

step = 256
x0 = math.floor((cx - span / 2) / step) * step; x1 = math.ceil((cx + span / 2) / step) * step
y0 = math.floor((cy - span / 2) / step) * step; y1 = math.ceil((cy + span / 2) / step) * step
lw = span / S['res'] * 1.5
grid_objs = []
for x in range(int(x0), int(x1) + 1, step):
    bpy.ops.mesh.primitive_plane_add(size=1, location=(x, cy, gz)); o = bpy.context.active_object
    o.scale = (lw, span, 1); grid_objs.append(o)
    grid_objs.append(add_text(str(x), (x, cy - span / 2 + span * 0.015, gz), span * 0.012, label_mat))
for y in range(int(y0), int(y1) + 1, step):
    bpy.ops.mesh.primitive_plane_add(size=1, location=(cx, y, gz)); o = bpy.context.active_object
    o.scale = (span, lw, 1); grid_objs.append(o)
    grid_objs.append(add_text(str(y), (cx - span / 2 + span * 0.025, y + span * 0.006, gz), span * 0.012, label_mat))
for o in grid_objs:
    if o.type == 'MESH' and not o.data.materials:
        o.data.materials.append(grid_mat)
    for c in list(o.users_collection):
        if c != overlay: c.objects.unlink(o)
    if overlay not in o.users_collection: overlay.objects.link(o)
# north arrow (+y) in the corner
add_text('+Y ^', (cx + span / 2 - span * 0.05, cy + span / 2 - span * 0.03, gz), span * 0.02, label_mat)
# labels for refs that carry an EditorID
for r in S['refs']:
    # Label only this plugin's refs: a master's EditorIDs would bury the plan.
    if r['edid'] and r.get('layer') == S.get('own') and (not r['disabled'] or S['show_disabled']):
        add_text(r['edid'].replace('_SFL_', ''), (r['pos'][0], r['pos'][1], gz - 1), span * 0.009, edid_mat)

cam_data.type = 'ORTHO'; cam_data.ortho_scale = span
cam_data.clip_start = 0.5
cam.matrix_world = Matrix.Translation((cx, cy, CUT))
set_hidden(lambda fk: False)
render('plan.png')

# ---------------------------------------------------------------- navmesh overlay
nav_objs = []
if S['navmeshes']:
    nav_mat = mat('nav', (0.1, 0.85, 0.25, 1)); edge_mat = mat('navedge', (0.0, 0.25, 0.05, 1))
    for nm in S['navmeshes']:
        me = bpy.data.meshes.new('nav')
        me.from_pydata([(v[0], v[1], v[2] + 1.5) for v in nm['vertices']], [], [tuple(t) for t in nm['triangles']])
        o = bpy.data.objects.new('nav', me); o.data.materials.append(nav_mat); overlay.objects.link(o)
        w = o.copy(); w.data = me.copy(); w.data.materials.clear(); w.data.materials.append(edge_mat)
        w.location.z += 0.5
        mod = w.modifiers.new('wf', 'WIREFRAME'); mod.thickness = 1.2
        overlay.objects.link(w); nav_objs += [o, w]
    render('navmesh.png')
    for o in nav_objs: o.hide_render = True

for o in list(overlay.objects):
    if o not in nav_objs: o.hide_render = True

# ---------------------------------------------------------------- cut-away isometric views
sh.show_backface_culling = True
set_hidden(lambda fk: refs_by_fk[fk]['pos'][2] > CUT)
center = Vector((cx, cy, (lo.z + min(hi.z, CUT)) / 2))
for name, (dx, dy) in {'NE': (1, 1), 'NW': (-1, 1), 'SE': (1, -1), 'SW': (-1, -1)}.items():
    d = Vector((dx, dy, 1.25)).normalized()
    cam.location = center + d * span * 3
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    cam_data.ortho_scale = span * 1.05
    cam_data.clip_start = 1
    render(f'iso_{name}.png')
sh.show_backface_culling = False
set_hidden(lambda fk: False)

# ---------------------------------------------------------------- look-at views
for fk in S['looks']:
    r = refs_by_fk[fk]
    R = ref_matrix(dict(r, scale=1.0, pos=[0, 0, 0]))
    # Noble*/Orc* furniture backs onto local +y, so its front is -y; an actor faces +y.
    front = R @ Vector((0, 1 if r['kind'] == 'npc' else -1, 0))
    front.z = 0
    front = front.normalized() if front.length > 1e-6 else Vector((0, -1, 0))
    target = Vector(r['pos']) + Vector((0, 0, 40))
    cam_data.type = 'PERSP'; cam_data.lens = 18; cam_data.clip_start = 5
    # Back off 250 units, but stop short of the first surface in the way (a wall, the stairs).
    want = front * 250 + Vector((0, 0, 60))
    dg = bpy.context.evaluated_depsgraph_get()
    hit, loc, *_ = sc.ray_cast(dg, target + want.normalized() * 30, want.normalized(), distance=want.length)
    dist = max(60.0, (loc - target).length - 15) if hit else want.length
    cam.location = target + want.normalized() * dist
    cam.rotation_euler = (target - cam.location).to_track_quat('-Z', 'Y').to_euler()
    hexid = fk.split(':')[0]
    render(f'look_{hexid}.png')
    # and a close plan around it, with the grid
    for o in overlay.objects:
        if o not in nav_objs: o.hide_render = False
    cam_data.type = 'ORTHO'; cam_data.ortho_scale = 700; cam_data.clip_start = 0.5
    # Cut just above the ref itself, not at the cell's section height: it may be upstairs.
    cam.matrix_world = Matrix.Translation((r['pos'][0], r['pos'][1], r['pos'][2] + 150))
    render(f'look_{hexid}_top.png')
    for o in overlay.objects:
        if o not in nav_objs: o.hide_render = True

# ---------------------------------------------------------------- save a .blend to explore by hand
# Everything visible again; the grid and labels live in a collection hidden in the viewport, the
# navmesh in its own collection (toggle it in the outliner). The 3D views are set to textured
# solid shading, with a clip range that fits game units and the camera framing the room.
for o in inst.values():
    o.hide_render = False
if nav_objs:
    navc = bpy.data.collections.new('Navmesh'); sc.collection.children.link(navc)
    for o in nav_objs:
        overlay.objects.unlink(o); navc.objects.link(o); o.hide_render = False
for o in overlay.objects:
    o.hide_render = False
bpy.context.view_layer.layer_collection.children['Overlay'].hide_viewport = True
if nav_objs:
    bpy.context.view_layer.layer_collection.children['Navmesh'].hide_viewport = True
for scr in bpy.data.screens:
    for area in scr.areas:
        if area.type != 'VIEW_3D':
            continue
        for sp in area.spaces:
            if sp.type == 'VIEW_3D':
                sp.shading.type = 'SOLID'
                sp.shading.color_type = 'TEXTURE'
                sp.shading.show_cavity = True
                sp.clip_start = 1; sp.clip_end = 100000
                sp.overlay.show_floor = False
                r3 = sp.region_3d
                r3.view_location = Vector((cx, cy, lo.z + 100))
                r3.view_distance = span * 1.2
sc.unit_settings.system = 'NONE'
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'scene.blend'))
log('wrote scene.blend')
log('done')
