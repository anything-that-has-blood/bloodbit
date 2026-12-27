"""Builds a model from a script for Blender, puts it beside the picture that it shall look like, and bakes its materials into one file for the game.
Parts with the same `parent` become one thing, so give a lid or a wheel a parent of its own: the game finds it by that name.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/build.py -- chest.py --like chest.png --sheet chest-sheet.png --out chest.glb [--picture 1024] [--view 35,25]
The script calls the helpers of this file (box, turned, tube, slab, mirrored, worn) and all of `bpy`. The front looks to -Y, a unit is a metre, the ground is at z = 0. docs/blender.md has the whole way."""
import argparse, math, os, random, sys
import bpy, bmesh, numpy as np
from mathutils import Euler, Matrix, Vector

args = argparse.ArgumentParser(); args.add_argument("script"); args.add_argument("--like"); args.add_argument("--sheet"); args.add_argument("--out"); args.add_argument("--picture", type=int, default=1024); args.add_argument("--view")
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:])
bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(); scene = bpy.context.scene


def finished(name, mesh, material, at, turn, bevel, parent):
    thing = bpy.data.objects.new(name, mesh); scene.collection.objects.link(thing); thing.location = at; thing.rotation_euler = Euler([math.radians(a) for a in turn])
    if material: mesh.materials.append(material)
    if bevel:
        soft = thing.modifiers.new("bevel", "BEVEL"); soft.width, soft.segments, soft.limit_method, soft.harden_normals = bevel, 2, "ANGLE", True
    for face in mesh.polygons: face.use_smooth = True
    if parent: thing.parent = parent; thing.matrix_parent_inverse = Matrix.Translation(-Vector(parent.location))
    return thing


def box(name, size, at=(0, 0, 0), material=None, turn=(0, 0, 0), bevel=.01, uneven=0, parent=None):
    """A block with its middle at `at`. `uneven` moves its corners by so many metres: nothing made by hand is exact."""
    mesh = bpy.data.meshes.new(name); b = bmesh.new(); bmesh.ops.create_cube(b, size=1)
    for v in b.verts: v.co = Vector(c * s + random.uniform(-uneven, uneven) for c, s in zip(v.co, size))
    b.to_mesh(mesh); b.free(); return finished(name, mesh, material, at, turn, bevel, parent)


def turned(name, profile, at=(0, 0, 0), material=None, turn=(0, 0, 0), sides=20, bevel=0, parent=None):
    """What a lathe makes: a pot, a wheel, a rivet. `profile` is a row of (radius, height)."""
    mesh = bpy.data.meshes.new(name); b = bmesh.new(); rings = [[b.verts.new((r * math.cos(math.tau * i / sides), r * math.sin(math.tau * i / sides), z)) for i in range(sides)] for r, z in profile]
    for low, high in zip(rings, rings[1:]):
        for i in range(sides): b.faces.new((low[i], low[(i + 1) % sides], high[(i + 1) % sides], high[i]))
    b.faces.new(rings[0][::-1]); b.faces.new(rings[-1]); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5); b.to_mesh(mesh); b.free()
    return finished(name, mesh, material, at, turn, bevel, parent)


def tube(name, way, section, at=(0, 0, 0), material=None, turn=(0, 0, 0), bevel=0, closed=False, parent=None):
    """`section`, a row of (across, out), goes along the places of `way`, which lie in the plane of y and z: a hoop, a band over a lid, a handle."""
    mesh = bpy.data.meshes.new(name); b = bmesh.new(); way = [Vector((0, *p)) for p in way]; rings = []
    for i, p in enumerate(way):
        ahead = (way[(i + 1) % len(way)] if closed or i + 1 < len(way) else p) - (way[i - 1] if closed or i else p); out = Vector((0, -ahead.z, ahead.y)).normalized(); rings.append([b.verts.new(p + Vector((x, 0, 0)) + out * y) for x, y in section])
    for one, two in zip(rings, rings[1:] + ([rings[0]] if closed else [])):
        for i in range(len(section)): b.faces.new((one[i], one[(i + 1) % len(section)], two[(i + 1) % len(section)], two[i]))
    if not closed: b.faces.new(rings[0][::-1]); b.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(mesh); b.free(); return finished(name, mesh, material, at, turn, bevel, parent)


def slab(name, outline, thick, at=(0, 0, 0), material=None, turn=(0, 0, 0), bevel=.01, parent=None):
    """A flat piece in any shape: `outline` is a row of (y, z), and it is `thick` metres in x. A gable, a leaf, a blade."""
    mesh = bpy.data.meshes.new(name); b = bmesh.new(); left, right = ([b.verts.new((x, *p)) for p in outline] for x in (-thick / 2, thick / 2)); b.faces.new(left[::-1]); b.faces.new(right)
    for i in range(len(outline)): j = (i + 1) % len(outline); b.faces.new((left[i], left[j], right[j], right[i]))
    bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(mesh); b.free(); return finished(name, mesh, material, at, turn, bevel, parent)


def mirrored(make, *across):
    """Calls `make(x)` for the left and the right: mirrored(lambda x: box(f"foot{x}", ..., at=(x, 0, 0)), .4)"""
    return [make(side * x) for x in across for side in (-1, 1)]


def rgb(colour): return [((colour >> s & 255) / 255) ** 2.2 for s in (16, 8, 0)] + [1]


def worn(name, colour, rough=.7, metal=0, grain=None, wear=.6, dirt=.6, spots=.25):
    """A material as things have it that were used. `grain`: "x", "y" or "z", the way of the fibres in wood. `wear`: light edges, `dirt`: dark corners, `spots`: uneven colour."""
    made = bpy.data.materials.new(name); made.use_nodes = True; tree = made.node_tree; skin = tree.nodes["Principled BSDF"]
    def node(kind, **values):
        one = tree.nodes.new(kind)
        for key, value in values.items():
            if key in one.inputs: one.inputs[key].default_value = value
            else: setattr(one, key, value)
        return one
    link = tree.links.new; place = node("ShaderNodeTexCoord"); each = node("ShaderNodeObjectInfo")
    apart = node("ShaderNodeVectorMath", operation="ADD"); link(place.outputs["Object"], apart.inputs[0]); link(each.outputs["Random"], apart.inputs[1])
    def noise(size, stretch=(1, 1, 1), detail=4):
        long = node("ShaderNodeMapping"); long.inputs["Scale"].default_value = stretch; link(apart.outputs[0], long.inputs[0]); one = node("ShaderNodeTexNoise", Scale=size, Detail=detail); link(long.outputs[0], one.inputs["Vector"]); return one.outputs[0]
    def spread(value, low, high, to_low=0, to_high=1):
        one = node("ShaderNodeMapRange"); link(value, one.inputs[0])
        for i, v in enumerate((low, high, to_low, to_high), 1): one.inputs[i].default_value = v
        return one.outputs[0]
    def mixed(share, first, second, blend="MIX"):
        one = node("ShaderNodeMix", data_type="RGBA", blend_type=blend); link(share, one.inputs[0]); link(first, one.inputs[6])
        if isinstance(second, list): one.inputs[7].default_value = second
        else: link(second, one.inputs[7])
        return one.outputs[2]
    base = node("ShaderNodeRGB"); base.outputs[0].default_value = rgb(colour); look = base.outputs[0]; dark = [c * .3 for c in rgb(colour)[:3]] + [1]
    look = mixed(spread(noise(3), .35, .7, 0, spots), look, [min(c * 1.7, 1) for c in rgb(colour)[:3]] + [1]); look = mixed(spread(each.outputs["Random"], 0, 1, 0, spots * .8), look, dark); high = noise(60 if metal else 25)
    if grain:
        fibre, crack = (noise(size, [along if axis == grain else 2.2 for axis in "xyz"], 6) for size, along in ((16, .1), (30, .05))); look = mixed(spread(fibre, .3, .6, .7, 0), look, dark); look = mixed(spread(crack, .36, .42, .95, 0), look, [c * .1 for c in rgb(colour)[:3]] + [1]); high = crack
    from_ = tree.nodes.new("ShaderNodeNewGeometry"); soft = node("ShaderNodeBevel", samples=8, Radius=.025); turn = node("ShaderNodeVectorMath", operation="DOT_PRODUCT"); link(soft.outputs[0], turn.inputs[0]); link(from_.outputs["Normal"], turn.inputs[1])
    edge = node("ShaderNodeMath", operation="MULTIPLY"); link(spread(turn.outputs["Value"], .998, .92, 0, 1), edge.inputs[0]); link(spread(noise(18), .4, .62, 0, wear), edge.inputs[1]); look = mixed(edge.outputs[0], look, [min(c * 2.6 + .04, 1) for c in rgb(colour)[:3]] + [1])
    near = node("ShaderNodeAmbientOcclusion", samples=16, Distance=.12); look = mixed(spread(near.outputs["AO"], .9, .3, 0, dirt), look, [c * .25 for c in rgb(colour)[:3]] + [1]); link(look, skin.inputs["Base Color"])
    link(spread(noise(7), .3, .7, max(rough - .15, .05), min(rough + .15, 1)), skin.inputs["Roughness"]); skin.inputs["Metallic"].default_value = metal
    bump = node("ShaderNodeBump", Strength=.6 if grain else .2, Distance=.006); link(high, bump.inputs["Height"]); link(bump.outputs[0], skin.inputs["Normal"]); return made


cards = bpy.context.preferences.addons["cycles"].preferences
for kind in ("OPTIX", "CUDA", "HIP", "METAL", "ONEAPI"):
    try: cards.compute_device_type = kind; cards.get_devices()
    except TypeError: continue
    if any(card.type == kind for card in cards.devices):
        for card in cards.devices: card.use = card.type == kind
        scene.cycles.device = "GPU"; break
random.seed(1); exec(compile(open(args.script).read(), args.script, "exec"), globals())
things = [o for o in scene.objects if o.type == "MESH"]; ready = bpy.context.evaluated_depsgraph_get()


def corners():
    """Many points on the surface of all things."""
    found = []
    for thing in things:
        whole = thing.evaluated_get(ready); mesh = whole.to_mesh(); mesh.calc_loop_triangles(); at = np.empty(len(mesh.vertices) * 3); mesh.vertices.foreach_get("co", at); at = at.reshape(-1, 3) @ np.array(whole.matrix_world.to_3x3()).T + np.array(whole.matrix_world.translation)
        three = np.empty(len(mesh.loop_triangles) * 3, int); mesh.loop_triangles.foreach_get("vertices", three); found.append(at[three.reshape(-1, 3)]); whole.to_mesh_clear()
    three = np.concatenate(found); size = np.linalg.norm(np.cross(three[:, 1] - three[:, 0], three[:, 2] - three[:, 0]), axis=1); dice = np.random.default_rng(1); pick = dice.choice(len(three), 60000, p=size / size.sum()); u, v = dice.random((2, 60000)); far = u + v > 1; u[far], v[far] = 1 - u[far], 1 - v[far]
    three = three[pick]; return len(size), three[:, 0] + (three[:, 1] - three[:, 0]) * u[:, None] + (three[:, 2] - three[:, 0]) * v[:, None]


many, cloud = corners(); low, high = cloud.min(0), cloud.max(0); middle, reach = (low + high) / 2, np.linalg.norm(high - low); FAR = 2.6
print(f"MODEL {many} triangles, {high[0] - low[0]:.2f} wide, {high[1] - low[1]:.2f} deep, {high[2] - low[2]:.2f} high, lowest point {low[2]:.3f}")


def eye(turn, lift):
    """Where the camera stands: `turn` degrees to the left of the front, `lift` degrees up."""
    a, b = math.radians(turn), math.radians(lift); return Vector((-math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b)))


def outline(at, size=96):
    """The outline of points as a small picture that fills its square."""
    at = at - at.min(0); at = at / at.max(); cells = (at * (size - 1)).astype(int); made = np.zeros((size, size), bool); made[cells[:, 1], cells[:, 0]] = True; return made


def seen(turn, lift):
    out = np.array(eye(turn, lift)); side = np.cross([0, 0, 1], out); side /= np.linalg.norm(side); up = np.cross(out, side); rel = cloud - middle; deep = FAR * reach - rel @ out; return outline(np.stack([rel @ side / deep, rel @ up / deep], 1))


like = None; view = [float(v) for v in args.view.split(",")] if args.view else [35, 25]
if args.like:
    like = bpy.data.images.load(os.path.abspath(args.like)); w, h = like.size; dots = np.array(like.pixels[:]).reshape(h, w, 4); ground = np.median(np.concatenate([dots[-8:].reshape(-1, 4), dots[:, :8].reshape(-1, 4), dots[:, -8:].reshape(-1, 4)]), 0)
    there = dots[..., 3] > .5 if dots[..., 3].min() < .5 else np.abs(dots - ground)[..., :3].max(-1) > .16; ys, xs = np.nonzero(there); true = outline(np.stack([xs, ys], 1).astype(float))
    same = lambda a: (a & true).sum() / (a | true).sum()
    if not args.view: view = max(((t, l) for t in range(-60, 61, 5) for l in range(0, 50, 5)), key=lambda v: same(seen(*v)))
    print(f"ALIKE {same(seen(*view)):.0%} of the outline, seen from {view[0]:.0f},{view[1]:.0f}")


def baked():
    """One picture for each of colour, roughness with metal, and relief, for all things together."""
    bpy.ops.object.select_all(action="DESELECT")
    for thing in things: thing.select_set(True); bpy.context.view_layer.objects.active = thing
    bpy.ops.object.convert(target="MESH"); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.004); bpy.ops.object.mode_set(mode="OBJECT")
    kinds = {m for thing in things for m in thing.data.materials if m}; pictures = {}
    scene.render.engine = "CYCLES"; scene.render.bake.margin = 6
    for what in ("colour", "rough", "metal", "relief"):
        scene.cycles.samples = {"colour": 6, "relief": 4}.get(what, 1); picture = pictures[what] = bpy.data.images.new(what, args.picture, args.picture); picture.colorspace_settings.name = "sRGB" if what == "colour" else "Non-Color"
        for kind in kinds:
            tree = kind.node_tree; skin = tree.nodes["Principled BSDF"]; end = next(n for n in tree.nodes if n.type == "OUTPUT_MATERIAL"); to = tree.nodes.new("ShaderNodeTexImage"); to.image = picture; tree.nodes.active = to
            if what == "relief": tree.links.new(skin.outputs[0], end.inputs[0]); continue
            glow = tree.nodes.new("ShaderNodeEmission"); tree.links.new(glow.outputs[0], end.inputs[0]); source = skin.inputs[{"colour": "Base Color", "rough": "Roughness", "metal": "Metallic"}[what]]
            if source.is_linked: tree.links.new(source.links[0].from_socket, glow.inputs[0])
            else: value = source.default_value; glow.inputs[0].default_value = value if what == "colour" else (value, value, value, 1)
        bpy.ops.object.bake(type="NORMAL" if what == "relief" else "EMIT")
    both = bpy.data.images.new("surface", args.picture, args.picture); both.colorspace_settings.name = "Non-Color"; rough, metal = (np.array(pictures[w].pixels[:]).reshape(-1, 4) for w in ("rough", "metal")); one = np.ones_like(rough); one[:, 1], one[:, 2] = rough[:, 0], metal[:, 0]; both.pixels = one.ravel().tolist()
    made = bpy.data.materials.new("baked"); made.use_nodes = True; tree = made.node_tree; skin = tree.nodes["Principled BSDF"]; link = tree.links.new
    def shown(image): one = tree.nodes.new("ShaderNodeTexImage"); one.image = image; return one.outputs[0]
    link(shown(pictures["colour"]), skin.inputs["Base Color"]); parts = tree.nodes.new("ShaderNodeSeparateColor"); link(shown(both), parts.inputs[0]); link(parts.outputs[1], skin.inputs["Roughness"]); link(parts.outputs[2], skin.inputs["Metallic"])
    relief = tree.nodes.new("ShaderNodeNormalMap"); link(shown(pictures["relief"]), relief.inputs["Color"]); link(relief.outputs[0], skin.inputs["Normal"])
    for thing in things: thing.data.materials.clear(); thing.data.materials.append(made)
    for parent, group in [(parent, [thing for thing in things if thing.parent == parent]) for parent in {thing.parent for thing in things}]:
        bpy.ops.object.select_all(action="DESELECT")
        for thing in group: thing.select_set(True)
        bpy.context.view_layer.objects.active = group[0]; bpy.ops.object.join(); group[0].name = f"{parent.name} shape" if parent else os.path.splitext(os.path.basename(args.script))[0]
    things[:] = [o for o in scene.objects if o.type == "MESH"]


if args.out:
    baked(); bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.out), export_format="GLB", use_selection=True, export_yup=True); print("WROTE", args.out)
if args.sheet:
    SIDE = 480; scene.render.engine = "CYCLES"; scene.cycles.samples = 24; scene.cycles.use_denoising = True; scene.render.resolution_x = scene.render.resolution_y = SIDE; scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("light"); scene.world = world; world.use_nodes = True; world.node_tree.nodes["Background"].inputs[0].default_value = (.62, .63, .65, 1); world.node_tree.nodes["Background"].inputs[1].default_value = .9
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sun.data.energy, sun.data.angle = 2, .3; sun.rotation_euler = (math.radians(45), 0, math.radians(-30)); scene.collection.objects.link(sun)
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera")); scene.collection.objects.link(camera); scene.camera = camera; camera.data.angle = 2 * math.atan(.5 / FAR); shots = []
    if like: like.scale(int(w * SIDE / max(w, h)), int(h * SIDE / max(w, h))); small = np.array(like.pixels[:]).reshape(like.size[1], like.size[0], 4); shot = np.ones((SIDE, SIDE, 4)) * ground; shot[(SIDE - like.size[1]) // 2:][:like.size[1], (SIDE - like.size[0]) // 2:][:, :like.size[0]] = small; shots.append(shot)
    for turn, lift in (view, (0, 5), (-120, 25), (90, 5)):
        out = eye(turn, lift); camera.location = Vector(middle) + out * FAR * reach; camera.rotation_euler = out.to_track_quat("Z", "Y").to_euler(); scene.render.filepath = os.path.join(bpy.app.tempdir, "shot.png"); bpy.ops.render.render(write_still=True); shot = bpy.data.images.load(scene.render.filepath); shots.append(np.array(shot.pixels[:]).reshape(SIDE, SIDE, 4)); bpy.data.images.remove(shot)
    whole = np.concatenate(shots, 1); whole[..., 3] = 1; sheet = bpy.data.images.new("sheet", whole.shape[1], SIDE); sheet.pixels = whole.ravel().tolist(); sheet.filepath_raw = os.path.abspath(args.sheet); sheet.file_format = "PNG"; sheet.save(); print("WROTE", args.sheet)
