"""Makes poses in words for an animal on four legs from a sentence: beast.py OUT.poses SECONDS SENTENCE. SEED is another try, MODELS_HOME the folder that `get moves` filled.
The clip goes round for ever and stays in its place. `tools/bit add OUT.poses --onto fox` puts it on any animal with the bones of `--rig animal`."""
import argparse, json, os, sys, types

home, out = os.environ["MODELS_HOME"], os.path.abspath(sys.argv[1])
seconds, sentence = float(sys.argv[2]), sys.argv[3].strip()
own = f"{home}/models/kirin/"
sys.path.insert(0, f"{home}/kirin/motion_generation")


class Unused(types.ModuleType):
    """Kirin asks for programs that only its training needs."""
    def __getattr__(self, name):
        if name.startswith("__"): raise AttributeError(name)
        return lambda *args, **more: None


for name in ("joblib", "blobfile", "clip", "spacy"): sys.modules.setdefault(name, Unused(name))
import numpy as np, torch
import model.mdm as mdm
from scipy.ndimage import gaussian_filter1d
from data_loaders.humanml.scripts.motion_process import recover_from_ric
from utils.model_util import create_model_and_diffusion, load_saved_model
from utils.sampler_util import ClassifierFreeSampleModel

RATE, WHOLE, TRIES, STEP = 20, 196, 1, 2
HIPS, SHOULDERS, HEAD, NOSE = 0, 5, 15, 31
FEET = {"front_foot.l": 9, "front_foot.r": 13, "hind_foot.l": 19, "hind_foot.r": 23}
# How its animals stand, in parts of the hind leg: to the right, up, to the front.
stand = {k: np.array(v) for k, v in {HIPS: (0, 1.05, -0.42), SHOULDERS: (0, 1.0, 0.42), HEAD: (0, 1.08, 0.92), NOSE: (0, 1.0, 1.02), 9: (-0.15, 0, 0.55), 13: (0.15, 0, 0.55), 19: (-0.15, 0, -0.45), 23: (0.15, 0, -0.45)}.items()}

load = mdm.load_bert
mdm.load_bert = lambda _: load(f"{home}/models/distilbert")
args = argparse.Namespace(**json.load(open(own + "args.json")))
net, diffusion = create_model_and_diffusion(args, None)
load_saved_model(net, own + "model.pt")
net.cond_mode = "text"
net = ClassifierFreeSampleModel(net).cuda().eval()
torch.manual_seed(int(os.environ.get("SEED", 1)))
# It learned with ten seconds; asked for less, it stands still.
asked = {"mask": torch.ones(TRIES, 1, 1, WHOLE, dtype=torch.bool).cuda(), "lengths": torch.full((TRIES,), WHOLE).cuda(), "text": [sentence], "scale": torch.full((TRIES,), 2.5).cuda()}
with torch.no_grad():
    asked["text_embed"] = net.encode_text(asked["text"])
    made = diffusion.p_sample_loop(net, (TRIES, net.njoints, net.nfeats, WHOLE), clip_denoised=False, model_kwargs={"y": asked})
made = made.cpu().permute(0, 2, 3, 1) * torch.tensor(np.load(own + "Std.npy")) + torch.tensor(np.load(own + "Mean.npy"))
places = gaussian_filter1d(recover_from_ric(made.float(), 34)[0, 0].numpy(), 1.6, axis=0)

ahead = places[:, SHOULDERS] - places[:, HIPS]; ahead[:, 1] = 0; ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
right = np.stack([-ahead[:, 2], 0 * ahead[:, 0], ahead[:, 0]], 1)
near = places - (places[:, [HIPS]] + places[:, [SHOULDERS]]) / 2 * [1, 0, 1]
seen = np.stack([np.einsum("tjk,tk->tj", near, right), near[..., 1], np.einsum("tjk,tk->tj", near, ahead)], -1)
leg = np.linalg.norm(np.diff(seen[:, 16:20], axis=1), axis=-1).sum(1).mean()
seen[..., 1] -= np.percentile(seen[:, list(FEET.values()), 1].min(1), 20)
seen /= leg

pitch = lambda a, b: np.degrees(np.arctan2(b[1] - a[1], b[2] - a[2]))
def row(at):
    q = seen[at]
    body = pitch(q[HIPS], q[SHOULDERS]) - pitch(stand[HIPS], stand[SHOULDERS])
    neck = pitch(q[SHOULDERS], q[HEAD]) - pitch(stand[SHOULDERS], stand[HEAD]) - body
    head = pitch(q[HEAD], q[NOSE]) - pitch(stand[HEAD], stand[NOSE]) - body - neck
    aside = np.degrees(np.arctan2(q[HEAD][0] - q[SHOULDERS][0], q[HEAD][2] - q[SHOULDERS][2]))
    ends = [q[joint] - stand[joint] for joint in FEET.values()]
    middle = np.mean([end[0] for end in ends])
    for end in ends: end[:2] = end[0] - middle, max(end[1], 0)
    return np.concatenate([[q[HIPS][1] - stand[HIPS][1], body, neck, np.clip(head, -50, 50), aside], *ends])


many = max(2, int(seconds * RATE / STEP)); long = many * STEP
if long >= WHOLE - 2 * RATE: sys.exit("an animal moves for 7.5 seconds at most")
rows = np.array([row(at) for at in range(WHOLE)])
size = np.maximum(rows.std(0), 1e-3)
first = min(range(RATE, WHOLE - long - RATE // 2), key=lambda at: np.abs((rows[at] - rows[at + long]) / size).mean())
kept = rows[first:first + long + 1:STEP]
kept = kept - (kept[-1] - kept[0]) * np.linspace(0, 1, len(kept))[:, None]
with open(out, "w") as file:
    print(f"# {sentence}", f"clip {os.path.basename(out)[:-6]}", sep="\n", file=file)
    for k, (low, body, neck, head, aside, *ends) in enumerate(kept):
        orders = [f"hips by 0 {low:.3f} 0", f"hips up {body:.0f}", f"neck up {neck:.0f}", f"head up {head:.0f}", f"neck turn right {aside:.0f}"]
        orders += [f"{foot} by " + " ".join(f"{v:.3f}" for v in ends[i * 3:i * 3 + 3]) for i, foot in enumerate(FEET)]
        print(f"{k * STEP / RATE:.1f}", ", ".join(orders), file=file)
print(f"{sentence}: from {first / RATE:.1f} s of {WHOLE / RATE:.1f}, {torch.cuda.max_memory_allocated() / 2**30:.1f} GiB")
