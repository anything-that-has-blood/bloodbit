#!/bin/sh
# Gets the engine, Blood and the libraries when they are missing or when the game names a newer engine. `run.sh` and `make` call it each time.
set -e
cd "$(dirname "$0")"
wanted=$(git rev-parse :./bloodbit)
now=""
[ ! -e bloodbit/.git ] || now=$(git -C bloodbit rev-parse HEAD)
if [ "$now" != "$wanted" ]; then
    # An engine that the game once named, without changes, can move on. Any other can be an update or work that nobody committed yet.
    if [ -z "$now" ] || { [ -n "$(git log -1 --format=%h --find-object="$now" -- bloodbit 2> /dev/null)" ] && [ -z "$(git -C bloodbit status --porcelain -uno)" ]; }; then
        echo "Getting the engine."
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
