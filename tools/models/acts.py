"""Clips for a monster on four legs whose bones `rig` named: Idle, Walk, Run, Bite, Claw, Roar, Hit, Die, and Fly when it has wings. It needs only numpy, no card and no Blender.
  python3 tools/models/acts.py dragon-bones.glb dragon-moves.glb [--pace 1.3] [--lively 1.0] [--only Walk,Bite]
`--pace` makes all slower for something heavy, `--lively` is how far the body moves. Feet that stand stay where they are: each leg bends for them.
All angles are for a figure that looks along +z: a turn round x bows it to the front, round y it looks to its left, round z its left side goes up."""
import argparse, json, re, struct, sys
import numpy as np

args = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); args.add_argument("model"); args.add_argument("out"); args.add_argument("--pace", type=float, default=1.0); args.add_argument("--lively", type=float, default=1.0); args.add_argument("--only", default="")
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else None); FPS = 30; TAU = 2 * np.pi; lively = args.lively

data = open(args.model, "rb").read(); long = struct.unpack("<I", data[12:16])[0]; gltf = json.loads(data[20:20 + long]); blob = bytearray(data[28 + long:]); nodes = gltf["nodes"]


def turn(v):
    """The matrix of a turn round v, as far as v is long."""
    a = np.linalg.norm(v)
    if a < 1e-9: return np.eye(3)
    x, y, z = np.asarray(v) / a; k = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]]); return np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k


def vector(m):
    """The turn of a matrix as a vector."""
    a = np.arccos(np.clip((np.trace(m) - 1) / 2, -1, 1))
    return np.zeros(3) if a < 1e-6 else np.array([m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1]]) * a / (2 * np.sin(a))


def quaternion(m): v = vector(m); a = np.linalg.norm(v); return np.array([0, 0, 0, 1.0]) if a < 1e-9 else np.append(v / a * np.sin(a / 2), np.cos(a / 2))


def matrix(q): q = np.asarray(q, float); a = 2 * np.arctan2(np.linalg.norm(q[:3]), q[3]); return turn(q[:3] / max(np.linalg.norm(q[:3]), 1e-12) * a)


def numbers(index):
    part = gltf["accessors"][index]; view = gltf["bufferViews"][part["bufferView"]]; wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[part["type"]]; kind = np.dtype({5121: "<u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[part["componentType"]])
    start = view.get("byteOffset", 0) + part.get("byteOffset", 0); step = view.get("byteStride", kind.itemsize * wide); raw = np.frombuffer(blob, np.uint8)
    return raw[(start + np.arange(part["count"])[:, None] * step + np.arange(kind.itemsize * wide)).ravel()].view(kind).reshape(-1, wide)


skin = gltf["skins"][0]; joints = skin["joints"]; over = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}; names = {i: nodes[i]["name"] for i in joints}; number = {n: i for i, n in names.items()}
own, place, rest, order = {}, {}, {}, []


def settle(i, turned, at):
    here = nodes[i]; own[i] = matrix(here.get("rotation", [0, 0, 0, 1])); rest[i] = turned @ own[i]; place[i] = at + turned @ np.array(here.get("translation", [0, 0, 0]), float)
    if i in names: order.append(i)
    for c in here.get("children", []): settle(c, rest[i], place[i])


for i in gltf["scenes"][gltf.get("scene", 0)]["nodes"]: settle(i, np.eye(3), np.zeros(3))
below = {i: [c for c in nodes[i].get("children", []) if c in names] for i in joints}


def row(start):
    line = [start]
    while len(below[line[-1]]) == 1: line.append(below[line[-1]][0])
    return line


if "hips" not in number or "front_upper_leg.l" not in number or "hind_upper_leg.r" not in number: sys.exit("This skeleton has no names of an animal: hips, front_upper_leg.l, hind_upper_leg.r. `rig` with `clean` gives them.")
hips = number["hips"]; counted = lambda word: [number[n] for n in sorted((n for n in number if re.fullmatch(word + r"\d*", n)), key=lambda n: int(n[len(word):] or 1))]
trunk = counted("spine") + counted("chest"); neck = counted("neck"); head = number.get("head"); tail = counted("tail"); LEGS = ("hind.l", "front.l", "hind.r", "front.r")
legs = {}
for leg in LEGS:
    where, side = leg.split("."); line = [i for i in row(number[f"{where}_upper_leg.{side}"]) if not re.search(r"tip|toe\d", names[i])]; legs[leg] = line
paw = {leg: place[line[-1]] for leg, line in legs.items()}; tall = np.mean([place[line[0]][1] - paw[leg][1] for leg, line in legs.items()])
long_leg = {leg: sum(np.linalg.norm(place[b] - place[a]) for a, b in zip(line, line[1:])) for leg, line in legs.items()}
home = {leg: np.array([paw[leg][0], paw[leg][1], (paw[leg][2] + paw[leg[:-1] + ("r" if leg[-1] == "l" else "l")][2]) / 2]) for leg in LEGS}
wings = {}
for side in "lr":
    if f"wing_upper.{side}" in number:
        parts, now = [], [number[f"wing_upper.{side}"]]
        while now: parts.append(now); now = [c for i in now for c in below[i]]
        wings[side] = parts

mesh = next(n for n in nodes if "skin" in n and "mesh" in n); shape = gltf["meshes"][mesh["mesh"]]["primitives"][0]["attributes"]; points = numbers(shape["POSITION"]).astype(float); most = np.array(joints)[numbers(shape["JOINTS_0"])[np.arange(len(points)), numbers(shape["WEIGHTS_0"]).argmax(1)]]
ground = points[:, 1].min(); mine = lambda bones: points[np.isin(most, bones)]; belly = np.percentile(mine([hips] + trunk)[:, 1], 1) - ground; thick = {i: max(place[i][1] - np.percentile(mine([i])[:, 1], 5), 0) if (most == i).sum() > 20 else 0 for i in neck + tail + [head] if i is not None}
wide = np.ptp([place[line[0]][2] for line in legs.values()])


class Pose:
    """How the body is at one moment: turns of bones on top of the rest, where the hips went, where each paw is and how it leans."""
    def __init__(me): me.turns = {}; me.moved = np.zeros(3); me.paws = {leg: paw[leg].copy() for leg in LEGS}; me.lean = {leg: 0.0 for leg in LEGS}; me.free = set()

    def add(me, bone, x=0.0, y=0.0, z=0.0): me.turns[bone] = turn((x, y, z)) @ me.turns.get(bone, np.eye(3))

    def share(me, bones, x=0.0, y=0.0, z=0.0):
        """One turn for a whole row of bones, the same part for each."""
        for i in bones: me.add(i, x / len(bones), y / len(bones), z / len(bones))

    def wave(me, bones, high, time, late=.55, x=0.0):
        """A wave that runs along a row to its end and grows on the way."""
        for k, i in enumerate(bones): me.add(i, x=x / len(bones), y=high * (.4 + k / len(bones)) * np.sin(TAU * time - late * k) * 2.2 / max(len(bones), 3))

    def wing(me, first=0.0, second=0.0, last=0.0, back=0.0):
        """Lifts the wings: the first bone, the second, all others. `back` turns them to the tail."""
        for side, parts in wings.items():
            way = 1 if side == "l" else -1
            for k, bones in enumerate(parts):
                for i in bones: me.add(i, z=way * (first, second, last)[min(k, 2)], y=way * (back if k == 0 else 0))

    def solve(me):
        turned, at = {}, {}
        def follow(i):
            up = over.get(i); before = turned.get(up, np.eye(3)); turned[i] = before @ me.turns.get(i, np.eye(3)); at[i] = (at[up] + before @ (place[i] - place[up])) if up in at else place[i] + me.moved
        for i in order: follow(i)
        for leg, line in legs.items():
            foot = line[-1]; bend = line[:-1]
            if leg in me.free: way = me.paws[leg] - at[line[0]]; me.paws[leg] = at[line[0]] + way * min(1, .93 * long_leg[leg] / np.linalg.norm(way))
            goal = me.paws[leg]; cost = np.array([(1.0, .35, .35)] * len(bend)); cost[0] = (.8, .3, .3)
            for step in range(40):
                miss = goal - at[foot]; far = np.linalg.norm(miss); miss = miss * min(1, .25 * tall / max(far, 1e-9))
                push = np.concatenate([np.cross(np.eye(3), at[foot] - at[i]) for i in bend]).T; home_way = np.concatenate([-.25 * turned.get(over.get(i), np.eye(3)) @ vector(me.turns.get(i, np.eye(3))) for i in bend]); soft = cost.ravel()
                back = (push * soft) @ push.T + np.eye(3) * (.02 * tall) ** 2; answer = soft * (push.T @ np.linalg.solve(back, miss - push @ home_way)) + home_way
                answer = np.clip(answer, -.5, .5)
                for k, i in enumerate(bend):
                    before = turned.get(over.get(i), np.eye(3)); me.turns[i] = before.T @ turn(answer[3 * k:3 * k + 3]) @ before @ me.turns.get(i, np.eye(3))
                for i in line: follow(i)
                if far < tall * 1e-3 and step > 8: break
            me.turns[foot] = turned[over[foot]].T @ turn((me.lean[leg], 0, 0))
            for i in line[-1:]: follow(i)
        me.at, me.turned = at, turned; return me


def ease(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)


def keys(t, *marks):
    """A value at time t between marks (time, value), slow at each mark."""
    if t <= marks[0][0]: return marks[0][1]
    for (a, x), (b, y) in zip(marks, marks[1:]):
        if t <= b: return x + (y - x) * ease((t - a) / (b - a))
    return marks[-1][1]


def breathe(p, u, calm=1.0):
    p.moved[1] -= tall * (.02 - .008 * np.sin(TAU * 2 * u)); p.share(trunk, x=-.02 * calm * np.sin(TAU * 2 * u)); p.share(neck, x=.05 * calm * np.sin(TAU * 2 * u - .5)); p.wave(tail, .10 * calm * lively, u); p.wing(.05 * calm * np.sin(TAU * 2 * u - .4), .03 * calm * np.sin(TAU * 2 * u - .9))


def idle(p, u):
    breathe(p, u); p.share(neck, y=.22 * np.sin(TAU * u) * lively)
    if head is not None: p.add(head, y=.14 * np.sin(TAU * u - .5) * lively, z=.05 * np.sin(TAU * u + 1))


SHORT = 1.0


def calmer(p, t, seconds):
    """Less movement of the body over legs that stand, and the knees bend a little for it."""
    p.moved = p.moved * SHORT - (0, .07 * tall * (1 - SHORT) * keys(t, (0, 0), (.15, 1), (seconds - .25, 1), (seconds, 0)), 0)
    for i in [hips] + trunk: p.turns[i] = turn(vector(p.turns.get(i, np.eye(3))) * SHORT)


def goes(p, u, begins, stands, stride, high):
    """Each paw stands for a part of the round and goes back with the ground, then it swings ahead."""
    stride *= SHORT; high *= SHORT; p.moved[1] -= tall * .10 * (1 - SHORT)
    for leg in LEGS:
        t = (u - begins[leg]) % 1; p.paws[leg] = home[leg].copy()
        if t < stands: p.paws[leg][2] += stride * (.5 - t / stands); p.lean[leg] = .45 * ease((t / stands - .8) / .2)
        else:
            s = (t - stands) / (1 - stands); p.paws[leg][2] += stride * (ease(s) - .5); p.paws[leg][1] += high * np.sin(np.pi * s ** .8); p.lean[leg] = keys(s, (0, .45), (.35, .75), (.85, -.12), (1, 0))


def walk(p, u):
    goes(p, u, {"hind.l": 0, "front.l": .25, "hind.r": .5, "front.r": .75}, .66, .62 * tall, .17 * tall); a, b = np.sin(TAU * u), np.sin(TAU * 2 * u + .6); far = lively
    p.moved += (0.012 * tall * a * far, tall * (-.05 + .014 * b), 0); p.add(hips, y=.05 * np.cos(TAU * u) * far, z=.035 * a * far); p.share(trunk, y=-.10 * np.cos(TAU * u) * far, z=-.05 * a * far)
    p.share(neck, x=.05 * b, y=.06 * np.cos(TAU * u) * far); p.wave(tail, .17 * far, u); p.wing(.035 * b, .03 * np.sin(TAU * 2 * u))
    if head is not None: p.add(head, x=-.04 * b)


def run(p, u):
    goes(p, u, {"hind.l": 0, "hind.r": .1, "front.l": .48, "front.r": .58}, .38, 1.05 * tall, .26 * tall); a = np.sin(TAU * (u - .08)); far = lively
    p.moved += (0, tall * (-.07 + .06 * np.sin(TAU * (u - .30))), 0); p.add(hips, x=.10 * a * far); p.share(trunk, x=-.20 * a * far); p.share(neck, x=.22 + .12 * a * far)
    p.wave(tail, .05 * far, u); p.share(tail, x=.18 * np.sin(TAU * u - 1.2) * far); p.wing(-.12 + .10 * np.sin(TAU * u - .6), .06 * np.sin(TAU * u - 1.1), 0, .25)
    if head is not None: p.add(head, x=-.18 - .08 * a * far)


def bite(p, t):
    breathe(p, 0, .5); p.moved += (0, tall * keys(t, (0, 0), (.45, -.13), (.60, -.05), (.78, -.08), (1.5, 0)), tall * keys(t, (0, 0), (.45, -.24), (.60, .30), (.78, .32), (1.5, 0)))
    p.add(hips, x=keys(t, (0, 0), (.45, -.05), (.60, .07), (.78, .07), (1.5, 0))); bend = keys(t, (0, 0), (.45, -.45), (.60, .80), (.78, .85), (1.5, 0)); shake = .16 * np.sin(TAU * 7 * (t - .62)) * keys(t, (.60, 0), (.66, 1), (.80, 1), (1.05, 0))
    p.share(neck, x=bend, y=shake * lively); p.share(tail, x=keys(t, (0, 0), (.45, .15), (.62, -.25), (1.5, 0))); p.wing(keys(t, (0, 0), (.45, .20), (.62, -.12), (1.5, 0)), keys(t, (0, 0), (.5, .10), (.68, -.08), (1.5, 0)))
    if head is not None: p.add(head, x=keys(t, (0, 0), (.45, .35), (.60, -.45), (.78, -.30), (1.5, 0)))


def claw(p, t):
    breathe(p, 0, .5); up = keys(t, (0, 0), (.50, 1), (.68, .1), (1.0, 0), (1.7, 0)); p.moved += (tall * keys(t, (0, 0), (.4, .10), (.70, .02), (1.7, 0)), tall * keys(t, (0, 0), (.50, .02), (.70, -.14), (1.0, -.10), (1.7, 0)), tall * keys(t, (0, 0), (.50, -.12), (.70, .16), (1.0, .14), (1.7, 0)))
    p.add(hips, x=-.20 * up * lively, z=.06 * up); p.share(trunk, x=-.14 * up * lively, y=keys(t, (0, 0), (.50, -.14), (.70, .12), (1.7, 0))); p.share(neck, x=keys(t, (0, 0), (.50, .10), (.70, .38), (1.0, .32), (1.7, 0)), y=keys(t, (0, 0), (.50, -.10), (.70, .05), (1.7, 0)))
    p.wing(keys(t, (0, 0), (.50, .32), (.72, -.18), (1.7, 0)), keys(t, (0, 0), (.55, .16), (.80, -.10), (1.7, 0))); p.share(tail, x=keys(t, (0, 0), (.50, -.12), (.72, .10), (1.7, 0)), y=keys(t, (0, 0), (.5, .3), (.75, -.25), (1.7, 0)))
    p.free = {"front.r"}; p.paws["front.r"] += np.array((-.05 * tall * up, tall * keys(t, (0, 0), (.48, .85), (.68, 0), (1.10, 0), (1.35, .14), (1.6, 0)), tall * keys(t, (0, 0), (.48, .45), (.68, .42), (1.10, .42), (1.6, 0)))); p.lean["front.r"] = keys(t, (0, 0), (.30, .7), (.50, -.45), (.68, 0), (1.10, 0), (1.3, .5), (1.6, 0))
    if head is not None: p.add(head, x=keys(t, (0, 0), (.50, .10), (.70, -.22), (1.7, 0)))


def roar(p, t):
    breathe(p, 0, .5); on = keys(t, (0, 0), (.55, 0), (.95, 1), (2.0, 1), (2.8, 0)); low = keys(t, (0, 0), (.50, 1), (.95, 0)); shake = on * np.sin(TAU * 9 * t)
    p.moved += (0, tall * (-.10 * low - .03 * on), tall * (-.08 * low + .10 * on)); p.add(hips, x=.05 * low - .07 * on); p.share(trunk, x=.05 * low - .10 * on); p.share(neck, x=.35 * low + .12 * on, y=.05 * shake); p.share(tail, x=.12 * low + .28 * on, y=.05 * shake)
    p.wing(-.25 * low + .22 * on + .025 * shake, -.10 * low + .10 * on, .05 * on)
    if head is not None: p.add(head, x=.20 * low - .48 * on, z=.04 * shake)


def hit(p, t):
    breathe(p, 0, .5); on = keys(t, (0, 0), (.10, 1), (.22, .85), (.8, 0)); after = keys(t, (0, 0), (.16, 0), (.30, 1), (.8, 0))
    p.moved += (-.06 * tall * on, -.10 * tall * on, -.16 * tall * on); p.add(hips, x=-.05 * on, z=-.05 * on); p.share(trunk, y=-.12 * on, z=-.05 * on); p.share(neck, x=-.30 * on + .10 * after, y=-.42 * on); p.share(tail, y=.35 * on - .1 * after); p.wing(-.18 * on, -.14 * after)
    if head is not None: p.add(head, x=.15 * on, y=-.20 * on, z=.18 * on)


def lay(p, line, part, most):
    """Lets a row of bones fall to the ground: each bone turns until the next one lies on it, but by no more than `most`."""
    at, turned = p.at[line[0]].copy(), p.turned[over[line[0]]]
    for i, after in zip(line, line[1:]):
        own_turn = p.turns.get(i, np.eye(3)); way = place[after] - place[i]; x, y, z = own_turn @ way; angles = np.linspace(-most, most, 801)
        high = at[1] + turned[1] @ np.array([np.full(801, x), np.cos(angles) * y - np.sin(angles) * z, np.sin(angles) * y + np.cos(angles) * z])
        best = angles[np.argmin(np.abs(high - ground - thick[after] * 1.05) + .02 * tall * np.abs(angles))]
        p.turns[i] = turn((best * part, 0, 0)) @ own_turn; turned = turned @ turn((best, 0, 0)) @ own_turn; at = at + turned @ way


def folded(p, t, far):
    p.wing(-.75 * far * ease((t - .5) / 1.2), -.25 * far * ease((t - .7) / 1.2), -.10 * far * ease((t - .9) / 1.2), .35 * ease((t - .6) / 1.2))


def drop(p, t):
    """How far the wings may fall before they go into the ground."""
    for far in np.linspace(1, .3, 15):
        look = Pose(); look.turns = dict(p.turns); look.moved = p.moved; look.paws = p.paws; folded(look, t, far); look.solve()
        if min((look.at[i][1] for parts in wings.values() for bones in parts for i in bones), default=np.inf) > ground + .16 * tall: break
    return far


def die(p, t):
    breathe(p, 0, .5); fore = keys(t, (0, 0), (.25, -.05), (.95, 1), (1.10, .96), (1.25, 1)); hind = keys(t, (0, 0), (.45, .05), (1.30, 1), (1.42, .97), (1.55, 1)); both = (fore + hind) / 2; down = belly * .97
    p.moved += (0, -down * hind, tall * .10 * both); p.add(hips, x=np.arcsin(np.clip(down * (fore - hind) / wide, -.6, .6)), z=.10 * both)
    for leg in LEGS:
        way = 1 if leg[-1] == "l" else -1; part = fore if leg.startswith("front") else hind; p.paws[leg] += np.array([way * .30, 0, .42 if leg.startswith("front") else .12]) * tall * ease(part) * SHORT
    folded(p, t, drop(p, t) if wings else 1); p.solve()
    if head is not None and neck: lay(p, neck + [head], keys(t, (0, 0), (.35, -.12), (1.45, 1), (1.58, .95), (1.7, 1)), .55); p.add(head, y=.35 * ease((t - .9) / .7), z=.25 * ease((t - 1.0) / .7))
    if len(tail) > 1: lay(p, tail, ease((t - .3) / 1.1), .5)


def fly(p, u):
    beat = np.cos(TAU * (u + .06 * np.sin(TAU * u))); late = lambda by: np.cos(TAU * (u - by)); p.moved[1] += -.10 * tall * late(.10); p.add(hips, x=.10 + .04 * late(.2)); p.share(trunk, x=-.05 * late(.2)); p.share(neck, x=.28 - .08 * late(.25)); p.share(tail, x=.10 + .16 * late(.35)); p.wave(tail, .04, u)
    for side, parts in wings.items():
        way = 1 if side == "l" else -1; end = max((place[i] for bones in parts for i in bones), key=lambda q: abs(q[0])); root = place[parts[0][0]]; rises = np.arctan2(end[1] - root[1], abs(end[0] - root[0]))
        for k, bones in enumerate(parts):
            for i in bones: p.add(i, z=way * ((.12 + .72 * beat - rises) if k == 0 else (.05 + .34 * late(.14)) if k == 1 else .13 * late(.22) / (len(parts) - 2) * 2.0))
    p.free = set(LEGS)
    for leg in LEGS:
        front = leg.startswith("front"); p.paws[leg] = home[leg] + np.array([0, .34 if front else .30, -.22 if front else -.62]) * tall + (0, .05 * tall * late(.3) - .10 * tall * late(.10), 0); p.lean[leg] = .9 if front else 1.25
    if head is not None: p.add(head, x=-.26 + .06 * late(.3))


ACTS = {"Idle": (idle, 5.0, True), "Walk": (walk, 1.6, True), "Run": (run, .72, True), "Bite": (bite, 1.5, False), "Claw": (claw, 1.7, False), "Roar": (roar, 2.8, False), "Hit": (hit, .8, False), "Die": (die, 2.6, False), "Fly": (fly, 1.05, True)}
if not trunk: ACTS.pop("Run"); ACTS.pop("Claw")
if len(wings) < 2: ACTS.pop("Fly")
wanted = [n for n in args.only.split(",") if n] or list(ACTS)


def store(values, kind):
    while len(blob) % 4: blob.append(0)
    values = np.asarray(values, "<f4"); gltf["bufferViews"].append(dict(buffer=0, byteOffset=len(blob), byteLength=values.nbytes)); blob.extend(values.tobytes())
    gltf["accessors"].append(dict(bufferView=len(gltf["bufferViews"]) - 1, componentType=5126, count=len(values), type=kind, **(dict(min=[float(values.min())], max=[float(values.max())]) if kind == "SCALAR" else {}))); return len(gltf["accessors"]) - 1


gltf["animations"] = [a for a in gltf.get("animations", []) if a.get("name") not in ACTS]
for name in wanted:
    act, seconds, rounds = ACTS[name]; count = max(int(round(seconds * args.pace * FPS)), 8)
    # Short legs take shorter steps: as long as a paw does not come to its place, the way of the paws gets less.
    for SHORT in (1, .85, .7, .55, .4, .28):
        poses = []
        for f in range(count + 1):
            p = Pose(); act(p, (f % count) / count if rounds else f / count * seconds)
            if not rounds and act is not die: calmer(p, f / count * seconds, seconds)
            poses.append(p.solve())
        slip = max(np.linalg.norm(p.at[line[-1]] - p.paws[leg]) for p in poses for leg, line in legs.items())
        if slip < tall * .02: break
    turns, moves = {i: [] for i in order}, []
    for p in poses:
        for i in order: turns[i].append(quaternion(own[i] @ rest[i].T @ p.turns.get(i, np.eye(3)) @ rest[i]))
        up = over.get(hips); moves.append(np.array(nodes[hips].get("translation", [0, 0, 0])) + (rest[up].T if up is not None else np.eye(3)) @ p.moved)
    times = store(np.arange(count + 1) / FPS, "SCALAR"); samplers, channels = [], []
    for i in order:
        q = np.array(turns[i])
        for f in range(1, len(q)):
            if q[f] @ q[f - 1] < 0: q[f] *= -1
        if np.abs(q - q[0]).max() < 1e-5 and np.abs(q[0] - quaternion(own[i])).max() < 1e-5: continue
        samplers.append(dict(input=times, output=store(q, "VEC4"), interpolation="LINEAR")); channels.append(dict(sampler=len(samplers) - 1, target=dict(node=i, path="rotation")))
    samplers.append(dict(input=times, output=store(moves, "VEC3"), interpolation="LINEAR")); channels.append(dict(sampler=len(samplers) - 1, target=dict(node=hips, path="translation")))
    gltf["animations"].append(dict(name=name, samplers=samplers, channels=channels)); print(f"{name}: {count / FPS:.1f} s, {'round' if rounds else 'once'}, steps of {SHORT:.0%}, a paw misses its place by {slip / tall:.1%} of a leg at most")

while len(blob) % 4: blob.append(0)
gltf["buffers"][0]["byteLength"] = len(blob); text = json.dumps(gltf, separators=(",", ":")).encode(); text += b" " * (-len(text) % 4)
open(args.out, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob); print("ACTS", args.out)
