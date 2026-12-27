"""Gives a figure hands from a mesh of their own: in a picture of the whole person a hand has too few pixels, and fingers get lost or doubled.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/handed.py -- body.glb body.rig.npz hand.glb body-handed.glb [--long 0.105] [--deep 0.12] [--face head.glb]
hand.glb: one open hand that points up, its palm to the front, with a cuff at its lower end. The other side gets its mirror image. body.rig.npz is what shapes/rig.py found, for the places of the wrists.
`--long` is the hand without its cuff, as a part of the height. `--deep` is the part of the hand model that goes into the sleeve. `--face` is the head that headed.py puts on: the hands get the tone of its skin."""
import argparse, os, sys
import bpy, bmesh, numpy as np
from mathutils import Matrix, Vector

args = argparse.ArgumentParser(); args.add_argument("body"); args.add_argument("rig"); args.add_argument("hand"); args.add_argument("out"); args.add_argument("--long", type=float, default=.105); args.add_argument("--deep", type=float, default=.12); args.add_argument("--face")
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:]); bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene


def brought(path):
    before = set(scene.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(path)); new = [o for o in scene.objects if o not in before]; one = next(o for o in new if o.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = one; one.select_set(True); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.transform_apply()
    for o in new:
        if o != one: bpy.data.objects.remove(o)
    return one


def painted(one):
    """The picture of the colours, its pixels, and the colour of each corner."""
    node = next(n for n in one.data.materials[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED"); picture = node.inputs["Base Color"].links[0].from_node.image; w, h = picture.size; pixels = np.empty(w * h * 4, np.float32); picture.pixels.foreach_get(pixels); pixels = pixels.reshape(h, w, 4)
    loops = np.empty(len(one.data.loops), int); one.data.loops.foreach_get("vertex_index", loops); uv = np.empty(len(loops) * 2, np.float32); one.data.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2) % 1
    colour = np.zeros((len(one.data.vertices), 3), np.float32); colour[loops] = pixels[(uv[:, 1] * (h - 1)).astype(int), (uv[:, 0] * (w - 1)).astype(int), :3]; return picture, pixels, colour


def corners(one): at = np.empty(len(one.data.vertices) * 3, np.float32); one.data.vertices.foreach_get("co", at); return at.reshape(-1, 3)


tone = None
if args.face: one = brought(args.face); _, _, tone = painted(one); tone = tone[(corners(one)[:, 2] > 0)]; bpy.data.objects.remove(one)
body, hand = brought(args.body), brought(args.hand); places = corners(body); _, _, colour = painted(body); tall = np.ptp(places[:, 2]); rig = np.load(args.rig); given, seen = rig["given"], rig["vertices"]
size = np.ptp(given[:, 1]) / np.ptp(seen[:, 1]); joints = rig["joints"] * size + (given.min(0) + given.max(0)) / 2 - (seen.min(0) + seen.max(0)) / 2 * size; joints = np.stack([joints[:, 0], -joints[:, 2], joints[:, 1]], 1); over = rig["parents"].astype(int)
wrists = [i for i in range(len(joints)) if sum(over == i) >= 3 and abs(joints[i][0]) > tall * .15]
if len(wrists) != 2: raise SystemExit("the skeleton has no two hands")

shape = corners(hand); shape_picture, shape_pixels, shape_colour = painted(hand); low, high = shape[:, 2].min(), shape[:, 2].max(); wide = np.array([np.ptp(shape[np.abs(shape[:, 2] - z) < .01, 0]) for z in np.linspace(low + .02, (low + high) / 2, 40)])
steps = np.linspace(low + .02, (low + high) / 2, 40); wrist = steps[np.argmin(wide)]; scale = args.long * tall / (high - wrist); middle = shape[np.abs(shape[:, 2] - wrist) < .02].mean(0); print(f"the wrist of the hand is at {(wrist - low) / (high - low):.2f} of it, size {scale:.3f}")
skin = lambda c: (c[:, 0] > c[:, 2] * 1.25) & (c[:, 0] > .35); cut = bmesh.new(); cut.from_mesh(body.data); made = []; ends = []; face = places[:, 2] > places[:, 2].max() - tall * .13
for i in wrists:
    elbow = joints[over[i]]; ahead = joints[i] - elbow; ahead /= np.linalg.norm(ahead); along = (places - joints[i]) @ ahead; near = np.linalg.norm(places - joints[i] - along[:, None] * ahead, axis=1) < tall * .07
    sleeve = np.median(colour[near & (along < -tall * .04) & (along > -tall * .09)], axis=0); bins = np.arange(-tall * .05, tall * .06, tall * .002); like = [np.median(np.abs(colour[near & (np.abs(along - b) < tall * .0025)] - sleeve).sum(1)) if (near & (np.abs(along - b) < tall * .0025)).any() else 0 for b in bins]
    end = next((b for b, off in zip(bins, like) if off > .25), 0); ends.append((end, ahead, along, near))
for i, (_, ahead, along, near) in zip(wrists, ends):
    end = min(e[0] for e in ends); print(f"the sleeve ends {end / tall:+.3f} from the wrist")
    if sum(near & (np.abs(along - end) < tall * .004)) < 3: raise SystemExit("no sleeve found")
    hem = places[near & (np.abs(along - (end - tall * .006)) < tall * .004)].mean(0); cut.verts.ensure_lookup_table(); side = [cut.verts[k] for k in np.flatnonzero(near & (along > end - tall * .04))]
    faces = {f for v in side for f in v.link_faces}; edges = {e for f in faces for e in f.edges}; found = bmesh.ops.bisect_plane(cut, geom=[*side, *edges, *faces], plane_co=Vector(joints[i] + ahead * end), plane_no=Vector(ahead)); made.append((ahead, hem, end, i))
gone = []
for ahead, hem, end, i in made: gone += [v for v in cut.verts if (np.array(v.co) - joints[i]) @ ahead > end + 1e-6 and np.linalg.norm(np.array(v.co) - joints[i]) < tall * .2]
bmesh.ops.delete(cut, geom=list(set(gone)), context="VERTS"); cut.to_mesh(body.data); cut.free()

# The skin of the hand gets the tone of the face.
tone = colour[face] if tone is None else tone; tone = tone[skin(tone)]
if len(tone) > 50:
    want, have = np.median(tone, axis=0), np.median(shape_colour[skin(shape_colour) & (shape[:, 2] > wrist)], axis=0); warm = np.clip((shape_pixels[..., 0] - shape_pixels[..., 2]) / .12, 0, 1)[..., None]; shape_pixels[..., :3] = np.clip(shape_pixels[..., :3] * (1 + (want / have - 1) * warm), 0, 1)
    shape_picture.pixels.foreach_set(shape_pixels.ravel()); shape_picture.update(); shape_picture.pack(); print("skin", have.round(2), "to", want.round(2))
parts = [body]
for ahead, hem, end, i in made:
    way = 1 if ahead[0] > 0 else -1; up = Vector(ahead); front = Vector((0, -1, 0)); front = (front - up * front.dot(up)).normalized(); one = hand.copy(); one.data = hand.data.copy(); scene.collection.objects.link(one)
    turn = Matrix((front.cross(up) * -way, -front, up)).transposed(); start = low + args.deep * (high - low); place = Vector(hem); foot = Vector((middle[0], middle[1], start)); one.data.transform(Matrix.Translation(place) @ turn.to_4x4() @ Matrix.Scale(scale, 4) @ Matrix.Translation(-foot))
    if turn.determinant() < 0: one.data.flip_normals()
    parts.append(one)
bpy.data.objects.remove(hand); bpy.ops.object.select_all(action="DESELECT")
for one in parts: one.select_set(True)
bpy.context.view_layer.objects.active = body; bpy.ops.object.join(); bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.out), export_format="GLB", use_selection=True); print("HANDED", args.out, len(body.data.polygons), "triangles")
