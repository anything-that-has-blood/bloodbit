# The commands of bloodbit on Windows, in PowerShell:
#   tools\bloodbit.ps1 setup            once: gets Blood when it is missing, and the ready C libraries NRI (graphics) and SDL (window, input, loudspeaker)
#   tools\bloodbit.ps1 setup blood      gets only Blood, which is enough for `bit add` and the like: no C++ compiler
#   tools\bloodbit.ps1 dlss             shows how to opt into the NVIDIA library
#   tools\bloodbit.ps1 new ..\my-game  makes a new game; a word behind it such as shooter begins with a recipe
#   tools\bloodbit.ps1 build cube       builds an example to dist
#   tools\bloodbit.ps1 run cube         builds it and opens it
#   tools\bloodbit.ps1 bit pack cube    makes a finished game in dist\cube-windows that starts on a computer without tools
#   tools\bloodbit.ps1 check            compiles everything, looks for mistakes and runs the tests
#   tools\bloodbit.ps1 check long       runs the long tests alone, as tools/check.sh does
#   tools\bloodbit.ps1 check 2/4        runs the tests of a part of the folders only, as tools/check.sh does
#   tools\bloodbit.ps1 bit coins look   the command for agents, like tools/bit on Linux and macOS (see AGENTS.md)
#   tools\bloodbit.ps1 bit web cube     makes the page of a game for browsers in dist\cube-web
#   tools\bloodbit.ps1 bit add fox.glb  brings an asset into the game, `bit search fox` looks for one (see docs/assets.md)
#   tools\bloodbit.ps1 bit update      in a game: brings its engine to the newest version
# Install first: git, LLVM 16 or newer, and the Visual Studio Build Tools with C++ and a Windows SDK:
# (CMake 3.30 too when the C libraries have to be built here, see tools/ready.sh)
#   winget install Git.Git LLVM.LLVM Microsoft.VisualStudio.2022.BuildTools
param(
    [Parameter(Mandatory = $true, Position = 0)][ValidateSet("setup", "build", "run", "check", "bit", "new", "dlss")][string]$Do,
    [Parameter(Position = 1)][string]$Name = "",
    [switch]$Release,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Steps = @()
)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$root = Split-Path -Parent $PSScriptRoot
$from = $PWD
$tools = Join-Path $root ".tools"
$bloodVersion = "0.0.27"

function Stop-OnFailure([string]$what) { if ($LASTEXITCODE -ne 0) { throw "$what failed ($LASTEXITCODE)" } }

function Test-Command([string]$command) { $null -ne (Get-Command $command -ErrorAction SilentlyContinue) }

function Get-Checked([string]$url, [string]$sha256, [string]$file) {
    foreach ($pause in 5, 20, 60, 0) {
        try { Invoke-WebRequest -Uri $url -OutFile $file -UseBasicParsing; break }
        catch { if ($pause -eq 0) { throw }; Start-Sleep -Seconds $pause }
    }
    $found = (Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash.ToLowerInvariant()
    if ($found -ne $sha256) { Remove-Item -LiteralPath $file; throw "$url has not the expected SHA-256" }
}

function Set-Tools {
    $places = @("$env:LOCALAPPDATA\Programs\Blood\bin", "$env:ProgramFiles\LLVM\bin", "$env:ProgramFiles\CMake\bin")
    $env:PATH = (($places | Where-Object { Test-Path -LiteralPath $_ }) + $env:PATH) -join ";"
}

function Install-All {
    New-Item -ItemType Directory -Force -Path $tools | Out-Null
    Set-Tools
    $missing = "git", "clang", "lld-link" | Where-Object { -not (Test-Command $_) }
    if ($missing) { throw "Install first: $($missing -join ', '). The top of this script names the packages." }
    if (-not (Test-Command "blood") -or "$(blood --version)" -notlike "blood $bloodVersion *") {
        Get-Checked "https://raw.githubusercontent.com/anomalyco/blood/v$bloodVersion/tools/install/install.ps1" "f61a2ef0cac6a53b01fede3aec66e14a67085d99371b6b1c7f7e8d3a12a784af" "$tools\install-blood.ps1"
        & (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File "$tools\install-blood.ps1" -Version $bloodVersion; Stop-OnFailure "installing Blood"
        Set-Tools
    }
    blood pkg fetch; Stop-OnFailure "fetching the packages of Blood"
    if ($Name -eq "blood") { return }
    Start-Script "ready.sh" @("parts") | Write-Host
    if ($LASTEXITCODE -ne 0) {
        if (-not (Test-Command "cmake")) { throw "There are no ready C libraries for this system. Install first, to build them: winget install Kitware.CMake" }
        . "$PSScriptRoot\parts.ps1"
        Build-Nri
        Build-Sdl
        Start-Script "ready.sh" @("mark"); Stop-OnFailure "marking the C libraries"
    }
    Write-Host "Ready. Try: tools\bloodbit.ps1 run cube"
}

function New-Game {
    if ($Name -eq "") { throw "Give the name of a new folder, such as ..\my-game." }
    $to = if ([IO.Path]::IsPathRooted($Name)) { $Name } else { Join-Path $from $Name }
    Start-Script "new.sh" (@([IO.Path]::GetFullPath($to).Replace("\", "/")) + $Steps)
    Stop-OnFailure "making the game"
}

function Build-Program {
    if ($Name -eq "") { throw "Give the name of an example." }
    New-Item -ItemType Directory -Force -Path "dist" | Out-Null
    $speed = if ($Release) { "--release" } else { "--dev" }
    blood build "$Name.main" $speed -o "dist\$Name.exe"; Stop-OnFailure "building $Name"
    $runtime = "$root\packages\gpu\vendor\nri\lib\nvngx_dlss.dll"
    if (Test-Path $runtime) { Copy-Item $runtime "dist" -Force }
}

function Build-Newer([string]$package, [string[]]$from, [string]$to) {
    $newest = $from | ForEach-Object { Get-ChildItem -Recurse -File "$root\packages\$_" } | Sort-Object LastWriteTime | Select-Object -Last 1
    if ((Test-Path -LiteralPath $to) -and $newest.LastWriteTime -le (Get-Item -LiteralPath $to).LastWriteTime) { return }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null
    Push-Location $root
    try { blood build $package --release -o $to | Write-Host; Stop-OnFailure "building $package" } finally { Pop-Location }
}

function Get-Sh {
    $git = Split-Path -Parent (Get-Command git).Source
    while ($git -and -not (Test-Path -LiteralPath "$git\bin\sh.exe")) { $git = Split-Path -Parent $git }
    if (-not $git) { throw "The sh.exe of Git for Windows is missing. Install first: winget install Git.Git" }
    "$git\bin\sh.exe"
}

function Start-Script([string]$script, [string[]]$words) {
    $path = "$root\tools\$script".Replace("\", "/")
    & (Get-Sh) $path @words
}

function Start-Assets([string[]]$words) {
    $reader = "$tools\reader\build\bloodbit-read.exe"
    Build-Newer "bring.main" @("bring", "assets", "stage") "$root\dist\bring.exe"
    $env:BLOODBIT_HOME = $root
    $env:BLOODBIT_READER = $reader
    $env:BLOODBIT_GETTER = "$root\tools\reader.sh"
    $env:BLOODBIT_SHELL = Get-Sh
    $env:BLOODBIT_LOOK = "$root\dist\look.exe"
    Push-Location $from
    try { & "$root\dist\bring.exe" @words } finally { Pop-Location }
}

function Start-Bit([string[]]$words) {
    if ($words.Count -gt 0 -and $words[0] -in "add", "search", "describe", "credits", "licences") { Start-Assets $words; return }
    if ($words.Count -gt 0 -and $words[0] -eq "update") { Start-Script "update.sh" @($words | Select-Object -Skip 1); return }
    $bit = "$tools\bit.exe"
    $newest = Get-ChildItem -Recurse -File "$root\packages\bit", "$root\packages\bundle", "$root\packages\authors", "$root\packages\secrets" | Sort-Object LastWriteTime | Select-Object -Last 1
    if (-not (Test-Path -LiteralPath $bit) -or $newest.LastWriteTime -gt (Get-Item -LiteralPath $bit).LastWriteTime) {
        Push-Location $root
        try { Start-Script "ready.sh" @("bit"); if ($LASTEXITCODE -ne 0) { blood build bit.main --release -o $bit | Write-Host; Stop-OnFailure "building the command" } } finally { Pop-Location }
    }
    $inside = $words.Count -gt 0 -and $words[0] -in "how", "api", "sizes", "together", "site"
    $env:BLOODBIT_HERE = (Get-Location).Path
    if ($inside) { Push-Location $root }
    try { & $bit @words } finally { if ($inside) { Pop-Location } }
}

if ($Do -eq "setup" -or $Do -eq "check" -or -not (Test-Path "workspace.blood")) { Push-Location $root } else { Push-Location $PWD }
try {
    Set-Tools
    switch ($Do) {
        "setup" { Install-All }
        "dlss" {
            . "$PSScriptRoot\parts.ps1"
            switch ($Name) {
                "accept" { Build-Nri -Dlss }
                "remove" { Build-Nri }
                default {
                    Write-Host "NVIDIA DLSS is optional. Read https://github.com/NVIDIA/DLSS/blob/v310.9.16/LICENSE.txt"
                    Write-Host "If you accept that licence, run tools\bloodbit.ps1 dlss accept. To rebuild without it, run tools\bloodbit.ps1 dlss remove."
                }
            }
        }
        "new" { New-Game }
        "build" { Build-Program }
        "run" { Build-Program; if (-not $env:BLOODBIT_METER) { $env:BLOODBIT_METER = "1" }; & ".\dist\$Name.exe"; exit $LASTEXITCODE }
        "bit" { Start-Bit @(@($Name) + $Steps | Where-Object { $_ -ne "" }); exit $LASTEXITCODE }
        "check" {
            if ($Name -eq "long") {
                $folders = @(git grep -l -E '^@tag.*long' -- packages examples recipes servers checks | ForEach-Object { ($_ -split "/")[0..1] -join "/" } | Sort-Object -Unique)
                blood test --release --all-reaching --tag long --slowest 20 @folders; Stop-OnFailure "blood test"
                break
            }
            [int]$part, [int]$parts = if ($Name) { $Name -split "/" } else { 1, 1 }
            if ($part -eq 1) {
                Start-Bit "api", "--check"; Stop-OnFailure "tools/bit api --check"
                Start-Bit "sizes"; Stop-OnFailure "tools/bit sizes"
                blood check; Stop-OnFailure "blood check"
                blood lint; Stop-OnFailure "blood lint"
            }
            if ($parts -eq 1) { blood test --release --skip-tag long; Stop-OnFailure "blood test"; break }
            $folders = @(git grep -l -E "^test ." -- packages examples recipes servers checks | ForEach-Object { ($_ -split "/")[0..1] -join "/" } | Sort-Object -Unique)
            # The last part has the tests that draw alone, as in tools/check.sh.
            $rest = @($folders | Where-Object { $_ -ne "packages/render" })
            $mine = @(if ($part -eq $parts) { "packages/render" } else { for ($i = $part - 1; $i -lt $rest.Count; $i += $parts - 1) { $rest[$i] } })
            Write-Host "Part ${part}/${parts}: $mine"
            blood test --release --all-reaching --skip-tag long --slowest 15 @mine; Stop-OnFailure "blood test"
        }
    }
} finally { Pop-Location }
