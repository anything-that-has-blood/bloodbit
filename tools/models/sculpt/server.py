"""Starts ComfyUI for the folder of one model, runs graphs in it and stops it."""
import glob, json, os, subprocess, sys, time, urllib.request, urllib.error
G = os.environ["MODELS_HOME"]; PORT = 8199; KEEP = 850; FULL = ("out of memory", "allocation on device", "failed to reserve")


class Graph:
    def __init__(self): self.nodes = {}

    def add(self, kind, **inputs):
        name = str(len(self.nodes) + 1); self.nodes[name] = {"class_type": kind, "inputs": {k.replace("__", "."): v for k, v in inputs.items()}}
        return lambda slot=0: [name, slot]

    def model(self, name): return self.add("Get3DComponents", model_3d=self.add("Load3DAdvanced", model_file=f"3d/{name}.glb", viewport_state="", width=1024, height=1024)())


def ask(path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    with urllib.request.urlopen(urllib.request.Request(f"http://127.0.0.1:{PORT}{path}", data, {"Content-Type": "application/json"}), timeout=600) as r: return json.loads(r.read() or b"null")


def tell(line):
    """For the log, and for the screen of the person who waits."""
    print(line, flush=True)
    if "TELL" in os.environ: os.write(int(os.environ["TELL"]), (line + "\n").encode())


def wait(need):
    """Until so many MiB of the card are free three times in a row."""
    calm = 0; told = time.time()
    while calm < 3:
        if time.time() - told > 300: told = time.time(); tell(f"{time.strftime('%H:%M')} waiting: {need} MiB of the card must be free, now {free} are")
        free = int(subprocess.run(["nvidia-smi", "--query-gpu=memory.free", "--format=csv,noheader,nounits"], capture_output=True, text=True).stdout.split()[0])
        calm = calm + 1 if free >= need else 0; time.sleep(2)


class Comfy:
    def __init__(self, work): self.work = work

    def __enter__(self): self.log = open(f"{self.work}/server.log", "w"); return self.start()

    def start(self):
        made = f"{self.work}/made"; own = os.path.dirname(os.path.abspath(__file__))
        self.server = subprocess.Popen([sys.executable, f"{own}/polite.py", f"{G}/code/main.py", "--listen", "127.0.0.1", "--port", str(PORT), "--disable-all-custom-nodes", "--offline", "--disable-cuda-malloc", "--reserve-vram", "1.2", "--vram-headroom", "1.8", "--input-directory", self.work, "--output-directory", made, "--temp-directory", made, "--database-url", "sqlite:///:memory:"], stdout=self.log, stderr=subprocess.STDOUT, cwd=f"{G}/code", env=os.environ | {"KEEP": str(KEEP << 20)})
        for _ in range(600):
            try: ask("/system_stats"); return self
            except (urllib.error.URLError, ConnectionError):
                if self.server.poll() is not None: sys.exit(f"ComfyUI did not start, see {self.log.name}")
                time.sleep(1)
        sys.exit("ComfyUI did not answer")

    def __exit__(self, *_):
        self.server.terminate()
        try: self.server.wait(20)
        except subprocess.TimeoutExpired: self.server.kill(); self.server.wait()

    def answer(self, job):
        """What the server made of the job, or nothing when something ended the server."""
        while self.server.poll() is None:
            try:
                if done := ask(f"/history/{job}").get(job): return done
            except (urllib.error.URLError, ConnectionError): self.server.wait(60)
            time.sleep(1)

    def run(self, graph, need=4600, tries=40):
        """When the card is full, the finished nodes stay in the server: the next try goes on after them. A server that somebody stopped starts again."""
        began = time.time(); most = need + 1200
        for _ in range(tries):
            try: job = ask("/prompt", {"prompt": graph.nodes})["prompt_id"]
            except urllib.error.HTTPError as e: sys.exit("REFUSED " + e.read().decode()[:3000])
            if not (done := self.answer(job)):
                if self.server.returncode not in (-15, -9): sys.exit(f"ComfyUI ended, see {self.log.name}")
                tell(f"{time.time() - began:.0f} s: something stopped ComfyUI, waiting for {need} MiB"); wait(need); self.start(); continue
            wrong = next((what for kind, what in done["status"]["messages"] if kind == "execution_error"), None)
            if not wrong: print(f"done in {time.time() - began:.0f} s", flush=True); return
            text = wrong["exception_message"]
            if not any(word in text.lower() for word in FULL): sys.exit(f"FAILED {wrong['node_type']}: {text[:1500]}")
            tell(f"{time.time() - began:.0f} s: the card was full in {wrong['node_type']}, waiting for {need} MiB"); ask("/free", {"unload_models": True}); wait(need); need = min(need + 400, most)
        sys.exit("the card stayed full")

    def keep(self, name, to):
        """The newest file of this name gets its place in the folder of the model."""
        os.replace(max(glob.glob(f"{self.work}/made/{name}_*"), key=os.path.getmtime), f"{self.work}/{to}")
