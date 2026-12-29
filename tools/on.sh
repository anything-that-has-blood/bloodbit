#!/bin/sh
# Tests the present commit on Windows, on this Linux computer and before a push. "Windows at home" in docs/platforms.md has all about it.
#   tools/on.sh windows setup          once: makes a hidden computer with Windows Server 2025 (evaluation, 180 days), about an hour and 60 GB. Needs KVM and QEMU
#   tools/on.sh windows check          the tests, all pictures and a window; the pictures come to dist/windows
#   tools/on.sh windows test [2/3]     only the tests, or a third of them
#   tools/on.sh windows look [NAMES]   only the pictures of these examples, or of all
#   tools/on.sh windows window         only the window with cube
#   tools/on.sh windows run COMMAND    one command of PowerShell in the checkout there
#   tools/on.sh windows screen         a picture of its screen, in dist/windows/screen.png
#   tools/on.sh windows stop           switches it off; the next command starts it again
#   tools/on.sh windows remove         deletes it, for a new setup when its days are over
set -e
cd "$(dirname "$0")/.."
[ "$1" = windows ] && [ $# -ge 2 ] || { sed -n '2,/^set/s/^# \{0,1\}//p' "$0"; exit 1; }
what="$2"
shift 2
place="${BLOODBIT_WINDOWS:-$HOME/.cache/bloodbit/windows}"
port="${BLOODBIT_WINDOWS_PORT:-2229}"
iso="https://software-static.download.prss.microsoft.com/dbazure/888969d5-f34g-4e03-ac9d-1f9786c66749/26100.1742.240906-0331.ge_release_svc_refresh_SERVER_EVAL_x64FRE_en-us.iso"
iso_sha256=d0ef4502e350e3c6c53c15b1b3020d38a5ded011bf04998e950720ac8579b23d
export GIT_SSH_COMMAND="ssh -i '$place/key' -p $port -o UserKnownHostsFile='$place/known' -o StrictHostKeyChecking=accept-new -o IdentitiesOnly=yes -o LogLevel=ERROR -o ConnectTimeout=5 -o ServerAliveInterval=30"
there() { eval "$GIT_SSH_COMMAND" Administrator@127.0.0.1 '"$@"'; }
powershell() { there "\$ErrorActionPreference = 'Stop'; Set-Location C:\\bloodbit; $*; exit \$LASTEXITCODE"; }
runs() { [ -f "$place/pid" ] && kill -0 "$(cat "$place/pid")" 2> /dev/null; }
monitor() { python3 -c 'import socket, sys, time; s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); s.sendall((sys.argv[2] + "\n").encode()); time.sleep(1); s.recv(65536)' "$place/monitor" "$1"; }

needs() {
    qemu="${QEMU:-qemu-system-x86_64}"
    command -v "$qemu" > /dev/null || { echo "Install QEMU first, or give its path in QEMU. With nix: export QEMU=\"\$(nix build --no-link --print-out-paths nixpkgs#qemu_kvm)/bin/qemu-system-x86_64\"" >&2; exit 1; }
    [ -w /dev/kvm ] || { echo "/dev/kvm is missing or closed for you, and without it Windows is much too slow." >&2; exit 1; }
}
start() {
    needs
    # In a session of its own, so it stays when the command that started it ends.
    setsid "$qemu" -name bloodbit-windows -machine q35,accel=kvm -cpu host,hv_relaxed,hv_vapic,hv_spinlocks=0x1fff,hv_time,hv_vpindex,hv_synic,hv_stimer,hv_runtime,hv_frequencies,hv_tlbflush,hv_ipi,hv_reset \
        -smp "${BLOODBIT_WINDOWS_CORES:-8}" -m "${BLOODBIT_WINDOWS_MEMORY:-10G}" -rtc base=utc -display none -vga std \
        -drive "file=$place/disk.qcow2,if=none,id=disk,discard=unmap" -device ide-hd,drive=disk,bus=ide.0,rotation_rate=1 \
        -netdev "user,id=net,hostfwd=tcp:127.0.0.1:$port-:22" -device e1000e,netdev=net -device qemu-xhci -device usb-tablet \
        -monitor "unix:$place/monitor,server,nowait" -pidfile "$place/pid" "$@" > "$place/log" 2>&1 < /dev/null &
}
answers() {
    for _ in $(seq "$1"); do
        there exit 0 > /dev/null 2>&1 && return
        sleep 5
        runs || { cat "$place/log" >&2; echo "The computer with Windows went off." >&2; exit 1; }
    done
    echo "Windows did not answer in time. \`tools/on.sh windows screen\` shows what it does." >&2
    exit 1
}
ready() {
    [ -f "$place/ready" ] || { echo "There is no Windows here yet: tools/on.sh windows setup" >&2; exit 1; }
    runs || { echo "Windows starts ..."; start; sleep 5; }
    answers 60
}
send() {
    [ -z "$(git status --porcelain --untracked-files=no)" ] || echo "Only the commit goes there, not your open changes."
    commit="$(git rev-parse HEAD)"
    git push -q --force Administrator@127.0.0.1:C:/bloodbit "$commit:refs/heads/sent"
    powershell "git checkout -q --detach $commit; if (\$LASTEXITCODE -eq 0) { tools\\bloodbit.ps1 setup | Select-Object -Last 1 }"
}
bring() {
    rm -rf dist/windows/pictures
    mkdir -p dist/windows/pictures
    there "if (Test-Path C:\\bloodbit\\dist\\pictures) { tar.exe -cf - -C C:\\bloodbit\\dist\\pictures . }" | tar -xf - -C dist/windows/pictures
}
tests() { powershell "\$env:BLOOD_CPU = 'x86-64'; \$env:BLOOD_TEST_TIMEOUT_MS = '240000'; tools\\software-vulkan.ps1 -Everyone; \$env:PATH = \"\$PWD\\.tools\\vulkan;\$env:PATH\"; tools\\bloodbit.ps1 check $1"; }
look() {
    result=0
    powershell "\$env:BLOOD_CPU = 'x86-64'; tools\\windows\\look.ps1 $*" || result=$?
    bring
    return $result
}
window() {
    result=0
    powershell "\$env:BLOOD_CPU = 'x86-64'; tools\\windows\\window.ps1" || result=$?
    bring
    return $result
}
setup() {
    [ ! -f "$place/ready" ] || { echo "Windows is there already."; return; }
    needs
    mkdir -p "$place/answers"
    if [ ! -f "$place/server-2025.iso" ]; then
        curl -fL --retry 5 -C - -o "$place/server-2025.iso.part" "$iso"
        echo "$iso_sha256  $place/server-2025.iso.part" | sha256sum -c --quiet
        mv "$place/server-2025.iso.part" "$place/server-2025.iso"
    fi
    if ! runs; then
        [ -f "$place/key" ] || ssh-keygen -q -t ed25519 -N "" -C bloodbit-windows -f "$place/key"
        password="Bb1-$(od -An -tx1 -N16 /dev/urandom | tr -d ' \n')"
        sed "s/PASSWORD/$password/" tools/windows/autounattend.xml > "$place/answers/autounattend.xml"
        cp tools/windows/first.ps1 "$place/key.pub" "$place/answers/"
        chmod -R go= "$place"
        rm -f "$place/disk.qcow2" "$place/known"
        "$(dirname "$(command -v "$qemu")")/qemu-img" create -q -f qcow2 "$place/disk.qcow2" 120G
        start -boot order=c,once=d -cdrom "$place/server-2025.iso" -drive "file=fat:floppy:$place/answers,format=raw,if=none,id=answers,readonly=on" -device isa-fdc,id=floppies -device floppy,drive=answers,bus=floppies.0
        echo "Windows installs itself, which takes about 15 minutes ..."
        # The disc waits some seconds for a key before it starts.
        for _ in $(seq 15); do sleep 1; monitor "sendkey ret" 2> /dev/null || true; done
    fi
    answers 720
    there "New-Item -ItemType Directory -Force C:\\bloodbit | Out-Null"
    there "\$input | Set-Content C:\\bloodbit-tools.ps1; powershell -NoProfile -ExecutionPolicy Bypass -File C:\\bloodbit-tools.ps1; exit \$LASTEXITCODE" < tools/windows/tools.ps1
    touch "$place/ready"
    rm -rf "$place/answers"
    send
    echo "Ready. Try: tools/on.sh windows look cube"
}
warn() {
    days="$(there "[int]((Get-CimInstance SoftwareLicensingProduct -Filter \"PartialProductKey is not null and Name like 'Windows%'\").GracePeriodRemaining / 1440)" | tr -dc 0-9)"
    [ "${days:-0}" -gt 14 ] || echo "The evaluation of this Windows ends in ${days:-0} days. Then: tools/on.sh windows remove, and setup again."
}

if [ "$what" != screen ] && command -v flock > /dev/null; then
    mkdir -p "$place"
    exec 9> "$place/lock"
    flock -n 9 || { echo "Another command uses Windows now. This one waits for it."; flock 9; }
fi
case "$what" in
    setup) setup 9>&- ;;
    check) ready 9>&-; send; warn; result=0; tests || result=$?; look || result=$?; window || result=$?; exit $result ;;
    test) ready 9>&-; send; warn; tests "$1" ;;
    look) ready 9>&-; send; warn; look "$@" ;;
    window) ready 9>&-; send; warn; window ;;
    run) ready 9>&-; powershell "$@" ;;
    screen) mkdir -p dist/windows; monitor "screendump $PWD/dist/windows/screen.png -f png"; echo "dist/windows/screen.png" ;;
    stop) ! runs || { there "Stop-Computer -Force"; while runs; do sleep 1; done; } ;;
    remove) ! runs || kill "$(cat "$place/pid")"; rm -f "$place/disk.qcow2" "$place/ready" "$place/known"; echo "Removed. The file of the setup stays in $place." ;;
    *) echo "tools/on.sh windows knows: setup, check, test, look, window, run, screen, stop, remove" >&2; exit 1 ;;
esac
