"""solid.py FOLDER [STEPS] [POINTS] [SEED]: the whole shape of cut.png with its small forms by Kandinsky3D, as 3d/whole.glb. More STEPS make single scales, more POINTS make smaller forms.
The two sampled stages stay as 3d/form.pt and 3d/forms.pt: after a stop the work goes on from there. Only one block of the large model lies on the card at a time, so 5 GB are enough. The model presses each picture into a square, so the thing gets a square ground first."""
import os; os.environ.setdefault("PYTORCH_ALLOC_CONF", "expandable_segments:True")
import sys, time, torch, trimesh; from contextlib import contextmanager; from PIL import Image; from torch.nn.utils.stateless import _reparametrize_module as lent
G = os.environ["MODELS_HOME"]; sys.path.insert(0, f"{G}/code")
from kandinsky3d.nn.vae import mesh_extract; from kandinsky3d.ops.mesh import simplify; from kandinsky3d.pipeline import Kandinsky3DPipeline; from kandinsky3d.utils.torch_utils import leave_room
work = sys.argv[1]; steps, points, seed = (int(given) for given in (sys.argv[2:] + ["30", "32768", "42"][len(sys.argv) - 2:])); began = time.time(); FACES = 6_000_000
say = lambda what: print(f"{time.time() - began:.0f} s {what}, most {torch.cuda.max_memory_allocated() / 1e9:.1f} GB", flush=True)


def by_turns(block):
    """The block brings its weights to the card for each call and takes them away again."""
    held = {name: part.pin_memory() for name, part in (*block.named_parameters(), *block.named_buffers())}; call = block.forward

    def forward(*given, **named):
        with lent(block, {name: part.cuda(non_blocking=True) for name, part in held.items()}): return call(*given, **named)
    block.forward = forward


class Small(Kandinsky3DPipeline):
    @contextmanager
    def _stage(self, name):
        torch.cuda.empty_cache(); leave_room()
        if name != "transformer":
            with super()._stage(name) as model: yield model
        else:
            model = self._model(name)
            for block in model.flow.blocks: by_turns(block)
            with lent(model, {name: part.cuda() for name, part in (*model.named_parameters(), *model.named_buffers()) if not name.startswith("flow.blocks.")}): yield model
        say(name)

    def _sample(self, name, *given, **named):
        kept = f"{work}/3d/{'forms' if name == 'transformer' else 'form'}.pt"
        if not os.path.exists(kept): torch.save(super()._sample(name, *given, **named).cpu(), f"{work}/new.pt"); os.replace(f"{work}/new.pt", kept)
        return torch.load(kept, weights_only=True).cuda()


os.makedirs(f"{work}/3d", exist_ok=True); first = mesh_extract.SparseFieldMeshExtractor.__init__
mesh_extract.SparseFieldMeshExtractor.__init__ = lambda self, *given, **named: first(self, *given, **named | {"max_points": 1 << 18})
cut = Image.open(f"{work}/cut.png").convert("RGBA"); square = Image.new("RGBA", (max(cut.size),) * 2); square.paste(cut, ((square.width - cut.width) // 2, (square.height - cut.height) // 2))
v, f, _ = Small(f"{G}/models/geometry", image_encoder=f"{G}/models/eyes", offload="disk", local_files_only=True)(square, seed=seed, steps=steps, coarse_steps=20, guidance_scale=3.0, num_tokens=points)
say(f"{len(f)} triangles"); torch.cuda.empty_cache(); leave_room(); v, f = simplify(v.cuda(), f.cuda(), FACES) if len(f) > FACES else (v, f)
trimesh.Trimesh(v.cpu().numpy(), f.cpu().numpy(), process=False).export(f"{work}/new.glb"); os.replace(f"{work}/new.glb", f"{work}/3d/whole.glb"); say(f"{len(f)} triangles in 3d/whole.glb")
