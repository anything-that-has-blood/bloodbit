#!/bin/sh
# Plays the Windows program of the CI with Wine and compares its pictures with those of docs/pictures: `sh tools/wine.sh [names]`, without names all examples.
# `sh tools/wine.sh open NAME` plays one in a window. The CI keeps the program for five days.
# Needs a display (`sh tools/hidden.sh sh tools/wine.sh` has one that nobody sees), `gh`, and `wine`, or its path in WINE. See "Windows programs with Wine" in docs/platforms.md.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
wine="${WINE:-wine}"
command -v "$wine" > /dev/null || { echo "Install Wine first, or give its path in WINE. With nix: export WINE=\"\$(nix build --no-link --print-out-paths nixpkgs#wineWow64Packages.stable)/bin/wine\"" >&2; exit 1; }
newest="$(gh api "repos/{owner}/{repo}/actions/artifacts?name=programs-windows" --jq '[.artifacts[] | select(.expired | not)][0] | select(.) | "\(.workflow_run.id) \(.workflow_run.head_sha)"')"
[ -n "$newest" ] || { echo "The CI has no Windows program that is younger than five days. Start one: gh workflow run check.yml" >&2; exit 1; }
commit="${newest#* }"
kept="$PWD/dist/wine/$commit"
[ -f "$kept/dist/entry_all.exe" ] || gh run download "${newest% *}" -n programs-windows -D "$kept"
echo "The program is of $(git log -1 --format='%h %s' "$commit" 2> /dev/null || echo "$commit")"
changed="$(git diff --name-only "$commit" -- packages examples docs/pictures 2> /dev/null | wc -l)"
[ "$changed" -eq 0 ] || echo "$changed files of packages, examples and docs/pictures are different here, so a picture can differ for that reason."
mkdir -p .cache/bloodbit dist/wine/pictures
for shader in "$kept/.cache/bloodbit/"*.spv; do
    if [ -f "$shader" ] && [ ! -f ".cache/bloodbit/${shader##*/}" ]; then cp "$shader" .cache/bloodbit/; fi
done
export WINEPREFIX="${WINEPREFIX:-$PWD/.tools/wine}" WINEDEBUG="${WINEDEBUG:--all}" WINEDLLOVERRIDES="mscoree,mshtml=" WINEPATH="Z:$kept/dist"
if [ ! -f "$WINEPREFIX/system.reg" ]; then mkdir -p "$WINEPREFIX" && "$wine" wineboot -u > /dev/null 2>&1; fi
if [ "$1" = open ]; then BLOODBIT_EXAMPLE="${2:-cube}" "$wine" "$kept/dist/entry_all.exe"; exit; fi
[ $# -gt 0 ] || set -- $(ls examples)
for name; do rm -f "dist/wine/pictures/$name.png"; done
printf '%s\n' "$@" | xargs -P "${AT_ONCE:-3}" -I NAME env BLOODBIT_EXAMPLE=NAME BLOODBIT_HANDS=examples/NAME/hands.txt BLOODBIT_PICTURE=dist/wine/pictures/NAME.png "$wine" "$kept/dist/entry_all.exe" || echo "A program ended with a fault: see above."
tools/bit compare dist/wine/pictures "$@"
