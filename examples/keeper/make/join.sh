#!/bin/sh
# Puts the keeper together from the parts in the folder that words.txt filled: sh examples/keeper/make/join.sh made
set -e
tools=$(cd "$(dirname "$0")/../../../tools/models" && pwd); here=$(cd "$1" && pwd)
blend() { script=$1; shift; blender -b --factory-startup --python-exit-code 1 -P "$tools/$script" -- "$@"; }
blend handed.py "$here/body.glb" "$here/body-rig/body-rig.rig.npz" "$here/hand.glb" "$here/with-hands.glb" --deep 0.08 --face "$here/head.glb"
blend headed.py "$here/with-hands.glb" "$here/head.glb" "$here/whole.glb" --neck 0.866 --cut 0.04,0.17
echo "rig | whole-rig | whole | clean |" > "$here/whole.txt"; sh "$tools/models.sh" make "$here/whole.txt" "$here"
blend skirted.py "$here/whole-rig.glb" "$here/coat.glb"
blend lighter.py "$here/coat.glb" "$here/keeper.glb" --triangles 260000
