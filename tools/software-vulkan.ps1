# Gives a Windows computer without a graphics card the loader of Vulkan (LunarG) and the software driver lavapipe (Mesa), for this run of GitHub Actions. The loader goes beside the programs in dist. It is the MinGW build of Mesa, because the MSVC builds crash in their own compiled shaders (tried: 25.3.6 to 26.3.3). It is 25.2.8, as on the Linux of the CI: with 25.3.6 to 26.3.3 four samples for each pixel are three to five times as slow (temple: 384 seconds in place of 92 with 26.3.0).
# With -Everyone it sets the driver for the whole computer, as in GitHub Actions: Vulkan does not read VK_DRIVER_FILES in a program with the rights of an administrator.
param([switch]$Everyone)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$root = Split-Path -Parent $PSScriptRoot
$to = Join-Path $root ".tools\vulkan"
New-Item -ItemType Directory -Force -Path $to, "$root\dist" | Out-Null

function Get-Checked([string]$url, [string]$sha256, [string]$file) {
    if (Test-Path -LiteralPath $file) { return }
    Invoke-WebRequest -Uri $url -OutFile $file -UseBasicParsing
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash.ToLowerInvariant() -ne $sha256) { throw "$url has not the expected SHA-256" }
}

Get-Checked "https://sdk.lunarg.com/sdk/download/1.4.370.0/windows/vulkan-runtime-components.zip" "c6da9e9a9cd77302e93fa4d1c5e1bbe7587abad80108d5dbebebe0d9ee9dd82f" "$to\loader.zip"
Get-Checked "https://github.com/pal1000/mesa-dist-win/releases/download/25.2.8/mesa3d-25.2.8-release-mingw.7z" "c5441c2f481b72fa9dd3917e629bc76f840b1743338aa2989a38142c8acbe1c3" "$to\mesa.7z"
7z e -y "-o$to" "$to\loader.zip" "VulkanRT-X64-1.4.370.0-Components\x64\vulkan-1.dll" | Out-Null
7z e -y "-o$to" "$to\mesa.7z" "x64\*.dll" "x64\lvp_icd.x86_64.json" | Out-Null
Copy-Item "$to\vulkan-1.dll" "$root\dist"
foreach ($needed in "zlib1.dll", "libzstd.dll") {
    $found = @(Get-Command $needed -ErrorAction SilentlyContinue | ForEach-Object Source) + @(Get-ChildItem "$env:ProgramFiles\Git\*64\bin\$needed" | ForEach-Object FullName) | Select-Object -First 1
    if (-not $found) { throw "the driver needs $needed" }
    Copy-Item $found $to
}
$driver = "$to\lvp_icd.x86_64.json"
if ($Everyone -or $env:GITHUB_ACTIONS) {
    $drivers = "HKLM:\SOFTWARE\Khronos\Vulkan\Drivers"
    New-Item -Force -Path $drivers | Out-Null
    New-ItemProperty -Force -Path $drivers -Name $driver -PropertyType DWord -Value 0 | Out-Null
} else { Write-Host "Set VK_DRIVER_FILES to $driver" }
# On AMD processors with AVX-512 (Zen 4) this Mesa makes wrong code from the shaders of rays: sampled lamps stay dark, and `dust` ends with 0xC0000005. Without AVX-512 the pixels are those of Linux.
$kernel = Add-Type -PassThru -Namespace Bloodbit -Name Kernel -MemberDefinition '[DllImport("kernel32.dll")] public static extern bool IsProcessorFeaturePresent(uint feature);'
$avx512 = 41
Write-Host "$((Get-CimInstance Win32_Processor | Select-Object -First 1).Name), $([math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)) GB"
if ($kernel::IsProcessorFeaturePresent($avx512)) {
    $env:GALLIUM_OVERRIDE_CPU_CAPS = "avx"
    if ($env:GITHUB_ENV) { Add-Content -LiteralPath $env:GITHUB_ENV "GALLIUM_OVERRIDE_CPU_CAPS=avx" }
    if ($Everyone) { [Environment]::SetEnvironmentVariable("GALLIUM_OVERRIDE_CPU_CAPS", "avx", "Machine") }
    Write-Host "This processor has AVX-512: lavapipe draws without it."
}
