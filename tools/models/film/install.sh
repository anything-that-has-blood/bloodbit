#!/usr/bin/env bash
# All that `models.sh make` needs for its `film` lines, 14 GB, into the folder of the first word. After a failure run it again: it goes on where it stopped.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1/models" "$1/soma"; G=$(cd "$1" && pwd -P); cd "$G"
export UV_CACHE_DIR=$G/uvcache UV_PYTHON_INSTALL_DIR=$G/python HF_HUB_DISABLE_XET=1
if command -v uv > /dev/null; then uv() { command uv "$@"; }; else uv() { nix shell nixpkgs#uv -c uv "$@"; }; fi
[[ -d venv ]] || uv venv --python 3.12 venv
uv pip install --python venv/bin/python --no-deps --index-strategy unsafe-best-match --extra-index-url https://download.pytorch.org/whl/cu130 -r "$here/packages.lock"

[[ -d gem ]] || git clone -q https://github.com/NVlabs/GEM-X.git gem
git -C gem checkout -q 4aef1452e5df171deff4f293c08e643eb450981e
uv pip install --python venv/bin/python --no-deps ./gem
# Only its writer of BVH files.
[[ -d kimodo ]] || git clone -q https://github.com/nv-tlabs/kimodo.git kimodo
git -C kimodo checkout -q e1c219c99b4b94ba48be1fb6a1cbc64ecee4c954
ln -sf "$(venv/bin/python -c 'import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())')" venv/bin/ffmpeg

model() { "$G/venv/bin/python" -I - "$@" <<'P'
import sys
from huggingface_hub import snapshot_download
name, revision, folder, *only = sys.argv[1:]
print(snapshot_download(name, revision=revision, local_dir=folder, allow_patterns=only))
P
}
# The person in the video: GEM-X, NVIDIA Open Model License. What it makes is yours, also in a game that is sold.
model nvidia/GEM-X b111f2dcf3ebcf57965fd53499cb645dfa5ba25c models body_s240000.ckpt motion_native77_e774_s292175.ckpt motion_stats_raw.npz body_config.json body_video_native77.yaml vitpose.pth
# Its body: SOMA-X, Apache 2.0.
model nvidia/SOMA-X 3648707b69e1b1dcf14c473e30613266b786b9f1 soma SOMA_neutral.npz SOMA_template_rig.usda SOMA_procedural_transforms.json correctives_model.pt
# Finds the person: YOLOX, Apache 2.0.
if [[ ! -e models/yolox_humanart.onnx ]]; then
    curl -fL --progress-bar --retry 5 -C - -o yolox.zip https://download.openmmlab.com/mmpose/v1/projects/rtmposev1/onnx_sdk/yolox_x_8xb8-300e_humanart-a39d44ed.zip
    echo "1c6fccc5cd450eb563b1fe4eba13c9bdf9ea8263b6ae1cb3ada765aa4ebea2c7  yolox.zip" | sha256sum -c --quiet
    unzip -qjo yolox.zip "*/end2end.onnx" -d models; mv models/end2end.onnx models/yolox_humanart.onnx; rm yolox.zip
fi
sed 's/device: cpu/device: cuda:0/' models/body_video_native77.yaml > models/card.yaml
touch ready
