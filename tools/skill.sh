#!/bin/sh
# Copies the skill of the pinned Blood into .claude/skills/blood. Run it after a change of the version of Blood. The large lists `std.sig` and `pkg.sig` stay out: `blood map --sig` answers the same.
set -e
cd "$(dirname "$0")/.."
version=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' workspace.blood)
from="$HOME/.blood/toolchains/v$version/share/skill"
to=.claude/skills/blood
[ -f "$from/SKILL.md" ] || { echo "Install Blood first: blood toolchain install $version" >&2; exit 1; }
rm -rf "$to"
mkdir -p "$to"
cp -r "$from/.version" "$from/SKILL.md" "$from/references" "$from/examples" "$to"
chmod -R u+w "$to"
echo "$to has the skill of Blood $version"
