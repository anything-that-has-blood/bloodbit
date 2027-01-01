#!/bin/sh
# Is the engine as fast as it was? Runs all `bench_` functions of two commits on this computer, in turns, and fails when one became much slower: `sh tools/speed.sh [COMMIT]`, by itself against `main` of a day ago.
# A processor that counts its instructions gives nearly the same number each time, so there 10 % more is a fault. Other computers, such as those of GitHub, have only the time, and there 40 % more is one.
# A slower one that is right: say so in the commit, the next night compares with it.
set -e
cd "$(dirname "$0")/.."
. tools/env.sh
before=$(git rev-parse "${1:-$(git rev-list -1 --before='24 hours ago' HEAD)}^{commit}")
[ "$before" != "$(git rev-parse HEAD)" ] || { echo "Nothing changed since $(git log -1 --format='%h %s' "$before")"; exit 0; }
old="$PWD/.cache/speed/before"
told="$PWD/.cache/speed/told"
away() { git worktree remove --force "$old" 2> /dev/null || true; }
trap away EXIT
trap 'exit 1' INT TERM
away
rm -rf "$told"
mkdir -p "$told"
git worktree add -q --detach "$old" "$before"
for part in packages/gpu/vendor packages/window/vendor; do cp -R "$part" "$old/$part"; done
# A bench whose own file changed measures another thing now.
benches=$(for file in $(git grep -l 'fn bench_' -- '*_bench.blood'); do [ ! -f "$old/$file" ] || ! cmp -s "$file" "$old/$file" || echo "$file"; done)
[ -n "$benches" ] || { echo "No bench is the same in both commits."; exit 0; }
# Each file is a program of its own: in one program with all others the compiler builds the same code in another way as soon as a package beside it changes.
measure() {
    (cd "$1" && for file in $benches; do
        blood bench --samples 11 --warmup-ms 30 --min-ms 20 --save speed "$file" > /dev/null
        mv .blood/bench/speed.jsonl "$told/$2-$(basename "$file" .blood).json"
    done)
}
compare() {
    for when in before now; do
        jq -s '[.[].rows[]] | group_by(.name) | map({key: .[0].name, value: {time: (map(.median_ns) | min), steps: (if all(.[]; .insts) then map(.insts) | min else null end)}}) | from_entries' "$told/$when"-*.json > "$told/$when"
    done
    jq -rn --slurpfile before "$told/before" --slurpfile now "$told/now" '
        def percent(new; old): new / old * 100 | round;
        [$now[0] | to_entries[] | .key as $name | .value as $new | $before[0][$name] | select(.) as $old
            | (if $new.steps and $old.steps then {what: "instructions", part: percent($new.steps; $old.steps), most: 110} else {what: "time", part: percent($new.time; $old.time), most: 140} end)
            | .name = $name | .slow = .part > .most]
        | sort_by(-.part)[] | "\(if .slow then "SLOWER" else "ok    " end) \(.part) % of the \(.what) before: \(.name)"' > "$told/verdict"
}
# What looks slower gets two more rounds, because another program can take the processor for a moment. The least of all rounds counts.
for round in 1 2 3; do
    measure "$old" "before-$round"
    measure . "now-$round"
    compare
    slower=$(sed -n 's/^SLOWER.*: //p' "$told/verdict")
    [ -n "$slower" ] || break
    benches=$(for file in $benches; do for name in $slower; do ! grep -q "\"$name\"" "$told/now-$round-$(basename "$file" .blood).json" || echo "$file"; done; done | sort -u)
done
echo "Before is $(git log -1 --format='%h %s' "$before")"
cat "$told/verdict"
[ -z "$slower" ]
