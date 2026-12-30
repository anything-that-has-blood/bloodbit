#!/bin/sh
# Takes the pages that wait in the release `site` into dist, for `tools/bit site`: site.yml calls it. It prints the names of the pages, and dist/taken.txt gets the files that it took.
# A page of an older commit than the one in dist/site stays out: the build of the night takes long, and a push can be faster.
cd "$(dirname "$0")/.." || exit 1
age() { cat "$1/built.txt" 2> /dev/null || echo 0; }
mkdir -p dist
: > dist/taken.txt
names=
for file in $(gh release view site --json assets --jq '[.assets[] | select(.state == "uploaded" and (.name | startswith("site-from-")))] | sort_by(.createdAt)[].name'); do
    rm -rf dist/waiting
    gh release download site -p "$file" -D dist/waiting || exit 1
    echo "$file" >> dist/taken.txt
    unzip -q "dist/waiting/$file" -d dist/waiting || { echo "$file is broken, its pages come with the next build of the night." >&2; continue; }
    for page in dist/waiting/*-web; do
        folder=$(basename "$page")
        name=${folder%-web}
        [ -d "examples/$name" ] || continue
        [ "$(age "$page")" -ge "$(age "dist/site/$name/game")" ] && [ "$(age "$page")" -ge "$(age "dist/$folder")" ] || { echo "$name is newer online: it stays" >&2; continue; }
        rm -rf "dist/$folder"
        mv "$page" "dist/$folder"
        names="$names $name"
    done
done
rm -rf dist/waiting
echo $names | tr ' ' '\n' | sort -u | tr '\n' ' '
