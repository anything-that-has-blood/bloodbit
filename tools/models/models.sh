#!/bin/sh
# Pictures, videos, 3D models, movements, sounds and songs from words, and movements from a video, with models that run on this computer. docs/art.md tells which way is for what.
#   sh tools/models/models.sh get [pictures|sounds|shapes|sculpt|moves|film]  fetches the programs and models once, into $BLOODBIT_MODELS or ~/.cache/bloodbit/models
#   sh tools/models/models.sh make LIST FOLDER [NAME...] makes what LIST says and FOLDER does not have yet, or only these
# It is no Blood: it only calls programs of others. They run without a network and see nothing but their own folder when `bwrap` is here.
set -e
tools=$(cd "$(dirname "$0")" && pwd)
home=${BLOODBIT_MODELS:-$HOME/.cache/bloodbit/models}
hub=https://huggingface.co

fetch() { # FILE SUM ADDRESS
    if [ ! -e "$home/$1" ]; then
        mkdir -p "$(dirname "$home/$1")"; echo "$1"
        curl -fL --progress-bar --speed-limit 1000 --speed-time 60 --retry 5 -C - -o "$home/$1.part" "$3"
        echo "$2  $home/$1.part" | sha256sum -c --quiet || { mv "$home/$1.part" "$home/$1.wrong"; echo "$1 is not the file that it was, see $home/$1.wrong" >&2; exit 1; }
        mv "$home/$1.part" "$home/$1"
    fi
}

get_drawing() {
    fetch sd.zip 1ad5020b26750e9002e33926f6bcf2f9b94e9c5c3c0e83c04da697ddec0c31e8 https://github.com/leejet/stable-diffusion.cpp/releases/download/master-1307-0a45f1e/sd-master-0a45f1e-bin-Linux-Ubuntu-24.04-x86_64-vulkan.zip
    [ -e "$home/sd/sd-cli" ] || { mkdir -p "$home/sd"; unzip -qj "$home/sd.zip" -d "$home/sd"; chmod +x "$home/sd/sd-cli"; }
    # Draws: FLUX.2 klein 4B, Apache 2.0.
    fetch klein.gguf 24a812e8f9b640e21c784164ea48571d8017ca22873696f4badeeabb006d509c $hub/unsloth/FLUX.2-klein-4B-GGUF/resolve/main/flux-2-klein-4b-Q8_0.gguf
    fetch qwen4b.gguf 002b8b61c298976afc2c9c3ca65f9dbb28deba22c4b6381853dfaa92b5690022 $hub/unsloth/Qwen3-4B-GGUF/resolve/main/Qwen3-4B-Q6_K.gguf
    fetch vaef2.safetensors 868fe7b343cc8f3a19dbcfcafbc3d5f888802be3f89bd81b65b3621a066ce8f3 $hub/Comfy-Org/flux2-klein-4B/resolve/main/split_files/vae/flux2-vae.safetensors
}

get_pictures() {
    get_drawing
    # Changes a pose: Qwen-Image-Edit 2511 with the Lightning LoRA, Apache 2.0.
    fetch qwenedit.gguf 07951f61941a81e236cbd4a9b6f250d49626b3ba518f260135bf2e01a87cf1c8 $hub/unsloth/Qwen-Image-Edit-2511-GGUF/resolve/main/qwen-image-edit-2511-Q4_K_M.gguf
    fetch qwenvl.gguf d16776dcd9a28d42758c2958ed3a752aabf20a305252cd64ff2be72b4a78c503 $hub/unsloth/Qwen2.5-VL-7B-Instruct-GGUF/resolve/main/Qwen2.5-VL-7B-Instruct-Q4_K_M.gguf
    fetch qwenvl-eyes.gguf 987dd0733033fb5dd9b124d1ca926ae865572e432384eee7618b2eec3e735e17 $hub/unsloth/Qwen2.5-VL-7B-Instruct-GGUF/resolve/main/mmproj-F16.gguf
    fetch qwenvae.safetensors a70580f0213e67967ee9c95f05bb400e8fb08307e017a924bf3441223e023d1f $hub/Comfy-Org/Qwen-Image_ComfyUI/resolve/main/split_files/vae/qwen_image_vae.safetensors
    fetch loras/qwen4.safetensors 22226e8d05d354bb356627d428809f5afd7819399b077238a2b70a82883a904f $hub/lightx2v/Qwen-Image-Edit-2511-Lightning/resolve/main/Qwen-Image-Edit-2511-Lightning-4steps-V1.0-bf16.safetensors
    # Moves: Wan 2.2, Apache 2.0. The small one stands, walks and burns, the large one fights.
    fetch umt5.gguf eaea358bb438c5d211721a4feecc162000e3636e9cb96f51e216f1f44ebd12ce $hub/city96/umt5-xxl-encoder-gguf/resolve/main/umt5-xxl-encoder-Q5_K_M.gguf
    fetch wan5b.gguf 355f6bee35c4c6cbd0f275112619fe8ac6f7b9b067b885723667b3bde29497c3 $hub/QuantStack/Wan2.2-TI2V-5B-GGUF/resolve/main/Wan2.2-TI2V-5B-Q6_K.gguf
    fetch vae22.safetensors e40321bd36b9709991dae2530eb4ac303dd168276980d3e9bc4b6e2b75fed156 $hub/QuantStack/Wan2.2-TI2V-5B-GGUF/resolve/main/VAE/Wan2.2_VAE.safetensors
    large=$hub/QuantStack/Wan2.2-I2V-A14B-GGUF/resolve/main
    fetch high14.gguf 8fc5f726ccf1214e43c6a599bdef1e63daf7fab06e71fb74081416c4b9ce200b $large/HighNoise/Wan2.2-I2V-A14B-HighNoise-Q4_K_S.gguf
    fetch low14.gguf 54e2313ef7fbb169e72ab1d7cecdc90a04db01097c86f9f39097b8caacea50fb $large/LowNoise/Wan2.2-I2V-A14B-LowNoise-Q4_K_S.gguf
    fetch vae21.safetensors 2fc39d31359a4b0a64f55876d8ff7fa8d780956ae2cb13463b0223e15148976b $large/VAE/Wan2.1_VAE.safetensors
    fast=$hub/lightx2v/Wan2.2-Distill-Loras/resolve/main/wan2.2_i2v_A14b
    fetch loras/high.safetensors 887c3bdeb74e83859c920438e16ca31f39ab18ce189abc5f0e36f8348c5bbb19 ${fast}_high_noise_lora_rank64_lightx2v_4step_1022.safetensors
    fetch loras/low.safetensors 8833bd4fd7c8eabebf0bc8ee5cfaf47f4f310ce116928a02c1adf8941dd4b0f1 ${fast}_low_noise_lora_rank64_lightx2v_4step_1022.safetensors
}

build() { # NAME ADDRESS REVISION FLAGS...: these two have no finished program, so it needs git, cmake, ninja, a C++ compiler, glslc and the headers of Vulkan and SPIR-V
    name=$1; address=$2; revision=$3; shift 3
    [ ! -e "$home/$name/ready" ] || return 0
    [ -d "$home/source/$name" ] || git clone -q "$address" "$home/source/$name"
    git -C "$home/source/$name" checkout -q "$revision"; git -C "$home/source/$name" submodule update -q --init --recursive --depth 1
    cmake -S "$home/source/$name" -B "$home/$name" -G Ninja -DCMAKE_BUILD_TYPE=Release "$@"; cmake --build "$home/$name"; touch "$home/$name/ready"
}

get_sounds() {
    build sa3 https://github.com/betweentwomidnights/sa3.cpp 872172dc24570d9e71f3d7a116e736585367b94e -DSA3_VULKAN=ON -DSA3_BUILD_SAT=ON
    build ace https://github.com/ServeurpersoCom/acestep.cpp dea01b490beb0a58dfd6d4b8d37bfb8392236176 -DGGML_VULKAN=ON
    # Sounds: Stable Audio 3 small sfx, Stability AI Community License: free, also in a game that is sold, up to one million dollars of revenue a year.
    sfx=stable-audio-3-small-sfx
    fetch sounds/$sfx-dit-0.5B-v1.0-F16.gguf 5927385381d7d675839f27923705bb536638d45c95e344309136d88a93b30436 $hub/thepatch/$sfx-GGUF/resolve/main/$sfx-dit-0.5B-v1.0-F16.gguf
    fetch sounds/$sfx-same-s-v1.0-F16.gguf e1854b7045a059f355639e0b92dd52a5f8701becb4a8a599035adb43124f4c89 $hub/thepatch/$sfx-GGUF/resolve/main/$sfx-same-s-v1.0-F16.gguf
    fetch sounds/$sfx-conditioner-v1.0-F32.gguf c4f253c47d8feadb236619b2fe72a5df9c6a99751382738ed4b96be7ad1bc517 $hub/thepatch/$sfx-GGUF/resolve/main/$sfx-conditioner-v1.0-F32.gguf
    fetch sounds/t5gemma-b-b-ul2-encoder-0.3B-v1.0-F16.gguf 26d7da5bdbe78b1bd11ac5e4b9b7a20ed43295bdd9eb3c1159b2cee004d9de43 $hub/thepatch/t5gemma-b-b-ul2-GGUF/resolve/main/t5gemma-b-b-ul2-encoder-0.3B-v1.0-F16.gguf
    fetch sounds/t5gemma-b-b-ul2-v1.0-vocab.gguf d58ef75568789d5d394a67231c853803bd24778d136aa0d1990210bcdd485d32 $hub/thepatch/t5gemma-b-b-ul2-GGUF/resolve/main/t5gemma-b-b-ul2-v1.0-vocab.gguf
    # Songs: ACE-Step 1.5, MIT.
    songs=$hub/Serveurperso/ACE-Step-1.5-GGUF/resolve/main
    fetch songs/acestep-v15-turbo-Q8_0.gguf 288f708a61cfc241013a98a62f98ba331f83fe34d0d3559acdd9b0f6a2f7cd6b $songs/acestep-v15-turbo-Q8_0.gguf
    fetch songs/acestep-5Hz-lm-1.7B-Q8_0.gguf 726f99a82f050b32ebc5c5e36acaa9d7acd06bfe5e579a62b00e0d0d6d0b7ec6 $songs/acestep-5Hz-lm-1.7B-Q8_0.gguf
    fetch songs/Qwen3-Embedding-0.6B-Q8_0.gguf 972f23255e46adfe744a0eb9a0039f3c63988f65753b0968d776e8b27168c321 $songs/Qwen3-Embedding-0.6B-Q8_0.gguf
    fetch songs/vae-BF16.gguf 0599862ac5d15cd308e1d2e368373aea6c02e25ebd1737ad4a4562a0901b0ef8 $songs/vae-BF16.gguf
}

get_sculpt() (
    get_drawing
    bash "$tools/sculpt/install.sh" "$home/sculpt"
    # The thing without its ground: BiRefNet 2, DINOv3 License.
    fetch sculpt/code/models/background_removal/birefnet_v2_dis5k_bf16.safetensors 173c6334faa6e6622a08fbc7ecc69187ccf797323006be9cd51aae31d85a18e1 $hub/Comfy-Org/BiRefNet-v2/resolve/main/background_removal/birefnet_v2_dis5k_bf16.safetensors
    # The whole form: Pixal3D and MoGe 1, MIT, with DINOv3. MoGe 2 and 3 are not for games that are sold.
    fetch sculpt/code/models/diffusion_models/pixal3d_int8_convrot.safetensors 4621eac3b715484f79303c7152af641fe0b2b14f4d0e3d394fd6922d00f955ec $hub/Comfy-Org/Pixal3D/resolve/main/diffusion_models/pixal3d_int8_convrot.safetensors
    fetch sculpt/code/models/vae/trellis_2_shape_vae_bf16.safetensors de0cb4949a76c59ee5c091a995a69bcc8c51d5aeda939f0c641a50d2a72341f4 $hub/Comfy-Org/Pixal3D/resolve/main/vae/trellis_2_shape_vae_bf16.safetensors
    fetch sculpt/code/models/clip_vision/dino_v3_L_naf_fp32.safetensors 4ad2ec4e0879a5b5b04cd97325cc37da954a7b6edca5170b86510f17f2b2290f $hub/Comfy-Org/Pixal3D/resolve/main/clip_vision/dino_v3_L_naf_fp32.safetensors
    fetch sculpt/code/models/geometry_estimation/moge_1_vitl_fp16.safetensors 34cab296d0474b02ab477fcef0cc3deee859f3edd4fd6f947d8ff096760a3d56 $hub/Comfy-Org/MoGe/resolve/main/geometry_estimation/moge_1_vitl_fp16.safetensors
    # The small forms: Direct3D-V3 1.1, MIT, with DINOv3.
    fetch sculpt/code/models/diffusion_models/direct3d_v3_1.1_512_int8_convrot.safetensors 97cd9133a051fe0b0d1035afac370ffaf572f5ec421a7f4a25c1c2fa2fa86f1f $hub/Comfy-Org/Direct3D-v3/resolve/main/diffusion_models/direct3d_v3_1.1_512_int8_convrot.safetensors
    fetch sculpt/code/models/diffusion_models/direct3d_v3_1.1_1024_int8_convrot.safetensors 036d920e714c7c55ccaa5a7562db935e2c312ee7f48babaf8f9061a1834a8c67 $hub/Comfy-Org/Direct3D-v3/resolve/main/diffusion_models/direct3d_v3_1.1_1024_int8_convrot.safetensors
    fetch sculpt/code/models/clip_vision/dino_v3_vit_h_bf16.safetensors a29ef35101a16966972a0d50732a6f3a608ff7cfffb2afa9bbe9007cb842cc53 $hub/Comfy-Org/Direct3D-v3/resolve/main/clip_vision/dino_v3_vit_h_bf16.safetensors
    # The colours: GameAsset-Tex-4B on FLUX.2 klein base 4B, Apache 2.0.
    fetch sculpt/code/models/diffusion_models/flux-2-klein-base-4b-fp8.safetensors 44bab3a86fe98b85d21dd2a4729ebdc3ae51fb8a39f76e457e18c724219e6840 $hub/black-forest-labs/FLUX.2-klein-base-4b-fp8/resolve/main/flux-2-klein-base-4b-fp8.safetensors
    fetch sculpt/code/models/loras/gameasset_tex_4b_lora_comfy.safetensors 8c1f6c7017d176176474f680b180451754117dcbaea8964bc1516441357c8772 $hub/GameAsset-dev/GameAsset-Tex-4B/resolve/main/comfyui/gameasset_tex_4b_lora_comfy.safetensors
    fetch sculpt/code/models/ultratex/empty_pos_4b.pt f3e8d48bd6c6c79b742a5a97c5736f0b6e20ab782d200de7f73cfcef59d40f36 $hub/GameAsset-dev/GameAsset-Tex-4B/resolve/main/comfyui/empty_pos_4b.pt
    fetch sculpt/code/models/ultratex/gameasset_tex_4b_decoder.pt b9a6e420cad87411d87920d4c6dca223f0ede854124f4d48aabfd0acdf7c43ec $hub/GameAsset-dev/GameAsset-Tex-4B/resolve/main/vae/gameasset_tex_4b_decoder.pt
    fetch sculpt/code/models/vae/flux2-vae.safetensors 868fe7b343cc8f3a19dbcfcafbc3d5f888802be3f89bd81b65b3621a066ce8f3 $hub/Comfy-Org/flux2-klein-4B/resolve/main/split_files/vae/flux2-vae.safetensors
    MODELS_HOME="$home/sculpt" "$home/sculpt/venv/bin/python" "$tools/sculpt/texture.py"
)

alone() { # FOLDER PROGRAM WORDS...: only FOLDER can be written, and there is no network
    where=$1; shift
    # Each of the three programs has its own version of the same libraries.
    own=${1#"$home"/}; own=$home/${own%%/*}
    libraries=$(find "$own" -name '*.so*' -exec dirname {} \; | sort -u | paste -sd:)
    if ! command -v bwrap >/dev/null; then (cd "$where" && LD_LIBRARY_PATH="$libraries" "$@"); return; fi
    set -- --setenv LD_LIBRARY_PATH "$libraries" --chdir "$where" "$@"
    [ ! -d /nix ] || set -- --ro-bind /nix /nix "$@"
    for one in lib lib64 bin sbin; do set -- --symlink "usr/$one" "/$one" "$@"; done
    bwrap --die-with-parent --unshare-net --unshare-pid --ro-bind /usr /usr --ro-bind /etc /etc --ro-bind /sys /sys --dev-bind /dev /dev --proc /proc --tmpfs /tmp --ro-bind "$home" "$home" --ro-bind "$tools" "$tools" --bind "$folder" "$folder" "$@"
}

# A 3D model from one picture: the thing without its ground, its shape, then a file with triangles and pictures. `words` are the count of triangles and the side of the picture.
kit=shapes
learned() { # SCRIPT OUT IN: Python with the packages of `get shapes`, or of what `kit` names, without a network
    shapes=$(cd "$home/$kit" && pwd -P); case $size in 512) detail=512 ;; 1536) detail=1536_cascade ;; *) detail=1024_cascade ;; esac
    script=$1; out=$2; shift 2
    set -- "$shapes/venv/bin/python" "$tools/$kit/$script" "$out" "$@"
    set -- env TELL=4 MODELS_HOME="$shapes" HF_HUB_OFFLINE=1 MALLOC_ARENA_MAX=2 MALLOC_MMAP_THRESHOLD_=1048576 KIND="$detail" SEED="$seed" FACES="${words%% *}" TEX="${words##* }" "$@"
    if ! command -v bwrap >/dev/null; then "$@"; return; fi
    for one in /nix /run/opengl-driver; do [ ! -d "$one" ] || set -- --ro-bind "$one" "$one" "$@"; done
    for one in lib lib64 bin sbin; do set -- --symlink "usr/$one" "/$one" "$@"; done
    bwrap --die-with-parent --unshare-net --unshare-pid --ro-bind /usr /usr --ro-bind /etc /etc --ro-bind /sys /sys --dev-bind /dev /dev --proc /proc --tmpfs /tmp --setenv HOME /tmp --bind "$shapes" "$shapes" --ro-bind "$tools" "$tools" --bind "$folder" "$folder" "$@"
}
shape() {
    case $words in *" "*) ;; *) words="${words:-20000} 1024" ;; esac
    work=$folder/$name; mkdir -p "$work/cut" "$work/shape" "$work/glb"
    learned cut.py "$work/cut" "$folder/$from.png" && learned solid.py "$work/shape" "$work/cut/$from.png" && learned bake.py "$work/glb" "$work/shape/$from.pt" && mv "$work/glb/$from.glb" "$folder/$name.glb" && rm "$work/shape/$from.pt"
}

# A line for the log, and for the person who waits too.
tell() { echo "$1"; echo "$1" >&4; }

# Waits until no other job of these tools has the card and MIB of its memory are free, then runs. A card that became full on the way costs one more try, not the job.
card() { # MIB PROGRAM WORDS...
    need=$1; shift; command -v nvidia-smi >/dev/null || { "$@"; return; }
    mkdir -p "$HOME/.cache/bloodbit"; exec 9> "$HOME/.cache/bloodbit/card.lock"; flock -n 9 || { tell "waiting: another job of these tools has the card"; flock 9; }; try=0; told=0
    while :; do
        calm=0; while [ $calm -lt 3 ]; do
            free=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits | head -n 1); if [ "$free" -ge "$need" ]; then calm=$((calm + 1)); else calm=0; flock -u 9; now=$(date +%s); [ $((now - told)) -lt 300 ] || { tell "$(date +%H:%M) waiting: $need MiB of the card must be free, now $free are"; told=$now; }; sleep 5; flock 9; fi; sleep 2
        done
        before=$(wc -c < "$folder/$name.log"); "$@" 2>&1; done=$?; try=$((try + 1))
        [ $done != 0 ] && [ $try -lt 9 ] || break
        case $done in 137|143) ;; *) tail -c "+$((before + 1))" "$folder/$name.log" | grep -qiE 'out of memory|OutOfMemory|OutOfDeviceMemory|workspace allocation|capacity check|stayed full' || break ;; esac  # 137 and 143: another program stopped it, to keep the card free
        tell "the card was full, try $try"; sleep 20
    done
    exec 9>&-; return $done
}

# A 3D model with the detail of its picture. `size` is the count of its triangles, `seed` the side of its pictures. The folder of its name keeps the work of each step, and a step whose work is there is left out.
sculpt() {
    [ "$seed" -gt 1 ] || seed=4096; kit=sculpt; work=$folder/$name; mkdir -p "$work/3d"; triangles=$size; side=$seed
    step white.png 2500 learned cut.py "$work" "$folder/$from.png" && step clay.png 4600 clay white.png clay.png && step 3d/coarse.glb 3600 learned coarse.py "$work" && step angle 0 learned angle.py "$work" && step top-coat.png 3600 learned paint.py "$work" coarse || return 1
    for one in left back right top; do step $one.png 4600 clay $one-coat.png $one.png || return 1; done
    step 3d/fine.glb 3000 learned fine.py "$work" && step 3d/light.glb 3300 learned light.py "$work" "$triangles" "$side" && step 3d/painted.glb 3600 learned paint.py "$work" fine "$side" && learned bake.py "$work" "$folder/$name.glb" "$side" && rm -rf "$work/made"
}
step() { # FILE MIB PROGRAM WORDS...: 0 is a step that does not need the card
    [ ! -e "$work/$1" ] || return 0
    result=$1; memory=$2; shift 2; started=$(date +%s); tell "== $result"
    if [ "$memory" = 0 ]; then "$@"; else card "$memory" "$@"; fi && [ -e "$work/$result" ] && tell "== $result: $(( $(date +%s) - started )) s"
}
clay() { # PICTURE RESULT: the same thing in grey clay, where each small form has its own light and shadow
    before=$(od -An -tu4 --endian=big -j16 -N8 "$work/$1"); after=$work/$2; rm -f "$work/new.png"; set -- $before "$1"
    alone "$folder" "$home/sd/sd-cli" --offload-to-cpu --max-vram -1.8 --attn-type flash --cfg-scale 1 --steps 4 --sampling-method euler --diffusion-model "$home/klein.gguf" --vae "$home/vaef2.safetensors" --llm "$home/qwen4b.gguf" -W "$1" -H "$2" -r "$work/$3" --seed 1 -p "$(cat "$tools/sculpt/clay.txt")" -o "$work/new.png"; ended=$?
    [ -e "$work/new.png" ] || return $ended; mv "$work/new.png" "$after"
}

# A skeleton with fingers for a mesh. `size` is the way of the weights, `words` the triangles of a new skin, or nothing to keep the old one.
rig() {
    work=$folder/$name; mkdir -p "$work"; rm -f "$work/$name.rig.npz"; cp "$folder/$from.glb" "$work/$name.glb"
    [ -z "$words" ] || BLOODBIT_MODELS="$home" blender -b --factory-startup --python-exit-code 1 -P "$tools/evened.py" -- "$folder/$from.glb" "$work/$name.glb" --triangles $words || return 1
    rm -f "$work/$name.bones.npz"; card 3500 learned rig.py "$work" "$work/$name.glb" && learned legged.py "$work" "$work/$name.glb" || return 1
    [ -e "$work/$name.rig.npz" ] || card 3500 learned rig.py "$work" "$work/$name.glb" || return 1
    blender -b --factory-startup --python-exit-code 1 -P "$tools/skinned.py" -- "$work/$name.glb" "$work/$name.rig.npz" "$folder/$name.glb" --weights "${size:-clean}"
}

# Gives a creature that `rig` made its clips. `size` is the pace, more than 1 is slower.
acts() { blender -b --factory-startup --python-exit-code 1 -P "$tools/acts.py" -- "$folder/$from.glb" "$folder/$name.glb" --pace "${size:-1}"; }

# Turns a creature to the front, before its bones are made. `size` is the angle, or nothing when the tool shall find it.
straight() { blender -b --factory-startup --python-exit-code 1 -P "$tools/straight.py" -- "$folder/$from.glb" "$folder/$name.glb" ${size:+--turn "$size"}; }

# The clip of a person from a sentence, for `tools/bit add NAME.glb --onto hero`. `from` is `round` for what goes on for ever, `once` for what has an end, `size` the seconds. `animal` makes NAME.poses for four legs.
say() {
    if [ "$from" = animal ]; then kit=moves; learned beast.py "$folder/$name.poses" "$size" "$words"; done=$?; kit=shapes; return $done; fi
    case $from in round) way= ;; once) way="--once --stay" ;; *) echo "say: round, once or animal, not $from"; return 1 ;; esac
    (kit=moves; learned say.py "$folder/$name.bvh" "$size" "$words") && blender -b --factory-startup --python-exit-code 1 -P "$tools/walked.py" -- "$folder/$name.bvh" "$folder/$name.glb" --name "$name" $way
}

# The clip of a person from a video, for `tools/bit add NAME.glb --onto hero`. `from` is `round` or `once` as for `say`, `size` the seconds and `seed` where they begin, `words` the video, in FOLDER or with its whole path.
film() {
    case $from in round) way= ;; once) way="--once --stay" ;; *) echo "film: round or once, not $from"; return 1 ;; esac
    case $words in /*) video=$words ;; *) video=$folder/$words ;; esac
    [ -f "$video" ] || { echo "film: there is no $video"; return 1; }
    cp "$video" "$folder/$name.taken"; kit=film; card 4600 learned film.py "$folder/$name.bvh" "$folder/$name.taken" "$size" "$seed"; done=$?; kit=shapes; rm -f "$folder/$name.taken"; [ $done = 0 ] || return $done
    blender -b --factory-startup --python-exit-code 1 -P "$tools/walked.py" -- "$folder/$name.bvh" "$folder/$name.glb" --name "$name" $way
}

# The end of a list: a mesh with its bones and clips as NAME.model for a game. `size` is the height in metres, after `animal` or `human` for a mesh without bones; `words` are the names of the clips.
figure() {
    from=$folder/$from.glb; tall=$size; set --
    case $size in animal|human) tall=$seed; set -- --rig "$size"; blender -b --factory-startup --python-exit-code 1 -P "$tools/straight.py" -- "$from" "$folder/$name-straight.glb" || return 1; from=$folder/$name-straight.glb ;; esac
    known="--author ${AUTHOR:-unknown} --licence ${LICENCE:-unknown}"
    "$tools/../bit" add "$from" --name "$name" --to "$folder" --height "$tall" "$@" $known --made "generated by tools/models/models.sh" --no-look || return 1
    for clip in $words; do
        for made in "$folder/$clip.glb" "$folder/$clip.poses" ''; do [ ! -e "$made" ] || break; done
        [ -n "$made" ] || { echo "$name: there is no $clip.glb and no $clip.poses in $folder"; return 1; }
        "$tools/../bit" add "$made" --onto "$folder/$name.model" --to "$folder" $known --no-look || return 1
    done
}

GREEN="Plain flat pure green background, no shadow, no text."
STILL="Flat plain green background, fixed camera."
# The program sometimes crashes while it closes, after the picture is saved.
picture() { alone "$folder" "$home/sd/sd-cli" --offload-to-cpu --max-vram -1.8 --attn-type flash --cfg-scale 1 --steps 4 --sampling-method euler "$@" || { ended=$?; grep -q 'save result image 0 .*(success)' "$folder/$name.log" || return $ended; }; }

draw() { picture --diffusion-model "$home/klein.gguf" --vae "$home/vaef2.safetensors" --llm "$home/qwen4b.gguf" -W "${size%x*}" -H "${size#*x}" -p "$words" --seed "$from" -o "$name.png"; }
change() {
    picture --diffusion-model "$home/qwenedit.gguf" --vae "$home/qwenvae.safetensors" --llm "$home/qwenvl.gguf" --llm_vision "$home/qwenvl-eyes.gguf" --model-args qwen_image_zero_cond_t=true --lora-model-dir "$home/loras" --flow-shift 3 \
        -W "$size" -H "$size" -r "$folder/$from.png" --seed "$seed" -o "$name.png" -p "$words Same character, same clothes, same colors, same size, same pixel art style, full body. Exact side view, faces right. $GREEN<lora:qwen4:1>"
}
move() {
    alone "$folder/$name" "$home/sd/sd-cli" -M vid_gen --diffusion-model "$home/wan5b.gguf" --vae "$home/vae22.safetensors" --t5xxl "$home/umt5.gguf" --offload-to-cpu --attn-type flash --vae-tiling \
        -i "$folder/$from.png" -W "$size" -H "$size" --video-frames 33 --fps 24 --steps 20 --cfg-scale 5 --sampling-method euler --flow-shift 5 --seed "$seed" -o "f_%03d.png" -p "$words" \
        -n "blurry, text, watermark, camera movement, zoom, background scenery, shadow, extra limbs, two characters, static picture"
}
attack() {
    alone "$folder/$name" "$home/sd/sd-cli" -M dgl --script "$tools/attack.dgl" --dgl-arg first_frame_path="$folder/$from.png" --dgl-arg prompt="$words" --dgl-arg output_path=frames.npy --dgl-arg seed="$seed" \
        --dgl-arg model_path="$home/low14.gguf" --dgl-arg high_model_path="$home/high14.gguf" --dgl-arg text_path="$home/umt5.gguf" --dgl-arg vae_path="$home/vae21.safetensors" --dgl-arg lora_paths="[\"$home/loras/low.safetensors\"]" --dgl-arg high_lora_paths="[\"$home/loras/high.safetensors\"]" \
        --dgl-arg negative_prompt="splash, water, sparks, particles, dust, smoke, blurry, text, camera movement, zoom, two characters, extra weapon, static picture"
}
# On the processor, so that it can run beside the pictures.
sound() { for take in 1 2 3; do VK_ICD_FILENAMES=/dev/null alone "$folder" "$home/sa3/bin/sa3-generate" --model small-sfx --encoding f16 --models-dir "$home/sounds" --prompt "$words" --duration "$from" --steps 8 --seed $take --threads 6 --out "$name-$take.wav" || return 1; done; }
song() {
    printf '{ "lm_model": "acestep-5Hz-lm-1.7B-Q8_0.gguf", "synth_model": "acestep-v15-turbo-Q8_0.gguf", "caption": "%s", "lyrics": "[Instrumental]", "bpm": %s, "duration": %s, "seed": 7, "output_format": "wav16", "inference_steps": 8, "guidance_scale": 1.0, "shift": 3.0 }\n' "$words" "$size" "$from" > "$folder/$name.json"
    alone "$folder" "$home/ace/ace-lm" --models "$home/songs" --request "$name.json" &&
    alone "$folder" "$home/ace/ace-synth" --models "$home/songs" --request "${name}0.json" &&
    mv "$folder/${name}00.wav" "$folder/$name-1.wav"
}

make() { # LIST FOLDER NAME...
    list=$1; mkdir -p "$2"; folder=$(cd "$2" && pwd); shift 2; only=" $* "
    while IFS='|' read -r kind name from size words <&3; do
        case $kind in ''|'#'*) continue ;; esac
        name=$(echo $name); from=$(echo $from); size=$(echo $size); words=${words# }
        kind=$(echo $kind); seed=${size#* }; [ "$seed" != "$size" ] || case $kind in film) seed=0 ;; *) seed=1 ;; esac; size=${size%% *}
        [ "$only" = "  " ] || case $only in *" $name "*) ;; *) continue ;; esac
        began=$(date +%s); kit=shapes
        case $kind in move) result=$name/f_032.png ;; attack) result=$name/frames.npy ;; sound|song) result=$name-1.wav ;; shape|sculpt|straight|rig|acts|say|film) result=$name.glb; [ "$from" != animal ] || result=$name.poses ;; figure) result=$name.model ;; *) result=$name.png ;; esac
        [ "$only" != "  " ] || [ ! -e "$folder/$result" ] || continue
        case $kind in
            stand) "$tools/../bit" sprites stand "$folder/$from.png" "$folder/$name.png" "$size" ;;
            move|attack) mkdir -p "$folder/$name"; case $words in *background*) ;; *) words="$words $STILL" ;; esac; $kind > "$folder/$name/log" 2>&1 < /dev/null || { tail -5 "$folder/$name/log" >&2; echo "$name failed" >&2; exit 1; } ;;
            draw) card 4600 draw > "$folder/$name.log" 2>&1 < /dev/null || { tail -5 "$folder/$name.log" >&2; echo "$name failed" >&2; exit 1; } ;;
            change|sound|song|shape|sculpt|straight|rig|acts|say|film|figure) $kind > "$folder/$name.log" 2>&1 < /dev/null || { tail -5 "$folder/$name.log" >&2; echo "$name failed" >&2; exit 1; } ;;
            *) echo "I do not know \`$kind\`. These there are: draw, stand, change, move, attack, shape, sculpt, straight, rig, acts, say, film, figure, sound, song" >&2; exit 1 ;;
        esac
        echo "$kind $name: $(( $(date +%s) - began )) s"
    done 3< "$list" 4>&2
}

case $1 in
    get) case $2 in pictures) get_pictures ;; sounds) get_sounds ;; shapes) bash "$tools/shapes/install.sh" "$home/shapes" ;; sculpt) get_sculpt ;; moves|film) bash "$tools/$2/install.sh" "$home/$2" ;; '') get_pictures; get_sounds ;; *) echo "get pictures, get sounds, get shapes, get sculpt, get moves or get film" >&2; exit 1 ;; esac; echo "ready: all of it is in $home. Next: \`sh tools/models/models.sh make LIST FOLDER\`" ;;
    make) [ $# -ge 3 ] || { echo "make LIST FOLDER [NAME...]" >&2; exit 1; }; shift; make "$@" ;;
    *) sed -n '2,5s/^# *//p' "$0"; exit 1 ;;
esac
