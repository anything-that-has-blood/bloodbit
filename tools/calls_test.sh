#!/bin/sh
# Tries `tools/bit` with callers that go away: the steps of a caller that somebody ends are dropped, and a history that plays again says so.
# The CI does it on Linux.
set -e
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'tools/bit coins fresh > /dev/null 2>&1; rm -rf "$work"' EXIT
fail() { echo "calls_test: $1" >&2; cat "$work"/said* >&2; exit 1; }
says() { grep -q "$2" "$work/$1" || fail "$3"; }
ends() { for _ in $(seq 100); do kill -0 "$1" 2> /dev/null || return 0; sleep 0.1; done; fail "the game still plays for a caller that is gone"; }

tools/bit coins fresh > /dev/null
tools/bit coins wait 10 > "$work/said" 2>&1 || fail "the game does not play"
tools/bit coins wait 100000 > "$work/said" 2>&1 &
caller=$!
sleep 2
kill -9 "$caller"
wait "$caller" 2> /dev/null || true
ends "$(cat dist/live/coins/pid)"
tools/bit coins turns 0 > "$work/said" 2>&1 || fail "no answer after a caller that went away"
says said "the game dropped its steps: .wait 100000." "the next caller does not hear of the one that went away"
says said "plays 10 s (600 turns) again" "nobody says that the history plays again"
says said "played it again in" "nobody says how long the history took"
says said "^10 s, turn 600," "the game does not stand where it stood before the lost steps"
tools/bit coins stop
tools/bit coins again wait 1 > "$work/said" 2>&1 || fail "no answer after a stop"
says said "^1 s, turn 60," "again does not start from the beginning"
! grep -q "plays .* again" "$work/said" || fail "again as the first step plays the history"
echo "ok: a caller that goes away leaves nothing behind"
