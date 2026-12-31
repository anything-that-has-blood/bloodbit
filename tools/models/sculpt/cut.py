"""cut.py FOLDER PICTURE.png: the thing without its ground as cut.png."""
import sys; from PIL import Image; from server import Comfy, Graph
work = sys.argv[1]; Image.open(sys.argv[2]).convert("RGB").save(f"{work}/drawn.png"); g = Graph()
picture = g.add("LoadImage", image="drawn.png"); on = g.add("RemoveBackground", bg_removal_model=g.add("LoadBackgroundRemovalModel", bg_removal_name="birefnet_v2_dis5k_bf16.safetensors")(), image=picture())
g.add("SaveImage", images=g.add("JoinImageWithAlpha", image=picture(), alpha=g.add("InvertMask", mask=on())())(), filename_prefix="cut")
with Comfy(work) as c: c.run(g, 2500); c.keep("cut", "cut.png")
