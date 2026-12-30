"""fit.py MODELS.json OUT: the camera of each drawing, found by the outline of cut.png and 3d/dense.glb, as OUT/cameras.json. MODELS.json is the one of shrink.mjs."""
import json, sys, numpy as np, trimesh
from PIL import Image
from scipy import ndimage, optimize

out = {}
for name, m in json.load(open(sys.argv[1])).items():
    v = np.asarray(trimesh.load(m["dir"] + "/3d/dense.glb", force="mesh", process=False).vertices, np.float64)
    cut = Image.open(m["dir"] + "/cut.png").convert("RGBA"); W, H = cut.size
    yaw0, pitch0, _ = map(float, open(m["dir"] + "/angle").read().split())
    mid = (v.max(0) + v.min(0)) / 2; R = np.linalg.norm(v - mid, axis=1).max()

    def project(q):
        a, b = np.radians(q[0]), np.radians(q[1]); d = np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)])
        right = np.array([np.cos(a), 0, -np.sin(a)]); up = np.cross(d, right); far = np.exp(q[2]) * R
        p = v - mid - right * q[3] * R - up * q[4] * R; z = far - p @ d; f = np.exp(q[5]) * far / R
        return p @ right / z * f, p @ up / z * f

    def judge(h):
        w = round(W * h / H); true = np.asarray(cut.getchannel("A").resize((w, h), Image.BOX)) > 128
        def cost(q):
            x, y = project(q); i = np.round(x * h / 2 + w / 2 - .5).astype(int); j = np.round(h / 2 - y * h / 2 - .5).astype(int); ok = (i >= 0) & (i < w) & (j >= 0) & (j < h)
            mine = np.zeros((h, w), bool); mine[j[ok], i[ok]] = True; mine = ndimage.binary_closing(np.pad(mine, 2), iterations=1)[2:-2, 2:-2] | mine
            return 1 - (mine & true).sum() / max((mine | true).sum(), 1) + (~ok).mean()
        return cost

    a = np.asarray(cut.getchannel("A")) > 128; ys, xs = np.where(a); x, y = project([yaw0, pitch0, np.log(2.6), 0, 0, 0])
    s = np.log((np.ptp(ys) / H * 2) / np.ptp(y)); cx = ((xs.max() + xs.min()) / 2 - W / 2) / H * 2; cy = (H / 2 - (ys.max() + ys.min()) / 2) / H * 2; k = np.exp(s)
    q = np.array([yaw0, pitch0, np.log(2.6), (x.max() + x.min()) / 2 - cx / k, (y.max() + y.min()) / 2 - cy / k, s]); step = np.array([3, 3, .25, .03, .03, .04])
    for h in (160, 320, 640):
        for _ in range(3):
            simplex = np.vstack([q, q + np.diag(step)]); q = optimize.minimize(judge(h), q, method="Nelder-Mead", options=dict(initial_simplex=simplex, maxfev=260, xatol=1e-4, fatol=1e-6)).x
        step = step / 3
    far = np.exp(q[2]) * R; fov = 2 * np.degrees(np.arctan(1 / (np.exp(q[5]) * far / R)))
    a, b = np.radians(q[0]), np.radians(q[1]); d = np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)]); right = np.array([np.cos(a), 0, -np.sin(a)]); up = np.cross(d, right)
    target = mid + right * q[3] * R + up * q[4] * R
    border = np.concatenate([np.asarray(Image.open(m["drawing"]).convert("RGB"))[:40].reshape(-1, 3)]); back = np.median(border, 0).astype(int).tolist()
    out[name] = dict(width=W, height=H, eye=(target + d * far).round(5).tolist(), target=target.round(5).tolist(), fov=round(fov, 3), middle=mid.round(5).tolist(), back=back)
    print(name, "alike", round(1 - judge(640)(q), 4), "yaw", q[0].round(2), "pitch", q[1].round(2), "far", np.exp(q[2]).round(2), "fov", round(fov, 1), back, flush=True)
json.dump(out, open(sys.argv[2] + "/cameras.json", "w"), indent=1)
