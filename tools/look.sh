#!/bin/sh
# Builds examples and compares their pictures with those of docs/pictures: `sh tools/look.sh [names]`, without names all of them.
# Many examples become one program, because each alone builds the engine again.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
[ $# -gt 0 ] || set -- $(ls examples)
# Without a graphics card only the last frames are drawn, as in the CI: a picture then takes two seconds and not fifteen.
[ "$(uname)" != Linux ] || [ -e /dev/dri ] || export BLOODBIT_SPARING=1
if [ $# -gt 12 ]; then
    trap 'tools/bit together remove' EXIT
    trap 'exit 1' INT TERM
    tools/bit together
    sh tools/build.sh entry_all
    export PROGRAM=dist/entry_all
else
    for name; do blood build "examples/$name" --release -o "dist/$name"; done
fi
[ "$(uname)" != Darwin ] || cp packages/gpu/vendor/moltenvk/libMoltenVK.dylib dist/
PICTURES=dist/pictures sh tools/pictures.sh "$@"
tools/bit compare dist/pictures "$@"
