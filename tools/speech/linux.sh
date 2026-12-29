#!/bin/sh
# Asks the system what a screen reader hears of the pause menu of coins: `sh tools/hidden.sh sh tools/speech/linux.sh [PROGRAM]`. Needs dbus-daemon, at-spi2-core and gdbus.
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
BLOODBIT_EXAMPLE=coins BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100000 BLOODBIT_HANDS=tools/speech/hands.txt BLOODBIT_SAVES="$folder/saves" "$program" > "$folder/game" 2>&1 &
game=$!
sleep 1
properties=org.freedesktop.DBus.Properties
gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus --method $properties.Set org.a11y.Status ScreenReaderEnabled '<true>' > "$folder/set"
spoken="$(gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus --method org.a11y.Bus.GetAddress | sed "s/^('//; s/',)\$//")"
root=/org/a11y/atspi/accessible/root
ask() { gdbus call --address "$spoken" --dest "$1" --object-path "$2" --method "$3" $4 $5 2>/dev/null || true; }
children() { ask "$1" "$2" org.a11y.atspi.Accessible.GetChildren | grep -o "'[^']*', *\(objectpath \)\?'[^']*'" | sed "s/', *\(objectpath \)\?'/ /; s/'//g"; }
says() { ask "$1" "$2" org.a11y.atspi.Accessible.GetRoleName | cut -d"'" -f2; ask "$1" "$2" $properties.Get org.a11y.atspi.Accessible Name | cut -d"'" -f2; }
found=""
for wanted in "push button|Paused, Go on" "push button|Settings" "slider|Sound"; do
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
    [ "$heard" = "$wanted" ] || { echo "A screen reader hears \"$heard\" in place of \"$wanted\"." >&2; cat "$folder/log" "$folder/game" >&2; exit 1; }
    echo "$heard"
done
for one in "$app|application|Coins" "$frame|frame|Coins"; do [ "${one%%|*}|$(says ${one%%|*} | paste -sd '|')" = "$one" ] || { echo "Not $one" >&2; exit 1; }; done
at="$(ask $part $properties.Get org.a11y.atspi.Value CurrentValue)"
[ "$at" = "(<100.0>,)" ] || { echo "The slider stands at $at" >&2; exit 1; }
