#!/bin/sh
# Names the state of all that the web page of an example comes from: `sh tools/page-version.sh NAME`. The same answer means the same page.
# That is the example, each package that it uses, the files of others that they name in `along.txt`, and what `tools/bit web` itself does. Tests do not count.
cd "$(dirname "$0")/.." || exit 1
export LC_ALL=C
[ -d "examples/$1" ] || { echo "There is no example $1." >&2; exit 1; }
used=" examples/$1 packages/web packages/bloodbit "
new="$used"
while [ -n "$new" ]; do
    names=$(for folder in $new; do echo "$folder/package.blood"; done | xargs cat | grep -o 'Dep { name: "[a-z_0-9]*"' | cut -d'"' -f2 | sort -u)
    new=
    for name in $names; do
        for folder in "packages/$name" "examples/$name"; do
            case "$used" in *" $folder "*) continue ;; esac
            [ -f "$folder/package.blood" ] && { used="$used$folder "; new="$new $folder"; }
        done
    done
done
# The files of others that `along.txt` names, with their texts and the pictures that they share.
along=$(for folder in $used; do [ ! -f "$folder/along.txt" ] || sed 's/^ *//; s/[ /\r]*$//; /^#/d; /^cases: /d; /^$/d' "$folder/along.txt"; done | while read -r path; do echo "$path $path.txt $(dirname "$path")/shared"; done)
state=$(git ls-tree -r HEAD -- $used $along assets package.lock tools/setup.sh packages/bit/web.blood packages/bit/page.blood packages/bit/linker.blood packages/bit/copy.blood packages/bit/along.blood packages/bundle packages/authors) || exit 1
echo "$state" | grep -v '_tests\.blood$' | sort | git hash-object --stdin
