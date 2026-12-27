#!/usr/bin/env bash
# All that `models.sh make` needs for its `shape` and `rig` lines, 35 GB, into the folder of the first word. After a failure run it again: it goes on where it stopped.
# ARCH is the generation of the NVIDIA card when `nvidia-smi` cannot tell it (8.6 RTX 30, 8.9 RTX 40, 12.0 RTX 50). GCC is a folder with gcc 14, when that of the system is newer.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1"/{models,src,wheels}; G=$(cd "$1" && pwd -P); cd "$G"
export UV_CACHE_DIR=$G/uvcache UV_PYTHON_INSTALL_DIR=$G/python HF_HUB_DISABLE_XET=1
ARCH=${ARCH:-$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader | head -n 1)}
if [[ -z ${GCC:-} ]] && (( $(gcc -dumpversion | cut -d. -f1) > 14 )); then
  command -v nix > /dev/null || { echo "The compiler of NVIDIA wants gcc 14 or older. Name its folder: GCC=/path" >&2; exit 1; }
  GCC=$(nix build --no-link --print-out-paths nixpkgs#gcc14.out)
fi
if command -v uv > /dev/null; then uv() { command uv "$@"; }; else uv() { nix shell nixpkgs#uv -c uv "$@"; }; fi

copy_of() { [[ -d $3 ]] || git clone -q --recursive "$1" "$3"; git -C "$3" checkout -q "$2"; git -C "$3" submodule update -q --init --recursive; }
model() { "$G/venv/bin/python" -I - "$@" <<'P'
import sys
from huggingface_hub import snapshot_download
name, revision, folder, *skipped = sys.argv[1:]
print(snapshot_download(name, revision=revision, local_dir=folder, ignore_patterns=skipped))
P
}

[[ -d venv ]] || uv venv --python 3.12 venv
uv pip install --python venv/bin/python --no-deps --index-strategy unsafe-best-match --extra-index-url https://download.pytorch.org/whl/cu130 -r "$here/packages.lock"
packages=$G/venv/lib/python3.12/site-packages

copy_of https://github.com/IgorAherne/TRELLIS.2-stableprojectorz e7252619396546b93bf1a3e1f9f0406218e195a6 fork
git -C fork apply --check "$here/flex_gemm.patch" 2> /dev/null && git -C fork apply "$here/flex_gemm.patch"
copy_of https://github.com/JeffreyXiang/CuMesh.git 12289e1062f0603f2f0d0771b02e1395d247f26f src/CuMesh
copy_of https://github.com/JeffreyXiang/FlexGEMM.git 6dd94a859c26ee8246888502eada3dd8ad85532e src/FlexGEMM
if [[ ! -d src/o-voxel ]]; then
  cp -r fork/o-voxel src/o-voxel; rm -rf src/o-voxel/third_party/eigen; cp -r src/CuMesh/third_party/cubvh/third_party/eigen src/o-voxel/third_party/eigen
  sed -i -E "/-gencode=arch=/d; s/^os.environ\['TORCH_CUDA_ARCH_LIST'\].*/pass/" src/o-voxel/setup.py
fi

# The packages with code for the card are built here, without a network, for this card only.
cuda=$packages/nvidia/cu13
sed -i -E '/ rsqrtf?\((double|float) x\);/ s/;/ noexcept(true);/' "$cuda/include/crt/math_functions.h"
ln -sf libcudart.so.13 "$cuda/lib/libcudart.so"
build() {
  ls wheels/"$2"-*.whl > /dev/null 2>&1 && return
  local extra=(); [[ -n ${GCC:-} ]] && extra=(--setenv CC "$GCC/bin/gcc" --setenv CXX "$GCC/bin/g++"); [[ -d /nix ]] && extra+=(--ro-bind /nix /nix)
  bwrap --ro-bind /usr /usr --ro-bind /lib /lib --ro-bind /lib64 /lib64 --ro-bind /bin /bin --ro-bind /etc /etc --proc /proc --dev /dev --tmpfs /tmp --tmpfs /home --bind "$G" "$G" \
    --clearenv --setenv HOME /tmp --setenv PATH "$G/venv/bin:$cuda/bin:${GCC:+$GCC/bin:}/usr/bin" --setenv CUDA_HOME "$cuda" --setenv CPATH "$cuda/include" \
    --setenv TORCH_CUDA_ARCH_LIST "$ARCH" --setenv GPU_ARCHS "${ARCH/./}" --setenv NVCC_APPEND_FLAGS -allow-unsupported-compiler --setenv MAX_JOBS "${JOBS:-6}" "${extra[@]}" \
    --unshare-net --chdir "$G/src/$1" "$G/venv/bin/python" setup.py bdist_wheel -d "$G/wheels" > "$G/build-$2.log" 2>&1 || { tail -n 20 "$G/build-$2.log"; exit 1; }
}
build FlexGEMM flex_gemm; build CuMesh cumesh; build o-voxel o_voxel
uv pip install --python venv/bin/python --no-deps wheels/*.whl
mkdir -p "$packages/nvdiffrast"; touch "$packages/nvdiffrast/__init__.py"; cp "$here/uvraster.py" "$packages/nvdiffrast/torch.py"

model microsoft/TRELLIS.2-4B af44b45f2e35a493886929c6d786e563ec68364d models/trellis2
model microsoft/TRELLIS-image-large 25e0d31ffbebe4b5a97464dd851910efc3002d96 models/trellis1 "ckpts/ss_flow*" "ckpts/slat*" "ckpts/ss_enc*"
sed -i -E 's#"(microsoft/TRELLIS-image-large|\.\./trellis1)/ckpts/#"../trellis1/ckpts/#' models/trellis2/pipeline.json
model ZhengPeng7/BiRefNet ee8863f3d5a45cee9a24359528309b5b8b8ced06 models/birefnet "*.png" "*.jpg" "*.gif"
if [[ ! -d fork/MODELS/dinov3 ]]; then
  curl -fsSL -o dinov3.zip https://github.com/IgorAherne/TRELLIS.2-stableprojectorz/releases/download/extra-models/dinov3.zip
  venv/bin/python -I -c "import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" dinov3.zip fork/MODELS; rm dinov3.zip
fi

# The skeleton: SkinTokens looks for its models beside its own code.
copy_of https://github.com/VAST-AI-Research/SkinTokens.git 273b691d35989d71cd17ff2895fdc735097b92d1 rig
model VAST-AI/SkinTokens 79736cad0fd84de384d5eede659b4ebd24effe33 models/skintokens
model Qwen/Qwen3-0.6B c1899de289a04d12100db370d81485cdf75e47ca models/qwen3-0.6b "*.safetensors"
ln -sfn ../models/skintokens/experiments rig/experiments; mkdir -p rig/models; ln -sfn ../../models/qwen3-0.6b rig/models/Qwen3-0.6B
touch ready
