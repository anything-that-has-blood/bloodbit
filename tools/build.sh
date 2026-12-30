#!/bin/sh
# Builds an example (or `coins --release`) to dist.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
[ ! -f packages/gpu/vendor/key ] || sh tools/ready.sh parts >&2 || echo "The C libraries are older than this source: run sh tools/setup.sh." >&2
name="$1"
mkdir -p dist
blood build "$name.main" "${2:---dev}" -o "dist/$name"
[ "$(uname)" != Darwin ] || cp packages/gpu/vendor/moltenvk/libMoltenVK.dylib dist/
for library in packages/gpu/vendor/nri/lib/libnvidia-ngx-dlss.so.*; do [ ! -f "$library" ] || cp -u "$library" dist/; done
