# Asks Windows what a screen reader finds in the pause menu of coins. It walks through the controls, gives one the keys, presses a button, moves a slider and switches a check box, over UI Automation. Then it reads and writes the field of paint, and moves its caret: `tools\speech\windows.ps1 [COINS PAINT]`.
param([string]$coins = "dist\coins.exe", [string]$paint = "dist\paint.exe")
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$parts = [System.Windows.Automation.AutomationElement]
$range = [System.Windows.Automation.RangeValuePattern]
$invoke = [System.Windows.Automation.InvokePattern]
$toggle = [System.Windows.Automation.TogglePattern]
$value = [System.Windows.Automation.ValuePattern]
$text = [System.Windows.Automation.TextPattern]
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

  # The fifth letter has two units of UTF-16.
  $words = "Zo$([char]0xeb) $([char]0xd83d)$([char]0xdc9c) Ri"
  $heart = $words.Substring(4, 2)
  $inside = $menu[0].GetCurrentPattern($text::Pattern)
  if ("$($inside.SupportedTextSelection)" -ne "Single") { throw "The field lets somebody select: $($inside.SupportedTextSelection)" }
  # The events come on a thread without PowerShell, so a table of .NET takes them.
  $heard = @{}
  foreach ($kind in $text::TextSelectionChangedEvent, $text::TextChangedEvent) {
    $heard[$kind.ProgrammaticName] = [System.Collections.Hashtable]::new()
    $put = [Delegate]::CreateDelegate([System.Windows.Automation.AutomationEventHandler], $heard[$kind.ProgrammaticName], [System.Collections.Hashtable].GetMethod("set_Item"))
    [System.Windows.Automation.Automation]::AddAutomationEventHandler($kind, $menu[0], [System.Windows.Automation.TreeScope]::Element, $put)
  }
  function Get-Selected { $inside.GetSelection()[0] }
  function Get-Place($range) { $range.CompareEndpoints("Start", $inside.DocumentRange, "Start") }
  $field.SetValue($words)
  Wait-Until "The caret stands behind the last letter" { $inside.DocumentRange.GetText(-1) -ceq $words -and (Get-Selected).GetText(-1) -eq "" -and (Get-Place (Get-Selected)) -eq 9 }
  $letter = Get-Selected
  $steps = $letter.Move("Character", -4)
  if ($steps -ne -4 -or (Get-Place $letter) -ne 4) { throw "4 letters back are $steps, to $(Get-Place $letter)" }
  $letter.Select()
  Wait-Until "The caret stands before the fifth letter" { (Get-Place (Get-Selected)) -eq 4 }
  foreach ($unit in @("Character", $heart), @("Word", "$heart "), @("Line", $words)) {
    $part = Get-Selected
    $part.ExpandToEnclosingUnit($unit[0])
    if ($part.GetText(-1) -cne $unit[1]) { throw "The $($unit[0]) at the caret is `"$($part.GetText(-1))`"" }
  }
  $letter.ExpandToEnclosingUnit("Character")
  $letter.Select()
  Wait-Until "The fifth letter is selected" { (Get-Selected).GetText(-1) -ceq $heart }
  $first = $inside.DocumentRange
  $first.ExpandToEnclosingUnit("Character")
  $room = @($first.GetBoundingRectangles())
  $around = $menu[0].Current.BoundingRectangle
  if ($first.GetText(-1) -cne "Z" -or $room.Count -ne 1 -or $room[0].Width -lt 2 -or $room[0].Width -gt 40 -or -not $around.Contains($room[0])) { throw "The first letter `"$($first.GetText(-1))`" is at $room, and the field at $around" }
  foreach ($kind in $heard.Keys) { Wait-Until "Somebody heard $kind" { $heard[$kind].Count -gt 0 } }
  [System.Windows.Automation.Automation]::RemoveAllEventHandlers()
} finally {
  Stop-Game
  Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $folder
}
