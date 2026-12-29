# Asks Windows what a screen reader hears of the pause menu of coins, over UI Automation: `tools\speech\windows.ps1 [PROGRAM]`.
param([string]$program = "dist\coins.exe")
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$parts = [System.Windows.Automation.AutomationElement]
$range = [System.Windows.Automation.RangeValuePattern]
$folder = Join-Path ([IO.Path]::GetTempPath()) "bloodbit-speech"
$env:BLOODBIT_EXAMPLE = "coins"; $env:BLOODBIT_WINDOW = "1"; $env:BLOODBIT_FRAMES = "100000"; $env:BLOODBIT_HANDS = "tools/speech/hands.txt"; $env:BLOODBIT_SAVES = "$folder\saves"
$game = Start-Process -FilePath $program -PassThru -NoNewWindow
try {
  foreach ($wanted in "Button|Paused, Go on", "Button|Settings", "Slider|Sound") {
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
    "$heard, keys: $($part.Current.HasKeyboardFocus), the system says: $($parts::FocusedElement.Current.Name)"
  }
  if ($window.Current.Name -ne "Coins") { throw "The window is $($window.Current.Name)" }
  $at = $part.GetCurrentPattern($range::Pattern).Current.Value
  if ($at -ne 100) { throw "The slider stands at $at" }
} finally {
  if (-not $game.HasExited) { $game.Kill() }
  $game.WaitForExit()
  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $folder
}
