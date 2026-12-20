"""Hand-aimed camera shots of a rendered cell. Run on a scene.blend from render_cell.py:

    blender --background <out>/scene.blend --python tools/cell-render/shot.py -- <out dir> \
        NAME@TX,TY,TZ@DX,DY,DZ [NAME@...] [--lens 35] [--ortho SIZE] [--overlay] [--navmesh]

Each shot puts the camera at target + offset and looks at the target. --ortho SIZE makes it an
orthographic shot of that width. For a top-down close plan use an offset of 0,0,H: everything
above the camera is cut away, but anything between the camera and the target still hides it, so
keep H below whatever is overhead (20 for an item on a shelf board, ~150 on an open floor).
Grid/labels (--overlay) and the navmesh (--navmesh) are hidden unless asked for.

Pick the offset from the room side: a camera behind a wall sees the wall. The automatic look_*
views in render_cell.py land in walls when a ref stands against one; aim by hand instead.
"""
import bpy, os, sys
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
# Absolute: Blender resolves a relative render path against its own working directory, so a
# relative out dir wrote the shots to C:\reference at the drive root (2026-12-20).
out, rest = os.path.abspath(args[0]), args[1:]
lens, ortho, overlay, navmesh, shots = 35.0, None, False, False, []
i = 0
while i < len(rest):
    a = rest[i]
    if a == '--lens': lens = float(rest[i + 1]); i += 2; continue
    if a == '--ortho': ortho = float(rest[i + 1]); i += 2; continue
    if a == '--overlay': overlay = True; i += 1; continue
    if a == '--navmesh': navmesh = True; i += 1; continue
    name, t, o = a.split('@')
    shots.append((name, Vector([float(x) for x in t.split(',')]), Vector([float(x) for x in o.split(',')])))
    i += 1

sc = bpy.context.scene
for cname, show in (('Overlay', overlay), ('Navmesh', navmesh)):
    c = bpy.data.collections.get(cname)
    if c:
        for o in c.objects:
            o.hide_render = not show
sc.display.shading.show_backface_culling = False
cam = sc.camera; cd = cam.data
cd.clip_start = 1; cd.clip_end = 200000
for name, t, off in shots:
    if ortho:
        cd.type = 'ORTHO'; cd.ortho_scale = ortho
    else:
        cd.type = 'PERSP'; cd.lens = lens
    cam.location = t + off
    cam.rotation_euler = (t - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = f'{out}/{name}.png'
    bpy.ops.render.render(write_still=True)
    print(f'[shot] wrote {out}/{name}.png', flush=True)
