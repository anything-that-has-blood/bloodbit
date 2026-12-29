"""paint.py FOLDER coarse|fine [SIDE] [SEED]: six views with the colours of cut.png by GameAsset-Tex-4B. `coarse` paints 3d/coarse.glb and keeps the views on white as left-coat.png and so on. `fine` looks at 3d/dense.glb and lets the views agree and puts the colours on 3d/light.glb, as 3d/painted.glb with a picture of SIDE dots."""
import os, sys; import numpy as np, open3d as o3d, trimesh; from PIL import Image; from scipy import ndimage; from server import Comfy, Graph; T = o3d.core.Tensor
work, fine = sys.argv[1], sys.argv[2] == "fine"; side = int((sys.argv[3:] or [4096])[0]); seed = int((sys.argv[4:] or [42])[0]); form, SEEN = ("dense", 1536) if fine else ("coarse", 1280); WHOLE = 1536
yaw, pitch, _ = (float(x) for x in open(f"{work}/angle").read().split()); g = Graph()
mesh = trimesh.load(f"{work}/3d/{form}.glb", force="mesh", process=False); v = np.asarray(mesh.vertices); v = v - (v.max(0) + v.min(0)) / 2; v = v / np.linalg.norm(v, axis=1).max() / 2


def way_to(turn, tilt): y, p = np.radians(turn), np.radians(tilt); return np.array([np.cos(p) * np.sin(y), np.sin(p), np.cos(p) * np.cos(y)])


def shown(turn, tilt):
    """Where the camera of ComfyUI at this turn and tilt sees the corners, from -1 to 1."""
    way = way_to(turn, tilt); right = way_to(turn + 90, 0)
    return np.stack([v @ right, v @ np.cross(way, right)], 1) / (2 - v @ way)[:, None] / np.tan(np.radians(17.5))


# The picture lies exactly over the first view, and all views are as large as they can be.
EYES = [(yaw + turn, pitch) for turn in (0, 90, 180, 270)] + [(yaw, 90), (yaw, -90)]; zoom = .95 / max(np.abs(shown(*eye)).max() for eye in EYES)
seen = shown(yaw, pitch) * zoom; low, high = (seen.min(0) + 1) / 2, (seen.max(0) + 1) / 2; left, right, top, bottom = (int(round(x * WHOLE)) for x in (low[0], high[0], 1 - high[1], 1 - low[1]))


def eyes_of(g):
    eye = g.add("CreateCameraInfo", mode="orbit", mode__yaw=yaw, mode__pitch=pitch, mode__distance=2.0, target_x=0.0, target_y=0.0, target_z=0.0, roll=0.0, fov=35.0, zoom=round(zoom, 3), camera_type="perspective", mesh=g.model(form)())
    return g.add("CreateCameraOrbit", camera_info=eye(), count=4, yaw=360.0, pitch=0.0, poles="top and bottom")


cut = Image.open(f"{work}/cut.png").convert("RGBA"); cut = cut.crop(cut.getchannel("A").point(lambda a: 255 if a > 60 else 0).getbbox())
whole = Image.new("RGBA", (WHOLE, WHOLE), (255, 255, 255, 0)); whole.paste(cut.resize((right - left, bottom - top), Image.LANCZOS), (left, top)); whole.save(f"{work}/front.png")

shape = g.model(form); eyes = eyes_of(g); normals = g.add("RenderMesh", mesh=shape(), mode="world normal", width=SEEN, height=SEEN, background="#ffffff", camera_info=eyes())
picture = g.add("LoadImage", image="front.png"); vae = g.add("VAELoader", vae_name="gameasset_tex_4b_vae.safetensors")
asked = g.add("UltraTexConditioning", conditioning=g.add("ConditioningLoader", conditioning_name="empty_4b.safetensors")(), vae=vae(), normals=normals(0), masks=normals(1), reference=picture(), reference_mask=g.add("InvertMask", mask=picture(1))(), extra_views="off")
model = g.add("LoraLoaderModelOnly", model=g.add("UNETLoader", unet_name="flux-2-klein-base-4b-fp8.safetensors", weight_dtype="default")(), lora_name="gameasset_tex_4b_lora_comfy.safetensors", strength_model=1.0)
made = g.add("EmptyFlux2LatentImage", width=SEEN, height=SEEN, batch_size=6)
for first in range(0, 20, 5):  # in parts, so that a full card costs only one of them
    made = g.add("KSamplerAdvanced", model=model(), positive=asked(), negative=asked(), latent_image=made(), add_noise="disable" if first else "enable", noise_seed=seed, steps=20, start_at_step=first, end_at_step=first + 5, return_with_leftover_noise="enable" if first < 15 else "disable", cfg=1.0, sampler_name="euler", scheduler="simple")
views = g.add("VAEDecode", samples=made(), vae=vae()); g.add("SaveImage", images=views(), filename_prefix=f"{form}-view"); g.add("SaveImage", images=normals(), filename_prefix=f"{form}-normal")


def seen_wrong():
    """What the painter did once, in one view, and all others do not see, such as a wing that is white because the head is near: a picture for each view, black where it must not count. The first painting votes too, and the drawing twice."""
    solid = o3d.t.geometry.RaycastingScene(nthreads=8); solid.add_triangles(T(v.astype(np.float32)), T(np.asarray(mesh.faces, np.uint32))); colours, weight, spots = np.zeros((12, len(v), 3), np.float32), np.zeros((12, len(v)), np.float32), []
    for k, eye in enumerate(EYES):
        q = shown(*eye) * zoom * (-1 if k == 5 else 1); x, y = (((q * (1, -1) + 1) / 2) * SEEN).astype(int).clip(0, SEEN - 1).T; spots.append((y, x)); on = ndimage.binary_erosion(np.asarray(Image.open(f"{work}/dense-normal-{k}.png").convert("RGB")).min(-1) < 250, iterations=2).astype(np.float32); share = np.maximum(ndimage.gaussian_filter(on, 7), 1e-3)
        ray = v - way_to(*eye) * 2; far = np.linalg.norm(ray, axis=1); ray /= far[:, None]; hit = solid.cast_rays(T(np.c_[np.broadcast_to(way_to(*eye) * 2, v.shape), ray].astype(np.float32)))["t_hit"].numpy(); weight[[k, k + 6]] = np.where(np.abs(hit - far) < .004, np.maximum(-(mesh.vertex_normals * ray).sum(1) - .1, 0), 0) * on[y, x]
        for row, which in ((k, "dense"), (k + 6, "coarse")): image = np.asarray(Image.open(f"{work}/{which}-view-{k}.png").convert("RGB").resize((SEEN, SEEN)), np.float32) / 255; colours[row] = np.stack([ndimage.gaussian_filter(image[..., c] * on, 7) / share for c in range(3)], -1)[y, x]
    weight[0] *= 2
    for k in range(6):
        apart = np.abs(colours - colours[k]).max(-1); against = weight * (apart > .3); others = np.arange(12) != k; wrong = (k > 0) & (weight[k] > 0) & ((against > .05).sum(0) >= 2) & (against.sum(0) > 2 * (weight * (apart < .2))[others].sum(0) + .5 * weight[k]) & (against[:6].max(0) > .1)
        out = np.zeros((SEEN, SEEN), bool); out[spots[k][0][wrong], spots[k][1][wrong]] = True; out = ndimage.binary_dilation(ndimage.binary_opening(ndimage.binary_closing(out, iterations=4), iterations=6), iterations=14); Image.fromarray(np.where(out, 0, 255).astype(np.uint8)).convert("RGB").save(f"{work}/dense-mask-{k}.png"); print(f"view {k}: {out.mean():.2%} does not count")


def batch(kind):
    one = g.add("LoadImage", image=f"dense-{kind}-0.png")
    for k in range(1, 6): one = g.add("ImageBatch", image1=one(), image2=g.add("LoadImage", image=f"dense-{kind}-{k}.png")())
    return one


with Comfy(work) as c:
    c.run(g, 3600)
    for k in reversed(range(6)):
        for kind in ("view", "normal"): c.keep(f"{form}-{kind}", f"{form}-{kind}-{k}.png")
    if fine:
        seen_wrong(); g = Graph(); light = g.model("light"); eyes = eyes_of(g)
        colour = g.add("BakeTextureFromViews", mesh=light(), images=batch("view")(), camera_info=eyes(), mask=g.add("ImageToMask", image=batch("mask")(), channel="red")(), resolution=side, blend_exponent=16.0, fill_unseen=True)
        g.add("SaveGLB", mesh=g.add("ApplyTextureToMesh", mesh=light(), base_color=colour())(), filename_prefix="painted"); c.run(g, 3000); c.keep("painted", "3d/painted.glb")

if not fine:
    for k, name in enumerate(("left", "back", "right", "top"), 1):
        view, normal = (np.asarray(Image.open(f"{work}/{form}-{kind}-{k}.png").convert("RGB"), np.float32) for kind in ("view", "normal")); on = ndimage.binary_erosion(normal.min(-1) < 250); share = ndimage.gaussian_filter(on.astype(np.float32), .7)[..., None]
        ys, xs = np.where(on); edge = 24; box = (max(xs.min() - edge, 0), max(ys.min() - edge, 0), min(xs.max() + edge, SEEN), min(ys.max() + edge, SEEN)); coat = Image.fromarray((view * share + 255 * (1 - share)).astype(np.uint8)).crop(box)
        large = 1440 / max(coat.size); coat.resize(tuple(int(round(s * large / 16)) * 16 for s in coat.size), Image.LANCZOS).save(f"{work}/new.png"); os.replace(f"{work}/new.png", f"{work}/{name}-coat.png")
