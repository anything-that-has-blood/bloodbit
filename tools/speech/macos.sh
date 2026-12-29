#!/bin/sh
# Asks macOS what a screen reader hears of the pause menu of coins, over the accessibility of the system: `sh tools/speech/macos.sh [PROGRAM]`. The terminal needs the right "Accessibility".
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
        if role of part is "AXSlider" then set heard to heard & "|" & ((value of part) as integer)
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
# A Mac draws 60 pictures a second, and one question takes a second.
awk '{ $1 *= 8; print }' tools/speech/hands.txt > "$folder/hands"
BLOODBIT_EXAMPLE=coins BLOODBIT_WINDOW=1 BLOODBIT_FRAMES=100000 BLOODBIT_HANDS="$folder/hands" BLOODBIT_SAVES="$folder/saves" "$program" > "$folder/game" 2>&1 &
game=$!
for wanted in "Coins|AXButton|Paused, Go on" "Coins|AXButton|Settings" "Coins|AXSlider|Sound|100"; do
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
done
