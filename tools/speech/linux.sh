#!/bin/sh
# Asks the system what a screen reader hears of the pause menu of coins, and lets it press a button, move a slider and switch a check box: `sh tools/hidden.sh sh tools/speech/linux.sh [PROGRAM]`. Needs dbus-daemon, at-spi2-core and gdbus.
# It has a bus of its own, so nothing on the desktop hears it. The screen reader comes when the game runs already.
set -e
cd "$(dirname "$0")/../.."
program="${1:-dist/coins}"
folder="$(mktemp -d)"
trap 'kill $game $bus 2>/dev/null || true; wait 2>/dev/null || true; rm -r "$folder"' EXIT
dbus-daemon --session --nofork --print-address=3 3> "$folder/address" 2> "$folder/log" &
bus=$!
for _ in $(seq 100); do [ -s "$folder/address" ] && break; sleep 0.1; done
DBUS_SESSION_BUS_ADDRESS="$(cat "$folder/address")"
export DBUS_SESSION_BUS_ADDRESS
# The keys come from a file. All the rest the screen reader does itself.
play() { BLOODBIT_EXAMPLE=coins BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100000 BLOODBIT_HANDS="$1" BLOODBIT_SAVES="$folder/saves" "$program" > "$folder/game" 2>&1 & game=$!; }
play tools/speech/hands.txt
sleep 1
properties=org.freedesktop.DBus.Properties
gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus --method $properties.Set org.a11y.Status ScreenReaderEnabled '<true>' > "$folder/set"
spoken="$(gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus --method org.a11y.Bus.GetAddress | sed "s/^('//; s/',)\$//")"
root=/org/a11y/atspi/accessible/root
ask() { gdbus call --address "$spoken" --dest "$1" --object-path "$2" --method "$3" $4 $5 $6 2>/dev/null || true; }
children() { ask "$1" "$2" org.a11y.atspi.Accessible.GetChildren | grep -o "'[^']*', *\(objectpath \)\?'[^']*'" | sed "s/', *\(objectpath \)\?'/ /; s/'//g"; }
says() { ask "$1" "$2" org.a11y.atspi.Accessible.GetRoleName | cut -d"'" -f2; ask "$1" "$2" $properties.Get org.a11y.atspi.Accessible Name | cut -d"'" -f2; }
fail() { echo "$1" >&2; cat "$folder/log" "$folder/game" >&2; exit 1; }
# Waits until the control with the keys is this one, and keeps it in `part`.
hear() {
    wanted="$1"
    heard=""
    for _ in $(seq 600); do
        kill -0 $game || { cat "$folder/game" >&2; exit 1; }
        app="$(children org.a11y.atspi.Registry $root | head -1)"
        frame="$([ -z "$app" ] || children $app | head -1)"
        part="$([ -z "$frame" ] || children $frame | head -1)"
        [ -z "$part" ] || heard="$(says $part | paste -sd '|')"
        [ "$heard" != "$wanted" ] || break
        sleep 0.05
    done
    [ "$heard" = "$wanted" ] || fail "A screen reader hears \"$heard\" in place of \"$wanted\"."
    echo "$heard"
}
press() { ask "$1" "$2" org.a11y.atspi.Action.DoAction 0; }
# Waits until a question about `part` has this answer: `becomes ANSWER METHOD [WORD...]`.
becomes() {
    answer="$1"
    shift
    for _ in $(seq 200); do
        got="$(ask $part "$@")"
        [ "$got" != "$answer" ] || return 0
        sleep 0.05
    done
    fail "$wanted says $got in place of $answer"
}
hear "push button|Paused, Go on"
hear "push button|Settings"
settings="$part"
[ "$(press $settings)" = "(true,)" ] || fail "Nobody can press the button"
hear "slider|Sound"
for one in "$app|application|Coins" "$frame|frame|Coins"; do [ "${one%%|*}|$(says ${one%%|*} | paste -sd '|')" = "$one" ] || { echo "Not $one" >&2; exit 1; }; done
becomes "(<100.0>,)" $properties.Get org.a11y.atspi.Value CurrentValue
[ "$(press $settings)" = "(false,)" ] || fail "A button that is gone was pressed"
ask $part $properties.Set org.a11y.atspi.Value CurrentValue "<50.0>" > "$folder/set"
becomes "(<50.0>,)" $properties.Get org.a11y.atspi.Value CurrentValue
hear "slider|Sound"
echo "The screen reader opened the settings and moved the slider to 50."

kill $game
wait $game 2>/dev/null || true
play tools/speech/box.txt
hear "check box|Subtitles"
# The first of the two numbers of its state has the bit 16 while the box is on.
on() { state="$(ask $part org.a11y.atspi.Accessible.GetState | grep -o '[0-9]\{3,\}' | head -1)"; [ $((${state:-0} & 16)) != 0 ] && echo on || echo off; }
for wanted in off on; do
    [ "$(press $part)" = "(true,)" ] || fail "Nobody can switch the check box"
    for _ in $(seq 200); do [ "$(on)" != $wanted ] || break; sleep 0.05; done
    [ "$(on)" = $wanted ] || fail "The check box is not $wanted"
done
echo "The screen reader switched the check box off and on."
