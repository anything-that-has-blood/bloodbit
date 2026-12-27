"""solid.py OUT pictures...: the shape of each cut-out picture, as OUT/name.pt. bake.py makes the textured model from it. ROOM=0.8 makes the figure that much smaller in its picture: it gets fewer cells, for thick hair that needs too much memory."""
import gc, os, sys, time
os.environ["PYTORCH_CUDA_ALLOC_CONF"] = "expandable_segments:True"; os.environ.setdefault("ATTN_BACKEND", "flash_attn")
G = os.environ["MODELS_HOME"]; CODE = f"{G}/fork"; sys.path.insert(0, CODE); os.chdir(CODE)
import numpy as np, torch; from PIL import Image
import trellis2.pipelines.rembg as R
R.BiRefNet = type("Unused", (), {"__init__": lambda self, *a, **k: None, "to": lambda s, d: s, "cuda": lambda s: s, "cpu": lambda s: s})
from trellis2.pipelines import Trellis2ImageTo3DPipeline
p = Trellis2ImageTo3DPipeline.from_pretrained(f"{G}/models/trellis2"); p.low_vram = True
kind = os.environ.get("KIND", "1024_cascade"); not_needed = [n for n in p.models if n.endswith("_flow_model_1024" if kind == "512" else "tex_slat_flow_model_512")]
for name in not_needed: del p.models[name]
p.cuda()
room = float(os.environ.get("ROOM", 1))


def seen(f):
    im = p.preprocess_image(Image.open(f)); small = im.resize([int(s * room) for s in im.size]); whole = Image.new(im.mode, im.size); whole.paste(small, tuple((a - b) // 2 for a, b in zip(im.size, small.size))); return whole


failed = False
for f in sys.argv[2:]:
    out = os.path.join(sys.argv[1], os.path.splitext(os.path.basename(f))[0] + ".pt")
    if os.path.exists(out): continue
    t = time.time(); torch.cuda.reset_peak_memory_stats()
    try:
        m = p.run(seen(f), preprocess_image=False, seed=int(os.environ.get("SEED", 1)), pipeline_type=kind)[0]
        torch.save(dict(vertices=m.vertices.cpu(), faces=m.faces.cpu(), attr_volume=m.attrs.cpu(), coords=m.coords.cpu(), attr_layout=m.layout, voxel_size=m.voxel_size, picture=np.asarray(Image.open(f))), out)
        print("MADE", out, f"{len(m.vertices)} corners, {time.time() - t:.0f} s, most {torch.cuda.max_memory_allocated() / 1e9:.1f} GB", flush=True)
    except Exception as e:
        import traceback; traceback.print_exc(); failed = True; print("FAIL", f, str(e)[:200], "\nThe card was full: close other programs that use it, or write 512 in place of 1024 in the line." if "out of memory" in str(e) else "", flush=True)
    m = None; gc.collect(); torch.cuda.empty_cache()
sys.exit(failed)
