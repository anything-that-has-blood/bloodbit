#!/bin/sh
# Presses a button, switches a check box and moves a slider on macOS as VoiceOver does, but inside of one program, without a window on the screen and without the right "Accessibility": `sh tools/speech/inside.sh`.
set -e
cd "$(dirname "$0")/../.."
. tools/env.sh
folder="$(mktemp -d)"
trap 'rm -r "$folder"' EXIT
frameworks=$(sed -n '/macos: Link/,/}/s/.*frameworks: \[\(.*\)\].*/\1/p' packages/window/package.blood | tr -d '",' | sed 's/[A-Za-z]*/-framework &/g')
"${BLOOD_CC:-clang}" -Wall -Wextra -Wno-unused-parameter -Wno-unused-variable -Ipackages/window -Ipackages/window/vendor/sdl/include tools/speech/asks.m packages/window/said.m packages/window/sdl.c -Lpackages/window/vendor/sdl/lib -lSDL3 $frameworks -o "$folder/asks"
"$folder/asks"
