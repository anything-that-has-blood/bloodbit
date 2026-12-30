#!/bin/sh
# Builds pages of the site here and puts them online: `sh tools/site.sh siege`. `tools/push.sh` does it after each push for the examples whose own files changed, so nobody has to.
# It takes what is on `main`. The file with the pages waits in the release `site` until a run of site.yml takes it, and each run takes all that wait.
cd "$(dirname "$0")/.."
. tools/env.sh
online=https://anything-that-has-blood.github.io/bloodbit
[ -z "$(git status --porcelain -uno)" ] || { echo "Commit and push first: the page comes from a commit of main." >&2; exit 1; }
git fetch -q origin && git merge-base --is-ancestor HEAD origin/main || { echo "Push first: the page comes from a commit of main." >&2; exit 1; }
[ $# -gt 0 ] || { echo "Name the pages: sh tools/site.sh cube" >&2; exit 1; }
names=
for name in "$@"; do
    [ -f "examples/$name/package.blood" ] || { echo "There is no example $name." >&2; exit 1; }
    version=$(sh tools/page-version.sh "$name") || exit 1
    [ "$(curl -sf "$online/$name/game/version.txt")" = "$version" ] || names="$names $name"
done
[ -n "$names" ] || { echo "These pages are online already."; exit 0; }
sh tools/setup.sh > /dev/null && tools/bit web $names || exit 1
waiting="site-from-$(git rev-parse --short HEAD)-$(date +%s).zip"
trap 'rm -f "dist/$waiting"' EXIT
sh tools/site-pack.sh "$waiting" $names || exit 1
gh release upload site "dist/$waiting" && gh workflow run site.yml || exit 1
echo "Online in about 10 minutes:$(for name in $names; do printf ' %s/%s/' "$online" "$name"; done)"
