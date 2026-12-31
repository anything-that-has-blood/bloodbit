"""bake.py FOLDER OUT.glb [SIDE] [ROUGH]: 3d/painted.glb with the small forms of 3d/fine.glb as a normal map, with its dark corners, and with the colours as strong as the drawing has them. It runs on the processor."""
import os, sys, time, numpy as np, trimesh, open3d as o3d; from PIL import Image; from scipy import ndimage
work = sys.argv[1]; S = int((sys.argv[3:] or [4096])[0]); rough = float((sys.argv[4:] or [.8])[0]); began = time.time(); norm = lambda x: x / np.maximum(np.linalg.norm(x, axis=-1, keepdims=True), 1e-12); T = o3d.core.Tensor; RAYS = 32; GRID = 33; LIGHT = np.array([.299, .587, .114], np.float32)
say = lambda what: print(f"{time.time() - began:.0f} s {what}", flush=True)


def scene_of(v, f):
    s = o3d.t.geometry.RaycastingScene(nthreads=8); s.add_triangles(T(v.astype(np.float32)), T(f.astype(np.uint32))); return s


def smooth(v, f):
    cross = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); return norm(np.stack([sum(np.bincount(f[:, k], cross[:, a], len(v)) for k in range(3)) for a in range(3)], 1)).astype(np.float32)


def filled(image, on):
    return image[tuple(ndimage.distance_transform_edt(~on, return_distances=False, return_indices=True))]


def hues(view, front, soft=6, wide=.07):
    """The painter makes colours stronger than the drawing has them. For each colour: how far to go back, as a cube of numbers. And the power that makes dark colours as light as in the drawing: that has some shade, so colours without shade are never darker."""
    a = Image.open(view).convert("RGB"); f = Image.open(front).convert("RGBA").resize(a.size, Image.LANCZOS); A, F = np.asarray(a, np.float32) / 255, np.asarray(f, np.float32) / 255; on = ndimage.binary_erosion(F[..., 3] > .98, iterations=6).astype(np.float32); share = ndimage.gaussian_filter(on, soft); good = (share > .7)[::3, ::3]
    blur = lambda c: np.stack([ndimage.gaussian_filter(c[..., k] * on, soft) / np.maximum(share, 1e-3) for k in range(3)], -1)[::3, ::3][good]
    mine, true = blur(A), blur(F[..., :3]); off = true * (mine @ LIGHT / np.maximum(true @ LIGHT, .02))[:, None] - mine; ratio = (true @ LIGHT + .03) / (mine @ LIGHT + .03); fits = (np.abs(off).max(1) < .25) & (ratio > .55) & (ratio < 1.4); power = float(np.clip(np.median(np.log((true @ LIGHT).clip(.02, .98)) / np.log((mine @ LIGHT).clip(.02, .98))), .65, 1)); mine, off = mine[fits], off[fits]
    at = (mine * (GRID - 1) + .5).astype(int).clip(0, GRID - 1); cube = np.zeros((GRID, GRID, GRID, 4), np.float32); np.add.at(cube, tuple(at.T), np.c_[off, np.ones(len(off))]); cube = ndimage.gaussian_filter(cube, (wide * (GRID - 1),) * 3 + (0,), mode="constant"); return cube[..., :3] / (cube[..., 3:] + len(off) * 2e-6), power


def hued(c, cube, power):
    flat = c.reshape(-1, 3).T * (GRID - 1); new = c + np.stack([ndimage.map_coordinates(cube[..., k], flat, order=1, mode="nearest") for k in range(3)], -1).reshape(c.shape); new = np.clip(new, 0, 1); return np.clip(new * ((c @ LIGHT) ** power / np.maximum(new @ LIGHT, 1e-3))[..., None], 0, 1)


low, high = (trimesh.load(f"{work}/3d/{form}.glb", process=False, force="mesh") for form in ("painted", "fine"))
v, f, uv = np.asarray(low.vertices, np.float32), np.asarray(low.faces), np.asarray(low.visual.uv, np.float32); hv, hf = np.asarray(high.vertices, np.float32), np.asarray(high.faces); size = np.linalg.norm(np.ptp(v, axis=0)); reach = .01 * size
_, one = np.unique(np.round(v / size * 1e6).astype(np.int64), axis=0, return_inverse=True); one = one.reshape(-1); n = smooth(np.stack([np.bincount(one, v[:, a]) / np.bincount(one) for a in range(3)], 1), one[f])[one]; hn = smooth(hv, hf); say("loaded")
g = (np.arange(S) + .5) / S; X, Y = np.meshgrid(g, 1 - g); hit = scene_of(np.c_[uv, np.zeros(len(uv))], f).cast_rays(T(np.stack([X, Y, np.ones_like(X), 0 * X, 0 * X, -np.ones_like(X)], -1).astype(np.float32))); on = np.isfinite(hit["t_hit"].numpy()); tri = f[hit["primitive_ids"].numpy()[on]]; b = hit["primitive_uvs"].numpy()[on]; b = np.stack([1 - b.sum(1), b[:, 0], b[:, 1]], 1)[..., None].astype(np.float32); hit = None
p, nn = (v[tri] * b).sum(1), norm((n[tri] * b).sum(1)); e1, e2 = v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]; u1, u2 = uv[tri[:, 1]] - uv[tri[:, 0]], uv[tri[:, 2]] - uv[tri[:, 0]]; way = np.sign(u1[:, :1] * u2[:, 1:] - u2[:, :1] * u1[:, 1:]); tx = (e1 * u2[:, 1:] - e2 * u1[:, 1:]) * way; tx = norm(tx - nn * (tx * nn).sum(1, keepdims=True)); ty = np.cross(nn, tx) * way; e1 = e2 = u1 = u2 = None; say(f"{on.mean():.0%} of the picture is used")
scene = scene_of(hv, hf); found = scene.cast_rays(T(np.concatenate([p + nn * reach, -nn], 1).astype(np.float32))); far = found["t_hit"].numpy(); ids = found["primitive_ids"].numpy().astype(np.int64); q = found["primitive_uvs"].numpy(); good = (far < 2 * reach) & ((found["primitive_normals"].numpy() * nn).sum(1) > 0); found = None
near = scene.compute_closest_points(T(p[~good])); ids[~good] = near["primitive_ids"].numpy(); q[~good] = near["primitive_uvs"].numpy(); c = hf[ids]; shape = norm(hn[c[:, 0]] * (1 - q.sum(1, keepdims=True)) + hn[c[:, 1]] * q[:, :1] + hn[c[:, 2]] * q[:, 1:]); place = hv[c[:, 0]] * (1 - q.sum(1, keepdims=True)) + hv[c[:, 1]] * q[:, :1] + hv[c[:, 2]] * q[:, 1:]; say(f"{1 - good.mean():.1%} took the closest place")
bump = np.stack([(shape * tx).sum(1), (shape * ty).sum(1), np.maximum((shape * nn).sum(1), .05)], 1); image = np.zeros((S, S, 3), np.float32); image[on] = norm(bump); bumps = Image.fromarray(((filled(image, on) * .5 + .5) * 255 + .5).astype(np.uint8)); say("normal map")
half = np.zeros_like(on); half[::2, ::2] = True; use = half[on]; start = place[use] + shape[use] * size * 1e-3; rng = np.random.default_rng(1); open_ = np.zeros(len(start), np.float32)
for _ in range(RAYS): open_ += ~scene.test_occlusions(T(np.concatenate([start, norm(shape[use] * 1.001 + norm(rng.normal(size=start.shape)))], 1).astype(np.float32)), tnear=0, tfar=.1 * size).numpy()
small = on[::2, ::2]; dark = np.ones(small.shape, np.float32); dark[small] = open_ / RAYS; dark = ndimage.gaussian_filter(filled(dark, small), .7); orm = Image.fromarray((np.stack([dark, np.full_like(dark, rough), 0 * dark], -1) * 255).astype(np.uint8)); say("dark corners")
colour = np.asarray(low.visual.material.baseColorTexture.convert("RGB"), np.float32) / 255; colour = Image.fromarray((hued(colour, *hues(f"{work}/dense-view-0.png", f"{work}/front.png")) * 255 + .5).astype(np.uint8)); say("colours")
low.visual = trimesh.visual.TextureVisuals(uv=uv, material=trimesh.visual.material.PBRMaterial(baseColorTexture=colour, normalTexture=bumps, metallicRoughnessTexture=orm, occlusionTexture=orm, metallicFactor=1.0, roughnessFactor=1.0)); low.vertex_normals = n; low.export(sys.argv[2]); say(f"{len(f)} triangles in {sys.argv[2]}")
