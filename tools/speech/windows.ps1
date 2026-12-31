# Asks Windows what a screen reader hears of the pause menu of coins, and lets it press a button, move a slider and switch a check box, over UI Automation: `tools\speech\windows.ps1 [PROGRAM]`.
param([string]$program = "dist\coins.exe")
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$parts = [System.Windows.Automation.AutomationElement]
$range = [System.Windows.Automation.RangeValuePattern]
$invoke = [System.Windows.Automation.InvokePattern]
$toggle = [System.Windows.Automation.TogglePattern]
$folder = Join-Path ([IO.Path]::GetTempPath()) "bloodbit-speech"
$env:BLOODBIT_EXAMPLE = "coins"; $env:BLOODBIT_WINDOW = "1"; $env:BLOODBIT_FRAMES = "100000"; $env:BLOODBIT_SAVES = "$folder\saves"

# The keys come from a file. All the rest the screen reader does itself.
function Start-Game($hands) {
  $env:BLOODBIT_HANDS = $hands
  Start-Process -FilePath $program -PassThru -NoNewWindow
}

# Waits until the control with the keys is this one, and gives it.
function Wait-Part($wanted) {
  $heard = ""
  for ($i = 0; $i -lt 1200 -and $heard -ne $wanted; $i++) {
    $game.Refresh()
    if ($game.HasExited) { throw "the game ended with $($game.ExitCode)" }
    if ($game.MainWindowHandle -ne 0) {
      $window = $parts::FromHandle($game.MainWindowHandle)
      # The bar with the title is a child of the window too, and Windows brings that one itself.
      $part = $window.FindAll("Children", [System.Windows.Automation.Condition]::TrueCondition) | Where-Object { $_.Current.IsKeyboardFocusable -and $_.Current.NativeWindowHandle -eq 0 } | Select-Object -First 1
      if ($part) { $heard = $part.Current.ControlType.ProgrammaticName.Replace("ControlType.", "") + "|" + $part.Current.Name }
    }
    Start-Sleep -Milliseconds 50
  }
  if ($heard -ne $wanted) { throw "A screen reader hears `"$heard`" in place of `"$wanted`"." }
  if ($window.Current.Name -ne "Coins") { throw "The window is $($window.Current.Name)" }
  Write-Host "$heard, keys: $($part.Current.HasKeyboardFocus), the system says: $($parts::FocusedElement.Current.Name)"
  $part
}

function Wait-Until($what, [scriptblock]$true_when) {
  for ($i = 0; $i -lt 200; $i++) { if (& $true_when) { Write-Host $what; return }; Start-Sleep -Milliseconds 50 }
  throw "Not so: $what"
}

function Stop-Game { if ($game -and -not $game.HasExited) { $game.Kill() }; if ($game) { $game.WaitForExit() } }

try {
  $game = Start-Game "tools/speech/hands.txt"
  $null = Wait-Part "Button|Paused, Go on"
  $settings = (Wait-Part "Button|Settings").GetCurrentPattern($invoke::Pattern)
  $settings.Invoke()
  $slider = (Wait-Part "Slider|Sound").GetCurrentPattern($range::Pattern)
  if ($slider.Current.Value -ne 100) { throw "The slider stands at $($slider.Current.Value)" }
  $refused = $false
  try { $settings.Invoke() } catch { $refused = $true }
  if (-not $refused) { throw "A button that is gone was pressed" }
  $slider.SetValue(50)
  Wait-Until "The slider stands at 50" { $slider.Current.Value -eq 50 }
  Stop-Game

  $game = Start-Game "tools/speech/box.txt"
  $box = (Wait-Part "CheckBox|Subtitles").GetCurrentPattern($toggle::Pattern)
  foreach ($state in "Off", "On") {
    $box.Toggle()
    Wait-Until "The check box is $state" { "$($box.Current.ToggleState)" -eq $state }
  }
} finally {
  Stop-Game
  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $folder
}
