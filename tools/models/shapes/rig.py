"""rig.py OUT models.glb...: a skeleton and the skin weights of each model, as OUT/name.rig.npz (SkinTokens).
With OUT/name.bones.npz (joints, parents, names) beside it the skeleton is the given one and only the weights are new.
BEAMS=10 is the careful search; less is faster and needs less memory."""
import os, sys, time, types
G = os.environ["MODELS_HOME"]; sys.path.insert(0, f"{G}/rig"); os.chdir(f"{G}/rig")
import numpy as np, torch, trimesh
from src.data.dataset import DatasetConfig, RigDatasetModule
from src.data.transform import Transform
from src.tokenizer.parse import get_tokenizer
from src.model.tokenrig import TokenRig
net = TokenRig.load_from_system_checkpoint(checkpoint_path="experiments/articulation_xl_quantization_256_token_4/grpo_1400.ckpt").to("cuda").eval()
words = get_tokenizer(**net.tokenizer_config); change = Transform.parse(**net.transform_config["predict_transform"]); out = sys.argv[1]
for f in sys.argv[2:]:
    name = os.path.splitext(os.path.basename(f))[0]; t = time.time(); to = f"{out}/{name}.rig.npz"
    if os.path.exists(to): continue
    m = trimesh.load(f, force="mesh", process=False); at, back = np.unique(np.round(m.vertices, 6), axis=0, return_inverse=True); tri = back.reshape(-1)[m.faces]
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
    d = dict(vertices=at.astype(np.float32), faces=tri.astype(np.int64)); own = f"{out}/{name}.bones.npz"
    if os.path.exists(own):
        b = np.load(own); local = np.tile(np.eye(4), (len(b["joints"]), 1, 1)); local[:, :3, 3] = b["joints"]
        d.update(joint_names=[str(n) for n in b["names"]], parents=b["parents"], matrix_local=local)
    np.savez("/tmp/in.npz", **d)
    sets = DatasetConfig.parse(shuffle=False, batch_size=1, num_workers=0, pin_memory=False, persistent_workers=False, datapath=dict(data_name=None, loader="npz", filepaths={"articulation": ["/tmp/in.npz"]})).split_by_cls()
    rows = RigDatasetModule(predict_dataset_config=sets, predict_transform=change, tokenizer=words, process_fn=net._process_fn).predict_dataloader()["articulation"]
    for batch in rows:
        batch = {k: v.to("cuda") if torch.is_tensor(v) else v for k, v in batch.items()}; known = None
        if "skeleton_tokens" in batch and os.path.exists(own): known = [batch["skeleton_tokens"][0][batch["skeleton_mask"][0] == 1].cpu().numpy()]
        batch.pop("skeleton_tokens", None); batch.pop("skeleton_mask", None)
        batch["generate_kwargs"] = dict(max_length=2048, top_k=5, top_p=.95, temperature=1.0, repetition_penalty=2.0, num_return_sequences=1, num_beams=int(os.environ.get("BEAMS", 10)), do_sample=True)
        with torch.no_grad(): a = net.predict_step(batch, skeleton_tokens=known, make_asset=True)["results"][0].asset
        np.savez_compressed(to, vertices=a.vertices, faces=a.faces, joints=a.joints, parents=a.parents, skin=a.skin.astype(np.float32), back=back.reshape(-1), given=at)
        print("RIGGED", name, a.skin.shape, f"{time.time() - t:.0f} s, most {torch.cuda.max_memory_allocated() / 1e9:.1f} GB", flush=True)
