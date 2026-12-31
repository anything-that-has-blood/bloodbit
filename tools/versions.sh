#!/bin/sh
# Tells for each work of others that this repository fetches or names: the version here, the newest one, and where ours is written. It changes nothing.
#   sh tools/versions.sh             all, in some minutes
#   sh tools/versions.sh SDL torch   only what has one of these words in its name or its place
#   sh tools/versions.sh list        what is here, without a question to a server
# It finds the versions in the scripts themselves, so a new line that fetches something needs no change here. What it cannot see by itself is in `rows`.
# It asks only public pages, without an account, and tells them nothing but the name of the work. `sh tools/versions_test.sh` tries it without a network.
set -e
export LC_ALL=C
self=$(cd "$(dirname "$0")" && pwd)/versions.sh
[ -n "$VERSIONS_ROOT" ] || VERSIONS_ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$VERSIONS_ROOT"

# Name | file | the words before the version | who knows the newest | what to ask for there | what the tags there have before the number
rows() {
    cat <<'END'
anomalyco/blood|workspace.blood|toolchain: "|git|anomalyco/blood|v
anomalyco/blood|template/workspace.blood|toolchain: "|git|anomalyco/blood|v
glslang, for the order of its instructions|docs/engine.md|`glslang` |git|KhronosGroup/glslang|
LLVM for the ready libraries|.github/workflows/ready.yml|llvm-toolchain-jammy-|git|llvm/llvm-project|llvmorg-
Gradle|tools/mobile/android.sh|gradle=|gradle|current|
Android Gradle plugin|tools/mobile/android/build.gradle|'com.android.application' version '|maven|com/android/tools/build/gradle|
Google Play In-App Review|tools/mobile/android/build.gradle|com.google.android.play:review:|maven|com/google/android/play/review|
Google Play Games Services|tools/mobile/android/build.gradle|com.google.android.gms:play-services-games-v2:|maven|com/google/android/gms/play-services-games-v2|
Google Play Billing|tools/mobile/android/build.gradle|com.android.billingclient:billing:|maven|com/android/billingclient/billing|
Android SDK platform|.github/workflows/phones.yml|platforms;android-|android|platforms;android-|
Android SDK build tools|tools/mobile/android/build.gradle|buildToolsVersion = '|android|build-tools;|
Android NDK|tools/mobile/android.sh|$sdk/ndk/|android|ndk;|
Vulkan loader of LunarG|tools/software-vulkan.ps1|sdk.lunarg.com/sdk/download/|vulkan|windows|
Geist from Fontsource|THIRD_PARTY.md|from Fontsource |npm|@fontsource/geist|
IBM Plex Mono from Fontsource|THIRD_PARTY.md|from Fontsource |npm|@fontsource/ibm-plex-mono|
Jersey 10 from Fontsource|THIRD_PARTY.md|from Fontsource |npm|@fontsource/jersey-10|
Lucide|THIRD_PARTY.md|(https://lucide.dev) |npm|lucide-static|
Windows Server 2025 for tests|tools/on.sh|888969d5-f34g-4e03-ac9d-1f9786c66749/|nobody|look at the Evaluation Center of Microsoft|
Visual Studio Build Tools|tools/windows/tools.ps1|aka.ms/vs/|nobody|this address always gives the last state of 2022|
END
}

# Each finding is a line: name, version, who knows the newest, what to ask for, file:line, and the line that fetches it.
found() {
    rows | while IFS='|' read -r name file before kind asked start; do
        [ -f "$file" ] || { echo "$file is missing, and tools/versions.sh looks there for $name" >&2; continue; }
        BEFORE=$before awk -v OFS='\t' -v name="$name" -v file="$file" -v kind="$kind" -v asked="$asked" -v start="$start" '
            { at = index($0, ENVIRON["BEFORE"]); if (!at) next
              rest = substr($0, at + length(ENVIRON["BEFORE"]))
              if (!match(rest, /^[0-9][0-9A-Za-z._]*/)) next
              here = substr(rest, 1, RLENGTH); sub(/[.]$/, "", here)
              print name, start here, kind, asked, file ":" FNR, file ":" FNR; seen = 1; exit }
            END { if (!seen) print file " has no version of " name " any more, see rows in tools/versions.sh" > "/dev/stderr" }' "$file"
    done
    { git ls-files -- tools .github/workflows | grep -E '\.(sh|ps1|yml)$|/packages\.lock$' | grep -v '^tools/versions'; git ls-files -- '*package.blood' package.lock; } | while read -r file; do
        [ ! -f "$file" ] || awk -v OFS='\t' -v file="$file" '
            function hex(word, long) { return length(word) == long && word ~ /^[0-9a-f]+$/ }
            function put(name, here, kind, asked, own,    i) {
                # A version from a name above is written there.
                if (!own) for (i in value) if (length(value[i]) > 2 && value[i] ~ /[0-9]/ && substr(here, length(here) - length(value[i]) + 1) == value[i]) { print name, here, kind, asked, file ":" line_of[i], file ":" FNR; return }
                print name, here, kind, asked, file ":" FNR, file ":" FNR
            }
            function filled(line,    made, name, whole) {
                made = ""
                while (match(line, /[$][{]?[A-Za-z_][A-Za-z_0-9]*[}]?/)) {
                    whole = substr(line, RSTART, RLENGTH); name = whole; gsub(/[${}]/, "", name)
                    made = made substr(line, 1, RSTART - 1)
                    if (name in value && (whole ~ /[{]/) == (whole ~ /[}]/)) made = made value[name]; else made = made whole
                    line = substr(line, RSTART + RLENGTH)
                }
                return made line
            }
            {
                line = filled($0)
                if (match(line, /^[ \t]*[$]?[A-Za-z_][A-Za-z_0-9]*[ ]*=[ ]*["\047]?[^ "\047;()]+/)) {
                    text = substr(line, RSTART, RLENGTH); name = text
                    sub(/^[^=]*=[ ]*["\047]?/, "", text); sub(/[ ]*=.*/, "", name); gsub(/[ \t$]/, "", name)
                    value[name] = text; line_of[name] = FNR
                }
                gsub(/[\t"\047`(),;<>\r]/, " ", line)
                count = split(line, word, " ")
                if (!count || (word[1] ~ /^#/ && file ~ /lock$/)) next
                if (file ~ /packages\.lock$/ && split(word[1], part, "==") == 2) { put(part[1], part[2], "pypi", part[1], 1); next }
                if (word[1] == "take" && hex(word[4], 40)) { put(word[3], word[4], "git", word[3], 1); next }
                if (word[1] == "model" && hex(word[3], 40)) { put(word[2], word[3], "model", word[2], 1); next }
                if (word[1] == "ref:" && repo != "") { sub(/^refs\/tags\//, "", word[2]); put(repo, word[2], "git", repo, 1); next }
                sum = ""
                for (i = 1; i <= count; i++) if (hex(word[i], 64)) sum = word[i]
                for (i = 1; i <= count; i++) {
                    one = word[i]
                    if (match(one, /https:\/\/huggingface\.co\//)) {
                        rest = substr(one, RSTART + RLENGTH)
                        if (rest ~ /\/resolve\// && sum != "") { name = rest; sub(/\/resolve\/[^\/]*\//, " ", name); put(name, sum, "file", one, 1) }
                    } else if (match(one, /https:\/\/raw\.githubusercontent\.com\//)) {
                        if (split(substr(one, RSTART + RLENGTH), part, "/") > 3 && part[1] part[2] part[3] !~ /[$]/) put(part[1] "/" part[2], part[3], "git", part[1] "/" part[2], 0)
                    } else if (match(one, /https:\/\/github\.com\//)) {
                        parts = split(substr(one, RSTART + RLENGTH), part, "/")
                        if (parts < 2) continue
                        commit = part[2]; if (!sub(/^[^@]*@/, "", commit)) commit = ""
                        sub(/@.*/, "", part[2]); sub(/\.git$/, "", part[2])
                        name = part[1] "/" part[2]
                        if (name ~ /[$]/ || name == "anything-that-has-blood/bloodbit") continue
                        if (parts > 5 && part[3] == "releases" && part[4] == "download") put(name, part[5], "git", name, 0)
                        if (parts > 2) continue
                        repo = name
                        if (hex(commit, 40)) put(name, commit, "git", name, 1)
                        for (k = 1; k < count; k++) if (word[k] == "-b" || word[k] == "tag:") put(name, word[k + 1], "git", name, 0)
                    } else if (hex(one, 40) && repo != "" && file != "package.lock") put(repo, one, "git", repo, 1)
                    else if (i > 1 && word[i - 1] == "uses:" && split(one, part, "@") == 2 && hex(part[2], 40)) {
                        commit = part[2]; split(part[1], part, "/")
                        put(part[1] "/" part[2], commit, "git", part[1] "/" part[2], 1)
                    }
                }
            }' "$file"
    done
}

# The same version of the same work is one line with all its places.
merged() {
    awk -F '\t' -v OFS='\t' '{ key = $2 FS $3 FS $4; if ($3 == "npm") key = key FS $1
        if (!(key in name)) { order[++count] = key; name[key] = $1; places[key] = $5 } else if (index(", " places[key] ", ", ", " $5 ", ") == 0) places[key] = places[key] ", " $5 }
        END { for (i = 1; i <= count; i++) { split(order[i], part, FS); print name[order[i]], part[1], part[2], part[3], places[order[i]] } }'
}

# Reads the answer of a server for one work: `new`, `old` or `unknown`, our version and the newest one or the reason, with tabs between them.
judge() {
    awk -v OFS='\t' -v kind="$1" -v here="$2" -v asked="$3" '
        function hex(word, long) { return length(word) == long && word ~ /^[0-9a-f]+$/ }
        function short(word) { return hex(word, 40) || hex(word, 64) ? substr(word, 1, 7) : word }
        function start_of(tag) { return match(tag, /[0-9]/) ? substr(tag, 1, RSTART - 1) : tag }
        # The numbers of a finished version: 3.4.20, 2_50, 2.56.1.windows.2, 1307-0a45f1e. Empty for 1.6.0-rc1 and all others.
        function numbers(tag, start,    rest, dashed) {
            if (substr(tag, 1, length(start)) != start) return ""
            rest = substr(tag, length(start) + 1)
            sub(/\.windows\./, ".", rest); gsub(/_/, ".", rest)
            dashed = match(rest, /-[0-9a-f]+$/) && RLENGTH > 7
            if (dashed) rest = substr(rest, 1, RSTART - 1)
            if (kind == "git" && !hex(here, 40) && dashed != (here ~ /-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]+$/)) return ""
            return rest ~ /^[0-9]+([.][0-9]+)*$/ ? rest : ""
        }
        # A missing number is 0.
        function compared(a, b,    left, right, i, most) {
            most = split(a, left, "."); i = split(b, right, "."); if (i > most) most = i
            for (i = 1; i <= most; i++) if (left[i] + 0 != right[i] + 0) return left[i] + 0 < right[i] + 0 ? -1 : 1
            return 0
        }
        # Of v7 and v7.0.0 the longer one.
        function best(names, count, start,    i, own, found, most, order) {
            found = ""; most = ""
            for (i = 1; i <= count; i++) {
                own = numbers(names[i], start); if (own == "") continue
                order = most == "" ? 1 : compared(own, most)
                if (order > 0 || (order == 0 && length(own) > length(most))) { most = own; found = names[i] }
            }
            return found
        }
        function say(state, mine, other) { print state, mine, other; said = 1; exit }
        function decide(mine, newest, start) {
            if (newest == "") say("unknown", short(mine), "the answer has no version")
            if (numbers(mine, start) == "" || numbers(newest, start) == "") say("unknown", short(mine), "no number to compare with " newest)
            say(compared(numbers(mine, start), numbers(newest, start)) < 0 ? "old" : "new", mine, newest)
        }
        function field(name,    text) {
            if (!match($0, "\"" name "\" *: *\"[^\"]*\"")) return ""
            text = substr($0, RSTART, RLENGTH); sub(/"$/, "", text); sub(/.*"/, "", text)
            return text
        }
        { sub(/\r$/, "") }
        kind == "git" && length($1) >= 44 {
            commit = substr($1, length($1) - 39)
            if ($2 == "HEAD") last = commit
            if ($2 !~ /^refs\/tags\//) next
            if ($3 ~ /^peeled:/) commit = substr($3, 8)
            tag[++tags] = substr($2, 11)
            if (commit == here) same[++sames] = tag[tags]
        }
        kind == "model" && newest == "" { newest = field("sha") }
        (kind == "pypi" || kind == "npm" || kind == "gradle") && newest == "" { newest = field("version") }
        kind == "file" && newest == "" && tolower($1) == "x-linked-etag:" { newest = $2; gsub(/"/, "", newest) }
        kind == "vulkan" && NF { newest = $1 }
        kind == "maven" && match($0, /<version>[^<]*/) { tag[++tags] = substr($0, RSTART + 9, RLENGTH - 9) }
        # Only what stands in the first channel is finished.
        kind == "android" && /<remotePackage / { name = index($0, "path=\"" asked) ? substr($0, index($0, "path=\"" asked) + 6 + length(asked)) : ""; sub(/".*/, "", name) }
        kind == "android" && name != "" && /<channelRef ref="channel-0"/ { tag[++tags] = name; name = "" }
        END {
            if (said) exit
            if (kind == "maven" || kind == "android") decide(here, best(tag, tags, ""), "")
            if (kind == "gradle" || kind == "vulkan") decide(here, newest, "")
            if (kind == "pypi" || kind == "npm") {
                # 2.11.0+cu130 is 2.11.0 for a certain card.
                plain = here; sub(/[+].*/, "", plain)
                if (plain == newest) say("new", here, newest)
                if (newest != "" && numbers(plain, "") != "" && numbers(newest, "") != "") say(compared(numbers(plain, ""), numbers(newest, "")) < 0 ? "old" : "new", here, newest)
                decide(here, newest, "")
            }
            if (kind == "model" || kind == "file") {
                if (newest == "") say("unknown", short(here), "the answer has no checksum")
                say(newest == here ? "new" : "old", short(here), short(newest))
            }
            if (last == "" && !tags) say("unknown", short(here), "the answer has no tag and no commit")
            if (here !~ /[0-9]/) say("unknown", here, "this name has no number")
            if (!hex(here, 40)) decide(here, best(tag, tags, start_of(here)), start_of(here))
            split("v||release-", starts, "|")
            for (i = 1; i <= 3; i++) if (best(same, sames, starts[i]) != "") decide(best(same, sames, starts[i]), best(tag, tags, starts[i]), starts[i])
            if (here == last) say("new", short(here) ", the last commit", short(last))
            mark = best(tag, tags, "v"); if (mark == "") mark = best(tag, tags, "")
            say("old", short(here), short(last) ", the last commit" (mark == "" ? "" : ", and the tag " mark))
        }'
}

# One question. The answer goes into the file, or the reason why there is none into FILE.no.
ask() {
    set -- "$1" "$2" "$3" -q -sS --proto =https --proto-redir =https --location --max-redirs 5 --connect-timeout 15 --max-time 60 --retry "${VERSIONS_RETRY:-4}" --retry-delay 8 --globoff --user-agent version-list/1.0 --output "$1" --write-out '%{response_code}'
    file=$1 kind=$2 asked=$3
    shift 3
    case "$kind" in
        # What a program for Git asks for the tags and the last commit.
        git) printf '0014command=ls-refs\n00010009peel\n0014ref-prefix HEAD\n001aref-prefix refs/tags/\n0000' > "$file.ask"
            address=https://github.com/$asked.git/git-upload-pack
            set -- "$@" --header "Git-Protocol: version=2" --header "Content-Type: application/x-git-upload-pack-request" --data-binary "@$file.ask" ;;
        model) address=https://huggingface.co/api/models/$asked ;;
        # The checksum stands in the answer that sends us on to the file.
        file) address=$asked; set -- "$@" --head ;;
        pypi) address=https://pypi.org/pypi/$asked/json ;;
        npm) address=https://registry.npmjs.org/$(echo "$asked" | sed 's|/|%2f|')/latest ;;
        maven) address=https://dl.google.com/dl/android/maven2/$asked/maven-metadata.xml ;;
        android) address=https://dl.google.com/android/repository/repository2-3.xml ;;
        gradle) address=https://services.gradle.org/versions/$asked ;;
        vulkan) address=https://vulkan.lunarg.com/sdk/latest/$asked.txt ;;
    esac
    host=${address#https://}
    host=${host%%/*}
    if code=$(curl "$@" --url "$address" 2> "$file.wrong"); then
        case "$code" in 2* | 3*) ;; *) echo "$host answers with $code" > "$file.no" ;; esac
    else echo "$host does not answer: $(tr '\n' ' ' < "$file.wrong")" > "$file.no"; fi
}

case "$1" in
    found) found; exit 0 ;;
    judge) judge "$2" "$3" "$4"; exit 0 ;;
    ask) ask "$2" "$3" "$4"; exit 0 ;;
    list) found | merged | awk -F '\t' '{ print $1 ": " $2 " (" $5 ")" }' | sort -f; exit 0 ;;
esac
command -v curl > /dev/null || { echo "Install first: curl" >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
found | merged | awk -F '\t' 'BEGIN { for (i = 1; i < ARGC; i++) word[i] = tolower(ARGV[i]); most = ARGC - 1; ARGC = 1 }
    { good = most == 0; for (i = 1; i <= most; i++) if (index(tolower($1 " " $5), word[i])) good = 1; if (good) print }' "$@" > "$work/list"
[ -s "$work/list" ] || { echo "Nothing here has this name. \`sh tools/versions.sh list\` tells the names." >&2; exit 1; }
# Each server gets the same question once. The number of a question is the name of its answer.
awk -F '\t' -v OFS='\t' -v work="$work" '{ key = $3 FS ($3 == "android" ? "" : $4); if (!(key in number)) { number[key] = ++count; if ($3 != "nobody") printf "%s/%d\n%s\n%s\n", work, count, $3, $4 > (work "/questions") }; print $0, number[key] }' "$work/list" > "$work/numbered"
[ ! -f "$work/questions" ] || tr '\n' '\0' < "$work/questions" | xargs -0 -n 3 -P 6 sh "$self" ask
tab=$(printf '\t')
while IFS="$tab" read -r name here kind asked places number; do
    if [ "$kind" = nobody ]; then said="unknown$tab$here$tab$asked"
    elif [ -f "$work/$number.no" ]; then said="unknown$tab$(echo "$here" | cut -c1-24)$tab$(cat "$work/$number.no")"
    elif [ ! -s "$work/$number" ]; then said="unknown$tab$here${tab}the answer is empty"
    else said=$(judge "$kind" "$here" "$asked" < "$work/$number"); fi
    printf '%s\t%s\t%s\n' "$name" "$said" "$places"
done < "$work/numbered" | sort -f > "$work/said"
for state in new unknown old; do
    awk -F '\t' -v state="$state" '$2 == state { count++; text = text "  " $1 ": here " $3 ", " (state == "unknown" ? "" : "newest ") $4 " (" $5 ")\n" }
        END { printf "%s: %d\n%s", (state == "new" ? "The newest is here" : (state == "old" ? "A newer one is there" : "Not known")), count, text }' "$work/said"
done
