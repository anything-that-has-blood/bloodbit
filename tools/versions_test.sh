#!/bin/sh
# Tries `tools/versions.sh` without a network: what it finds in the scripts, how it reads the answers of the servers, and that THIRD_PARTY.md names each work with its version.
set -e
export LC_ALL=C
root=$(cd "$(dirname "$0")/.." && pwd)
script=$root/tools/versions.sh
folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
failed=0
same() { [ "$2" = "$3" ] || { printf '%s\n  wanted: %s\n  got:    %s\n' "$1" "$2" "$3" >&2; failed=1; }; }
# The answer is the text that comes in. The parts of the result stand between bars.
judge() { sh "$script" judge "$1" "$2" "$3" | tr '\t' '|'; }

a=1111111111111111111111111111111111111111
b=2222222222222222222222222222222222222222
c=3333333333333333333333333333333333333333
sum=4444444444444444444444444444444444444444444444444444444444444444
tags() { printf '003e%s HEAD\n003e%s refs/tags/v7\n006e%s refs/tags/v7.0.1 peeled:%s\n003e%s refs/tags/v7.0.9\n003e%s refs/tags/v7.0.10\n003e%s refs/tags/v8.0.0-rc1\n0000' $c $a $c $a $b $b $c; }
same "a tag that is old" "old|v7.0.9|v7.0.10" "$(tags | judge git v7.0.9)"
same "a tag that is the newest" "new|v7.0.10|v7.0.10" "$(tags | judge git v7.0.10)"
same "a commit has the longest name of its tags, also behind a tag with words" "old|v7.0.1|v7.0.10" "$(tags | judge git $a)"
same "the last commit" "new|3333333, the last commit|3333333" "$(printf '003e%s HEAD\n0000' $c | judge git $c)"
same "another commit" "old|1111111|3333333, the last commit, and the tag v7.0.10" "$(tags | sed "s/$a/$b/g" | judge git $a)"
same "other names of tags stay out" "old|release-3.4.20|release-3.4.22" "$(printf '003e%s refs/tags/release-3.4.20\n003e%s refs/tags/release-3.4.22\n003e%s refs/tags/prerelease-3.5.1\n' $a $b $c | judge git release-3.4.20)"
same "a number and a commit in one tag" "old|master-1307-0a45f1e|master-1352-400a530" "$(printf '003e%s refs/tags/master-1307-0a45f1e\n003e%s refs/tags/master-1352-400a530\n003e%s refs/tags/master-9251756\n' $a $b $c | judge git master-1307-0a45f1e)"
same "Git for Windows" "old|v2.56.1.windows.1|v2.56.1.windows.2" "$(printf '003e%s refs/tags/v2.56.1.windows.2\n' $a | judge git v2.56.1.windows.1)"
same "a tag without a number" "unknown|models|this name has no number" "$(tags | judge git models)"
same "no answer of Git" "unknown|1111111|the answer has no tag and no commit" "$(echo '<html>' | judge git $a)"
same "PyPI" "old|2.11.0+cu130|2.14.1" "$(printf '{"info":{"description":"a \\"version\\":\\"9.9\\" b","version":"2.14.1"},"releases":{"1.0":[{"version":"1.0"}]}}' | judge pypi 2.11.0+cu130)"
same "PyPI, the same for a card" "new|2.11.0+cu130|2.11.0" "$(echo '{"info":{"version":"2.11.0"}}' | judge pypi 2.11.0+cu130)"
same "npm" "old|6.0.0|6.0.1" "$(echo '{"name":"@fontsource/geist","version":"6.0.1"}' | judge npm 6.0.0)"
same "npm with another text" "unknown|6.0.0|the answer has no version" "$(echo '{"error":"not found"}' | judge npm 6.0.0)"
same "Gradle" "new|9.9.4|9.9.4" "$(printf '{\n  "version" : "9.9.4",\n  "current" : true\n}\n' | judge gradle 9.9.4)"
same "Maven, without the alphas" "old|9.1.0|9.2.1" "$(printf '<release>10.0.0-alpha01</release>\n<version>9.1.0</version>\n<version>9.2.1</version>\n<version>10.0.0-alpha01</version>\n' | judge maven 9.1.0)"
same "Android, only finished packages" "old|27.2.1|30.0.5" "$(printf '<remotePackage path="ndk;31.0.1">\n<channelRef ref="channel-1"/>\n<remotePackage path="ndk;30.0.5">\n<channelRef ref="channel-0"/>\n<remotePackage path="tools;99">\n<channelRef ref="channel-0"/>\n' | judge android 27.2.1 'ndk;')"
same "a page with only the number" "old|1.4.309.0|1.4.370.0" "$(printf '1.4.370.0' | judge vulkan 1.4.309.0)"
same "a model" "old|1111111|2222222" "$(printf '{"id":"a/b","sha":"%s"}' $b | judge model $a)"
same "a file with its checksum" "new|4444444|4444444" "$(printf 'HTTP/2 302\r\nx-linked-etag: "%s"\r\n\r\nHTTP/2 200\r\netag: "%s"\r\n' $sum $b | judge file $sum)"
same "a file without one" "unknown|4444444|the answer has no checksum" "$(printf 'HTTP/2 200\r\n' | judge file $sum)"

git init -q "$folder/here"
mkdir -p "$folder/here/tools/models" "$folder/here/.github/workflows"
cat > "$folder/here/tools/get.sh" <<END
VERSION=v1.4.2
hub=https://huggingface.co
sh tools/fetch.sh https://github.com/one/card/releases/download/\$VERSION/card.tar $sum card.tar
git clone -q --depth 1 -b release-3.4.20 https://github.com/two/window.git "\$work"
git clone -q https://github.com/three/moves.git moves
git -C moves checkout -q $a
take small four/small $b /small.h
model five/words $c models/words
fetch a.gguf $sum \$hub/six/pictures/resolve/main/deep/a.gguf
git clone -q "https://github.com/\$repository.git"
echo "Read https://github.com/seven/licence/blob/v1/LICENSE"
END
echo "      - uses: eight/cache/restore@$a # v6.1.0" > "$folder/here/.github/workflows/check.yml"
printf 'torch==2.11.0+cu130\nmath @ git+https://github.com/nine/math.git@%s\n' $b > "$folder/here/tools/models/packages.lock"
git -C "$folder/here" add -A
same "what the scripts fetch" "eight/cache $a git .github/workflows/check.yml:1
one/card v1.4.2 git tools/get.sh:1
two/window release-3.4.20 git tools/get.sh:4
three/moves $a git tools/get.sh:6
four/small $b git tools/get.sh:7
five/words $c model tools/get.sh:8
six/pictures deep/a.gguf $sum file tools/get.sh:9
torch 2.11.0+cu130 pypi tools/models/packages.lock:1
nine/math $b git tools/models/packages.lock:2" "$(VERSIONS_ROOT=$folder/here sh "$script" found 2> /dev/null | awk -F '\t' '{ print $1, $2, $3, $5 }')"

# Nobody listens at this port, so each question ends at once.
HTTPS_PROXY=http://127.0.0.1:9 https_proxy=http://127.0.0.1:9 VERSIONS_RETRY=0 VERSIONS_ROOT=$folder/here sh "$script" card cache > "$folder/silent" 2> /dev/null || same "a silent server is no fault" 0 1
same "a silent server is said, and the next one is asked" 2 "$(grep -c 'github.com does not answer' "$folder/silent")"

sh "$script" found > "$folder/found" 2> "$folder/lost"
same "the rows of tools/versions.sh find their versions" "" "$(cat "$folder/lost")"
# A line with an address and a checksum fetches something. The version of Gradle stands some lines above its address, and a row names it.
(cd "$root" && git grep -nE 'https://.*[^0-9a-f][0-9a-f]{64}([^0-9a-f]|$)' -- tools .github/workflows ':!tools/versions*' | grep -vE 'anything-that-has-blood/bloodbit|services\.gradle\.org' | cut -d: -f1,2) | while read -r line; do cut -f6 "$folder/found" | grep -qxF "$line" || echo "$line"; done > "$folder/unseen"
same "tools/versions.sh sees each line that fetches something" "" "$(cat "$folder/unseen")"
awk -F '\t' '
    FNR == NR { line[++count] = $0; next }
    $3 == "pypi" { next }
    {
        number = $2; sub(/^[^0-9]*/, "", number); word = $1; address = ""
        if ($2 ~ /^[0-9a-f]+$/ && length($2) >= 40) number = substr($2, 1, 7)
        if ($3 == "git") word = "github.com/" $4
        if ($3 == "model") word = "huggingface.co/" $4
        if ($3 == "file") { word = "huggingface.co/" $1; sub(/ .*/, "", word); number = "" }
        if ($3 == "npm") sub(/ from .*/, "", word)
        for (i = 1; i <= count; i++) if (index(line[i], word) && index(line[i], number)) next
        print $1 " " number " (" $5 ")"
    }' "$root/THIRD_PARTY.md" "$folder/found" | sort -u > "$folder/unnamed"
same "THIRD_PARTY.md names each work with its version" "" "$(cat "$folder/unnamed")"
[ $failed = 0 ] || exit 1
echo "tools/versions.sh finds the versions here and reads the answers"
