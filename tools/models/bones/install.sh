#!/usr/bin/env bash
# All that `models.sh make` needs for its `rig` lines, 9 GB, into the folder of the first word. After a failure run it again: it goes on where it stopped.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1/models"; G=$(cd "$1" && pwd -P); cd "$G"
export UV_CACHE_DIR=$G/uvcache UV_PYTHON_INSTALL_DIR=$G/python HF_HUB_DISABLE_XET=1
if command -v uv > /dev/null; then uv() { command uv "$@"; }; else uv() { nix shell nixpkgs#uv -c uv "$@"; }; fi

copy_of() { [[ -d $3 ]] || git clone -q --recursive "$1" "$3"; git -C "$3" checkout -q "$2"; git -C "$3" submodule update -q --init --recursive; }
model() { "$G/venv/bin/python" -I - "$@" <<'P'
import sys
from huggingface_hub import snapshot_download
name, revision, folder, *skipped = sys.argv[1:]
print(snapshot_download(name, revision=revision, local_dir=folder, ignore_patterns=skipped))
P
}

[[ -d venv ]] || uv venv --managed-python --python 3.12 venv
uv pip install --python venv/bin/python --no-deps --index-strategy unsafe-best-match --extra-index-url https://download.pytorch.org/whl/cu130 -r "$here/packages.lock"

# The skeleton: SkinTokens looks for its models beside its own code.
copy_of https://github.com/VAST-AI-Research/SkinTokens.git 273b691d35989d71cd17ff2895fdc735097b92d1 rig
model VAST-AI/SkinTokens 79736cad0fd84de384d5eede659b4ebd24effe33 models/skintokens
model Qwen/Qwen3-0.6B c1899de289a04d12100db370d81485cdf75e47ca models/qwen3-0.6b "*.safetensors"
ln -sfn ../models/skintokens/experiments rig/experiments; mkdir -p rig/models; ln -sfn ../../models/qwen3-0.6b rig/models/Qwen3-0.6B
rm -rf uvcache; touch ready
