# Tries the request of an Android app, `Fetch.java`, against bad servers. It needs only Java 17, no phone: `sh tools/mobile/fetch/run.sh`.
set -e
here=$(cd "$(dirname "$0")" && pwd)
to=$(mktemp -d)
trap 'rm -rf "$to"' EXIT
javac -d "$to" "$here/../android/app/Fetch.java" "$here/Hostile.java"
java -Djava.net.useSystemProxies=false -cp "$to" org.bloodbit.Hostile "$to"
