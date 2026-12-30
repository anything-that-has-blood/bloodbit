"""legged.py OUT models.glb...: gives a leg to each foot that rig.py forgot, as OUT/name.bones.npz, and takes the old skeleton away, so that rig.py finds the weights for the new one.
A foot is a part of the mesh that begins at the ground. Its leg is what stands above it until it goes into the body."""
import os, sys, numpy as np, trimesh
for f in sys.argv[2:]:
    name = os.path.splitext(os.path.basename(f))[0]; old = f"{sys.argv[1]}/{name}.rig.npz"; found = np.load(old); joints, over = found["joints"].astype(float), found["parents"].astype(int)
    m = trimesh.Trimesh(found["vertices"], found["faces"], process=False); low, high = m.vertices[:, 1].min(), np.ptp(m.vertices[:, 1]); near = high * .1
    def parts(y):
        cut = m.section([0, 1, 0], [0, y, 0]); rings = [c for c in (cut.discrete if cut else []) if max(np.ptp(c[:, 0]), np.ptp(c[:, 2])) > high * .03]
        return [((c.min(0) + c.max(0)) / 2, max(np.ptp(c[:, 0]), np.ptp(c[:, 2]))) for c in rings]
    new = []
    for middle, wide in parts(low + high * .05):
        line = [middle]
        for y in np.arange(low + high * .07, low + high * .6, high * .02):
            best = min(parts(y), key=lambda p: np.linalg.norm(p[0] - line[-1]), default=None)
            if best is None or np.linalg.norm(best[0] - line[-1]) > near or best[1] > max(wide, high * .12) * 1.8: break
            line.append(best[0])
        line = np.array(line); long = line[-1][1] - line[0][1]
        if long < high * .12 or np.linalg.norm(joints[:, None] - line[None, :max(len(line) // 2, 2)], axis=2).min() < high * .06: continue
        at = lambda part: line[min(int(round(part * (len(line) - 1))), len(line) - 1)]; ahead = (line[-1] - at(.6)) / max(line[-1][1] - at(.6)[1], 1e-6); top = line[-1] + ahead * long * .3; top[0] = line[-1][0] * .8; new.append(np.array([top, at(.62), at(.2), line[0]]))
    if not new: print("LEGS each foot has bones"); continue
    count = np.bincount(over[over >= 0], minlength=len(joints)); trunk = [i for i in range(len(joints)) if abs(joints[i][0] - joints[0][0]) < high * .04 and joints[i][1] > low + high * .3]; forks = [i for i in trunk if count[i] > 2 and i] or trunk
    for leg in new:
        up = min(forks, key=lambda i: np.linalg.norm(joints[i] - leg[0])); before = len(joints); joints = np.vstack([joints, leg]); over = np.append(over, [up, before, before + 1, before + 2])
    order, wait = [], [i for i in range(len(joints)) if over[i] < 0]
    while wait: i = wait.pop(0); order.append(i); wait = [j for j in range(len(joints)) if over[j] == i and j != i] + wait
    given = found["given"]; joints = (joints - m.vertices.min(0)) * (np.ptp(given, axis=0).max() / np.ptp(m.vertices, axis=0).max()) + given.min(0)
    where = {i: k for k, i in enumerate(order)}; np.savez(f"{sys.argv[1]}/{name}.bones.npz", joints=joints[order], parents=np.array([where[over[i]] if over[i] >= 0 else -1 for i in order]), names=np.array([f"bone{k}" for k in range(len(order))])); os.remove(old)
    print(f"LEGS {len(new)} new, for feet without bones")
