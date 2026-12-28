#!/bin/sh
# Builds pages of the site here and puts them online, without the wait for GitHub: `sh tools/site.sh siege`. Without names: each example whose own folder has commits that `main` on GitHub does not have.
# It takes what is committed, also before a push. site.yml does the last step, and the run of a later push does not build these pages again.
cd "$(dirname "$0")/.."
. tools/env.sh
[ -z "$(git status --porcelain)" ] || { echo "Commit first: the page says which commit it comes from." >&2; exit 1; }
names="$*"
if [ -z "$names" ]; then
    git fetch -q origin || exit 1
    names=$(git diff --name-only origin/main...HEAD -- examples | cut -d/ -f2 | sort -u)
fi
for name in $names; do [ -f "examples/$name/package.blood" ] || { echo "There is no example $name." >&2; exit 1; }; done
[ -n "$names" ] || { echo "No example has new commits. Name the pages: sh tools/site.sh cube"; exit 0; }
tools/bit web $names || exit 1
for name in $names; do pages="$pages $name-web"; done
from="site-from-$(git rev-parse --short HEAD)-$(date +%s)"
trap 'rm -f "dist/$from.zip"' EXIT
(cd dist && zip -qr "$from.zip" $pages) || exit 1
git push -q origin "HEAD:refs/heads/$from" && gh release upload site "dist/$from.zip" && gh workflow run site.yml -f "from=$from" || exit 1
echo "Online in some minutes:$(for name in $names; do printf ' https://anything-that-has-blood.github.io/bloodbit/%s/' "$name"; done)"
