#!/bin/sh
# Once, before the first run, on Linux and macOS: gets Blood when it is missing, and the two C libraries, NRI (graphics) and SDL (window, input, loudspeaker), ready made (tools/ready.sh).
# `sh tools/setup.sh blood` gets only Blood, which is enough for `tools/bit site` and the like.
# On Ubuntu: apt install clang git curl. On Arch: pacman -S clang git curl. On macOS: xcode-select --install
# Where no ready libraries are, or with READY=OFF, it builds them, and needs more:
# On Arch: pacman -S clang cmake ninja pkgconf wayland wayland-protocols libxkbcommon alsa-lib libpulse pipewire
# On Ubuntu: apt install clang cmake ninja-build pkg-config libwayland-dev wayland-protocols libxkbcommon-dev libegl-dev libasound2-dev libpulse-dev libpipewire-0.3-dev
# On macOS: brew install cmake ninja
set -e
cd "$(dirname "$0")/.."
BLOOD=0.0.27
export PATH="$HOME/.blood/bin:$PATH:$HOME/.blood/cmake/bin:$HOME/.blood/ninja/bin"
need() {
    missing=""
    for tool in "$@"; do command -v "$tool" >/dev/null || missing="$missing $tool"; done
    if [ -n "$missing" ]; then echo "Install first:$missing" >&2; exit 1; fi
}
need curl git
mkdir -p .tools
if ! command -v blood >/dev/null; then
    sh tools/fetch.sh "https://raw.githubusercontent.com/anomalyco/blood/v$BLOOD/tools/install/install.sh" 29e42b571c5a519500dd65a94a285d20ade25f9a953f78c935f139309b526251 .tools/install-blood.sh
    sh .tools/install-blood.sh --version $BLOOD
elif ! blood toolchain list | grep -qwF "$BLOOD"; then
    blood toolchain install $BLOOD
fi
. tools/env.sh
blood pkg fetch
[ "$1" != blood ] || exit 0
if ! sh tools/ready.sh parts; then
    echo "There are no ready C libraries for this source and this system, so they are built here."
    need cmake ninja c++
    [ "$(uname)" = Darwin ] || need pkg-config
    sh tools/nri.sh
    sh tools/sdl.sh
    sh tools/ready.sh mark
fi
[ "$(uname)" != Darwin ] || [ -f packages/gpu/vendor/moltenvk/libMoltenVK.dylib ] || sh tools/moltenvk.sh
echo "Ready. Try: sh tools/run.sh cube"
