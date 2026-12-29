"""fine.py FOLDER [SEED]: 3d/coarse.glb gets the small forms of clay.png, left.png, back.png, right.png and top.png with Direct3D-V3, as 3d/fine.glb. Each stage keeps its shape as 3d/SIZE.glb: after a stop the work goes on from the last one."""
import os, sys; from server import Comfy, Graph
work, seed = sys.argv[1], int((sys.argv[2:] or [2026])[0]); PARTS, STEPS, SIZES = 3, 15, (512, 1024)


def stage_of(size, before):
    g = Graph(); know = g.add("LoadBackgroundRemovalModel", bg_removal_name="birefnet_v2_dis5k_bf16.safetensors"); views = {}
    for side, name in (("front", "clay"), ("left", "left"), ("back", "back"), ("right", "right"), ("top", "top")):
        picture = g.add("LoadImage", image=f"{name}.png"); views |= {f"{side}_image": picture(), f"{side}_mask": g.add("RemoveBackground", bg_removal_model=know(), image=picture())()}
    stage = g.add("Direct3DV3Conditioning", clip_vision=g.add("CLIPVisionLoader", clip_name="dino_v3_vit_h_bf16.safetensors")(), resolution=str(size), mesh=g.model(before)(), **views)
    model = g.add("UNETLoader", unet_name=f"direct3d_v3_1.1_{size}_int8_convrot.safetensors", weight_dtype="default")
    model = g.add("CFGOverride", model=model(), cfg=4.0, start_percent=.1, end_percent=.9); made = None
    for first in range(0, STEPS, STEPS // PARTS):  # in parts, so that a full card costs only one of them
        last = first + STEPS // PARTS; more = last < STEPS
        made = g.add("KSamplerAdvanced", model=model(), positive=stage(0), negative=stage(1), latent_image=made() if first else stage(2), add_noise="disable" if first else "enable", noise_seed=seed + first, steps=STEPS, start_at_step=first, end_at_step=last, return_with_leftover_noise="enable" if more else "disable", cfg=1.0, sampler_name="lcm", scheduler="simple")
    g.add("SaveGLB", mesh=g.add("Direct3DV3Decode", samples=made())(), filename_prefix="stage"); return g


before = "coarse"
for size in SIZES:
    now = "fine" if size == SIZES[-1] else str(size)
    if not os.path.exists(f"{work}/3d/{now}.glb"):
        with Comfy(work) as c: c.run(stage_of(size, before), 3000); c.keep("stage", f"3d/{now}.glb")
    before = now
