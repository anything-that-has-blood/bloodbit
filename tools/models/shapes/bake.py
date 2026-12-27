"""bake.py OUT shapes.pt...: a textured GLB of each shape of solid.py. FACES and TEX set the size.
The colours are brought back to those of the picture, because TRELLIS.2 makes them stronger. What nobody can see from outside, such as the inner layers of thick hair and the inside of a mouth, goes away first: it costs memory and triangles."""
import os, sys, time
os.environ["PYTORCH_CUDA_ALLOC_CONF"] = "expandable_segments:True"
import numpy as np, torch, o_voxel, trimesh; from PIL import Image; from scipy import ndimage
GRID = 256


def outer(m):
    cells = ((m["vertices"] + .5) * GRID).long().clamp(0, GRID - 1) + 2; solid = torch.zeros((GRID + 4,) * 3, dtype=torch.bool); solid[tuple(cells.T)] = True
    rooms, _ = ndimage.label(~ndimage.binary_dilation(solid.numpy())); air = ndimage.binary_dilation(rooms == rooms[0, 0, 0], iterations=3)
    seen = torch.from_numpy(air)[tuple(cells.T)]; faces = m["faces"][seen[m["faces"].long()].all(1)]; used, named = torch.unique(faces.long(), return_inverse=True)
    return m | dict(vertices=m["vertices"][used], faces=named.reshape(-1, 3).to(m["faces"].dtype))


def calmed(c, strong, light):
    grey = (c @ np.array([.2126, .7152, .0722], np.float32))[:, None]; return np.clip(grey + (c - grey) * strong, 0, 1) ** light


def view(at, colour, side):
    """What one sees of the shape from the front (0), its left (1), the back (2) or its right (3)."""
    x, y, z = at.T; across, near = ((x, y), (y, -x), (-x, -y), (-y, x))[side]; across, up = across - across.min(), z.max() - z
    seen = np.zeros((up.max() + 1, across.max() + 1, 3), np.float32); order = np.argsort(-near); seen[up[order], across[order]] = colour[order]
    return seen


def alike(m, at, colour, cut):
    """For a picture from a corner: no dot has a partner there, so the dark and the light, the grey and the coloured shares of both have to agree."""
    steps = np.linspace(.03, .97, 48); grey = lambda c: c @ np.array([.2126, .7152, .0722], np.float32); shares = lambda c: np.concatenate([np.quantile(grey(c), steps), np.quantile(c.max(1) - c.min(1), steps)])
    mine = np.concatenate([seen[seen.max(-1) > 0] for seen in (view(at, colour, side) for side in range(4))]); true = np.asarray(cut, np.float32).reshape(-1, 4) / 255; true = shares(true[true[:, 3] > .98][:, :3]); mine = mine[::max(1, len(mine) // 40000)]
    off = lambda strong, light: float(np.abs(shares(calmed(mine, strong, light)) - true).mean()); strong, light = min(((s, g) for s in np.arange(.3, 1.21, .05) for g in np.arange(.5, 1.51, .05)), key=lambda one: off(*one))
    m["attr_volume"] = m["attr_volume"].float(); m["attr_volume"][:, :3] = torch.from_numpy(calmed(colour, strong, light)); return strong, light, off(1, 1), off(strong, light), 0


def matched(m, picture):
    """The model beside the picture tells how strong and how light its colours have to be; white and black stay as they are. The picture shows the side of the model whose outline is most like it."""
    at, colour = m["coords"].numpy(), m["attr_volume"][:, :3].float().numpy().clip(0, 1); ys, xs = np.where(picture[..., 3] > 204); cut = Image.fromarray(picture[ys.min():ys.max() + 1, xs.min():xs.max() + 1]); best = 0
    for side in range(4):
        seen = view(at, colour, side); like = np.asarray(cut.resize(seen.shape[1::-1]), np.float32) / 255; mine, true = seen.max(-1) > 0, like[..., 3] > .5; same = (mine & true).sum() / (mine | true).sum() * min(1, (seen.shape[1] / seen.shape[0]) / (cut.width / cut.height), (cut.width / cut.height) / (seen.shape[1] / seen.shape[0]))
        if same > best + (.05 if side else 0): best, front, p, chosen = same, seen, like, side
    print(f"the picture shows side {chosen}, {best:.0%} alike")
    if best < .85: return alike(m, at, colour, cut)
    flat = lambda im: np.abs(ndimage.gaussian_filter(im, (3, 3, 0)) - im).max(-1) < 0.05; use = ndimage.binary_erosion((p[..., 3] > .98) & (front.max(-1) > 0), iterations=4) & flat(front) & flat(p[..., :3])
    mine, true = front[use], p[use][:, :3]; _, kind, many = np.unique((mine * 7.99).astype(int) @ [64, 8, 1], return_inverse=True, return_counts=True); rare = (1 / np.maximum(many, 40))[kind]; rare /= rare.sum()
    off = lambda strong, light: float((np.abs(calmed(mine, strong, light) - true).mean(1) * rare).sum()); strong, light = min(((s, g) for s in np.arange(.3, 1.21, .05) for g in np.arange(.5, 1.51, .05)), key=lambda one: off(*one))
    m["attr_volume"] = m["attr_volume"].float(); m["attr_volume"][:, :3] = torch.from_numpy(calmed(colour, strong, light)); return strong, light, off(1, 1), off(strong, light), chosen


failed = False
for f in sys.argv[2:]:
    out = os.path.join(sys.argv[1], os.path.splitext(os.path.basename(f))[0] + ".glb"); t = time.time()
    if os.path.exists(out): continue
    try:
        m = torch.load(f, weights_only=False); many = len(m["faces"]); picture = m.pop("picture", None); off = matched(m, picture) if picture is not None else (1, 1, 0, 0, 0); m = outer(m); left = len(m["faces"])
        m = {k: v.cuda() if torch.is_tensor(v) and v.dim() > 1 else v for k, v in m.items()}; m["attr_volume"] = m["attr_volume"].float()
        glb = o_voxel.postprocess.to_glb(**m, aabb=[[-.5] * 3, [.5] * 3], decimation_target=int(os.environ.get("FACES", 100000)), texture_size=int(os.environ.get("TEX", 2048)), remesh=True, remesh_band=1, remesh_project=0, verbose=False)
        glb.apply_transform(trimesh.transformations.rotation_matrix(-np.pi / 2 * off[4], [0, 1, 0]))  # the side of the picture becomes the front
        glb.export(out); print("BAKED", out, f"{left} of {many} triangles seen from outside, colours {off[0]:.2f} as strong and to the power of {off[1]:.2f} (off by {off[2]:.3f}, then {off[3]:.3f}), {time.time() - t:.0f} s, most {torch.cuda.max_memory_allocated() / 1e9:.1f} GB", flush=True)
    except torch.OutOfMemoryError as e: failed = True; print("FAIL", f, str(e)[:120], flush=True)
    m = glb = None; torch.cuda.empty_cache()
sys.exit(failed)
