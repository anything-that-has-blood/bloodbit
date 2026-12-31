"""Turns a generated animal or person so that it looks exactly along +z of the game, and puts its middle on the axis: a body that stands a few degrees aside walks sideways like a crab.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/straight.py -- fox.glb fox-straight.glb [--turn DEGREES] [--seen DEGREES]
It looks for the turn at which the left half is most like the right one. Use it before the bones are made. `--turn` takes your own angle: -90 for one that looks along +x. `--seen` is from where the drawing sees it: a drawing shows the front, so a long body that lies across turns the right way round."""
import argparse, math, os, sys
import bpy, numpy as np
from mathutils import Matrix

args = argparse.ArgumentParser(); args.add_argument("mesh"); args.add_argument("out"); args.add_argument("--turn", type=float); args.add_argument("--seen", type=float, default=0.0); args = args.parse_args(sys.argv[sys.argv.index("--") + 1:])
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.mesh)); objects = list(bpy.context.scene.objects); points = np.concatenate([np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in objects if o.type == "MESH"])
some = points[np.random.default_rng(1).choice(len(points), min(8000, len(points)), False)]; some = some - (some.min(0) + some.max(0)) / 2; size = np.abs(some).max() * 1.5


def unlike(degrees):
    """How much the two halves differ at this turn, and where the middle is."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees)); x, y = c * some[:, 0] - s * some[:, 1], s * some[:, 0] + c * some[:, 1]; best = (9.0, 0.0)
    for middle in np.linspace(np.percentile(x, 25), np.percentile(x, 75), 21):
        fill = lambda side: np.histogramdd(np.c_[side, y, some[:, 2]], bins=24, range=[(-size, size)] * 3)[0]; best = min(best, (np.abs(fill(x - middle) - fill(middle - x)).sum() / len(some), middle))
    return best


def halves():
    """The turn at which the halves fit best. One that lies across must fit clearly better, because front and back of a stout body are alike too."""
    ahead = min((unlike(d)[0], abs(d), d) for d in range(-45, 46, 3)); across = min((unlike(d)[0], abs(d), d) for d in range(48, 135, 3))
    if across[0] > ahead[0] * .8: return ahead[2]
    return across[2] if abs((args.seen + across[2] + 180) % 360 - 180) < 90 else across[2] - 180


turn = args.turn if args.turn is not None else halves()
if args.turn is None: turn = min((unlike(d)[0], abs(d), d) for d in range(turn - 2, turn + 3))[2]
spun = Matrix.Rotation(math.radians(turn), 4, "Z"); centre = (points.min(0) + points.max(0)) / 2; middle = float((np.array(spun.to_3x3()) @ centre)[0] + unlike(turn)[1])
for o in objects:
    if o.parent is None: o.matrix_world = Matrix.Translation((-middle, 0, 0)) @ spun @ o.matrix_world
for o in objects:
    if o.type == "MESH" and not o.vertex_groups: bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.transform_apply()
bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.out), export_format="GLB"); print(f"STRAIGHT turned by {turn} degrees, moved by {-middle:.3f}")
