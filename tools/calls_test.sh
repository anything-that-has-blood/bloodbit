#!/bin/sh
# Tries `tools/bit` with callers that go away, also when only the shell round them ends, and with two at the same time, and beside a build of `tools/bit web`: the steps of a caller that somebody ends are dropped, a history that
# plays again says so, and each caller has a game of its own that no other one closes.
# The CI does it on Linux and macOS.
set -e
cd "$(dirname "$0")/.."
work=$(mktemp -d)
export BLOODBIT_CALLER="ada-$$"
bob="bob-$$"
trap 'tools/bit coins fresh > /dev/null 2>&1; BLOODBIT_CALLER="$bob" tools/bit coins fresh > /dev/null 2>&1; rm -rf "$work" packages/entry_other' EXIT
fail() { echo "calls_test: $1" >&2; cat "$work"/said* >&2; exit 1; }
says() { grep -q "$2" "$work/$1" || fail "$3"; }
of() { for one in dist/live/coins dist/live/coins.*; do ! grep -qx "$1" "$one/call" 2> /dev/null || echo "$one"; done; }
starts() { for _ in $(seq 100); do [ "$(sed -n 2p "$(of "$BLOODBIT_CALLER")/call")" != asks ] || break; sleep 0.1; done; }
between=
! command -v timeout > /dev/null || between="timeout 600"
printf '#!/bin/sh\nif command -v setsid > /dev/null; then exec setsid "$@"; fi\nexec perl -e "use POSIX; POSIX::setsid(); exec @ARGV" "$@"\n' > "$work/apart"
chmod +x "$work/apart"
ends() { for _ in $(seq 100); do kill -0 "$1" 2> /dev/null || return 0; sleep 0.1; done; fail "the game still plays for a caller that is gone"; }

tools/bit coins fresh > /dev/null
tools/bit coins wait 10 > "$work/said" 2>&1 || fail "the game does not play"
tools/bit coins wait 100000 > "$work/said" 2>&1 &
caller=$!
sleep 2
kill -9 "$caller"
wait "$caller" 2> /dev/null || true
ends "$(cat "$(of "$BLOODBIT_CALLER")/pid")"
tools/bit coins turns 0 > "$work/said" 2>&1 || fail "no answer after a caller that went away"
says said "the game dropped its steps: .wait 100000." "the next caller does not hear of the one that went away"
says said "plays 10 s (600 turns) again" "nobody says that the history plays again"
says said "played it again in" "nobody says how long the history took"
says said "^10 s, turn 600," "the game does not stand where it stood before the lost steps"
tools/bit coins stop
tools/bit coins again wait 1 > "$work/said" 2>&1 || fail "no answer after a stop"
says said "^1 s, turn 60," "again does not start from the beginning"
! grep -q "plays .* again" "$work/said" || fail "again as the first step plays the history"

sh -c 'tools/bit coins wait 100000 > "$1" 2>&1; echo "never comes here"' sh "$work/said-shell" &
shell=$!
starts
inner=$(sed -n 1p "$(of "$BLOODBIT_CALLER")/call")
sleep 1
kill -9 "$shell"
wait "$shell" 2> /dev/null || true
ends "$inner"
says said-shell "the shell of this call went away" "a call does not say that its shell went away"
ends "$(cat "$(of "$BLOODBIT_CALLER")/pid")"
tools/bit coins turns 0 > "$work/said" 2>&1 || fail "no answer after a shell that went away"
says said "the game dropped its steps: .wait 100000." "the steps of a shell that went away continue"
says said "^1 s, turn 60," "the game does not stand where it stood before the steps of that shell"

# The same when something stands between the shell and the call, such as `timeout`.
between="$between" sh -c '$between sh -c "tools/bit coins wait 100000 > \"$1\" 2>&1; true" sh "$1"; true' sh "$work/said-round" &
shell=$!
sleep 0.2
starts
inner=$(sed -n 1p "$(of "$BLOODBIT_CALLER")/call")
sleep 1
kill -9 "$shell"
wait "$shell" 2> /dev/null || true
ends "$inner"
ends "$(cat "$(of "$BLOODBIT_CALLER")/pid")"
tools/bit coins turns 0 > "$work/said" 2>&1 || fail "no answer after a command round the call that went away"
says said "the game dropped its steps: .wait 100000." "the steps go on when the shell round \`timeout\` went away"

goes_on() {
    sh -c '"$1" tools/bit coins again wait 2000 turns 7 > "$2" 2>&1 & sleep 0.3' sh "$1" "$work/$2"
    for _ in $(seq 200); do ! grep -q "turn " "$work/$2" || break; sleep 0.1; done
    says "$2" "^2000.117 s, turn 120007," "$3"
}
goes_on "$work/apart" said-apart "a call in a session of its own does not go on without its shell"
goes_on nohup said-nohup "a call with nohup does not go on without its shell"

# What began before the session has no say. The call hears of nothing when it ends.
sh -c '"$1" sh -c "tools/bit coins again wait 2000 turns 7 > \"\$1\" 2>&1; true" sh "$2" & wait' sh "$work/apart" "$work/said-above" &
shell=$!
starts
kill -9 "$shell"
wait "$shell" 2> /dev/null || true
for _ in $(seq 200); do ! grep -q "turn " "$work/said-above" || break; sleep 0.1; done
says said-above "^2000.117 s, turn 120007," "a call ends with a program above its session"

tools/bit coins again wait 1500 turns 7 > "$work/said" 2>&1 &
ada=$!
for _ in $(seq 100); do [ "$(sed -n 2p "$(of "$BLOODBIT_CALLER")/call")" != asks ] || break; sleep 0.05; done
tools/bit coins turns 1 > "$work/said-again" 2>&1 &
again=$!
BLOODBIT_CALLER="$bob" tools/bit coins again wait 2 > "$work/said-bob" 2>&1 || fail "the second caller gets no answer"
BLOODBIT_CALLER="$bob" tools/bit coins stop || fail "the second caller cannot close its own game"
! BLOODBIT_CALLER="eve-$$" tools/bit coins stop > "$work/said-eve" 2>&1 || fail "somebody without a game closed one"
wait "$ada" || fail "the first caller lost its game"
wait "$again" || fail "a second call of the first caller gets no answer"
says said-bob "the caller $BLOODBIT_CALLER .*You get a game of your own" "the second caller does not hear of the first"
says said-bob "^2 s, turn 120," "the second caller has not a game of its own"
says said-eve "the caller $BLOODBIT_CALLER .*nothing was closed" "somebody without a game does not hear whose game is open"
says said "^1500.117 s, turn 90007," "the first caller did not come to the end of its steps"
says said-again "waits for the caller $BLOODBIT_CALLER (process $ada" "a second call does not say for whom it waits"
says said-again "^1500.133 s, turn 90008," "a second call of the same caller has not the same game"

mkdir -p packages/entry_other
printf 'Package {\n    name: "entry_other"\n    deps: [Dep { name: "nowhere" }]\n}\n' > packages/entry_other/package.blood
printf 'namespace entry_other\n' > packages/entry_other/entry.blood
tools/bit coins fresh
tools/bit coins wait 1 > "$work/said" 2>&1 || fail "a package that web makes for its build breaks the open game"
rm -r packages/entry_other
if command -v flock > /dev/null; then
    flock .tools/.web.lock sleep 5 &
    sleep 0.5
    tools/bit web coins > "$work/said-web" 2>&1 &
    web=$!
    sleep 1
    kill "$web"
    wait "$web" 2> /dev/null || true
    says said-web "waits for another .tools/bit web." "a second build of a page does not say that it waits"
fi
echo "ok: a caller that goes away leaves nothing behind, and two at the same time have a game each"
