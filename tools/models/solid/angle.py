"""angle.py FOLDER: from where cut.png sees 3d/whole.glb, as the file `angle`: yaw, pitch and likeness. The outlines tell it exactly, but one from the left looks like one from the right, so DINOv3 compares what is inside them. The side that the picture shows most becomes the front, to +z, in 3d/fine.glb."""
import os, sys, numpy as np, torch, trimesh; from PIL import Image; from transformers import AutoModel
SIDE = 96; FINE = 256; FAR = 4.0; work = sys.argv[1]; whole = trimesh.load(f"{work}/3d/whole.glb", force="mesh", process=False); p, faces = trimesh.sample.sample_surface(whole, 600_000, seed=1); n = whole.face_normals[faces]
p = np.asarray(p) - (p.max(0) + p.min(0)) / 2; p /= np.linalg.norm(p, axis=1).max()


def placed(x, y, size):
    wide, high = np.ptp(x), np.ptp(y); most = max(wide, high); at = lambda a, across: np.clip(((a - a.min()) / most * (size - 1) + (1 - across / most) * size / 2).astype(int), 0, size - 1)
    return at(y, high), at(x, wide)


def turned(q, yaw, pitch):
    a, b = np.radians(yaw), np.radians(pitch); x = q[:, 0] * np.cos(a) - q[:, 2] * np.sin(a); z = q[:, 0] * np.sin(a) + q[:, 2] * np.cos(a); return x, q[:, 1] * np.cos(b) - z * np.sin(b), q[:, 1] * np.sin(b) + z * np.cos(b)


def outline(x, y): image = np.zeros((SIDE, SIDE), bool); image[placed(x, y, SIDE)] = True; return image


def like(yaw, pitch):
    x, y, z = turned(p[:60_000], yaw, pitch); mine = outline(x / (FAR - z), -y / (FAR - z)); return (mine & true).sum() / (mine | true).sum()


def clay(yaw, pitch):
    x, y, z = turned(p, yaw, pitch); light = turned(n, yaw, pitch); near = np.argsort(z); image = np.full((FINE, FINE), 255, np.uint8)
    image[tuple(a[near] for a in placed(x / (FAR - z), -y / (FAR - z), FINE))] = (60 + 150 * np.clip(light[0] * -.35 + light[1] * .5 + light[2] * .79, 0, 1))[near]; return np.stack([image] * 3, -1)


cut = Image.open(f"{work}/cut.png").convert("RGBA"); solid = np.asarray(cut)[..., 3] > 128; ys, xs = np.where(solid); true = outline(xs.astype(float), ys.astype(float))
rows, columns = placed(xs.astype(float), ys.astype(float), FINE); drawn = np.full((FINE, FINE, 3), 255, np.uint8); drawn[rows, columns] = np.asarray(cut.convert("L"))[solid][:, None]
eyes = AutoModel.from_pretrained(f"{os.environ['MODELS_HOME']}/models/eyes", dtype=torch.float32, local_files_only=True).eval()


@torch.inference_mode()
def seen(images):
    x = (torch.from_numpy(np.stack(images)).permute(0, 3, 1, 2).float() / 255 - torch.tensor([.485, .456, .406])[:, None, None]) / torch.tensor([.229, .224, .225])[:, None, None]
    return torch.nn.functional.normalize(eyes(pixel_values=x).last_hidden_state[:, 1 + eyes.config.num_register_tokens:], dim=-1)


views = sorted((max((like(yaw, pitch), yaw, pitch) for pitch in range(-10, 46, 5)) for yaw in range(-180, 180, 15)), reverse=True)[:10]; inside = torch.from_numpy(outline(xs.astype(float), ys.astype(float))[3::6, 3::6].reshape(-1)); drawing = seen([drawn])
same = [float((seen([clay(yaw, pitch)]) * drawing).sum(-1)[0, inside].mean()) for _, yaw, pitch in views]; span = max(same) - min(same); order = sorted(range(len(views)), key=lambda k: -(same[k] - min(same)) / span - views[k][0])
print("the best sides:", ", ".join(f"{views[k][1]} ({views[k][0]:.0%} outline, {same[k]:.3f} inside)" for k in order[:4]))
_, yaw, pitch = views[order[0]]
alike, yaw, pitch = max((like(y, q), y, q) for y in range(yaw - 12, yaw + 13, 2) for q in range(pitch - 6, pitch + 7, 2)); alike, yaw, pitch = max((like(y, q), y, q) for y in range(yaw - 1, yaw + 2) for q in range(pitch - 1, pitch + 2))
side = round(yaw / 90); yaw -= side * 90; whole.apply_transform(trimesh.transformations.rotation_matrix(np.radians(-90 * side), [0, 1, 0])); whole.export(f"{work}/new.glb"); os.replace(f"{work}/new.glb", f"{work}/3d/fine.glb")
open(f"{work}/angle.new", "w").write(f"{yaw} {pitch} {alike:.3f}\n"); os.replace(f"{work}/angle.new", f"{work}/angle"); print(f"the picture sees it from {yaw} degrees, {pitch} up, {alike:.0%} alike, after {side} quarter turns")
