# Builds examples on Windows, paints them with the software driver and compares the pictures with docs/pictures: tools\windows\look.ps1 [NAMES], without names all of them. The CI does the same.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Names = @())
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
tools\software-vulkan.ps1 -Everyone
$env:PATH = "$PWD\.tools\vulkan;$env:PATH"
$env:BLOODBIT_SPARING = "1"
$all = $Names.Count -eq 0
if ($all) { $Names = (Get-ChildItem examples).Name }
$together = $Names.Count -gt 12
if ($together) {
    tools\bloodbit.ps1 bit together
    try { tools\bloodbit.ps1 build entry_all } finally { tools\bloodbit.ps1 bit together remove }
} else { foreach ($name in $Names) { tools\bloodbit.ps1 build $name } }
if (Test-Path dist\pictures) { Remove-Item -Recurse dist\pictures }
New-Item -ItemType Directory dist\pictures | Out-Null
$failed = @($Names | ForEach-Object -ThrottleLimit 4 -Parallel {
    $program = Resolve-Path "dist\$(if ($using:together) { "entry_all" } else { $_ }).exe"
    $game = Start-Process $program -PassThru -WindowStyle Hidden -RedirectStandardError "dist\pictures\$_.txt" -Environment @{
        BLOODBIT_EXAMPLE = $_; BLOODBIT_HANDS = "examples/$_/hands.txt"; BLOODBIT_PICTURE = "dist/pictures/$_.png"
    }
    $null = $game.Handle
    $game.WaitForExit()
    if ($game.ExitCode -ne 0) { "$_ ended with $($game.ExitCode): $(Get-Content -Raw "dist\pictures\$_.txt")" }
})
Remove-Item dist\pictures\*.txt
$failed | Write-Host
if ($all) { tools\bloodbit.ps1 bit compare dist/pictures } else { tools\bloodbit.ps1 bit compare dist/pictures @Names }
if ($failed -or $LASTEXITCODE -ne 0) { exit 1 }
