#!/bin/sh
# Makes the pictures of the finished site small: each PNG in dist/site/pictures becomes a WebP, and the pages name that one. It needs `cwebp`. site.yml calls it after `tools/bit site`, which makes the PNG files again each time.
cd "$(dirname "$0")/../dist/site" || exit 1
find pictures -name '*.png' -print0 | xargs -0 -P "$(nproc)" -I {} sh -c 'cwebp -quiet -m 4 -q 88 "$1" -o "${1%.png}.webp" && rm "$1"' _ {} || exit 1
find . -name '*.html' -not -path '*/game/*' -print0 | xargs -0 sed -i 's#"\(\(\.\./\)*pictures/[^"?]*\)\.png"#"\1.webp"#g'
