"""Puts the skeleton that bones/rig.py found into a model: names that `tools/bit add --onto` knows, fingers too, and at most four bones for a corner.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/skinned.py -- mole.glb mole.rig.npz mole-rigged.glb [--weights learned] [--keep-palms]
`clean` takes the weights of the model that found the skeleton and repairs the places where they fail: skin that follows a bone far away, fingers that pull each other, and the side of the trunk that goes up with the arm.
`learned` keeps them as they came. `heat` lets Blender spread them from the bones, through a closed copy of the skin. docs/rigging.md compares them."""
import argparse, math, os, sys
import bpy, numpy as np
from mathutils import Quaternion, Vector

args = argparse.ArgumentParser(); args.add_argument("model"); args.add_argument("rig"); args.add_argument("out"); args.add_argument("--weights", choices=("clean", "learned", "heat"), default="clean"); args.add_argument("--keep-palms", action="store_true")
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:]); bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.model)); body = next(o for o in scene.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = body; body.select_set(True); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.transform_apply()
for other in [o for o in scene.objects if o != body]: bpy.data.objects.remove(other)

rig = dict(np.load(args.rig)); given, seen = rig["given"], rig["vertices"]; size = np.ptp(given[:, 1]) / np.ptp(seen[:, 1])
at = rig["joints"] * size + (given.min(0) + given.max(0)) / 2 - (seen.min(0) + seen.max(0)) / 2 * size; over = rig["parents"].astype(int)


def without_stubs(at, over, skin):
    """The model for skeletons sometimes sets a bone on top of the one before it. It moves nothing and hides where a wing or a hand branches, so its skin and its children go to that one. The same for two bones of one parent at one place, and for a first bone that carries only one other."""
    into = np.arange(len(at)); close = np.ptp(given, axis=0).max() * .004
    for i in range(len(at)):
        if 0 <= over[i] != i and np.linalg.norm(at[i] - at[into[over[i]]]) < close: into[i] = into[over[i]]
        twin = next((j for j in range(i) if into[j] == j and 0 <= over[i] != i and over[j] >= 0 and into[over[j]] == into[over[i]] and into[over[i]] != j and np.linalg.norm(at[i] - at[j]) < close), None)
        if into[i] == i and twin is not None: into[i] = twin
    root = next(i for i in range(len(at)) if over[i] < 0 or over[i] == i)
    while len(only := [i for i in range(len(at)) if into[i] == i and i != root and into[over[i]] == root]) == 1: into[into == only[0]] = root; at[root] = at[only[0]]
    return folded(at, over, skin, into)


def folded(at, over, skin, into):
    """The skeleton without the bones that go `into` another one."""
    keep = np.where(into == np.arange(len(at)))[0]; new = np.full(len(at), -1); new[keep] = np.arange(len(keep)); less = np.zeros((len(skin), len(keep)), skin.dtype)
    for i in range(skin.shape[1]): less[:, new[into[i]]] += skin[:, i]
    return at[keep], np.array([new[into[over[i]]] if over[i] >= 0 else -1 for i in keep]), less


def under(over): return [[j for j in range(len(over)) if over[j] == i and i != j] for i in range(len(over))]


at, over, rig["skin"] = without_stubs(at, over, rig["skin"]); below = under(over)


def chain(i):
    row = [i]
    while len(below[row[-1]]) == 1: row.append(below[row[-1]][0])
    return row


def beast(name, root):
    """The names of `tools/bit add --rig animal` for a body on four legs, with or without a tail, toes and wings."""
    global at, over, below
    low = at[:, 1].min() + np.ptp(at[:, 1]) * .25; end = lambda i: at[chain(i)[-1]]; aside = lambda i: np.hypot(*(end(i) - at[i])[[0, 2]]) - (at[i] - end(i))[1]; paws = lambda i: sorted((j for j in below[i] if end(j)[1] < low), key=aside)[:2]
    ways = lambda i: [[i, *way] for way in ([[]] if len(paws(i)) == 2 and at[i][1] > low else [w for j in below[i] for w in ways(j)])]
    row = next((way for j in below[root] for way in ways(j)), None); trunk = row[0] if row else None
    if len([j for j in below[root] if end(j)[1] < low]) == 4: return stiff(name, root, low)
    if len(paws(root)) != 2 or trunk is None: return crawler(name, root)
    name[root] = "hips"; shoulders = row[-1]; side = lambda i: "l" if end(i)[0] > at[root][0] else "r"
    for i, word in zip(row, ("spine", "chest") if len(row) < 3 else ("spine", *(f"spine{k}" for k in range(2, len(row))), "chest")): name[i] = word
    def ends(i, word):
        for k, tip in enumerate(sorted(below[i], key=lambda j: -end(j)[2])):
            for n, j in enumerate(chain(tip)): name[j] = f"{word}{k + 1}_{n + 1}.{side(i)}"
    for place, top in (("hind", root), ("front", shoulders)):
        for leg in paws(top):
            limb = chain(leg); out = lambda i: abs(at[i][0] - at[root][0]); blade = ("shoulder",) if len(limb) > 4 and out(limb[0]) < out(limb[1]) * .5 else ()
            for i, word in zip(limb, (*blade, "upper_leg", "lower_leg", "foot", "toes", "tip", *(f"tip{k}" for k in range(2, len(limb))))): name[i] = f"{place}_{word}.{side(leg)}"
            ends(chain(leg)[-1], f"{place}_toe")
    rest = [j for i in row for j in below[i] if j not in row and j not in paws(shoulders)]; middle = min(rest, key=lambda j: abs(end(j)[0] - at[root][0]), default=None); wings = [j for j in rest if len(rest) > 2 and j != middle and (below[chain(j)[-1]] or abs(end(j)[0] - at[root][0]) > np.ptp(at[:, 1]) * .3)]
    into = np.arange(len(at))
    for word in "lr":
        own = sorted((j for j in wings if side(j) == word), key=lambda j: -at[j][2])
        for other in own[1:]: into[other] = own[0]
    if (into != np.arange(len(at))).any():
        at, over, rig["skin"] = folded(at, over, rig["skin"], into); below = under(over); return names()
    for wing in wings:
        arm = chain(wing)
        while len(arm) < 3 and len(large := [j for j in below[arm[-1]] if len(below[j]) > 1]) == 1:
            for k, web in enumerate(j for j in below[arm[-1]] if j != large[0]):
                for n, j in enumerate(chain(web)): name[j] = f"wing_web{k + 1}_{n + 1}.{side(wing)}"
            arm += chain(large[0])
        for i, word in zip(arm, ("upper", "lower", "hand") if len(arm) > 2 else ("upper", "hand")): name[i] = f"wing_{word}.{side(wing)}"
        ends(arm[-1], "wing_finger")
    for top, words in ((shoulders, ("neck", "head")), (root, tuple(f"tail{k}" for k in range(1, 20)))):
        rest = [j for j in below[top] if j not in paws(top) and j not in wings and j != trunk]
        if rest:
            row = chain(rest[0]); row_words = words if top == root else ("neck", *(f"neck{k}" for k in range(2, len(row))), "head") if len(row) > 1 else ("head",)
            for i, word in zip(row, row_words): name[i] = word
    return name


def stiff(name, root, low):
    """A body on four legs that does not bend, such as a tortoise: its legs, its neck and its tail all begin at one bone."""
    end = lambda i: at[chain(i)[-1]]; name[root] = "hips"; legs = sorted((j for j in below[root] if end(j)[1] < low), key=lambda j: at[j][2]); rest = sorted((j for j in below[root] if j not in legs), key=lambda j: end(j)[2])
    for place, pair in (("hind", legs[:2]), ("front", legs[2:])):
        for leg in pair:
            for i, word in zip(chain(leg), ("upper_leg", "lower_leg", "foot", "toes", "tip")): name[i] = f"{place}_{word}.{'l' if at[leg][0] > at[root][0] else 'r'}"
    if rest and end(rest[-1])[2] > at[legs[-1]][2]:
        row = chain(rest.pop())
        for i, word in zip(row, ("neck", *(f"neck{k}" for k in range(2, len(row))), "head") if len(row) > 1 else ("head",)): name[i] = word
    if rest and end(rest[0])[2] < at[legs[0]][2]:
        for k, i in enumerate(chain(rest[0])): name[i] = f"tail{k + 1}"
    return name


def crawler(name, root):
    """A body on six legs or more, such as a spider: `leg1_upper.l` is in front. Each limb of it gets one more bone at its end, so that a foot can stand."""
    global at, over
    low = given[:, 1].min() + np.ptp(given[:, 1]) * .25; most = rig["skin"].argmax(1)
    for i in range(len(at)):
        own = given[most == i]
        if below[i] or len(own) < 8: continue
        far = (own - at[i]) @ (np.median(own, 0) - at[i]); end = own[far >= np.percentile(far, 97)].mean(0)
        below[i].append(len(at)); below.append([]); name[len(at)] = f"{name[i]}_tip"; at = np.vstack([at, end]); over = np.append(over, i)
    legs = [chain(i) for i in below[root] if len(chain(i)) > 2 and at[chain(i)[-1]][1] < low]
    if len(legs) < 6: print("NO PERSON AND NO ANIMAL: the bones have numbers"); return name
    name[root] = "body"
    for side, own in (("l", [r for r in legs if at[r[-1]][0] > at[root][0]]), ("r", [r for r in legs if at[r[-1]][0] <= at[root][0]])):
        for k, row in enumerate(sorted(own, key=lambda r: -at[r[-1]][2])):
            for i, word in zip(row, ("upper", *(["lower"] if len(row) == 3 else [f"lower{n}" for n in range(1, len(row) - 1)]), "tip")): name[i] = f"leg{k + 1}_{word}.{side}"
    return name


def names():
    """The bones of a person or of a creature that stands like one. Others keep numbers."""
    name = {i: f"bone{i}" for i in range(len(at))}; root = next(i for i in range(len(at)) if over[i] < 0 or over[i] == i); legs = [i for i in below[root] if at[chain(i)[-1]][1] < at[root][1]]; back = [i for i in below[root] if i not in legs]
    if len(legs) != 2 or len(back) != 1: return beast(name, root)
    name[root] = "hips"
    for leg in legs:
        side = "l" if at[chain(leg)[-1]][0] > at[root][0] else "r"
        for i, word in zip(chain(leg), ("upper_leg", "lower_leg", "foot", "toes")): name[i] = f"{word}.{side}"
    trunk = chain(back[0])
    for i, word in zip(trunk, ("spine", "chest", "upper_chest", "top_chest")): name[i] = word
    middle = min(below[trunk[-1]], key=lambda i: abs(at[chain(i)[-1]][0] - at[root][0]))
    for i, word in zip(chain(middle), ("neck", "head")): name[i] = word
    for arm in below[trunk[-1]]:
        if arm == middle: continue
        side = "l" if at[arm][0] > at[root][0] else "r"; row = chain(arm); words = ("shoulder", "upper_arm", "lower_arm", "hand") if len(row) > 3 else ("upper_arm", "lower_arm", "hand")
        for i, word in zip(row, words): name[i] = f"{word}.{side}"
        hand = row[:len(words)][-1]; far = lambda a, b: float(np.linalg.norm(at[a] - at[b])); fingers = sorted(below[hand], key=lambda i: far(i, hand))
        if not fingers: continue
        roots = np.array([at[i] for i in fingers[1:]]); row_of = np.linalg.svd(roots - roots.mean(0))[2][0] if len(roots) > 1 else np.zeros(3); row_of = row_of * (np.sign((at[chain(fingers[0])[-1]] - roots.mean(0)) @ row_of) or 1); fingers = fingers[:1] + sorted(fingers[1:], key=lambda i: -at[i] @ row_of); words = ("thumb", "index", "middle", "ring", "little") if len(fingers) > 4 else ("thumb", "index", "middle", "little") if len(fingers) > 1 else ("index",)
        for finger, word in zip(fingers, words):
            for k, i in enumerate(chain(finger)): name[i] = f"{word}{k + 1}.{side}"
    return name


name = names(); place = [Vector((p[0], -p[2], p[1])) for p in at]
frame = bpy.data.objects.new("rig", bpy.data.armatures.new("rig")); scene.collection.objects.link(frame); bpy.context.view_layer.objects.active = frame; bpy.ops.object.mode_set(mode="EDIT"); bones = {}
for i in range(len(at)):
    bone = bones[i] = frame.data.edit_bones.new(name[i]); bone.head = place[i]; ahead = [place[j] for j in below[i]]
    bone.tail = sum(ahead, Vector()) / len(ahead) if ahead else place[i] + (place[i] - place[over[i]]) * .9
    if (bone.tail - bone.head).length < 1e-4: bone.tail = bone.head + Vector((0, 0, .01))
for i in range(len(at)):
    if over[i] >= 0 and over[i] != i: bones[i].parent = bones[over[i]]
bpy.ops.object.mode_set(mode="OBJECT")



def smooth(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)


def learned(points):
    from mathutils.kdtree import KDTree
    tree = KDTree(len(given)); [tree.insert(p, k) for k, p in enumerate(given)]; tree.balance()
    skin = rig["skin"][[tree.find(p)[1] for p in points]].astype(float); return np.pad(skin, ((0, 0), (0, len(at) - skin.shape[1])))


def heat(points):
    """Blender needs one closed skin, not too small: a copy from cubes carries the weights to the real one."""
    from mathutils.kdtree import KDTree
    bpy.ops.object.select_all(action="DESELECT"); copy = body.copy(); copy.data = body.data.copy(); scene.collection.objects.link(copy); hull = frame.copy(); hull.data = frame.data.copy(); scene.collection.objects.link(hull)
    for o in (copy, hull): o.scale = (10, 10, 10); o.select_set(True)
    bpy.context.view_layer.objects.active = copy; bpy.ops.object.transform_apply(location=False, rotation=False)
    cubes = copy.modifiers.new("closed", "REMESH"); cubes.mode = "VOXEL"; cubes.voxel_size = max(copy.dimensions) / 260; bpy.ops.object.modifier_apply(modifier="closed")
    bpy.context.view_layer.objects.active = hull; bpy.ops.object.parent_set(type="ARMATURE_AUTO"); which = {name[i]: i for i in name}; names = [which[g.name] for g in copy.vertex_groups]; skin = np.zeros((len(copy.data.vertices), len(at))); tree = KDTree(len(skin))
    for v in copy.data.vertices:
        tree.insert((v.co.x / 10, v.co.z / 10, -v.co.y / 10), v.index)
        for g in v.groups: skin[v.index, names[g.group]] = g.weight
    if not skin.any(): raise SystemExit("Blender found no way from the bones to this skin")
    tree.balance(); skin = skin[[tree.find(p)[1] for p in points]]
    for o in (copy, hull): bpy.data.objects.remove(o)
    return skin


def along(points, path):
    """Where a point is beside a path of bones: how far along, and how far away."""
    best = np.full(len(points), np.inf); where = np.zeros(len(points)); start = 0
    for k in range(len(path) - 1):
        a, b = path[k], path[k + 1]; long = np.linalg.norm(b - a); t = (points - a) @ (b - a) / long; t = np.clip(t, -np.inf if k == 0 else 0, long); away = np.linalg.norm(points - a - t[:, None] * (b - a) / long, axis=1)
        near = away < best; best[near] = away[near]; where[near] = start + t[near]; start += long
    return where, best


def away(points, b):
    """How far each point is from a bone."""
    ends = [at[j] for j in below[b]] or [at[b] + (at[b] - at[over[b]]) * .9]; best = np.full(len(points), np.inf)
    for end in ends: way = end - at[b]; t = np.clip((points - at[b]) @ way / max(way @ way, 1e-12), 0, 1); best = np.minimum(best, np.linalg.norm(points - at[b] - t[:, None] * way, axis=1))
    return best


def near(skin, points, lines):
    """A corner that follows a bone far away, such as a horn that goes with the tail, takes the bones of the skin round it."""
    far = np.stack([away(points, b) for b in range(len(at))], 1); least = far.min(1, keepdims=True); skin = np.where(far > np.maximum(least * 3, least + np.ptp(points, axis=0).max() * .1), 0, skin)
    total = skin.sum(1); lost = total < .5; skin = skin / np.maximum(total, 1e-9)[:, None]; skin[lost] = 0; begin, end = np.r_[lines[:, 0], lines[:, 1]], np.r_[lines[:, 1], lines[:, 0]]; print(f"{lost.sum()} corners followed a bone far away")
    while (use := ~lost[begin] & lost[end]).any(): add = np.zeros_like(skin); np.add.at(add, end[use], skin[begin[use]]); got = add.sum(1) > 0; skin[got] = add[got] / add[got].sum(1, keepdims=True); lost &= ~got
    skin[lost, far[lost].argmin(1)] = 1; return skin


def own_leg(skin, points):
    """Feet that stand close together share skin at times. A corner of one leg takes the bones of that leg."""
    def limb(i): return [i] + [k for j in below[i] for k in limb(j)]
    legs = [limb(i) for i in name if name[i].startswith(("front_upper_leg", "hind_upper_leg"))]
    if len(legs) < 2: return skin
    far = np.stack([away(points, b) for b in range(len(at))], 1); reach = np.stack([far[:, leg].min(1) for leg in legs], 1); nearest = reach.argmin(1)
    for k, leg in enumerate(legs):
        for other in range(len(legs)):
            wrong = np.where((nearest == other) & (reach[:, k] > reach[:, other] * 1.6) & (skin[:, leg].sum(1) > .02))[0]
            if other == k or not len(wrong): continue
            to = np.array(legs[other])[far[np.ix_(wrong, legs[other])].argmin(1)]; skin[wrong, to] += skin[np.ix_(wrong, leg)].sum(1); skin[np.ix_(wrong, leg)] = 0
    return skin


def clean(points):
    skin = own_leg(learned(points), points); number = {name[i]: i for i in name}; trunk = [number[n] for n in ("hips", "spine", "chest", "upper_chest") if n in number]
    for side in ("l", "r"):
        if f"upper_arm.{side}" not in number: continue
        hand = number[f"hand.{side}"]; fingers = [f for f in (chain(i) for i in below[hand]) if len(f) == 3]; paths = [np.array([at[i] for i in f] + [at[f[2]] + (at[f[2]] - at[f[1]]) * 1.2]) for f in fingers]
        if fingers:
            all = [i for f in fingers for i in f] + [hand]; beside = [along(points, p) for p in paths]; mine = skin[:, all].sum(1) > .5; nearest = np.argmin([d for _, d in beside], axis=0)
            for k, (f, path, (s, d)) in enumerate(zip(fingers, paths, beside)):
                long = np.linalg.norm(np.diff(path, axis=0), axis=1); ends = np.cumsum(long); thick = np.median(d[mine & (nearest == k) & (s > ends[0])]); here = (nearest == k) & (mine | ((d < thick * 1.6) & (s > 0))); arm = skin[here][:, [i for i in range(len(at)) if i not in all]].copy()
                on = smooth(s[here] / (thick * 1.2) + .5) * (1 - smooth((d[here] / thick - 1.5) / .9) * (s[here] < ends[0])); two = smooth((s[here] - ends[0]) / thick + .5); three = smooth((s[here] - ends[1]) / thick + .5)
                arm *= (1 - on)[:, None] * mine[here][:, None]; rest = 1 - np.minimum(arm.sum(1), 1); row = np.zeros((here.sum(), len(at))); row[:, [i for i in range(len(at)) if i not in all]] = arm
                row[:, hand] = np.maximum(rest - on, 0); row[:, f[0]] = on * (1 - two); row[:, f[1]] = on * two * (1 - three); row[:, f[2]] = on * two * three; skin[here] = row
        top, elbow = at[number[f"upper_arm.{side}"]], at[number[f"lower_arm.{side}"]]; limb = [i for i in chain(number[f"upper_arm.{side}"])] + [i for f in fingers for i in f]
        ahead = (elbow - top)[:2] / np.linalg.norm((elbow - top)[:2]); fold = ahead + (0, -1); fold /= np.linalg.norm(fold); out = np.array((-fold[1], fold[0])); out *= np.sign(out[0] * ahead[0]); soft = np.linalg.norm(elbow - top) * .35
        body_side = smooth(.5 - (points - top)[:, :2] @ out / soft) * smooth((top[1] - points[:, 1]) / soft)
        moved = skin[:, limb].sum(1) * body_side; skin[:, limb] *= (1 - body_side)[:, None]; heights = np.array([at[i][1] for i in trunk]); share = np.exp(-((points[:, 1:2] - heights - np.ptp(heights) / 8) / (np.ptp(heights) / 4)) ** 2) + 1e-9; skin[:, trunk] += moved[:, None] * share / share.sum(1, keepdims=True)
    same = np.unique(np.round(points, 5), axis=0, return_inverse=True)[1].ravel(); lines = same[np.array([e.vertices for e in body.data.edges])]; one = np.zeros((same.max() + 1, len(at))); one[same] = skin; spots = np.zeros((len(one), 3)); spots[same] = points; one = near(one, spots, lines); count = np.bincount(lines.ravel(), minlength=len(one))[:, None]
    for _ in range(3):
        total = np.zeros_like(one); np.add.at(total, lines[:, 0], one[lines[:, 1]]); np.add.at(total, lines[:, 1], one[lines[:, 0]]); one = np.where(count > 0, one * .5 + total / np.maximum(count, 1) * .5, one)
    return one[same]


points = np.array([(v.co.x, v.co.z, -v.co.y) for v in body.data.vertices]); skin = {"clean": clean, "learned": learned, "heat": heat}[args.weights](points); skin = np.where(skin < .04, 0, skin); groups = [body.vertex_groups.new(name=name[i]) for i in range(len(at))]
for v, row in zip(body.data.vertices, skin):
    best = [i for i in np.argsort(-row)[:4] if row[i] > 0]; whole = sum(row[i] for i in best)
    for i in best: groups[i].add([v.index], float(row[i] / whole), "REPLACE")
    if not best: groups[0].add([v.index], 1.0, "REPLACE")
body.parent = frame; body.modifiers.new("rig", "ARMATURE").object = frame
bpy.context.view_layer.objects.active = body; bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4); bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)


def palms_down():
    """A picture shows the palms to the viewer, clips expect them to the ground: half of the turn in the arm below the elbow, half in the wrist."""
    head = {b.name: b.head_local.copy() for b in frame.data.bones}; bones = frame.pose.bones; most = 0
    for side, way in (("l", 1), ("r", -1)):
        if f"middle1.{side}" not in head or f"thumb2.{side}" not in head: return
        hand = head[f"hand.{side}"]; ahead = (head[f"middle1.{side}"] - hand).normalized(); arm = (hand - head[f"lower_arm.{side}"]).normalized(); last = next(w for w in ("little1", "ring1", "middle1") if f"{w}.{side}" in head); palm = ahead.cross(head[f"index1.{side}"] - head[f"{last}.{side}"]) * way
        flat = lambda v: (v - arm * v.dot(arm)).normalized(); palm, down = flat(palm), flat(Vector((0, 0, -1))); angle = math.atan2(palm.cross(down).dot(arm), palm.dot(down)); most = max(most, abs(angle))
        for word in ("lower_arm", "hand"): bone = bones[f"{word}.{side}"]; rest = bone.bone.matrix_local.to_quaternion(); bone.rotation_mode = "QUATERNION"; bone.rotation_quaternion = rest.inverted() @ Quaternion(arm, angle / 2) @ rest
    bpy.ops.object.select_all(action="DESELECT"); bpy.context.view_layer.objects.active = body; body.select_set(True); bpy.ops.object.modifier_apply(modifier=body.modifiers[0].name)
    body.select_set(False); frame.select_set(True); bpy.context.view_layer.objects.active = frame; bpy.ops.object.mode_set(mode="POSE"); bpy.ops.pose.armature_apply(selected=False); bpy.ops.object.mode_set(mode="OBJECT")
    body.modifiers.new("rig", "ARMATURE").object = frame; print(f"turned the palms down by {math.degrees(most):.0f} degrees")


if not args.keep_palms: palms_down()
bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.out), export_format="GLB", use_selection=True, export_animations=False)
print("SKINNED", args.out, len(at), "bones:", " ".join(name[i] for i in range(len(at))))
