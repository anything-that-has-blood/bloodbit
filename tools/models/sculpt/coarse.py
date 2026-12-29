"""coarse.py FOLDER [SEED]: the whole form from cut.png with Pixal3D, as 3d/coarse.glb with the front to +z."""
import sys; from server import Comfy, Graph
work, seed = sys.argv[1], int((sys.argv[2:] or [42])[0]); g = Graph()
picture = g.add("LoadImage", image="cut.png"); near = g.add("ImageCropToMask", images=picture(), masks=g.add("InvertMask", mask=picture(1))(), width=1024, height=1024, pad_factor=1.1, grow_mask=0, background="#000000")
deep = g.add("MoGeInference", moge_model=g.add("LoadMoGeModel", model_name="moge_1_vitl_fp16.safetensors")(), image=near(), resolution_level=9, fov_x_degrees=0.0, batch_size=4, force_projection=True, apply_mask=True, refine_steps=3)
asked = g.add("Pixal3DConditioning", clip_vision_model=g.add("CLIPVisionLoader", clip_name="dino_v3_L_naf_fp32.safetensors")(), image=near(), camera_angle_x=g.add("MoGeGeometryToFOV", moge_geometry=deep(), axis="horizontal", unit="degrees")())
model = g.add("UNETLoader", unet_name="pixal3d_int8_convrot.safetensors", weight_dtype="default"); vae = g.add("VAELoader", vae_name="trellis_2_shape_vae_bf16.safetensors")


def guided(start, scale): return g.add("RescaleCFG", model=g.add("CFGOverride", model=model(), cfg=1.0, start_percent=start, end_percent=1.0)(), multiplier=scale)


def sampled(model, asked, latent, steps, scheduler): return g.add("KSampler", model=model(), positive=asked(0), negative=asked(1), latent_image=latent, seed=seed, steps=steps, cfg=7.5, sampler_name="euler", scheduler=scheduler, denoise=1.0)


cells = sampled(g.add("ModelSamplingSD3", model=guided(.667, .7)(), shift=5.0), asked, g.add("EmptyTrellis2LatentStructure", batch_size=1)(), 12, "normal")
stage = g.add("Trellis2ShapeStage", positive=asked(0), negative=asked(1), voxel=g.add("VaeDecodeStructureTrellis2", samples=cells(), vae=vae(), resolution="32")())
small = sampled(guided(.769, .5), stage, stage(2), 20, "normal")
stage = g.add("Trellis2UpsampleStage", positive=stage(0), negative=stage(1), shape_latent=small(), vae=vae(), target_resolution=1024)
raw = g.add("VaeDecodeShapeTrellis", samples=sampled(guided(.769, .5), stage, stage(2), 12, "simple")(), vae=vae())
g.add("SaveGLB", mesh=g.add("RemeshMesh", mesh=raw(), resolution=512, sign_mode="solid", sign_mode__fill=20.0, sign_mode__qef=False, band=1.0, project_back=0.0, fix_poles=False, smooth_iters=2, drop_small_components=.01, precluster_max_verts=20000000)(), filename_prefix="coarse")
with Comfy(work) as c: c.run(g, 3600); c.keep("coarse", "3d/coarse.glb")
