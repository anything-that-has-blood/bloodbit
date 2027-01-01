# Plays coins, paint and pocket with fingers in a booted simulator where they are installed: `sh tools/mobile/touch/run.sh DEVICE PICTURES`.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
bloodbit=$(cd "$here/../../.." && pwd)
device=$1
mkdir -p "$2" "$bloodbit/.tools/touch"
pictures=$(cd "$2" && pwd)
cd "$bloodbit/.tools/touch"
if [ ! -d xcodegen ]; then
    sh "$bloodbit/tools/fetch.sh" https://github.com/yonaskolb/XcodeGen/releases/download/2.49.1/xcodegen.zip 85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b xcodegen.zip
    unzip -q xcodegen.zip
fi
cp "$here/project.yml" "$here/Touch.swift" .
xcodegen/bin/xcodegen generate --quiet
status=0
xcodebuild build-for-testing -project Touch.xcodeproj -scheme Touch -destination "id=$device" -derivedDataPath build >"$pictures/build.txt" 2>&1 || { tail -20 "$pictures/build.txt"; exit 1; }
# Plays the tests with these names and keeps what Xcode says in the file.
play() {
    said=$pictures/$1.txt
    shift
    TEST_RUNNER_PICTURES="$pictures" xcodebuild test-without-building -project Touch.xcodeproj -scheme Touch -destination "id=$device" -derivedDataPath build "$@" >"$said" 2>&1 || status=1
    grep -E 'error:|t = .*(Failure|Assertion)|Unable to|TEST FAILED' "$said" | sort -u | head -20 || true
}
first=$(date "+%Y-%m-%d %H:%M:%S")
# A server for one report: it answers when the report is there.
report=$pictures/report.txt
rm -f answer
mkfifo answer
: >"$report"
nc -l 8734 <answer >"$report" &
server=$!
(
    exec 3>answer
    while ! grep -q '^0 saves ' "$report"; do kill -0 "$server" 2>/dev/null || exit 0; sleep 1; done
    sleep 1
    printf 'HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n' >&3
) &
# Else the first keyboard explains itself.
xcrun simctl spawn "$device" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true
rm -f "$pictures"/report-2-sent-*.png "$pictures"/report-3-slept-*.png
play others -only-testing:Touch/Touch/testCrashReport -only-testing:Touch/Touch/testKeyboard -only-testing:Touch/Touch/testPocket
kill "$server" 2>/dev/null || true
# Its second reminder would cover the count of coins.
xcrun simctl uninstall "$device" org.bloodbit.pocket
xcrun simctl spawn "$device" log show --start "$first" --style compact --predicate 'eventMessage CONTAINS[c] "review" AND (process == "pocket" OR process CONTAINS[c] "store")' >"$pictures/review.txt"
began=$(date "+%Y-%m-%d %H:%M:%S")
play touch -only-testing:Touch/Touch/testFingersSleepAndSaves
expect() {
    found=$(swift "$here/words.swift" "$pictures/$1.png") || found=
    echo "$1: $found"
    echo "$found" | grep -qE "$2" || { echo "$1 does not show: $2"; status=1; }
}
# One of some pictures must show it.
expect_some() {
    for number in 1 2 3 4 5 6 7 8; do
        found=$(swift "$here/words.swift" "$pictures/$1-$number.png") || found=
        echo "$1-$number: $found"
        if echo "$found" | grep -qE "$2"; then return; fi
    done
    echo "$1 never shows: $2"
    status=1
}
expect touch-1-start '[0oO] ?of 12'
expect touch-2-moved '[1-9] ?of 12'
found=$(swift "$here/words.swift" "$pictures/touch-2-home.png") || found='of 12'
echo "touch-2-home: $found"
! echo "$found" | grep -qE 'of 12' || { echo "touch-2-home still shows the game, so it does not sleep"; status=1; }
expect touch-3-woken '[1-9] ?of 12'
expect touch-4-turned '[1-9] ?of 12'
expect touch-5-paused 'Settings'
expect touch-6-settings 'Language'
expect touch-7-german 'Sprache'
expect touch-8-again '[0oO] ?von 12'
grep -aE '^(bloodbit report 1|game: |version: |system: )' "$report" || true
grep -aq '^bloodbit report 1' "$report" && grep -aq '^game: Coins' "$report" || { echo "No report came to the server"; status=1; }
expect report-1-asked 'Send'
expect_some report-2-sent 'Thank you'
expect_some report-3-slept '[0oO] ?of 12'
# Also later, so the last picture counts too.
for number in 1 2 3 4 5 6 7 8; do
    found=$(swift "$here/words.swift" "$pictures/report-3-slept-$number.png") || found=
    ! echo "$found" | grep -q 'Never ask' || { echo "A game that ended in its sleep asks for a report"; status=1; break; }
done
expect keyboard-1-typed '[Mm]oon'
# iOS once put its own "moon" behind the word.
expect keyboard-2-closed '(^| )Moon( |$)'
expect pocket-1-shared 'Copy|AirDrop|Messages|Coins in my pocket'
expect pocket-1-saved 'are in the chest'
expect pocket-2-page '[Bb]loodbit|github'
expect pocket-3-empty 'full again'
expect pocket-4-reminded 'The chest is full'
expect pocket-5-review 'Not Now|Tap a star|[Rr]ate|Enjoying'
# The first game sleeps once, so its loudspeaker takes sound two times. The second one only starts.
xcrun simctl spawn "$device" log show --start "$began" --style compact --predicate 'process == "coins" AND eventMessage CONTAINS "bloodbit sound plays"' >"$pictures/sound.txt"
heard=$(grep -oE 'coins\[[0-9]+' "$pictures/sound.txt" | uniq -c | awk '{ printf "%s ", $1 }')
echo "sound began, for each start of the game: ${heard:-never}"
case "$heard" in [2-9]*' '[1-9]*) ;; *) echo "The sound does not come back after sleep, or does not start"; status=1 ;; esac
exit "$status"
