"""The clip `Show` on a skeleton with fingers: both hands go up, each finger bends in its turn, a fist, wide open, a wave, and down again.
  blender -b --factory-startup --python-exit-code 1 -P examples/limber/make/show.py -- mole-rigged.glb show.glb"""
import math, os, sys
import bpy
from mathutils import Quaternion, Vector

old, out = sys.argv[sys.argv.index("--") + 1:]; bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene; scene.render.fps = 30
bpy.ops.import_scene.gltf(filepath=os.path.abspath(old)); frame = next(o for o in scene.objects if o.type == "ARMATURE"); bones = frame.pose.bones; head = {b.name: b.bone.head_local.copy() for b in bones}
soft = lambda t: (lambda u: u * u * (3 - 2 * u))(max(0, min(1, t))); hump = lambda t: math.sin(math.pi * max(0, min(1, t))) ** 2
FINGERS = [f for f in ("thumb", "index", "middle", "ring", "little") if f"{f}1.l" in head]


def turned(name, axis, angle):
    """Adds a turn round an axis of the whole figure to a bone."""
    bone = bones[name]; rest = bone.bone.matrix_local.to_quaternion(); bone.rotation_quaternion = rest.inverted() @ Quaternion(axis, angle) @ rest @ bone.rotation_quaternion


def pose(t):
    up = soft(t / .9) * (1 - soft((t - 6.4) / .9)); fist = soft((t - 3.3) / .4) * (1 - soft((t - 4.1) / .3)); wide = soft((t - 4.1) / .3) * (1 - soft((t - 4.9) / .4)); wave = soft((t - 5) / .2) * (1 - soft((t - 6.3) / .2)) * math.sin((t - 5) * 9)
    for b in bones: b.rotation_mode = "QUATERNION"; b.rotation_quaternion = Quaternion()
    turned("chest", Vector((1, 0, 0)), .06 * up); turned("head", Vector((1, 0, 0)), -.12 * up + .04 * math.sin(t * 1.4)); turned("head", Vector((0, 0, 1)), .25 * up * math.sin(t * .9)); turned("spine", Vector((1, 0, 0)), .015 * math.sin(t * 2))
    for side, way in (("l", 1), ("r", -1)):
        lift = Vector((0, -way, 0)); rise = lambda a, b: math.atan2((head[b] - head[a]).z, abs((head[b] - head[a]).x)); upper = rise(f"upper_arm.{side}", f"lower_arm.{side}"); lower = rise(f"lower_arm.{side}", f"hand.{side}"); shoulder = .28 * up
        # At rest the arms hang; a shoulder that stays down would tear the armpit when the hand goes up.
        arm = (-1.15 - upper) * (1 - up) + (.45 - upper) * up; turned(f"shoulder.{side}", lift, shoulder); turned(f"upper_arm.{side}", lift, arm - shoulder)
        turned(f"lower_arm.{side}", lift, (-1.25 - lower) * (1 - up) + (1.3 - lower) * up - arm + wave * .22); turned(f"hand.{side}", lift, wave * .3)
        forearm = (head[f"hand.{side}"] - head[f"lower_arm.{side}"]).normalized(); level = Vector((0, 0, -1)); level = (level - forearm * level.dot(forearm)).normalized(); front = Vector((0, -1, 0)); angle = math.atan2(level.cross(front).dot(forearm), level.dot(front)) * up
        for word in ("lower_arm", "hand"): bone = bones[f"{word}.{side}"]; rest = bone.bone.matrix_local.to_quaternion(); bone.rotation_quaternion @= rest.inverted() @ Quaternion(forearm, angle / 2) @ rest
        ahead = (head[f"middle1.{side}"] - head[f"hand.{side}"]).normalized(); thumb = head[f"thumb2.{side}"] - head[f"hand.{side}"]; palm = (ahead.cross(head[f"index1.{side}"] - head[f"little1.{side}"]) * way).normalized(); across = ahead.cross(palm).normalized()
        for k, finger in enumerate(FINGERS):
            one = hump((t - 1 - k * .42) / .55); rest = .22 * (1 - up); bend = max(one, fist, rest)
            for j, most in ((1, 1.05), (2, 1.2), (3, .8)):
                if finger == "thumb": axis = (head[f"thumb2.{side}"] - head[f"thumb1.{side}"]).normalized().cross(palm * .7 - thumb.normalized() + ahead * .4).normalized(); turned(f"thumb{j}.{side}", axis, bend * (.25, .55, .7)[j - 1])
                else: turned(f"{finger}{j}.{side}", across, bend * most)
            if finger != "thumb": turned(f"{finger}1.{side}", palm, (k - 2.5) * .1 * wide * -way * (1 if ahead.cross(across).dot(palm) > 0 else -1))


for f in range(0, 220):
    pose(f / 30)
    for b in bones: b.keyframe_insert("rotation_quaternion", frame=f)
frame.animation_data.action.name = "Show"; scene.frame_start, scene.frame_end = 0, 219
bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.abspath(out), export_format="GLB", use_selection=True, export_animation_mode="ACTIONS", export_force_sampling=True)
print("SHOWN", out)
