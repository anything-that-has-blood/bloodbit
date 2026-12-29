"""see.py MODEL.glb OUT.jpg [clay] [yaws] [pitch] [zoom x,y,size]: a row of pictures by rays on the processor, with colours, normal map, sun, sky and soft corners. yaw 0 looks at the front (+z)."""
import sys, numpy as np, trimesh, open3d as o3d; from PIL import Image; from scipy import ndimage
if len(sys.argv) < 3: sys.exit(__doc__)
a = [x for x in sys.argv[1:] if x != "clay"]; clay = "clay" in sys.argv; yaws = [float(x) for x in (a[2] if len(a) > 2 else "35,125,215,305").split(",")]; pitch = np.radians(float(a[3]) if len(a) > 3 else 12); zoom = [float(x) for x in a[4].split(",")] if len(a) > 4 else [0, 0, 1]
S = 720; K = 2; N = S * K; loaded = trimesh.load(a[0], process=False); m = loaded.to_geometry() if hasattr(loaded, "to_geometry") else loaded
v = np.asarray(m.vertices, np.float32); f = np.asarray(m.faces, np.uint32); mid = (v.max(0) + v.min(0)) / 2; size = np.linalg.norm(v.max(0) - v.min(0)); v = (v - mid) / size; flat = len(f) > 2000000; n = None if flat else np.asarray(m.vertex_normals, np.float32)
scene = o3d.t.geometry.RaycastingScene(nthreads=6); scene.add_triangles(o3d.core.Tensor(v), o3d.core.Tensor(f))
mat = getattr(m.visual, "material", None); uv = getattr(m.visual, "uv", None); pic = lambda k: np.asarray(getattr(mat, k).convert("RGB"), np.float32) / 255 if mat is not None and getattr(mat, k, None) is not None else None
base, bump, orm = (pic("baseColorTexture"), pic("normalTexture"), pic("metallicRoughnessTexture")) if uv is not None else (None,) * 3
if clay: base = None
norm = lambda x: x / np.maximum(np.linalg.norm(x, axis=-1, keepdims=True), 1e-9)


def at(im, q):
    h, w = im.shape[:2]; x = (q[:, 0] % 1) * w - .5; y = ((1 - q[:, 1]) % 1) * h - .5; return np.stack([ndimage.map_coordinates(im[..., c], [y, x], order=1, mode="wrap") for c in range(3)], -1)


rng = np.random.default_rng(1); row = []
for yaw in yaws:
    r = np.radians(yaw); d = np.array([np.sin(r) * np.cos(pitch), np.sin(pitch), np.cos(r) * np.cos(pitch)]); right = norm(np.cross([0, 1, 0], d)); up = np.cross(d, right); eye = d * 2.2; w = .37 * zoom[2]
    g = (np.arange(N) + .5) / N - .5; X, Y = np.meshgrid(g, -g); way = norm(-d + ((X * w + zoom[0] * .37)[..., None] * right + (Y * w + zoom[1] * .37)[..., None] * up) * 1.0)
    rays = np.concatenate([np.broadcast_to(eye, way.shape), way], -1).astype(np.float32).reshape(-1, 6); hit = scene.cast_rays(o3d.core.Tensor(rays)); t = hit["t_hit"].numpy(); on = np.isfinite(t); tri = hit["primitive_ids"].numpy()[on]; b = hit["primitive_uvs"].numpy()[on]; b = np.stack([1 - b.sum(1), b[:, 0], b[:, 1]], 1)
    p = rays[on, :3] + rays[on, 3:] * t[on, None]; c = f[tri]; side = norm(np.cross(v[c[:, 1]] - v[c[:, 0]], v[c[:, 2]] - v[c[:, 0]])); nn = side if flat else norm((n[c] * b[..., None]).sum(1)); colour = np.full((on.sum(), 3), .30, np.float32)
    if uv is not None:
        q = (uv[c] * b[..., None]).sum(1)
        if base is not None: colour = at(base, q) ** 2.2
        if bump is not None:
            e1, e2 = v[c[:, 1]] - v[c[:, 0]], v[c[:, 2]] - v[c[:, 0]]; u1, u2 = uv[c[:, 1]] - uv[c[:, 0]], uv[c[:, 2]] - uv[c[:, 0]]; det = u1[:, :1] * u2[:, 1:] - u2[:, :1] * u1[:, 1:]; det = np.where(np.abs(det) < 1e-14, 1e-14, det); tx = (e1 * u2[:, 1:] - e2 * u1[:, 1:]) / det; tx = norm(tx - nn * (tx * nn).sum(1, keepdims=True)); ty = np.cross(nn, tx) * np.sign(det); z = at(bump, q) * 2 - 1; nn = norm(tx * z[:, :1] + ty * z[:, 1:2] + nn * z[:, 2:])
    sun = norm(d + right * -.75 + up * .75); lift = p + side * 2e-3; dark = scene.test_occlusions(o3d.core.Tensor(np.concatenate([lift, np.broadcast_to(sun, p.shape)], 1).astype(np.float32))).numpy(); lit = np.maximum((nn * sun).sum(1), 0) * ~dark
    open_ = np.zeros(len(p), np.float32); many = 6
    for _ in range(many): j = norm(side + norm(rng.normal(size=p.shape))); open_ += ~scene.test_occlusions(o3d.core.Tensor(np.concatenate([lift, j], 1).astype(np.float32)), tnear=0, tfar=.12).numpy()
    im = np.zeros((N * N, 3), np.float32); half = norm(sun + d); shine = (.05 if clay or base is None else .09) * np.maximum((nn * half).sum(1), 0) ** 30 * ~dark; sky = .55 + .25 * nn[:, 1]; im[on] = colour * (lit * 1.05 + sky * open_ / many * .75)[:, None] + shine[:, None]; im[~on] = .42
    row.append(im.reshape(S, K, S, K, 3).mean((1, 3)))
Image.fromarray((np.clip(np.concatenate(row, 1), 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(a[1], quality=93); print("SEEN", a[1], len(f), "faces")
