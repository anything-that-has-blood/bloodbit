#!/bin/sh
# Brings assets into a game: `tools/bit add fox.glb` calls it, or in a game of your own `bloodbit/tools/bit add fox.glb`. `help` tells all words.
# The first run builds the command, and the first file that needs `bloodbit-read` gets it.
set -e
here="$PWD"
cd "$(dirname "$0")/.."
. tools/env.sh
cd "$here"
mkdir -p "$bloodbit/dist"
bring="$bloodbit/dist/bring"
reader="$bloodbit/.tools/reader/build/bloodbit-read"
look="$bloodbit/dist/look"
for word in "$@"; do
    case "$word" in help | --help | -h) sed -n '/^const HELP: str = "/,/^"$/{s/^const HELP: str = "//;/^"$/d;p}' "$bloodbit/packages/bring/order.blood"; exit 0 ;; esac
done
[ "$(uname)" != Darwin ] || cp "$bloodbit/packages/gpu/vendor/moltenvk/libMoltenVK.dylib" "$bloodbit/dist/" 2>/dev/null || true
if [ ! -x "$bring" ] || [ -n "$(find "$bloodbit/packages/bring" "$bloodbit/packages/assets" "$bloodbit/packages/stage" "$bloodbit/packages/sound" "$bloodbit/packages/geo" "$bloodbit/packages/bundle" "$bloodbit/packages/authors" -name '*.blood' ! -name '*_tests.blood' -newer "$bring" | head -1)" ]; then
    echo "builds the command that brings assets, because its code changed or this is its first run: about a minute." >&2
    (cd "$bloodbit" && blood build bring.main --release -o dist/bring >&2)
fi
BLOODBIT_HOME="$bloodbit" BLOODBIT_LOOK="$look" BLOODBIT_READER="$reader" BLOODBIT_GETTER="$bloodbit/tools/reader.sh" exec "$bring" "$@"
