#!/usr/bin/env bash
# The program of Kandinsky3D for the `shape` and `sculpt` lines of `models.sh make`, 7 GB, into the folder of the first word. After a failure run it again: it goes on where it stopped. `models.sh get shapes` calls it and fetches the models.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1"; G=$(cd "$1" && pwd -P); cd "$G"
export UV_CACHE_DIR=$G/uvcache UV_PYTHON_INSTALL_DIR=$G/python
if command -v uv > /dev/null; then uv() { command uv "$@"; }; else uv() { nix shell nixpkgs#uv -c uv "$@"; }; fi

[[ -d code ]] || git init -q code
git -C code fetch -q --depth 1 https://github.com/visualbruno/ComfyUI-Kandinsky3D 1bf1fd31e2ea0591b130a5b61694099c5a853688
git -C code diff --quiet || git -C code checkout -q -- kandinsky3d
git -C code checkout -q FETCH_HEAD
git -C code apply "$here/kandinsky.patch"
[[ -d venv ]] || uv venv --managed-python --python 3.13 venv
uv pip install --python venv/bin/python --no-deps --index-strategy unsafe-best-match --extra-index-url https://download.pytorch.org/whl/cu128 -r "$here/packages.lock"
uv pip install --python venv/bin/python --no-deps code/wheels/linux/*.whl code/wheels/linux/torch2.11.cu128/*.whl
rm -rf uvcache; touch ready
