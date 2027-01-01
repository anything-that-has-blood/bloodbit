# Packs in the app and on a server, and settings from a server: `sh tools/mobile/far.sh android|ios-sim PICTURES` with one open emulator or simulator.
# It changes the window of `convoy` for its second app and puts it back. The server is this computer.
set -e
target=$1
mkdir -p "$2"
pictures=$(cd "$2" && pwd)
cd "$(dirname "$0")/../.."
. tools/env.sh
status=0
server=
code=examples/convoy/convoy.blood
kept=$(mktemp)
along=examples/convoy/along.txt
cp "$code" "$kept"
trap 'cp "$kept" "$code"; rm -f "$along"; [ -z "$server" ] || kill "$server"' EXIT
if [ "$target" = android ]; then
    adb reverse tcp:8123 tcp:8123
    adb reverse tcp:8124 tcp:8124
    adb shell settings put secure immersive_mode_confirmations confirmed
    # Without this Android asks a server of Google whether a network is good, and leaves the wireless one when no answer comes.
    adb shell settings put global captive_portal_mode 0
    adb shell svc wifi disable
fi

# Makes the app and puts it on the phone, as if it was never there.
bring() {
    tools/bit pack "$1" "$target" >"$pictures/$1-build.txt" 2>&1 || { tail -40 "$pictures/$1-build.txt"; exit 1; }
    if [ "$target" = android ]; then
        adb uninstall "org.bloodbit.$1" >/dev/null 2>&1 || true
        adb install "dist/$1-android/$1.apk" >/dev/null
    else
        xcrun simctl uninstall booted "org.bloodbit.$1" || true
        xcrun simctl install booted "dist/$1-ios-sim/build/$1.app"
    fi
}

# play GAME SECONDS PICTURE [NAME VALUE]: starts it, waits, and keeps its picture and its log.
play() {
    game=org.bloodbit.$1 seconds=$2 shot=$pictures/$3 name=${4:-BLOODBIT_MEASURE} value=${5:-1}
    if [ "$target" = android ]; then
        adb shell am force-stop "$game"
        adb logcat -c
        adb shell am start -W -n "$game/org.bloodbit.Game" --es BLOODBIT_MEASURE 1 --es "$name" "$value" >/dev/null
        sleep "$seconds"
        adb exec-out screencap -p >"$shot.png"
        adb logcat -d -v raw -s bloodbit >"$shot.txt"
        adb logcat -d >"$shot-system.txt"
        grep ' door ' "$shot-system.txt" | tail -3 || true
        adb shell pidof "$game" >/dev/null || { echo "$3: the game ended by itself"; tail -20 "$shot.txt"; status=1; }
        adb shell am force-stop "$game"
    else
        env SIMCTL_CHILD_BLOODBIT_MEASURE=1 "SIMCTL_CHILD_$name=$value" xcrun simctl launch --terminate-running-process --stdout="$shot.txt" --stderr="$shot.txt" booted "$game" >/dev/null
        sleep "$seconds"
        xcrun simctl io booted screenshot "$shot.png" >/dev/null 2>&1
        xcrun simctl terminate booted "$game" || { echo "$3: the game ended by itself"; tail -20 "$shot.txt"; status=1; }
    fi
}

# The last words of the log about the network.
expect() {
    said=$(grep -a '^network: ' "$pictures/$1.txt" | tail -1) || said=
    echo "$1: $said"
    echo "$said" | grep -qE "$2" || { echo "$1 does not say: $2"; tail -15 "$pictures/$1.txt"; status=1; }
}

# Words that it said at least one time.
once() {
    grep -aE "$2" "$pictures/$1.txt" | head -1 | grep . || { echo "$1 never said: $2"; status=1; }
}

never() {
    ! grep -aE "$2" "$pictures/$1.txt" | head -1 | grep . || { echo "$1 must not say: $2"; status=1; }
}

# What Android says about the network that it uses.
over() {
    adb shell dumpsys connectivity | tr -d '\r' >"$pictures/network.txt"
    number=$(sed -n 's/^Active default network: //p' "$pictures/network.txt" | head -1)
    grep "NetworkAgentInfo{network{$number}" "$pictures/network.txt" | head -1 | grep -oE 'Transports: [A-Z]+|Capabilities: [A-Z_&]+' | head -2 | tr '\n' ' '
}

# reached free|costs SECONDS: waits until Android goes over such a network.
reached() {
    for _ in $(seq $(($2 / 2))); do
        sleep 2
        words=$(over)
        case "$words" in '') kind=none ;; *NOT_METERED*) kind=free ;; *) kind=costs ;; esac
        [ "$kind" != "$1" ] || { echo "the network now ($1): $words"; return 0; }
    done
    return 1
}

# Without its wireless network the emulator has only a mobile one, which costs. Sometimes it has none: then the wireless one is told to cost.
network() {
    if [ "$1" = costs ]; then
        adb shell svc wifi disable
        reached costs 40 && return
        adb shell svc wifi enable
        sleep 5
        adb shell cmd wifi connect-network AndroidWifi open -m || true
    else
        adb shell svc wifi enable
        reached free 60 && return
        adb shell cmd wifi connect-network AndroidWifi open || true
    fi
    reached "$1" 60 || { echo "Android has no such network ($1): $words"; status=1; }
}

serve() {
    tools/bit serve "$1" port "$2" >/dev/null &
    server=$!
    sleep 3
    curl -sf -o /dev/null "http://localhost:$2/$3" || { echo "there is no server at $2"; status=1; }
}

quiet() { kill "$server"; wait "$server" 2>/dev/null || true; server=; }

wait_long=22
[ "$target" = android ] && wait_long=70
bring convoy
play convoy "$wait_long" far-1-in-the-app
expect far-1-in-the-app ' 0 still to come$'
if [ "$target" = android ]; then
    inside=$(adb shell run-as org.bloodbit.convoy ls no_backup/game/packs | tr -d '\r' | tr '\n' ' ')
    echo "unpacked: $inside"
    case "$inside" in *.parts\ *) echo "The packs lie twice on the phone"; status=1 ;; *.parts.in\ *) ;; *) echo "The packs are not in the app"; status=1 ;; esac
fi

sed -e 's|title: "Convoy" }|title: "Convoy", packs: "http://localhost:8123" }|' -e 's|^        app.limit(MEMORY, CARD)|&\
        app.download("way", ["examples/climb/"])|' "$kept" >"$code"
# Nobody needs this one at once, so only the region asks for it.
echo examples/climb/tree-single-a.model >"$along"
bring convoy
[ "$target" != android ] || network free
play convoy "$wait_long" far-2-no-network
never far-2-no-network 'waits for a network'
expect far-2-no-network ' 0 KB from the server, 0 KB from the store, 0 KB from the app'
if [ "$target" = android ]; then
    # Without its wireless network the emulator has only a mobile one, which costs.
    network costs
    serve dist/convoy-packs 8123 table
    play convoy "$wait_long" far-3-costs
    expect far-3-costs ' [1-9][0-9]* KB from the server'
    once far-3-costs 'way waits for a network that costs nothing'
    network free
    adb shell pm clear org.bloodbit.convoy >/dev/null
else serve dist/convoy-packs 8123 table; fi
play convoy "$wait_long" far-4-server
never far-4-server 'waits for a network'
expect far-4-server ' [1-9][0-9]* KB from the server.*way has 100 %'
quiet
play convoy "$wait_long" far-5-from-the-store
expect far-5-from-the-store ' 0 KB from the server, [1-9][0-9]* KB from the store.*way has 100 %'
cp "$kept" "$code"

# A day of five minutes in the orchard with a goal of 50 apples: nobody but the server says so. After a short day the question whether the game may send numbers would hide the goal.
mkdir -p dist/far/settings
sed -e 's/^apples = [0-9]*/apples = 60/' -e 's/^enough = [0-9]*/enough = 50/' -e 's/^pause = [0-9.]*/pause = 5.0/' examples/orchard/orchard.toml >dist/far/settings/orchard.toml
serve dist/far 8124 settings/orchard.toml
bring orchard
play orchard "$wait_long" far-6-settings BLOODBIT_SERVER http://localhost:8124
quiet
if [ "$target" = android ]; then found=$(tesseract "$pictures/far-6-settings.png" - --psm 11 2>/dev/null | tr '\n' ' '); else found=$(swift tools/mobile/touch/words.swift "$pictures/far-6-settings.png"); fi
echo "far-6-settings: $found"
echo "$found" | grep -qE 'of ?[5S][0oO]' || { echo "far-6-settings has not the values of the server"; status=1; }
exit "$status"
