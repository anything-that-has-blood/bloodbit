"""texture.py: turns two files of GameAsset-Tex-4B into the form that ComfyUI reads."""
import os, torch; from safetensors.torch import load_file, save_file
M = os.environ["MODELS_HOME"] + "/code/models"; words, decoder = f"{M}/embeddings/empty_4b.safetensors", f"{M}/vae/gameasset_tex_4b_vae.safetensors"
if not os.path.exists(words): save_file({"conditioning": torch.load(f"{M}/ultratex/empty_pos_4b.pt", map_location="cpu", weights_only=True)["ctx_raw"].contiguous().clone()}, words)
if not os.path.exists(decoder):
    whole = load_file(f"{M}/vae/flux2-vae.safetensors")
    for name, part in torch.load(f"{M}/ultratex/gameasset_tex_4b_decoder.pt", map_location="cpu", weights_only=True).items():
        to = f"decoder.{name}" if f"decoder.{name}" in whole else name; assert whole[to].shape == part.shape, name; whole[to] = part.float()
    save_file({name: part.contiguous() for name, part in whole.items()}, decoder)
