#!/bin/sh
# Gets the engine, Blood and the libraries when they are missing or when the game names a newer engine. `run.sh` and `make` call it each time.
set -e
cd "$(dirname "$0")"
wanted=$(git rev-parse :./bloodbit)
# The engine without the models, sounds and pictures of its examples: a tenth of it. `git -C bloodbit sparse-checkout disable` gets them too.
lighter() {
    git submodule -q init bloodbit
    inside=$(git rev-parse --show-prefix)bloodbit
    [ ! -d "$(git rev-parse --git-dir)/modules/$inside" ] || return 0
    git clone -q --no-checkout --filter=blob:none "$(git config "submodule.$inside.url")" bloodbit &&
        light=$(git -C bloodbit show HEAD:tools/light.txt) && echo "$light" | git -C bloodbit sparse-checkout set --no-cone --stdin &&
        { git -C bloodbit checkout -q "$wanted" 2> /dev/null || { git -C bloodbit fetch -q origin "$wanted" && git -C bloodbit checkout -q "$wanted"; }; } &&
        git submodule -q absorbgitdirs bloodbit && return 0
    rm -rf bloodbit && mkdir bloodbit
}
now=""
[ ! -e bloodbit/.git ] || now=$(git -C bloodbit rev-parse HEAD)
if [ "$now" != "$wanted" ]; then
    # An engine that the game once named, without changes, can move on. Any other can be an update or work that nobody committed yet.
    if [ -z "$now" ] || { [ -n "$(git log -1 --format=%h --find-object="$now" -- bloodbit 2> /dev/null)" ] && [ -z "$(git -C bloodbit status --porcelain -uno)" ]; }; then
        echo "Getting the engine."
        [ -n "$now" ] || lighter
        git submodule update --init --depth 1 bloodbit
        now=$wanted
    else
        echo "The engine stays at another commit than the game names. To keep it: git commit bloodbit. To go back: git submodule update bloodbit" >&2
    fi
fi
[ "$(cat dist/ready 2> /dev/null)" != "$now" ] || exit 0
sh bloodbit/tools/setup.sh
. bloodbit/tools/env.sh
blood pkg lock
mkdir -p dist
echo "$now" > dist/ready
