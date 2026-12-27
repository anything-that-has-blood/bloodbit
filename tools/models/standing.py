"""The clip `Idle` for a person with fingers: the arms hang, the hands are calm, and it breathes. It goes round for ever.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/standing.py -- rigged.glb idle.glb
Then: tools/bit add idle.glb --onto hero"""
import math, os, sys
import bpy
from mathutils import Quaternion, Vector

old, out = sys.argv[sys.argv.index("--") + 1:]; bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene; scene.render.fps = 30
bpy.ops.import_scene.gltf(filepath=os.path.abspath(old)); frame = next(o for o in scene.objects if o.type == "ARMATURE"); bones = frame.pose.bones; head = {b.name: b.bone.head_local.copy() for b in bones}
LONG = 180; last = "little" if "little1.l" in head else "pinky"; BENDS = {"index": (.2, .35, .2), "middle": (.3, .45, .25), "ring": (.4, .5, .3), last: (.45, .55, .3)}


def turned(name, axis, angle):
    """Adds a turn round an axis of the whole figure to a bone."""
    if name in bones: bone = bones[name]; rest = bone.bone.matrix_local.to_quaternion(); bone.rotation_quaternion = rest.inverted() @ Quaternion(axis, angle) @ rest @ bone.rotation_quaternion


def pose(t):
    breath = math.sin(t * math.tau * 2); sway = math.sin(t * math.tau); side_on = Vector((1, 0, 0)); up = Vector((0, 0, 1))
    for b in bones: b.rotation_mode = "QUATERNION"; b.rotation_quaternion = Quaternion()
    turned("spine", side_on, .012 * breath); turned("chest", side_on, -.02 * breath); turned("head", side_on, .015 * breath); turned("head", up, .1 * sway)
    for side, way in (("l", 1), ("r", -1)):
        lift = Vector((0, -way, 0)); rise = lambda a, b: math.atan2((head[b] - head[a]).z, abs((head[b] - head[a]).x)); upper = rise(f"upper_arm.{side}", f"lower_arm.{side}"); lower = rise(f"lower_arm.{side}", f"hand.{side}")
        arm = -1.36 - upper + .012 * breath; turned(f"upper_arm.{side}", lift, arm); turned(f"lower_arm.{side}", lift, -1.45 - lower - arm); turned(f"lower_arm.{side}", side_on, -.18)
        ahead = (head[f"middle1.{side}"] - head[f"hand.{side}"]).normalized(); palm = (ahead.cross(head[f"index1.{side}"] - head[f"{last}1.{side}"]) * way).normalized()
        for finger, bends in BENDS.items():
            line = (head[f"{finger}2.{side}"] - head[f"{finger}1.{side}"]).normalized(); line = (line - palm * line.dot(palm)).normalized(); axis = ahead.cross(palm).normalized()
            for j, bend in enumerate(bends): turned(f"{finger}{j + 1}.{side}", axis, bend + .02 * breath)
            close = line.rotation_difference(ahead); turned(f"{finger}1.{side}", close.axis, close.angle * .6)
        line = (head[f"thumb2.{side}"] - head[f"thumb1.{side}"]).normalized(); close = line.rotation_difference((ahead + palm * .5).normalized()); turned(f"thumb1.{side}", close.axis, close.angle * .45)


for f in range(0, LONG + 1, 5):
    pose(f / LONG)
    for b in bones: b.keyframe_insert("rotation_quaternion", frame=f)
frame.animation_data.action.name = "Idle"; scene.frame_start, scene.frame_end = 0, LONG
bpy.ops.object.select_all(action="DESELECT"); frame.select_set(True); bpy.ops.export_scene.gltf(filepath=os.path.abspath(out), export_format="GLB", use_selection=True, export_animation_mode="ACTIONS", export_force_sampling=True)
print("STANDS", out)
