#!/bin/sh
# Asks macOS what a screen reader finds in the pause menu of coins. It walks through the controls, gives one the keys, presses a button, moves a slider and switches a check box, over the accessibility of the system. Then it reads and writes the field of paint, also where its caret stands: `sh tools/speech/macos.sh [COINS PAINT]`. The terminal needs the right "Accessibility", and the game comes to the front. `inside.sh` needs neither.
set -e
cd "$(dirname "$0")/../.."
coins="${1:-dist/coins}"
paint="${2:-dist/paint}"
folder="$(mktemp -d)"
trap 'kill $game 2>/dev/null || true; wait 2>/dev/null || true; rm -r "$folder"' EXIT
# Each line: what a control is, its name, and the number of a slider or a check box, or the words in a field.
cat > "$folder/ask" <<'END'
on run argv
    set found to ""
    tell application "System Events"
        set game to first process whose unix id is ((item 1 of argv) as integer)
        if not frontmost of game then set frontmost of game to true
        repeat with part in (UI elements of (first UI element of window 1 of game whose role is "AXGroup"))
            set found to found & (role of part) & "|" & (description of part)
            if role of part is in {"AXSlider", "AXCheckBox"} then set found to found & "|" & ((value of part) as integer)
            if role of part is "AXTextField" then set found to found & "|" & (value of part)
            set found to found & linefeed
        end repeat
    end tell
    return found
end run
END
cat > "$folder/keys" <<'END'
on run argv
    tell application "System Events"
        set game to first process whose unix id is ((item 1 of argv) as integer)
        set main to value of attribute "AXFocusedUIElement" of game
        return (name of window 1 of game) & "|" & (role of main) & "|" & (description of main)
    end tell
end run
END
# `ID NUMBER keys`, `ID NUMBER set 50`, `ID NUMBER write WORDS`, `ID NUMBER insert WORDS` (at the caret, or for what is selected), `ID NUMBER count`, `ID NUMBER at` or `ID NUMBER ACTION`: the number says which control it is, from 1.
cat > "$folder/use" <<'END'
on run argv
    tell application "System Events"
        set game to first process whose unix id is ((item 1 of argv) as integer)
        set part to UI element ((item 2 of argv) as integer) of (first UI element of window 1 of game whose role is "AXGroup")
        set deed to item 3 of argv
        if deed is "keys" then
            set focused of part to true
        else if deed is "set" then
            set value of part to ((item 4 of argv) as integer)
        else if deed is "write" then
            set value of part to item 4 of argv
        else if deed is "insert" then
            set value of attribute "AXSelectedText" of part to item 4 of argv
        else if deed is "count" then
            return (value of attribute "AXNumberOfCharacters" of part as text) & "|" & (value of attribute "AXSelectedText" of part)
        else if deed is "at" then
            set {x, y} to position of part
            set {wide, high} to size of part
            return (y as text) & " " & (wide as text) & " " & (high as text)
        else
            perform action deed of part
        end if
    end tell
end run
END
# A Mac draws 60 pictures a second, and one question takes a second.
awk '{ $1 *= 8; print }' tools/speech/hands.txt > "$folder/hands"
play() {
    BLOODBIT_EXAMPLE="$1" BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100000 BLOODBIT_HANDS="$folder/hands" BLOODBIT_SAVES="$folder/saves" "$2" > "$folder/game" 2>&1 &
    game=$!
}
fail() {
    echo "$1" >&2
    cat "$folder/error" "$folder/game" >&2
    osascript -e "tell application \"System Events\" to get entire contents of window 1 of (first process whose unix id is $game)" >&2 || true
    exit 1
}
# Waits until the menu has these controls in this order. What a button is set to ("Picture: Fine") is left out: it depends on the computer.
finds() {
    wanted="$(printf '%s\n' "$@")"
    found=""
    for _ in $(seq 300); do
        kill -0 $game 2>/dev/null || fail "The game ended"
        found="$(osascript "$folder/ask" $game 2> "$folder/error" | sed 's/: .*//' || true)"
        [ "$found" != "$wanted" ] || break
        sleep 0.05
    done
    [ "$found" = "$wanted" ] || fail "A screen reader finds:
$found
in place of:
$wanted"
    echo "$found" | paste -sd ',' -
}
# Waits until the system says that this one has the keys.
keys() {
    for _ in $(seq 100); do
        got="$(osascript "$folder/keys" $game 2> "$folder/error" || true)"
        [ "$got" != "$1" ] || { echo "The keys: $got"; return 0; }
        sleep 0.05
    done
    fail "The keys: $got in place of $1"
}
use() { osascript "$folder/use" $game "$@"; }
settings() { finds "AXSlider|Sound|$1" "AXButton|Picture" "AXButton|Screen ratio" "AXButton|Size of words" "AXButton|Language" "AXCheckBox|Whole screen|0" "AXCheckBox|Subtitles|$2" "AXButton|Back"; }
play coins "$coins"
finds "AXButton|Paused, Go on" "AXButton|Settings" "AXButton|Start again" "AXButton|Quit"
keys "Coins|AXButton|Paused, Go on"
under=0
for number in 1 2 3 4; do
    room="$(use $number at)"
    set -- $room
    [ $# = 3 ] && [ "$1" -gt "$under" ] && [ "$2" -gt 20 ] && [ "$3" -gt 10 ] || fail "Control $number has no place under the one before it: $room"
    under="$1"
done
use 3 keys > /dev/null
keys "Coins|AXButton|Start again"
# "Paused" belonged to the first button only while that one had the keys.
finds "AXButton|Go on" "AXButton|Settings" "AXButton|Start again" "AXButton|Quit"
use 2 AXPress > /dev/null
settings 100 1
use 1 set 50 > /dev/null
settings 50 1
use 1 AXDecrement > /dev/null
settings 45 1
use 1 AXIncrement > /dev/null
settings 50 1
use 7 AXPress > /dev/null
settings 50 0
keys "Coins|AXCheckBox|Subtitles"
use 7 AXPress > /dev/null
settings 50 1

kill $game
wait $game 2>/dev/null || true
play paint "$paint"
field() { finds "AXTextField|Give them a name|$1" "AXSlider|Colour|8" "AXSlider|Rough|26" "AXSlider|Metal|40" "AXCheckBox|They turn|1" "AXButton|By chance"; }
field ""
for words in "Ada Lovelace" "Zoë" "" "Zoë 💜 Ri"; do
    use 1 write "$words" > /dev/null
    field "$words"
done
# The caret stands behind the last letter, and the system counts the heart as two.
use 1 insert "o" > /dev/null
field "Zoë 💜 Rio"
got="$(use 1 count)"
[ "$got" = "10|" ] || fail "The field has $got in place of 10 characters with none of them selected"
