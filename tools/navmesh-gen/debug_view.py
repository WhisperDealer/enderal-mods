"""Render the baked navmesh over the cell, every separate piece in its own colour (the door's in
green), at several section heights. Run by hand after a bake:
    blender --background <work>/before/scene.blend --python debug_view.py -- <work>/navmesh-all.json <out dir> Z1 [Z2 ...]
"""
import bpy, json, os, sys, colorsys
from mathutils import Matrix, Vector
a = sys.argv[sys.argv.index('--') + 1:]
M = json.load(open(a[0])); out = os.path.abspath(a[1]); cuts = [float(z) for z in a[2:]]
sc = bpy.context.scene
for o in bpy.data.collections['Overlay'].objects: o.hide_render = True
if 'Navmesh' in bpy.data.collections:
    for o in bpy.data.collections['Navmesh'].objects: o.hide_render = True
V, T, comp = M['vertices'], M['triangles'], M['component']
n = max(comp) + 1
mats = []
for c in range(n):
    m = bpy.data.materials.new(f'c{c}')
    if c == 0: m.diffuse_color = (0.1, 0.9, 0.2, 1)
    else:
        r, g, b = colorsys.hsv_to_rgb((c * 0.137) % 1.0, 0.85, 1.0); m.diffuse_color = (r, g, b, 1)
    mats.append(m)
me = bpy.data.meshes.new('nav')
me.from_pydata([(v[0], v[1], v[2] + 1.5) for v in V], [], [tuple(t) for t in T])
for m in mats: me.materials.append(m)
for p, c in zip(me.polygons, comp): p.material_index = c
o = bpy.data.objects.new('navdbg', me); sc.collection.objects.link(o)
w = bpy.data.objects.new('navwire', me.copy()); w.data.materials.clear()
em = bpy.data.materials.new('edge'); em.diffuse_color = (0, 0, 0, 1); w.data.materials.append(em)
w.location.z = 0.5; w.modifiers.new('wf', 'WIREFRAME').thickness = 0.8; sc.collection.objects.link(w)
sc.display.shading.color_type = 'MATERIAL'
xs = [v[0] for v in V]; ys = [v[1] for v in V]
cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
span = max(max(xs) - min(xs), max(ys) - min(ys)) + 200
cam = sc.camera; cam.data.type = 'ORTHO'; cam.data.ortho_scale = span; cam.data.clip_start = 0.5
cam.rotation_euler = (0, 0, 0)
for z in cuts:
    cam.location = (cx, cy, z)
    sc.render.filepath = f'{out}/debug_cut{int(z)}.png'
    bpy.ops.render.render(write_still=True)
