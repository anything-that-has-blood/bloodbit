"""Gives a figure a head from a mesh of its own: in a picture of the whole person a face has too few pixels.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/headed.py -- body.glb head.glb out.glb --neck 0.84 [--cut 0.05,0.18] [--size 1]
head.glb looks to the front and has a neck or a collar at its lower end. It gets the width of the old head, ears included.
`--neck` is where the old head comes off, as a part of the height of the body; a coat or a collar that is a part of its own stays. `--cut` is where the new one ends in front and behind, as parts of its height: the lower edge of its collar."""
import argparse, os, sys
import bpy, bmesh, numpy as np
from mathutils import Matrix, Vector

args = argparse.ArgumentParser(); args.add_argument("body"); args.add_argument("head"); args.add_argument("out"); args.add_argument("--neck", type=float, required=True); args.add_argument("--cut", default="0.02,0.02"); args.add_argument("--size", type=float, default=1)
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:]); bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene


def brought(path):
    before = set(scene.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(path)); new = [o for o in scene.objects if o not in before]; one = next(o for o in new if o.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = one; one.select_set(True); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.transform_apply()
    for o in new:
        if o != one: bpy.data.objects.remove(o)
    return one


def corners(one): at = np.empty(len(one.data.vertices) * 3, np.float32); one.data.vertices.foreach_get("co", at); return at.reshape(-1, 3)


def widest(at, low):
    """The height of the ears, and the width there."""
    steps = np.linspace(low, at[:, 2].max(), 60); wide = [np.ptp(at[np.abs(at[:, 2] - z) < (steps[1] - steps[0]), 0]) for z in steps[:-6]]; best = int(np.argmax(wide)); return steps[best], wide[best]


def cut_off(one, place, normal, gone):
    """Cuts at a plane and takes away the parts on the side of its normal that `gone` names."""
    mesh = bmesh.new(); mesh.from_mesh(one.data); bmesh.ops.bisect_plane(mesh, geom=[*mesh.verts, *mesh.edges, *mesh.faces], plane_co=place, plane_no=normal); above = {v for v in mesh.verts if (v.co - place).dot(normal) > 1e-6}; twins = {}
    for v in above: twins.setdefault(tuple(round(c, 5) for c in v.co), []).append(v)
    left, away = set(above), []
    while left:
        part, line = [], [left.pop()]
        while line:
            v = line.pop(); part.append(v)
            for o in [e.other_vert(v) for e in v.link_edges] + twins[tuple(round(c, 5) for c in v.co)]:
                if o in left: left.remove(o); line.append(o)
        if gone(np.array([v.co for v in part])): away += part
    bmesh.ops.delete(mesh, geom=away, context="VERTS"); mesh.to_mesh(one.data); mesh.free()


body, head = brought(args.body), brought(args.head); old, new = corners(body), corners(head); low, high = old[:, 2].min(), old[:, 2].max(); neck = low + (high - low) * args.neck
ears, wide = widest(old, neck + (high - neck) * .35); bottom, top = new[:, 2].min(), new[:, 2].max(); own_ears, own_wide = widest(new, bottom + (top - bottom) * .4); size = wide / own_wide * args.size
front, back = (bottom + (top - bottom) * float(v) for v in args.cut.split(",")); near = new[new[:, 2] > own_ears - .02]; fore, aft = near[:, 1].min(), near[:, 1].max(); tilt = Vector((0, back - front, -(aft - fore))).normalized(); cut_off(head, Vector((0, fore, front)), tilt, lambda part: True)
ring = old[np.abs(old[:, 2] - ears) < .01]; own = new[np.abs(new[:, 2] - own_ears) < .01]; middle = lambda r: ((r[:, 0].min() + r[:, 0].max()) / 2, r[:, 1].min()); (x, y), (own_x, own_y) = middle(ring), middle(own)
cut_off(body, Vector((0, 0, neck)), Vector((0, 0, 1)), lambda part: part[:, 2].max() > ears)
head.data.transform(Matrix.Translation(Vector((x, y, ears))) @ Matrix.Scale(size, 4) @ Matrix.Translation(-Vector((own_x, own_y, own_ears)))); print(f"size {size:.3f}, ears at {(ears - low) / (high - low):.2f}")

# What stays of the old neck and chin goes away inside of the new collar and in front of it, and what the new shoulders have outside of the collar.
def without(one, gone):
    mesh = bmesh.new(); mesh.from_mesh(one.data); bmesh.ops.delete(mesh, geom=[v for v in mesh.verts if gone(v.co)], context="VERTS"); mesh.to_mesh(one.data); mesh.free()


now = corners(head); rim = now[now[:, 2] < now[:, 2].min() + np.ptp(now[:, 2]) * .22]; waist = now[np.abs(now[:, 2] - (rim[:, 2].max())) < .004]; reach = np.abs(waist[:, 0] - x).max(); depth = (waist[:, 1].min() + waist[:, 1].max()) / 2
without(head, lambda v: v.z < rim[:, 2].max() and abs(v.x - x) > reach * 1.12)
without(body, lambda v: v.z > neck - (high - low) * .02 and abs(v.x - x) < reach * .85 and (v.y < depth or (v.x - x) ** 2 + (v.y - depth) ** 2 < (reach * .8) ** 2))
bpy.ops.object.select_all(action="DESELECT"); body.select_set(True); head.select_set(True); bpy.context.view_layer.objects.active = body; bpy.ops.object.join(); bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.out), export_format="GLB", use_selection=True); print("HEADED", args.out, len(body.data.polygons), "triangles")
