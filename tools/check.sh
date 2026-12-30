#!/bin/sh
# Compiles everything, looks for mistakes and runs the tests.
# `sh tools/check.sh 2/3` runs the tests of every third folder only, from the second one on: the CI shares them between computers. The first part also looks for mistakes.
set -e
part=${1:-1/1}
cd "$(dirname "$0")/.."
. tools/env.sh
sh tools/version.sh > /dev/null
grep -q "toolchain: \"$(cat .claude/skills/blood/.version)\"" workspace.blood || { echo "The skill in .claude/skills/blood is of another Blood: run sh tools/skill.sh" >&2; exit 1; }
if [ "${part%/*}" = 1 ]; then
    tools/bit api --check
    tools/bit sizes
    sh tools/versions_test.sh
    blood check
    blood lint
fi
# Tests run in a folder of their own, without the Vulkan of macOS beside them.
if [ "$(uname)" = Darwin ]; then export DYLD_LIBRARY_PATH="$PWD/packages/gpu/vendor/moltenvk"; fi
# Optimised, as finished games are: the whole games in the tests run five times faster, and wrong sums and places still end a test.
if [ "$part" = 1/1 ]; then blood test --release; exit; fi
folders=$(git grep -l '^test "' -- packages examples recipes servers checks | cut -d/ -f1,2 | sort -u | awk -v part="${part%/*}" -v parts="${part#*/}" 'NR % parts == part % parts')
echo "Part $part:" $folders
blood test --release --all-reaching --slowest 15 $folders
