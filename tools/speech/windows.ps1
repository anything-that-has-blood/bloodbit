# Asks Windows what a screen reader finds in the pause menu of coins. It walks through the controls, gives one the keys, presses a button, moves a slider and switches a check box, over UI Automation. Then it reads and writes the field of paint: `tools\speech\windows.ps1 [COINS PAINT]`.
param([string]$coins = "dist\coins.exe", [string]$paint = "dist\paint.exe")
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$parts = [System.Windows.Automation.AutomationElement]
$range = [System.Windows.Automation.RangeValuePattern]
$invoke = [System.Windows.Automation.InvokePattern]
$toggle = [System.Windows.Automation.TogglePattern]
$value = [System.Windows.Automation.ValuePattern]
$everything = [System.Windows.Automation.Condition]::TrueCondition
$folder = Join-Path ([IO.Path]::GetTempPath()) "bloodbit-speech"
# The key that opens the menu comes from a file. All the rest the screen reader does itself.
$env:BLOODBIT_WINDOW = "1"; $env:BLOODBIT_FRAMES = "100000"; $env:BLOODBIT_SAVES = "$folder\saves"; $env:BLOODBIT_HANDS = "tools/speech/hands.txt"

function Start-Game($name, $program) {
  $env:BLOODBIT_EXAMPLE = $name
  Start-Process -FilePath $program -PassThru -NoNewWindow
}

function Stop-Game { if ($game -and -not $game.HasExited) { $game.Kill() }; if ($game) { $game.WaitForExit() } }

function Get-Window {
  $game.Refresh()
  if ($game.HasExited) { throw "the game ended with $($game.ExitCode)" }
  if ($game.MainWindowHandle -ne 0) { $parts::FromHandle($game.MainWindowHandle) }
}

# The bar with the title is a child of the window too, and Windows brings that one itself.
function Get-Controls {
  $window = Get-Window
  if ($window) { $window.FindAll("Children", $everything) | Where-Object { $_.Current.IsKeyboardFocusable -and $_.Current.NativeWindowHandle -eq 0 } }
}

# What a button is set to ("Picture: Fine") is left out: it depends on the computer.
function Get-Words($part) { $part.Current.ControlType.ProgrammaticName.Replace("ControlType.", "") + "|" + ($part.Current.Name -replace ": .*", "") }

# Waits until the menu has these controls in this order, and gives them.
function Wait-Menu([string[]]$wanted) {
  $found = ""
  for ($i = 0; $i -lt 1200; $i++) {
    # A control can go while its name is asked.
    try {
      $all = @(Get-Controls)
      $found = @($all | ForEach-Object { Get-Words $_ }) -join ", "
    } catch [System.Windows.Automation.ElementNotAvailableException] { $found = "" }
    if ($found -eq ($wanted -join ", ")) { Write-Host $found; return $all }
    Start-Sleep -Milliseconds 50
  }
  throw "A screen reader finds `"$found`" in place of `"$($wanted -join ", ")`"."
}

function Wait-Until($what, [scriptblock]$true_when) {
  for ($i = 0; $i -lt 200; $i++) { if (& $true_when) { Write-Host $what; return }; Start-Sleep -Milliseconds 50 }
  throw "Not so: $what"
}

try {
  $game = Start-Game "coins" $coins
  $menu = Wait-Menu "Button|Paused, Go on", "Button|Settings", "Button|Start again", "Button|Quit"
  $window = Get-Window
  if ($window.Current.Name -ne "Coins") { throw "The window is $($window.Current.Name)" }
  $settings = $menu[1].GetCurrentPattern($invoke::Pattern)
  $all = $window.Current.BoundingRectangle
  $last = $null
  foreach ($one in $menu) {
    $room = $one.Current.BoundingRectangle
    if ($room.Width -lt 20 -or $room.Height -lt 10 -or -not $all.Contains($room)) { throw "$($one.Current.Name) has no place in the window: $room" }
    if ($last -and $room.Top -le $last.Top) { throw "$($one.Current.Name) is not under the one before it" }
    $last = $room
  }
  $menu[2].SetFocus()
  # "Paused" belonged to the first button only while that one had the keys.
  $menu = Wait-Menu "Button|Go on", "Button|Settings", "Button|Start again", "Button|Quit"
  Write-Host "Start again has the keys: $($menu[2].Current.HasKeyboardFocus), the system says: $($parts::FocusedElement.Current.Name)"

  $settings.Invoke()
  $menu = Wait-Menu "Slider|Sound", "Button|Picture", "Button|Screen ratio", "Button|Size of words", "Button|Language", "CheckBox|Whole screen", "CheckBox|Subtitles", "Button|Back"
  $refused = $false
  try { $settings.Invoke() } catch { $refused = $true }
  if (-not $refused) { throw "A button that is gone was pressed" }
  $slider = $menu[0].GetCurrentPattern($range::Pattern)
  if ($slider.Current.Value -ne 100) { throw "The slider stands at $($slider.Current.Value)" }
  $slider.SetValue(50)
  Wait-Until "The slider stands at 50" { $slider.Current.Value -eq 50 }
  $box = $menu[6].GetCurrentPattern($toggle::Pattern)
  foreach ($state in "Off", "On") {
    $box.Toggle()
    Wait-Until "The check box is $state" { "$($box.Current.ToggleState)" -eq $state }
  }
  Stop-Game

  $game = Start-Game "paint" $paint
  $menu = Wait-Menu "Edit|Give them a name", "Slider|Colour", "Slider|Rough", "Slider|Metal", "CheckBox|They turn", "Button|By chance"
  $field = $menu[0].GetCurrentPattern($value::Pattern)
  if ($field.Current.Value -ne "" -or $field.Current.IsReadOnly) { throw "The field has `"$($field.Current.Value)`"" }
  foreach ($words in "Ada Lovelace", "Zo$([char]0xeb)", "") {
    $field.SetValue($words)
    Wait-Until "The field has `"$words`"" { $field.Current.Value -ceq $words }
  }
} finally {
  Stop-Game
  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $folder
}
