"""Takes the movement of a person out of a video: film.py OUT.bvh VIDEO SECONDS FROM. MODELS_HOME is the folder that `get film` filled.
The largest person counts. A camera that moves lets the floor drift, so the lowest limb of each two seconds goes back to the ground."""
import os, subprocess, sys, types

for one in ("OMP_NUM_THREADS", "MKL_NUM_THREADS", "OPENBLAS_NUM_THREADS"): os.environ.setdefault(one, "4")
home, out, video, seconds, start = os.environ["MODELS_HOME"], *map(os.path.abspath, sys.argv[1:3]), sys.argv[3], sys.argv[4]
found, programs = out + ".pt", f"{home}/venv/bin"
os.environ["PATH"] = f"{programs}:{os.environ.get('PATH', '')}"
subprocess.run([f"{programs}/python", f"{programs}/gem-infer", "motion-video", "--task", "body", "--input", video, "--start", start, "--duration", seconds, "--config", f"{home}/models/card.yaml",
                "--device", "cuda", "--camera-mode", "background", "--postprocess", "--soma-assets", f"{home}/soma", "--output", found], check=True)

import torch
import torch.nn.functional as F

kimodo = types.ModuleType("kimodo")  # its own start loads the reader of sentences, which is not here
kimodo.__path__ = [f"{home}/kimodo/kimodo"]
sys.modules["kimodo"] = kimodo
from kimodo.exports.bvh import save_motion_bvh
from kimodo.skeleton.definitions import SOMASkeleton77

WINDOW = 61
body = torch.load(found, map_location="cpu", weights_only=False)["pred_soma_params_global"]
os.remove(found)
axes = torch.cat([body["global_orient"].reshape(-1, 1, 3), body["body_pose"].reshape(-1, 76, 3)], 1).float()
x, y, z = axes.unbind(-1)
o = torch.zeros_like(x)
turns = torch.linalg.matrix_exp(torch.stack([o, -z, y, z, o, -x, -y, x, o], -1).reshape(*x.shape, 3, 3))
way, bones = body["transl"].reshape(-1, 3).float(), SOMASkeleton77()
places = bones.fk(turns, way)[1]
left = (places[:10, bones.bone_index["LeftLeg"]] - places[:10, bones.bone_index["RightLeg"]]).mean(0)
span = left[[0, 2]].norm().clamp(min=1e-4)
cos, sin = left[0] / span, left[2] / span
front = torch.tensor([[cos, 0, sin], [0, 1, 0], [-sin, 0, cos]])  # a clip begins with the face to the front
turns[:, 0], way = front @ turns[:, 0], way @ front.T
low = places[..., 1].amin(1)


def wide(row): return F.pad(row[None, None], (WINDOW // 2, WINDOW // 2), mode="replicate")


floor = F.avg_pool1d(wide(-F.max_pool1d(wide(-low), WINDOW, 1)[0, 0]), WINDOW, 1)[0, 0]
drift = float(floor.max() - floor.min())
if drift > 0.15: print(f"the floor drifted by {drift:.2f} m and is even again; a camera that stands still gives better feet")
way[:, 1] -= floor - floor.min()
save_motion_bvh(out, turns, way, skeleton=bones, fps=30, standard_tpose=True)
