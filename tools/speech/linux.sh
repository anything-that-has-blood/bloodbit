#!/bin/sh
# Asks the system what a screen reader finds in the pause menu of coins. It walks through the controls, gives one the keys, presses a button, moves a slider and switches a check box. Then it reads and writes the field of paint, and moves its caret: `sh tools/hidden.sh sh tools/speech/linux.sh [COINS PAINT]`. Needs dbus-daemon, at-spi2-core and gdbus.
# It has a bus of its own, so nothing on the desktop hears it. The screen reader comes when the game runs already.
set -e
cd "$(dirname "$0")/../.."
coins="${1:-dist/coins}"
paint="${2:-dist/paint}"
folder="$(mktemp -d)"
trap 'kill $game $bus $hears 2>/dev/null || true; wait 2>/dev/null || true; rm -r "$folder"' EXIT
dbus-daemon --session --nofork --print-address=3 3> "$folder/address" 2> "$folder/log" &
bus=$!
for _ in $(seq 100); do [ -s "$folder/address" ] && break; sleep 0.1; done
DBUS_SESSION_BUS_ADDRESS="$(cat "$folder/address")"
export DBUS_SESSION_BUS_ADDRESS
# The key that opens the menu comes from a file. All the rest the screen reader does itself.
play() {
    BLOODBIT_EXAMPLE="$1" BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100000 BLOODBIT_HANDS=tools/speech/hands.txt BLOODBIT_SAVES="$folder/saves" "$2" > "$folder/game" 2>&1 &
    game=$!
}
play coins "$coins"
sleep 1
properties=org.freedesktop.DBus.Properties
face=org.a11y.atspi
gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus --method $properties.Set org.a11y.Status ScreenReaderEnabled '<true>' > "$folder/set"
spoken="$(gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus --method org.a11y.Bus.GetAddress | sed "s/^('//; s/',)\$//")"
fail() { echo "$1" >&2; cat "$folder/log" "$folder/game" >&2; exit 1; }
# A thing is two words: its bus and its path. `ask BUS PATH METHOD [VALUE...]`.
ask() {
    to="$1" path="$2" method="$3"
    shift 3
    LC_ALL=C.UTF-8 gdbus call --address "$spoken" --dest "$to" --object-path "$path" --method "$method" "$@" 2>/dev/null < /dev/null || true
}
children() { ask "$1" "$2" $face.Accessible.GetChildren | grep -oE "'[^']*', *(objectpath )?'[^']*'" | sed -E "s/', *(objectpath )?'/ /; s/'//g"; }
says() { echo "$(ask "$1" "$2" $face.Accessible.GetRoleName | cut -d"'" -f2)|$(ask "$1" "$2" $properties.Get $face.Accessible Name | cut -d"'" -f2)"; }
press() { ask "$1" "$2" $face.Action.DoAction 0; }
# The first of the two numbers of a state has the bit 2 for the window with the keys, 16 for a box that is on, 4096 for the control with the keys.
has() { state="$(ask "$1" "$2" $face.Accessible.GetState | grep -oE '[0-9]{3,}' | head -1)"; [ $((${state:-0} & $3)) != 0 ]; }
# Waits until the menu has these controls in this order, and keeps their places in `all`. What a button is set to ("Picture: Fine") is left out: it depends on the computer.
finds() {
    wanted="$(printf '%s\n' "$@")"
    found=""
    for _ in $(seq 400); do
        kill -0 $game 2>/dev/null || fail "The game ended"
        app="$(children $face.Registry /org/a11y/atspi/accessible/root | head -1)"
        frame="$([ -z "$app" ] || children $app | head -1)"
        all="$([ -z "$frame" ] || children $frame)"
        found="$(echo "$all" | while read -r one; do [ -z "$one" ] || says $one; done | sed 's/: .*//')"
        [ "$found" != "$wanted" ] || break
        sleep 0.05
    done
    [ "$found" = "$wanted" ] || fail "A screen reader finds:
$found
in place of:
$wanted"
    echo "$found" | paste -sd ',' -
}
# The place of the control with this number, from 1.
place() { echo "$all" | sed -n "$1p"; }
# Waits until a question has this answer: `becomes ANSWER BUS PATH METHOD [VALUE...]`.
becomes() {
    answer="$1"
    shift
    for _ in $(seq 200); do
        got="$(ask "$@")"
        [ "$got" != "$answer" ] || return 0
        sleep 0.05
    done
    fail "$3 says $got in place of $answer"
}
waits() { for _ in $(seq 200); do if "$@"; then return 0; fi; sleep 0.05; done; fail "Not so: $*"; }

finds "push button|Paused, Go on" "push button|Settings" "push button|Start again" "push button|Quit"
settings="$(place 2)"
again="$(place 3)"
for one in "$app|application|Coins" "$frame|frame|Coins"; do [ "${one%%|*}|$(says ${one%%|*})" = "$one" ] || fail "Not $one"; done
[ "$(ask $again $face.Component.GrabFocus)" = "(true,)" ] || fail "Nobody can give the button the keys"
# "Paused" belonged to the first button only while that one had the keys.
finds "push button|Go on" "push button|Settings" "push button|Start again" "push button|Quit"
if has $frame 2; then waits has $again 4096; echo "\"Start again\" has the keys."; else echo "This desktop gives no window the keys."; fi
room="$(ask $again $face.Component.GetExtents 'uint32 1' | sed 's/[^0-9-]/ /g')"
set -- $room
[ $# = 4 ] && [ "$3" -gt 20 ] && [ "$4" -gt 10 ] || fail "The button has no place: $room"
ask $frame $face.Component.GetAccessibleAtPoint $(($1 + $3 / 2)) $(($2 + $4 / 2)) 'uint32 1' | grep -q "'${again#* }'" || fail "The button is not at its place: $room"
[ "$(press $settings)" = "(true,)" ] || fail "Nobody can press the button"
finds "slider|Sound" "push button|Picture" "push button|Screen ratio" "push button|Size of words" "push button|Language" "check box|Whole screen" "check box|Subtitles" "push button|Back"
[ "$(press $settings)" = "(false,)" ] || fail "A button that is gone was pressed"
slider="$(place 1)"
box="$(place 7)"
becomes "(<100.0>,)" $slider $properties.Get $face.Value CurrentValue
ask $slider $properties.Set $face.Value CurrentValue '<50.0>' > "$folder/set"
becomes "(<50.0>,)" $slider $properties.Get $face.Value CurrentValue
echo "The screen reader opened the settings and moved the slider to 50."
off() { ! has "$@"; }
waits has $box 16
for wanted in off has; do
    [ "$(press $box)" = "(true,)" ] || fail "Nobody can switch the check box"
    waits $wanted $box 16
done
echo "The screen reader switched the check box off and on."

kill $game
wait $game 2>/dev/null || true
play paint "$paint"
finds "entry|Give them a name" "slider|Colour" "slider|Rough" "slider|Metal" "check box|They turn" "push button|By chance"
field="$(place 1)"
# The end of a text is -1, which gdbus would take for an option.
text() { becomes "('$1',)" $field $face.Text.GetText 0 1000; }
text ""
writes() { [ "$(ask $field "$@")" = "(true,)" ] || fail "Nobody can write into the field: $*"; }
writes $face.EditableText.SetTextContents "'Ada Lovelace'"
text "Ada Lovelace"
becomes "(<12>,)" $field $properties.Get $face.Text CharacterCount
becomes "('Lovelace', 4, 12)" $field $face.Text.GetStringAtOffset 6 'uint32 1'
writes $face.EditableText.InsertText 4 "'of '" 3
text "Ada of Lovelace"
writes $face.EditableText.DeleteText 3 15
text "Ada"
finds "entry|Give them a name" "slider|Colour" "slider|Rough" "slider|Metal" "check box|They turn" "push button|By chance"
echo "The screen reader wrote into the field and read it."

# The fifth letter has four bytes, and two units in UTF-16. AT-SPI counts it as one.
LC_ALL=C.UTF-8 gdbus monitor --address "$spoken" --dest "${app%% *}" > "$folder/heard" 2>&1 &
hears=$!
caret() { becomes "(<$1>,)" $field $properties.Get $face.Text CaretOffset; }
waits grep -q "Monitoring signals" "$folder/heard"
writes $face.EditableText.SetTextContents "'Zoë 💜 Ri'"
becomes "(<8>,)" $field $properties.Get $face.Text CharacterCount
becomes "(128156,)" $field $face.Text.GetCharacterAtOffset 4
caret 8
becomes "(0,)" $field $face.Text.GetNSelections
writes $face.Text.SetCaretOffset 1
caret 1
writes $face.Text.AddSelection 4 6
becomes "(1,)" $field $face.Text.GetNSelections
becomes "(4, 6)" $field $face.Text.GetSelection 0
caret 6
writes $face.Text.RemoveSelection 0
becomes "(0,)" $field $face.Text.GetNSelections
# The caret stays behind what goes in.
writes $face.EditableText.InsertText 7 "'o'" 1
caret 8
becomes "(111,)" $field $face.Text.GetCharacterAtOffset 7
letter="$(ask $field $face.Text.GetCharacterExtents 0 'uint32 1' | sed 's/uint32//g; s/[^0-9-]/ /g')"
room="$(ask $field $face.Component.GetExtents 'uint32 1' | sed 's/[^0-9-]/ /g')"
set -- $letter $room
[ $# = 8 ] && [ "$1" -ge "$5" ] && [ "$3" -gt 2 ] && [ "$3" -lt 40 ] && [ "$2" = "$6" ] || fail "The first letter is not in the field: $letter in $room"
becomes "(0,)" $field $face.Text.GetOffsetAtPoint $(($1 + 1)) $(($2 + $4 / 2)) 'uint32 1'
for event in "TextCaretMoved ('', 1, 0" "TextCaretMoved ('', 6, 0" "TextSelectionChanged (''" "TextChanged ('insert', 7, 1, <'o'>"; do
    for _ in $(seq 100); do ! grep -qF "$event" "$folder/heard" || break; sleep 0.05; done
    grep -qF "$event" "$folder/heard" || fail "Nobody heard $event in:
$(cat "$folder/heard")"
done
kill $hears
echo "The screen reader moved the caret, selected letters and heard of both."
