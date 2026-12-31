#!/bin/sh
# Asks macOS what a screen reader hears of the pause menu of coins, and presses a button, moves a slider and switches a check box, over the accessibility of the system: `sh tools/speech/macos.sh [PROGRAM]`. The terminal needs the right "Accessibility", and the game comes to the front. `inside.sh` needs neither.
set -e
cd "$(dirname "$0")/../.."
program="${1:-dist/coins}"
folder="$(mktemp -d)"
trap 'kill $game 2>/dev/null || true; wait 2>/dev/null || true; rm -r "$folder"' EXIT
cat > "$folder/ask" <<'END'
on run argv
    tell application "System Events"
        set game to first process whose unix id is ((item 1 of argv) as integer)
        if not frontmost of game then set frontmost of game to true
        set part to first UI element of (first UI element of window 1 of game whose role is "AXGroup")
        set heard to (role of part) & "|" & (description of part)
        if role of part is in {"AXSlider", "AXCheckBox"} then set heard to heard & "|" & ((value of part) as integer)
        return (name of window 1 of game) & "|" & heard
    end tell
end run
END
cat > "$folder/keys" <<'END'
on run argv
    tell application "System Events"
        set game to first process whose unix id is ((item 1 of argv) as integer)
        set part to first UI element of (first UI element of window 1 of game whose role is "AXGroup")
        set main to value of attribute "AXFocusedUIElement" of game
        return "in front: " & (frontmost of game) & ", keys: " & (focused of part) & ", the system says: " & (role of main) & " " & (description of main)
    end tell
end run
END
cat > "$folder/use" <<'END'
on run argv
    tell application "System Events"
        set game to first process whose unix id is ((item 1 of argv) as integer)
        set part to first UI element of (first UI element of window 1 of game whose role is "AXGroup")
        if item 2 of argv is "set" then
            set value of part to ((item 3 of argv) as integer)
        else
            perform action (item 2 of argv) of part
        end if
    end tell
end run
END
# A Mac draws 60 pictures a second, and one question takes a second.
play() {
    awk '{ $1 *= 8; print }' "$1" > "$folder/hands"
    BLOODBIT_EXAMPLE=coins BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100000 BLOODBIT_HANDS="$folder/hands" BLOODBIT_SAVES="$folder/saves" "$program" > "$folder/game" 2>&1 &
    game=$!
}
# Waits until the control with the keys is this one.
hear() {
    wanted="$1"
    heard=""
    for _ in $(seq 300); do
        kill -0 $game || { cat "$folder/game" >&2; exit 1; }
        heard="$(osascript "$folder/ask" $game 2> "$folder/error" || true)"
        [ "$heard" != "$wanted" ] || break
        sleep 0.05
    done
    [ "$heard" = "$wanted" ] || { echo "A screen reader hears \"$heard\" in place of \"$wanted\"." >&2; cat "$folder/error" "$folder/game" >&2
        osascript -e "tell application \"System Events\" to get entire contents of window 1 of (first process whose unix id is $game)" >&2 || true
        exit 1
    }
    echo "$heard, $(osascript "$folder/keys" $game 2>&1 || true)"
}
use() { osascript "$folder/use" $game "$@" > /dev/null; }
play tools/speech/hands.txt
hear "Coins|AXButton|Paused, Go on"
hear "Coins|AXButton|Settings"
use AXPress
hear "Coins|AXSlider|Sound|100"
use set 50
hear "Coins|AXSlider|Sound|50"
use AXDecrement
hear "Coins|AXSlider|Sound|45"
use AXIncrement
hear "Coins|AXSlider|Sound|50"
kill $game
wait $game 2>/dev/null || true
play tools/speech/box.txt
hear "Coins|AXCheckBox|Subtitles|1"
use AXPress
hear "Coins|AXCheckBox|Subtitles|0"
use AXPress
hear "Coins|AXCheckBox|Subtitles|1"
