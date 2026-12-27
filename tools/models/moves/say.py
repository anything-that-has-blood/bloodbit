"""Makes the movement of a person from a sentence: say.py OUT.bvh SECONDS SENTENCE. SEED is another try, MODELS_HOME the folder that `get moves` filled."""
import os, sys

home, out = os.environ["MODELS_HOME"], os.path.abspath(sys.argv[1])
seconds, sentence = float(sys.argv[2]), sys.argv[3]
os.environ["CHECKPOINT_DIR"] = f"{home}/models"
sys.path[:0] = [f"{home}/kimodo", f"{home}/models/reader"]
os.chdir(f"{home}/models")

from kimodo.exports.bvh import save_motion_bvh
from kimodo.model.load_model import load_model
from kimodo.skeleton import global_rots_to_local_rots
from kimodo.tools import seed_everything
from kimodo_qwen_encoder import QwenKimodoEncoder

reader = QwenKimodoEncoder.from_pretrained("reader", device="cuda")
model = load_model("Kimodo-SOMA-RP-v1.2", device="cuda:0", text_encoder=reader)
seed_everything(int(os.environ.get("SEED", 1)))
made = model([sentence], [int(seconds * model.fps)], constraint_lst=[], num_denoising_steps=100, num_samples=1, multi_prompt=True, num_transition_frames=5, post_processing=True)
bones = model.skeleton.somaskel77.to("cuda:0")
save_motion_bvh(out, global_rots_to_local_rots(made["global_rot_mats"][0], bones), made["posed_joints"][0][:, bones.root_idx], skeleton=bones, fps=model.fps, standard_tpose=True)
