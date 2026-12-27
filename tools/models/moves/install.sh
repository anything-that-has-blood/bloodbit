#!/usr/bin/env bash
# All that `models.sh make` needs for its `say` lines, 9 GB, into the folder of the first word. After a failure run it again: it goes on where it stopped.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1/models"; G=$(cd "$1" && pwd -P); cd "$G"
export UV_CACHE_DIR=$G/uvcache UV_PYTHON_INSTALL_DIR=$G/python HF_HUB_DISABLE_XET=1
if command -v uv > /dev/null; then uv() { command uv "$@"; }; else uv() { nix shell nixpkgs#uv -c uv "$@"; }; fi
[[ -d venv ]] || uv venv --python 3.12 venv
uv pip install --python venv/bin/python --no-deps --index-strategy unsafe-best-match --extra-index-url https://download.pytorch.org/whl/cu130 -r "$here/packages.lock"

[[ -d kimodo ]] || git clone -q https://github.com/nv-tlabs/kimodo.git kimodo
git -C kimodo checkout -q e1c219c99b4b94ba48be1fb6a1cbc64ecee4c954
PATH=$G/venv/bin:$PATH uv pip install --python venv/bin/python --no-deps ./kimodo/MotionCorrection

model() { "$G/venv/bin/python" -I - "$@" <<'P'
import sys
from huggingface_hub import snapshot_download
name, revision, folder = sys.argv[1:]
print(snapshot_download(name, revision=revision, local_dir=folder, ignore_patterns=["*.mp4", "*.svg"]))
P
}
# Moves: Kimodo, NVIDIA Open Model License. What it makes is yours, also in a game that is sold.
model nvidia/Kimodo-SOMA-RP-v1.2 0e3c89024d896064b6851201373f7834784a386b models/Kimodo-SOMA-RP-v1.2
# Reads the sentence: a small Qwen that learned to answer like the large model of Kimodo, which needs an account. Both Apache 2.0.
model Qwen/Qwen3-Embedding-0.6B 97b0c614be4d77ee51c0cef4e5f07c00f9eb65b3 models/Qwen/Qwen3-Embedding-0.6B
model ubaada/kimodo-qwen3-0.6b-adapter 96a6b9eb31a396d2c3600e874cada0a82a0ea94d models/reader
touch ready
