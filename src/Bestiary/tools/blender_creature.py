"""Blender side of 02-render-creatures.py. Run by it as:
    blender --background --factory-startup --python blender_creature.py -- jobs.json
"""
import bpy, json, math, sys, addon_utils
from pathlib import Path
from mathutils import Matrix, Vector


def log(msg):
    print('[bestiary] ' + msg, flush=True)


# default_set puts the add-on in preferences.addons, where PyNifly reads its texture path from.
addon_utils.enable('io_scene_nifly', default_set=True)

J = json.loads(Path(sys.argv[sys.argv.index('--') + 1]).read_text(encoding='utf-8'))
DATA = Path(J['data_root'])
bpy.context.preferences.filepaths.texture_directory = str(DATA)

sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE_NEXT'
sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = J['size']
sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = 'PNG'
sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'
sc.eevee.taa_render_samples = 64

world = bpy.data.worlds.new('w')
world.use_nodes = True
bg = world.node_tree.nodes['Background']
bg.inputs[0].default_value = (0.55, 0.55, 0.6, 1)
bg.inputs[1].default_value = 0.35
sc.world = world


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


def sun(name, direction, strength, color=(1, 1, 1)):
    """A sun shining along -direction (direction points from the subject to the light)."""
    light = bpy.data.lights.new(name, 'SUN')
    light.energy = strength
    light.color = color
    light.angle = math.radians(12)
    ob = bpy.data.objects.new(name, light)
    sc.collection.objects.link(ob)
    ob.rotation_euler = Vector(direction).to_track_quat('Z', 'Y').to_euler()
    return ob


for job in J['jobs']:
    clear()
    meshes = []
    for model in job['meshes']:
        before = set(bpy.data.objects)
        try:
            bpy.ops.import_scene.pynifly(filepath=str(DATA / model), import_collisions=False,
                                         import_animations=False, blender_xf=False,
                                         import_tris=False)
        except Exception as e:
            log(f"{job['variant']}: import of {model} failed: {str(e).splitlines()[-1] if str(e) else e!r}")
            continue
        for o in bpy.data.objects:
            if o not in before and o.type == 'MESH' and not o.name.lower().startswith(
                    ('bhk', 'bsx', 'collision', 'editormarker')):
                meshes.append(o)
    if not meshes:
        log(f"{job['variant']}: nothing to render")
        continue
    bpy.context.view_layer.update()

    # Fur, hair and web cards are alpha-tested in game; blended, they sort badly and look thin.
    for o in meshes:
        for slot in o.material_slots:
            m = slot.material
            if m is not None:
                if hasattr(m, 'surface_render_method'):
                    m.surface_render_method = 'DITHERED'
                m.use_backface_culling = False

    # Pose: a list of [bone, world axis, degrees], applied in order (parents first). Each turns
    # the bone about that world axis through its own head, so "y" lowers or raises an arm that
    # sticks out sideways whatever the bone's own axes are.
    for bone_name, axis, degrees in job.get('pose') or []:
        hit = False
        for arm in [o for o in bpy.data.objects if o.type == 'ARMATURE']:
            pb = arm.pose.bones.get(bone_name)
            if pb is None:
                continue
            hit = True
            bpy.context.view_layer.update()
            world = arm.matrix_world @ pb.matrix
            head = world.to_translation()
            turn = (Matrix.Translation(head) @ Matrix.Rotation(math.radians(degrees), 4, axis.upper())
                    @ Matrix.Translation(-head))
            pb.matrix = arm.matrix_world.inverted() @ turn @ world
        if not hit:
            log(f"{job['variant']}: no bone named '{bone_name}'")
    bpy.context.view_layer.update()

    # Measure the posed (evaluated) meshes: bound boxes are those of the bind pose.
    dg = bpy.context.evaluated_depsgraph_get()
    verts = []
    for o in meshes:
        ev = o.evaluated_get(dg)
        step = max(1, len(ev.data.vertices) // 4000)
        verts += [ev.matrix_world @ v.co for v in list(ev.data.vertices)[::step]]
    lo = Vector((min(p.x for p in verts), min(p.y for p in verts), min(p.z for p in verts)))
    hi = Vector((max(p.x for p in verts), max(p.y for p in verts), max(p.z for p in verts)))
    center, radius = (lo + hi) / 2, (hi - lo).length / 2

    shot = job.get('shot') or {}
    az = math.radians(shot.get('azimuth', -35))      # an actor faces +y; negative looks at its left
    el = math.radians(shot.get('elevation', 8))
    toward = Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))

    cam_data = bpy.data.cameras.new('cam')
    cam_data.lens = 85
    cam_data.clip_start, cam_data.clip_end = radius * 0.01, radius * 100
    cam = bpy.data.objects.new('cam', cam_data)
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.rotation_euler = toward.to_track_quat('Z', 'Y').to_euler()
    cam.location = center + toward * radius * 6
    bpy.context.view_layer.update()

    # Fit: project the vertices of every mesh and pull the camera back until all are in frame.
    right = cam.matrix_world.to_3x3() @ Vector((1, 0, 0))
    up = cam.matrix_world.to_3x3() @ Vector((0, 1, 0))
    xs = [(v - center).dot(right) for v in verts]
    ys = [(v - center).dot(up) for v in verts]
    mid = center + right * (min(xs) + max(xs)) / 2 + up * (min(ys) + max(ys)) / 2
    half = max(max(xs) - min(xs), max(ys) - min(ys)) / 2
    fov = 2 * math.atan(cam_data.sensor_width / 2 / cam_data.lens)
    depth = max((v - mid).dot(toward) for v in verts)      # nearest point, towards the camera
    dist = half * 1.08 / math.tan(fov / 2) / shot.get('zoom', 1.0) + max(depth, 0)
    cam.location = mid + toward * dist

    # Key from the camera's upper left, a cool fill from the right, a rim from behind.
    sun('key', toward - right * 0.9 + up * 0.9, 3.2, (1.0, 0.97, 0.92))
    sun('fill', toward + right * 1.2 + up * 0.1, 1.0, (0.85, 0.9, 1.0))
    sun('rim', -toward * 0.8 + up * 0.8 + right * 0.5, 2.0)

    # The NIF import leaves the scene at its own render size; set ours again.
    sc.render.resolution_x = sc.render.resolution_y = J['size']
    sc.render.resolution_percentage = 100
    sc.render.filepath = job['png']
    bpy.ops.render.render(write_still=True)
    log(f"{job['variant']}: {len(meshes)} mesh(es), {len(verts)} sampled verts -> {Path(job['png']).name}")
