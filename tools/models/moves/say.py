"""Makes the movement of a person from a sentence: say.py OUT.bvh SECONDS SENTENCE. SEED is another try, MODELS_HOME the folder that `get moves` filled.
The sentence can end with fixed places, `[1.5 hand.r at 0.1 0.8 0.35, 3 body at 0 1.2, 0 as sit, end as stand]`: a time, then what is where, to the right, up and to the front in parts of the height."""
import os, re, sys

home, out = os.environ["MODELS_HOME"], os.path.abspath(sys.argv[1])
seconds, sentence = float(sys.argv[2]), sys.argv[3]
os.environ["CHECKPOINT_DIR"] = f"{home}/models"
sys.path[:0] = [f"{home}/kimodo", f"{home}/models/reader"]
os.chdir(f"{home}/models")

import torch
from kimodo.constraints import EndEffectorConstraintSet, FullBodyConstraintSet, Root2DConstraintSet
from kimodo.exports.bvh import save_motion_bvh
from kimodo.model.load_model import load_model
from kimodo.skeleton import global_rots_to_local_rots
from kimodo.tools import seed_everything
from kimodo_qwen_encoder import QwenKimodoEncoder

TALL, ENDS = 1.76, {"hand.r": ("RightArm", "RightForeArm", "RightHand"), "hand.l": ("LeftArm", "LeftForeArm", "LeftHand"), "foot.r": ("RightLeg", "RightShin", "RightFoot"), "foot.l": ("LeftLeg", "LeftShin", "LeftFoot")}
sentence, _, asked = sentence.partition("[")
reader = QwenKimodoEncoder.from_pretrained("reader", device="cuda")
model = load_model("Kimodo-SOMA-RP-v1.2", device="cuda:0", text_encoder=reader)
bones, small, frames = model.skeleton.somaskel77.to("cuda:0"), model.skeleton, int(seconds * model.fps)


class End(EndEffectorConstraintSet):
    """Kimodo leaves these two lists on the processor."""
    def __init__(self, *args, **more):
        super().__init__(*args, **more)
        self.pos_indices, self.rot_indices = self.pos_indices.to("cuda:0"), self.rot_indices.to("cuda:0")


def wrong(order):
    sys.exit(f'"{order}" is no fixed place; write `1.5 hand.r at 0.1 0.8 0.35` (hand.l, foot.r, foot.l), `3 body at 0 1.2` or `0 as NAME`')


def move(fixed):
    seed_everything(int(os.environ.get("SEED", 1)))
    made = model([sentence.strip()], [frames], constraint_lst=fixed, num_denoising_steps=100, num_samples=1, multi_prompt=True, num_transition_frames=5, post_processing=True)
    return made["global_rot_mats"][0], made["posed_joints"][0]


def body(kind, at, turns, root, **more):
    local = global_rots_to_local_rots(turns[None], bones)
    whole, places, _ = small.fk(small.from_SOMASkeleton77(local), root[None])
    return kind(small, torch.tensor([at], device="cuda:0"), places, whole, None, **more)


def turned(a, b):
    a, b = a / a.norm(), b / b.norm()
    axis, cos = torch.linalg.cross(a, b), torch.dot(a, b)
    x, y, z = axis.tolist()
    cross = torch.tensor([[0, -z, y], [z, 0, -x], [-y, x, 0]], device=a.device, dtype=a.dtype)
    return torch.eye(3, device=a.device) + cross + cross @ cross / (1 + cos).clamp(min=1e-4)


def below(name):
    row = {bones.bone_index[name]}
    for i, parent in enumerate(bones.joint_parents.tolist()):
        if parent in row: row.add(i)
    return sorted(row)


def reached(turns, places, end, goal):
    """The pose with an arm or a leg bent so that its end is at the goal."""
    top, middle, last = (places[bones.bone_index[n]] for n in ENDS[end])
    upper, lower = (middle - top).norm(), (last - middle).norm()
    far = (goal - top).norm()
    if far > upper + lower: print(f"{end} is {100 * (far - upper - lower):.0f} cm too far away and only points there")
    way, far = (goal - top) / far, far.clamp((upper - lower).abs() * 1.01, (upper + lower) * 0.995)
    along = (upper**2 - lower**2 + far**2) / (2 * far)
    side = middle - top - way * torch.dot(middle - top, way)
    joint = top + way * along + side / side.norm().clamp(min=1e-4) * (upper**2 - along**2).clamp(min=0).sqrt()
    turns = turns.clone()
    upper_turn, lower_turn = turned(middle - top, joint - top), turned(last - middle, top + way * far - joint)
    rest = below(ENDS[end][1])
    turns[[i for i in below(ENDS[end][0]) if i not in rest]] = upper_turn @ turns[[i for i in below(ENDS[end][0]) if i not in rest]]
    turns[rest] = lower_turn @ turns[rest]
    return turns


fixed, ends, began = [], [], torch.zeros(3, device="cuda:0")
for order in filter(None, (part.strip() for part in re.sub(r"\].*", "", asked).split(","))):
    words = order.split()
    try:
        at = frames - 1 if words[0] == "end" else min(int(float(words[0]) * model.fps), frames - 1)
        if words[1] == "as":
            turns, places = torch.load(f"{os.path.dirname(out)}/{words[2]}.pt", map_location="cuda:0")
            k = 0 if words[0] == "end" else -1
            root = places[k][bones.root_idx].clone()
            if at == 0: began[[0, 2]] = root[[0, 2]]
            root -= began
            fixed.append(body(FullBodyConstraintSet, at, turns[k], root))
        elif words[:3:2] == [words[0], "at"] and words[1] == "body":
            fixed.append(Root2DConstraintSet(small, torch.tensor([at], device="cuda:0"), torch.tensor([[-float(words[3]) * TALL, float(words[4]) * TALL]], device="cuda:0")))
        else:
            ends.append((at, words[1], torch.tensor([-float(words[3]), float(words[4]), float(words[5])], device="cuda:0") * TALL)); ENDS[words[1]]
    except (IndexError, KeyError, ValueError):
        wrong(order)

turns, places = move(fixed)
if ends:
    for at, end, goal in ends: fixed.append(body(End, at, reached(turns[at], places[at], end, goal), places[at][bones.root_idx], joint_names=[ENDS[end][2]]))
    turns, places = move(fixed)
    for at, end, goal in ends: print(f"{end} is {100 * (places[at][bones.bone_index[ENDS[end][2]]] - goal).norm():.0f} cm from its place")
places = places + began
torch.save((turns, places), out[:-4] + ".pt")
save_motion_bvh(out, global_rots_to_local_rots(turns, bones), places[:, bones.root_idx], skeleton=bones, fps=model.fps, standard_tpose=True)
