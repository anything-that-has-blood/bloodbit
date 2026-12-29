"""cut.py FOLDER PICTURE.png: the thing without its ground as cut.png, and on white as white.png."""
import os, sys; from PIL import Image; from server import Comfy, Graph
work = sys.argv[1]; Image.open(sys.argv[2]).convert("RGB").save(f"{work}/drawn.png"); g = Graph()
picture = g.add("LoadImage", image="drawn.png"); on = g.add("RemoveBackground", bg_removal_model=g.add("LoadBackgroundRemovalModel", bg_removal_name="birefnet_v2_dis5k_bf16.safetensors")(), image=picture())
g.add("SaveImage", images=g.add("JoinImageWithAlpha", image=picture(), alpha=g.add("InvertMask", mask=on())())(), filename_prefix="cut")
with Comfy(work) as c: c.run(g, 2500); c.keep("cut", "cut.png")
cut = Image.open(f"{work}/cut.png").convert("RGBA"); white = Image.new("RGBA", cut.size, "white"); white.alpha_composite(cut); white.convert("RGB").save(f"{work}/new.png"); os.replace(f"{work}/new.png", f"{work}/white.png")
