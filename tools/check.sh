#!/bin/sh
# Compiles everything, looks for mistakes and runs the tests, in several groups at once when the computer has the threads for it.
# The long tests, `@tag("long")`, are whole fights, flights and days in a town: `sh tools/check.sh long` runs these alone, and .github/workflows/night.yml does so each night.
# `sh tools/check.sh 2/4` runs the tests of a part of the folders only: the CI shares them between computers. The last part has `packages/render` alone, which needs as long as all others without a graphics card, and the first part also looks for mistakes.
set -e
part=${1:-1/1}
cd "$(dirname "$0")/.."
. tools/env.sh
# Tests run in a folder of their own, without the Vulkan of macOS beside them.
if [ "$(uname)" = Darwin ]; then export DYLD_LIBRARY_PATH="$PWD/packages/gpu/vendor/moltenvk"; fi
with() { git grep -l "$1" -- packages examples recipes servers checks | cut -d/ -f1,2 | sort -u; }

at_once=$(($(getconf _NPROCESSORS_ONLN) / 3))
[ "$at_once" -ge 1 ] || at_once=1
[ "$at_once" -le 6 ] || at_once=6
# `in_groups FOLDERS -- OPTIONS`: each group has a store of its own, because runs that share one wait for each other, and a folder always comes into the same group, so the store knows it.
# The stores lie in a cache of their own: in the one of all projects Blood keeps a few GB, and what other work builds would push them out within an hour.
in_groups() (
    folders=
    bad=
    while [ "$1" != -- ]; do folders="$folders $1"; shift; done
    shift
    if [ "$at_once" -gt 1 ]; then export BLOOD_CACHE_DIR="$HOME/.cache/bloodbit/check" BLOOD_CACHE_MAX_GB=20; fi
    logs=$(mktemp -d)
    trap 'rm -rf "$logs"' EXIT
    running=
    trap 'for one in $running; do pkill -P "$one"; done; exit 1' INT TERM
    for folder in $folders; do echo "$folder" >> "$logs/$(($(printf %s "$folder" | cksum | cut -d' ' -f1) % at_once)).folders"; done
    for group in "$logs"/*.folders; do
        number=$(basename "$group" .folders)
        { began=$(date +%s); blood test --release --all-reaching --slot "check$number" "$@" $(cat "$group") > "$logs/$number.log" 2>&1 || touch "$logs/$number.failed"; echo "Group $number: $(($(date +%s) - began)) s, $(tr "\n" " " < "$group")" >> "$logs/$number.log"; } &
        running="$running $!"
    done
    wait
    cat "$logs"/*.log
    for failed in "$logs"/*.failed; do
        [ -e "$failed" ] || continue
        echo "Failed, group $(basename "$failed" .failed):"
        grep -vE '^ok |^ +[0-9]+ ms ' "${failed%.failed}.log" | tail -60
        bad=yes
    done
    [ -z "$bad" ]
)

if [ "$part" = long ]; then
    in_groups $(with '^@tag("long")') -- --tag long --slowest 20
    exit
fi
sh tools/version.sh > /dev/null
grep -q "toolchain: \"$(cat .claude/skills/blood/.version)\"" workspace.blood || { echo "The skill in .claude/skills/blood is of another Blood: run sh tools/skill.sh" >&2; exit 1; }
if [ "${part%/*}" = 1 ]; then
    tools/bit api --check
    tools/bit sizes
    sh tools/versions_test.sh
    blood check
    blood lint
fi
# Optimised, as finished games are: the whole games in the tests run five times faster, and wrong sums and places still end a test.
if [ "$part" = 1/1 ]; then
    # A graphics card takes only some programs at once, so the folders that open it come alone, after the others.
    drawing=$(with 'Device\.open(.*".cache/' | grep '^packages/')
    in_groups $(with '^test "' | grep -vxF "$drawing") -- --skip-tag long --slowest 5
    blood test --release --all-reaching --skip-tag long --slowest 5 $drawing
    exit
fi
folders=$(with '^test "' | awk -v part="${part%/*}" -v rest="$((${part#*/} - 1))" '$0 == "packages/render" { if (part > rest) print; next } part <= rest && ++n % rest == part % rest')
echo "Part $part:" $folders
blood test --release --all-reaching --skip-tag long --slowest 15 $folders
