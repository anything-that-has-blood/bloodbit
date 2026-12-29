# Opens cube in a window on the screen of Windows and compares the screen with its picture, as the CI does. A command over SSH has no screen, so it starts itself again in the session of the user who is logged in.
param([switch]$OnScreen)
Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$picture = "$PWD\dist\pictures\window-windows.png"
$answer = "$PWD\dist\window.txt"

if ($OnScreen) {
    try {
        (New-Object -ComObject Shell.Application).MinimizeAll()
        $env:PATH = "$PWD\.tools\vulkan;$env:PATH"
        $env:BLOODBIT_WINDOW = "1"; $env:BLOODBIT_FRAMES = "600"; $env:BLOODBIT_MEASURE = "1"
        $game = Start-Process .\dist\cube.exe -PassThru -NoNewWindow -RedirectStandardOutput dist\window.log
        $null = $game.Handle
        Add-Type -AssemblyName System.Windows.Forms, System.Drawing
        $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $shot = [System.Drawing.Bitmap]::new($screen.Width, $screen.Height)
        while ($true) {
            [System.Drawing.Graphics]::FromImage($shot).CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $screen.Size)
            $shot.Save($picture)
            .tools\bit.exe compare screen dist/pictures/window-windows.png cube | Out-Null
            if ($LASTEXITCODE -eq 0) { break }
            if ($game.HasExited) { throw "the game ended before its cube was on the screen" }
            Start-Sleep 1
        }
        $game.WaitForExit()
        "the game ended with $($game.ExitCode)" | Set-Content $answer
    } catch { "$_" | Set-Content $answer }
    return
}

tools\software-vulkan.ps1 -Everyone
tools\bloodbit.ps1 build cube
tools\bloodbit.ps1 bit compare docs/pictures cube
New-Item -ItemType Directory -Force dist\pictures | Out-Null
Remove-Item -ErrorAction SilentlyContinue $answer, $picture
$action = New-ScheduledTaskAction -Execute (Get-Process -Id $PID).Path -Argument "-NoProfile -WindowStyle Hidden -File `"$PSCommandPath`" -OnScreen"
$who = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
Register-ScheduledTask -Force -TaskName bloodbit-window -Action $action -Principal $who | Out-Null
Start-ScheduledTask -TaskName bloodbit-window
foreach ($i in 1..600) { if (Test-Path $answer) { break }; Start-Sleep 1 }
Unregister-ScheduledTask -Confirm:$false -TaskName bloodbit-window
if (-not (Test-Path $answer)) { throw "the window gave no answer in ten minutes: is somebody logged in?" }
if ((Get-Content $answer) -ne "the game ended with 0") { throw (Get-Content -Raw $answer) }
tools\bloodbit.ps1 bit compare screen dist/pictures/window-windows.png cube
exit $LASTEXITCODE
