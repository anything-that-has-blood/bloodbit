#!/usr/bin/env bash
# The programs for the `sculpt` lines of `models.sh make`, 7 GB, into the folder of the first word. After a failure run it again: it goes on where it stopped. `models.sh get sculpt` calls it and fetches the models.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1"; G=$(cd "$1" && pwd -P); cd "$G"
export UV_CACHE_DIR=$G/uvcache UV_PYTHON_INSTALL_DIR=$G/python
if command -v uv > /dev/null; then uv() { command uv "$@"; }; else uv() { nix shell nixpkgs#uv -c uv "$@"; }; fi

[[ -d venv ]] || uv venv --python 3.12 venv
uv pip install --python venv/bin/python --no-deps --index-strategy unsafe-best-match --extra-index-url https://download.pytorch.org/whl/cu130 -r "$here/packages.lock"
[[ -d code ]] || git init -q code
git -C code fetch -q --depth 1 https://github.com/comfyanonymous/ComfyUI dfabfe4cdf6eba14610b4ecb5eae2e1cdda4856f
git -C code diff --quiet || git -C code checkout -q -- comfy comfy_extras
git -C code checkout -q FETCH_HEAD
git -C code apply "$here/direct3d.patch"
rm -rf uvcache; touch ready
