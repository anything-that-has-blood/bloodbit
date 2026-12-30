#!/bin/sh
# Packs pages that `tools/bit web` built into dist/FILE.zip for the site: `sh tools/site-pack.sh FILE.zip NAME...`. Each page says what it comes from and how old its commit is.
cd "$(dirname "$0")/.." || exit 1
file=$1
shift
for name in "$@"; do
    sh tools/page-version.sh "$name" > "dist/$name-web/version.txt" && git log -1 --format=%ct > "dist/$name-web/built.txt" || exit 1
    pages="$pages $name-web"
done
rm -f "dist/$file"
cd dist && zip -qr "$file" $pages
