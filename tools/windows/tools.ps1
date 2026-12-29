# Installs what tools\bloodbit.ps1 needs, in the versions that the CI has (https://github.com/actions/runner-images, Windows Server 2025). What is there already stays.
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$to = "C:\installers"
New-Item -ItemType Directory -Force $to | Out-Null

function Get-Checked([string]$url, [string]$sha256) {
    $file = Join-Path $to (Split-Path -Leaf $url)
    if (-not (Test-Path $file)) { curl.exe -fsSL --retry 5 -o $file $url; if ($LASTEXITCODE -ne 0) { throw "$url did not come ($LASTEXITCODE)" } }
    if ($sha256 -and (Get-FileHash -Algorithm SHA256 $file).Hash -ne $sha256) { Remove-Item $file; throw "$url has not the expected SHA-256" }
    $file
}

function Install([string]$there, [string]$name, [scriptblock]$how) {
    if (Test-Path $there) { return }
    Write-Host "$name ..."
    & $how
    if (-not (Test-Path $there)) { throw "$name is not there after its setup" }
}

function Start-Setup([string]$file, [string[]]$words) {
    $setup = Start-Process -Wait -PassThru $file $words
    if ($setup.ExitCode -notin 0, 3010) { throw "$file failed ($($setup.ExitCode))" }
}

# As in the CI: the live scan of Defender looks at each start of clang, and a build has thousands of them.
Set-MpPreference -DisableRealtimeMonitoring $true -ExclusionPath "C:\"
# An update restarts the computer in the middle of a check.
New-Item -Force HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU | Out-Null
Set-ItemProperty HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU NoAutoUpdate 1

Install "$env:ProgramFiles\Git\cmd\git.exe" "Git" {
    Start-Setup (Get-Checked "https://github.com/git-for-windows/git/releases/download/v2.56.1.windows.2/Git-2.56.1.2-64-bit.exe" "4666c08263a3d9e2b2631cc27a4b4b4fac67ce9815470b8fe10219dc09bd8b1f") "/VERYSILENT", "/NORESTART", "/SUPPRESSMSGBOXES"
}
Install "$env:ProgramFiles\7-Zip\7z.exe" "7-Zip" {
    Start-Setup (Get-Checked "https://github.com/ip7z/7zip/releases/download/26.06/7z2606-x64.exe" "9b697f65ecc2d9b0152f5ee96d72dde522a7827690349d9307935dacf40f42ec") "/S"
}
Install "$env:ProgramFiles\PowerShell\7\pwsh.exe" "PowerShell 7" {
    Expand-Archive -Force (Get-Checked "https://github.com/PowerShell/PowerShell/releases/download/v7.7.1/PowerShell-7.7.1-win-x64.zip" "8f4c3878c8da9a5a599c23294fd585ab3c4269a4ec140cf18b7904cdca132a48") "$env:ProgramFiles\PowerShell\7"
}
Install "$env:ProgramFiles\LLVM\bin\clang.exe" "LLVM" {
    Start-Setup (Get-Checked "https://github.com/llvm/llvm-project/releases/download/llvmorg-20.1.8/LLVM-20.1.8-win64.exe" "3197846a2b19063687dd56e93e34cd941e3548d907f23a6131571321bdf9fe7b") "/S"
}
# Microsoft gives only the newest state of 2022 under this address, so it has no hash.
Install "${env:ProgramFiles(x86)}\Microsoft Visual Studio\2022\BuildTools\VC\Tools\MSVC" "Visual Studio Build Tools 2022" {
    Start-Setup (Get-Checked "https://aka.ms/vs/17/release/vs_BuildTools.exe" "") "--quiet", "--wait", "--norestart", "--nocache", "--add", "Microsoft.VisualStudio.Workload.VCTools", "--includeRecommended"
}

$places = "$env:ProgramFiles\Git\cmd", "$env:ProgramFiles\Git\usr\bin", "$env:ProgramFiles\7-Zip", "$env:ProgramFiles\PowerShell\7", "$env:ProgramFiles\LLVM\bin"
$now = [Environment]::GetEnvironmentVariable("Path", "Machine") -split ";"
[Environment]::SetEnvironmentVariable("Path", (($now + $places | Where-Object { $_ } | Select-Object -Unique) -join ";"), "Machine")
[Environment]::SetEnvironmentVariable("BLOODBIT_BROWSER", "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "Machine")
Set-ItemProperty HKLM:\SOFTWARE\OpenSSH DefaultShell "$env:ProgramFiles\PowerShell\7\pwsh.exe"
if (-not (Test-Path C:\bloodbit\.git)) { & "$env:ProgramFiles\Git\cmd\git.exe" init -q C:\bloodbit }
# The evaluation lasts 10 days without this, and 180 with it.
cscript.exe //nologo "$env:SystemRoot\System32\slmgr.vbs" /ato
Restart-Service sshd
