#!/bin/sh
# Puts the commits of this checkout on `main`: takes the work of others, checks everything, and pushes only when all is good.
# `sh tools/push.sh site` first puts the pages of the changed examples online, before the checks: see tools/site.sh.
# It also builds the examples that the commits change, and some more when they touch what paints, and compares their pictures.
# `sh tools/push.sh part` is for one of several agents at once: it only compiles before it pushes, and the lead runs the checks for all. See "Several agents at once" in docs/engine.md.
# A second whole push on this computer waits for the first one: side by side they take an hour in place of minutes.
cd "$(dirname "$0")/.."
. tools/env.sh
log="${TMPDIR:-/tmp}/bloodbit-check.$$"
trap 'rm -f "$log"' EXIT
if [ "$1" = part ]; then
    for _ in 1 2 3 4 5; do
        git fetch -q origin && git rebase -q origin/main || { echo "The rebase stopped: repair the conflicts, then \`git rebase --continue\`, then start this again."; exit 1; }
        blood check > "$log" 2>&1 || { grep -v ": advice" "$log" | tail -40; echo "Not pushed: it does not compile."; exit 1; }
        git push -q origin HEAD:main 2> /dev/null && { echo "pushed $(git log --oneline -1), the whole check is still to come"; exit 0; }
    done
    echo "Not pushed: others were faster five times."
    exit 1
fi
if command -v flock > /dev/null; then
    exec 9> "$(git rev-parse --git-common-dir)/bloodbit-push.lock"
    flock -n 9 || { echo "Another push runs its checks on this computer. This one waits for it."; flock 9; }
fi
painted=
site="$1"
for _ in 1 2 3 4 5; do
    git fetch -q origin && git rebase -q origin/main || { echo "The rebase stopped: repair the conflicts, then \`git rebase --continue\`, then start this again."; exit 1; }
    if [ "$site" = site ]; then sh tools/site.sh 9>&- || echo "The pages did not go online from here. The push does it later."; site=; fi
    sh tools/check.sh > "$log" 2>&1 9>&- || { grep -v ": advice" "$log" | tail -40; echo "Not pushed: the check failed."; exit 1; }
    if [ -z "$painted" ]; then
        changed=$(git diff --name-only origin/main HEAD)
        shown=$(echo "$changed" | sed -n 's|^examples/\([^/]*\)/.*|\1|p')
        if echo "$changed" | grep -qE '^packages/(render|stage|gpu|host|window|bloodbit|engine)/.*\.(blood|glsl|c)$'; then shown="$shown coins materials mist paint"; fi
        shown=$(for name in $shown; do [ ! -d "examples/$name" ] || echo "$name"; done | sort -u)
        if [ -n "$shown" ]; then
            sh tools/look.sh $shown > "$log" 2>&1 9>&- || { grep -v ": advice" "$log" | tail -40; echo "Not pushed: a picture differs. When the new one is right, paint it again with tools/pictures.sh and commit it."; exit 1; }
        fi
        painted=yes
    fi
    git push -q origin HEAD:main 2> /dev/null && { echo "pushed $(git log --oneline -1)"; exit 0; }
done
echo "Not pushed: others were faster five times."
exit 1
