"""polite.py MAIN.py WORDS...: runs ComfyUI so that KEEP bytes of the card stay free for the other programs, also when those grow."""
import os, runpy, sys, threading, time
KEEP = int(os.environ["KEEP"])


def watch():
    while not (torch := sys.modules.get("torch")) or not hasattr(torch, "cuda") or not torch.cuda.is_initialized(): time.sleep(.5)
    whole = torch.cuda.get_device_properties(0).total_memory
    while True:
        free, held = torch.cuda.mem_get_info()[0], torch.cuda.memory_reserved()
        if free < KEEP and held - torch.cuda.memory_allocated() > 1 << 26: torch.cuda.empty_cache(); free, held = torch.cuda.mem_get_info()[0], torch.cuda.memory_reserved()
        torch.cuda.set_per_process_memory_fraction(min(max((held + free - KEEP) / whole, .02), 1.0)); time.sleep(.1)


sys.argv = sys.argv[1:]; sys.path.insert(0, os.path.dirname(os.path.abspath(sys.argv[0]))); threading.Thread(target=watch, daemon=True).start(); runpy.run_path(sys.argv[0], run_name="__main__")
