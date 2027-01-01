#!/bin/sh
# Puts the commits of this checkout on `main`: takes the work of others, checks everything, and pushes only when all is good.
# After the push it builds the pages of the changed examples here and puts them online, see tools/site.sh. All other pages wait for the build of the night on GitHub.
# It also builds the examples that the commits change, and some more when they touch what paints, and compares their pictures.
# `sh tools/push.sh part` is for one of several agents at once: before it pushes it compiles, asks the linter and the check of the documents about the changed files, runs the tests of the changed packages and the long tests of the games that use them, and compares the pictures of the changed examples.
# The CI and the lead check the rest for all. See "Several agents at once" in docs/engine.md.
# A second whole push on this computer waits for the first one: side by side they take an hour in place of minutes.
cd "$(dirname "$0")/.."
. tools/env.sh
log="${TMPDIR:-/tmp}/bloodbit-check.$$"
trap 'rm -f "$log"' EXIT
# From the common commit: a fetch of another worktree can move origin/main while the checks run.
changed() { git diff --name-only origin/main...HEAD; }
changed_in() { changed | sed -n "s#^\($1/[^/]*\)/.*#\1#p" | sort -u | while read -r folder; do [ ! -d "$folder" ] || echo "$folder"; done; }
# The games with long tests that use a changed package. What nearly every game uses waits for .github/workflows/night.yml.
users_with_long_tests() {
    for package in $(changed_in packages | sed 's|.*/||' | grep -vxE 'bloodbit|bump|engine|geo|gpu|host|papers|render|sandbox|stage|window'); do
        for user in $(git grep -l '^@tag("long")' -- examples servers | cut -d/ -f1,2 | sort -u); do
            ! grep -q "name: \"$package\"" "$user/package.blood" || changed_in "${user%/*}" | grep -qx "$user" || echo "$user"
        done
    done | sort -u
}
tell() { grep -vE ': advice|far apart$' "$log" | tail -40; }
# The pages of the changed examples. When they fail, the push stays good.
pages() {
    [ -n "$shown" ] || return 0
    limited 1200 sh tools/site.sh $shown || echo "The pages did not go online from here: $(echo $shown). The build of the night on GitHub makes them, or \`sh tools/site.sh NAMES\`."
}
limited() { if command -v timeout > /dev/null; then timeout "$@"; else shift; "$@"; fi; }
if [ "$1" = part ]; then
    tried=
    left=
    for _ in 1 2 3 4 5; do
        git fetch -q origin && git rebase -q origin/main || { echo "The rebase stopped: repair the conflicts, then \`git rebase --continue\`, then start this again."; exit 1; }
        blood check > "$log" 2>&1 || { tell; echo "Not pushed: it does not compile."; exit 1; }
        if [ -z "$tried" ]; then
            { tools/bit api --check; tools/bit sizes; blood lint; } 2>&1 | grep -v ": advice" > "$log"
            faults=$(changed | grep -Ff - "$log")
            [ -z "$faults" ] || { echo "$faults"; echo "Not pushed: the linter or the check of the documents names a file that you changed."; exit 1; }
            tested=$(for folder in $(changed_in '\(packages\|examples\|recipes\|servers\|checks\)'); do [ -z "$(find "$folder" -name '*_tests.blood')" ] || echo "$folder"; done)
            if [ -n "$tested" ]; then
                BLOOD_TEST_TIMEOUT_MS=240000 limited 900 blood test --release $tested > "$log" 2>&1
                case $? in
                    0) ;;
                    124) left="$left The tests did not end in 15 minutes: $(echo $tested)." ;;
                    *) tell; echo "Not pushed: a test failed."; exit 1 ;;
                esac
            fi
            fought=$(users_with_long_tests)
            if [ -n "$fought" ]; then
                BLOOD_TEST_TIMEOUT_MS=240000 limited 900 blood test --release --tag long $fought > "$log" 2>&1
                case $? in
                    0) ;;
                    124) left="$left The long tests did not end in 15 minutes: $(echo $fought)." ;;
                    *) tell; echo "Not pushed: a long test of a game that uses a changed package failed."; exit 1 ;;
                esac
            fi
            shown=$(changed_in examples | sed 's|.*/||')
            if [ -n "$shown" ]; then
                limited 900 sh tools/look.sh $shown > "$log" 2>&1
                case $? in
                    0) ;;
                    124) left="$left The pictures were not ready in 15 minutes: $(echo $shown)." ;;
                    *) tell; echo "Not pushed: a picture differs or is missing. When the new one is right, paint it again with tools/pictures.sh and commit it."; exit 1 ;;
                esac
            fi
            tried=yes
        fi
        git push -q origin HEAD:main 2> /dev/null && { echo "pushed $(git log --oneline -1), the whole check is still to come"; [ -z "$left" ] || echo "Still to try:$left"; pages; exit 0; }
    done
    echo "Not pushed: others were faster five times."
    exit 1
fi
if command -v flock > /dev/null; then
    exec 9> "$(git rev-parse --git-common-dir)/bloodbit-push.lock"
    flock -n 9 || { echo "Another push runs its checks on this computer. This one waits for it."; flock 9; }
fi
painted=
for _ in 1 2 3 4 5; do
    git fetch -q origin && git rebase -q origin/main || { echo "The rebase stopped: repair the conflicts, then \`git rebase --continue\`, then start this again."; exit 1; }
    BLOOD_TEST_TIMEOUT_MS=240000 sh tools/check.sh > "$log" 2>&1 9>&- || { tell; echo "Not pushed: the check failed."; exit 1; }
    if [ -z "$painted" ]; then
        shown=$(changed_in examples | sed 's|.*/||')
        looked=$shown
        if changed | grep -qE '^packages/(render|stage|gpu|host|window|bloodbit|engine)/.*\.(blood|glsl|c)$'; then looked=$(printf '%s\n' $shown coins materials mist paint | sort -u); fi
        if [ -n "$looked" ]; then
            sh tools/look.sh $looked > "$log" 2>&1 9>&- || { tell; echo "Not pushed: a picture differs or is missing. When the new one is right, paint it again with tools/pictures.sh and commit it."; exit 1; }
        fi
        painted=yes
    fi
    git push -q origin HEAD:main 2> /dev/null && { echo "pushed $(git log --oneline -1)"; exec 9>&-; pages; exit 0; }
done
echo "Not pushed: others were faster five times."
exit 1
