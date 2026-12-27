"""cut.py OUT pictures...: the figure of each picture without what is behind it."""
import os, sys, torch; from PIL import Image; from torchvision import transforms as T; from transformers import AutoModelForImageSegmentation as M
G = os.environ["MODELS_HOME"]; m = M.from_pretrained(f"{G}/models/birefnet", trust_remote_code=True).eval().float()
to = T.Compose([T.Resize((1024, 1024)), T.ToTensor(), T.Normalize([.485, .456, .406], [.229, .224, .225])])
for f in sys.argv[2:]:
    im = Image.open(f).convert("RGB")
    with torch.no_grad(): a = m(to(im)[None])[-1].sigmoid()[0, 0]
    im.putalpha(T.ToPILImage()(a).resize(im.size)); im.save(os.path.join(sys.argv[1], os.path.basename(f))); print(f, flush=True)
