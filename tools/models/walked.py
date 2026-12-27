"""Takes one round of a walk or a run out of motion capture (BVH, FBX) as a clip that goes round for ever and stays in its place, for `tools/bit add walk.glb --onto hero`.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/walked.py -- 35_01.bvh walk.glb [--name Walk] [--round 0.7,1.6]
It looks for two moments that are alike, as many seconds apart as `--round` says, and takes the small rest between them away.
With `--once` it keeps the take from its beginning to its end, for what happens one time: a punch, sitting down. `--stay` keeps also the place where it begins."""
import argparse, math, os, sys
import bpy, numpy as np
from mathutils import Matrix, Quaternion, Vector

args = argparse.ArgumentParser(); args.add_argument("take"); args.add_argument("out"); args.add_argument("--name", default="Walk"); args.add_argument("--round", default="0.7,1.6"); args.add_argument("--once", action="store_true"); args.add_argument("--stay", action="store_true")
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:]); bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene
if args.take.lower().endswith(".fbx"): bpy.ops.import_scene.fbx(filepath=args.take)
else: bpy.ops.import_anim.bvh(filepath=args.take, update_scene_fps=True, update_scene_duration=True, axis_forward="-Z", axis_up="Y")
frame = next(o for o in scene.objects if o.type == "ARMATURE"); rate = scene.render.fps / scene.render.fps_base; first, last = (int(round(v)) for v in frame.animation_data.action.frame_range); bones = frame.pose.bones; turns, places, heads = [], [], []
seen = []
for f in range(first + 1, last + 1, max(1, (last - first) // 12)): scene.frame_set(f); seen.append([b.matrix_basis.to_translation() for b in bones])
root = next((b for i, b in enumerate(bones) if max((s[i] - seen[0][i]).length for s in seen) > 1e-5), bones[0])
for f in range(first + 1, last + 1):
    scene.frame_set(f); turns.append([b.matrix_basis.to_quaternion() for b in bones]); places.append(root.matrix_basis.to_translation()); heads.append([v for b in bones for v in b.matrix.to_translation() - root.matrix.to_translation()])
heads = np.array(heads); speed = np.gradient(heads, axis=0) * rate * .12; low, high = (int(float(v) * rate) for v in args.round.split(",")); edge = len(heads) // 8
best = min(((float(np.abs(heads[a] - heads[a + n]).mean() + np.abs(speed[a] - speed[a + n]).mean()), a, n) for n in range(low, high) for a in range(edge, len(heads) - n - edge)), default=None)
if args.once: best = 0, 0, len(heads) - 1
if not best: raise SystemExit("the take is too short for this --round")
_, start, many = best; frame.animation_data.action = None; bpy.data.actions.remove(bpy.data.actions[0]); shown = max(1, round(rate / 30)); scene.render.fps, scene.render.fps_base = 30, 1; steps = max(2, round(many / rate * 30))
way = places[start + many] - places[start]
up = (frame.matrix_world.to_3x3() @ root.bone.matrix_local.to_3x3()).inverted() @ Vector((0, 0, 1)); up.normalize(); began = Vector() if args.stay else places[start] - up * places[start].dot(up)
if args.once: way = Vector()
for k in range(steps + 1):
    t = k / steps; at = start + t * many; i = min(int(at), start + many - 1); part = at - i
    for b, bone in enumerate(bones):
        bone.rotation_mode = "QUATERNION"; now = turns[i][b].slerp(turns[i + 1][b], part); rest = Quaternion() if args.once else turns[start][b] @ turns[start + many][b].inverted(); bone.rotation_quaternion = Quaternion().slerp(rest, t) @ now; bone.keyframe_insert("rotation_quaternion", frame=k)
    root.location = places[i].lerp(places[i + 1], part) - way * t - began; root.keyframe_insert("location", frame=k)
frame.animation_data.action.name = args.name; scene.frame_start, scene.frame_end = 0, steps
bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.out), export_format="GLB", use_selection=True, export_animation_mode="ACTIONS", export_force_sampling=True)
print("WALKED", args.out, f"from {start / rate:.2f} s, {many / rate:.2f} s long, moved {way.length:.2f}")
