"""angle.py FOLDER: from where cut.png sees 3d/coarse.glb, by the outline of both, as the file `angle`: yaw, pitch and likeness."""
import os, sys, numpy as np, trimesh; from PIL import Image
SIDE = 96; work = sys.argv[1]; p = trimesh.load(f"{work}/3d/coarse.glb", force="mesh", process=False).sample(60000, seed=1); p = p - (p.max(0) + p.min(0)) / 2; p /= np.linalg.norm(p, axis=1).max()


def fitted(x, y):
    wide, high = np.ptp(x), np.ptp(y); size = max(wide, high); at = lambda a, low, across: np.clip(((a - low) / size * (SIDE - 1) + (1 - across / size) * SIDE / 2).astype(int), 0, SIDE - 1)
    image = np.zeros((SIDE, SIDE), bool); image[at(y, y.min(), high), at(x, x.min(), wide)] = True; return image


ys, xs = np.where(np.asarray(Image.open(f"{work}/cut.png").convert("RGBA"))[..., 3] > 128); true = fitted(xs.astype(float), ys.astype(float))


def like(yaw, pitch, far=2.6):
    a, b = np.radians(yaw), np.radians(pitch); x = p[:, 0] * np.cos(a) - p[:, 2] * np.sin(a); z = p[:, 0] * np.sin(a) + p[:, 2] * np.cos(a); y = p[:, 1] * np.cos(b) - z * np.sin(b); z = p[:, 1] * np.sin(b) + z * np.cos(b)
    mine = fitted(x / (far - z), -y / (far - z)); return (mine & true).sum() / (mine | true).sum()


_, yaw, pitch = max((like(y, q), y, q) for y in range(-180, 180, 6) for q in range(-10, 46, 5))
alike, yaw, pitch = max((like(y, q), y, q) for y in range(yaw - 5, yaw + 6) for q in range(pitch - 4, pitch + 5))
open(f"{work}/angle.new", "w").write(f"{yaw} {pitch} {alike:.3f}\n"); os.replace(f"{work}/angle.new", f"{work}/angle"); print(f"the picture sees it from {yaw} degrees, {pitch} up, {alike:.0%} alike")
