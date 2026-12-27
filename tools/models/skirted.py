"""Gives a coat, a skirt or a robe bones of its own, so that it swings and no leg pulls at it.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/skirted.py -- rigged.glb coat.glb [--rows 8] [--bones 3]
It works when the cloth hangs free: below the hips it is a part that touches no leg. The rows go round the hips from the front, coat1a coat1b coat1c, then coat2a ... A coat that is open keeps its gap, because corners on both sides of it share no row.
In a game: app.scene.drape(node, ["coat5a", ... "coat8a", "coat1a", ... "coat4a"], open: true, around: [...]), from the open front round the back. docs/rigging.md tells more."""
import argparse, math, os, sys
import bpy, bmesh, numpy as np
from mathutils import Vector

args = argparse.ArgumentParser(); args.add_argument("old"); args.add_argument("new"); args.add_argument("--rows", type=int, default=8); args.add_argument("--bones", type=int, default=3)
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:]); bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene; bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.old)); smooth = lambda t: (lambda u: u * u * (3 - 2 * u))(np.clip(t, 0, 1))
frame = next(o for o in scene.objects if o.type == "ARMATURE"); body = next(o for o in scene.objects if o.type == "MESH" and o.parent == frame); joint = {b.name: np.array(b.head_local) for b in frame.data.bones}
at = np.array([v.co for v in body.data.vertices]); same = np.unique(np.round(at, 6), axis=0, return_inverse=True)[1].ravel(); lines = same[np.array([e.vertices for e in body.data.edges])]; place = np.zeros((same.max() + 1, 3)); place[same] = at
hip = joint["hips"][2]; leg = (joint["upper_leg.l"][2] + joint["upper_leg.r"][2]) / 2; knee = (joint["lower_leg.l"][2] + joint["lower_leg.r"][2]) / 2


def parts(low):
    """The connected parts of what lies below a height."""
    from collections import deque
    use = lines[(place[lines, 2] < low).all(1)]; root = np.arange(len(place))
    while True:
        least = np.minimum(root[use[:, 0]], root[use[:, 1]]); new = root.copy(); np.minimum.at(new, use[:, 0], least); np.minimum.at(new, use[:, 1], least); new = new[new]
        if (new == root).all(): return root
        root = new


cloth = np.zeros(len(place), bool)
for step in range(12):
    low = leg - (leg - knee) * step * .06; root = parts(low); feet = np.unique(root[place[:, 2] < knee - (hip - knee) * .5]); under = place[:, 2] < low; free = under & ~np.isin(root, feet); names, many = np.unique(root[free], return_counts=True); free &= np.isin(root, names[many > len(place) * .002])
    if free.sum() > len(place) * .01: cloth = free; break
if not cloth.any(): raise SystemExit("no cloth hangs free of the legs here: it is grown together with them, or it ends above them")
# Above the cut the same cloth goes on up to the hips; there only corners outside of the legs count.
top = hip + (hip - knee) * .25; bottom = place[cloth, 2].min(); middle = place[cloth][:, :2].mean(0); print(f"cloth: {cloth.sum()} corners below {low:.3f}, from {top:.3f} down to {bottom:.3f}")
band = cloth & (place[:, 2] > low - (low - bottom) * .15); turn = lambda p: np.arctan2(p[:, 0] - middle[0], -(p[:, 1] - middle[1])); around = turn(place); radius = np.linalg.norm(place[:, :2] - middle, axis=1)
rows = [(-math.pi + 2 * math.pi * (k + .5) / args.rows) for k in range(args.rows)]
def rim(angle, height):
    near = cloth & (np.abs(np.angle(np.exp(1j * (around - angle)))) < math.pi / args.rows * .8) & (np.abs(place[:, 2] - height) < (top - bottom) * .08)
    return place[near].mean(0) if near.any() else None

heights = [top + (bottom - top) * k / args.bones for k in range(args.bones + 1)]; points = []
for angle in rows:
    known = [rim(angle, z) for z in heights]; first = next((p for p in known if p is not None), None)
    if first is None: raise SystemExit("the cloth does not go round the hips")
    points.append([p if p is not None else np.array([first[0], first[1], z]) for p, z in zip(known, heights)])
bpy.context.view_layer.objects.active = frame; bpy.ops.object.mode_set(mode="EDIT"); bones = frame.data.edit_bones
for k, line in enumerate(points):
    above = bones["hips"]
    for j in range(args.bones): bone = bones.new(f"coat{k + 1}{chr(97 + j)}"); bone.head, bone.tail = Vector(line[j]), Vector(line[j + 1]); bone.parent = above; above = bone
bpy.ops.object.mode_set(mode="OBJECT")

# Cloth above the cut: grown from the cut upwards, over corners that lie outside of the hips.
grown = cloth.copy(); shell = np.median(radius[band]) * .72
for _ in range(400):
    a, b = lines[:, 0], lines[:, 1]; new = grown.copy(); new[b[grown[a]]] = True; new[a[grown[b]]] = True; new &= (place[:, 2] < top) & ((radius > shell * .8) | cloth) & (place[:, 2] >= bottom); new |= cloth
    if (new == grown).all(): break
    grown = new
share = np.zeros((len(place), args.rows)); 
for k, angle in enumerate(rows): share[:, k] = np.maximum(0, 1 - np.abs(np.angle(np.exp(1j * (around - angle)))) / (2 * math.pi / args.rows))
open_front, open_back = [not (band & (np.abs(np.angle(np.exp(1j * (around - a)))) < .06)).any() for a in (0, math.pi)]; low_back = not (cloth & (place[:, 2] < bottom + (low - bottom) * .4) & (np.abs(np.angle(np.exp(1j * (around - math.pi)))) < .03)).any(); print("open in front:", open_front, "- slit behind:", open_back or low_back)
left = around > 0
for k, angle in enumerate(rows):
    if (open_front and abs(angle) < math.pi / 2) or ((open_back or low_back) and abs(angle) > math.pi / 2): share[left != (angle > 0), k] = 0
share /= np.maximum(share.sum(1, keepdims=True), 1e-9); down = np.clip((top - place[:, 2]) / (top - bottom), 0, 1) * args.bones; hold = 1 - smooth(down / .9)
weights = np.zeros((len(place), args.rows * args.bones))
for j in range(args.bones):
    part = np.clip(1 - np.abs(down - .5 - j), 0, 1); part = np.where((j == 0) & (down < .5), 1, part); part = np.where((j == args.bones - 1) & (down > j + .5), 1, part)
    for k in range(args.rows): weights[:, k * args.bones + j] = part * share[:, k]
groups = {g.name: g for g in body.vertex_groups}; own = [groups.get(f"coat{k + 1}{chr(97 + j)}") or body.vertex_groups.new(name=f"coat{k + 1}{chr(97 + j)}") for k in range(args.rows) for j in range(args.bones)]; hips = groups["hips"]
for i in np.flatnonzero(grown[same]):
    p = same[i]
    row = weights[p] * (1 - hold[p]); best = np.argsort(-row)[:4 if hold[p] < .02 else 3]; total = row[best].sum() + hold[p]
    for g in list(body.data.vertices[i].groups): body.vertex_groups[g.group].remove([int(i)])
    for b in best:
        if row[b] > .01: own[b].add([int(i)], float(row[b] / total), "REPLACE")
    if hold[p] > .01: hips.add([int(i)], float(hold[p] / total), "REPLACE")
bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.new), export_format="GLB", use_selection=True, export_animations=False); print("SKIRTED", args.new, args.rows * args.bones, "bones,", int(grown.sum()), "corners")
