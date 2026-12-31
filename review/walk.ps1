# Dockt's settings by the keyboard alone, page by page; what a screen reader would hear.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes -ErrorAction SilentlyContinue
function Now { try { $e = [Windows.Automation.AutomationElement]::FocusedElement.Current; "$($e.ControlType.ProgrammaticName -replace 'ControlType.')/$($e.Name)" } catch { 'none' } }
foreach ($n in 0..17) { DocktPage $n; if ($n -eq 0) { Press 960 250 600 }; $all = foreach ($i in 1..45) { Say '{TAB}' 90; Now }; $u = @($all | Select-Object -Unique); Note "page ${n}: $($u.Count) stops: $($u -join ' | ')"; if ($n -in 2, 5, 6, 10, 13) { Shot "$g-walk$n" } }
Section 'keys do something'
DocktPage 5; foreach ($i in 1..30) { Say '{TAB}' 120; if ((Now) -match 'CheckBox|Button/(Anim|الحر)') { break } }; Note "on $(Now)"; Shot "$g-key-before"; Say ' ' 1000; Shot "$g-key-after"; Say ' ' 800
Say '+{TAB}' 300; Note "back: $(Now)"; Say '{ESC}' 900; Note "shown after Escape: $([W]::IsWindowVisible([W]::FindWindow('DocktEdit', $NUL)))"
Section 'names'
function Names($c, $t) { $h = [W]::FindWindow($c, $NUL); if ($h -eq $Z) { Note "${t}: no window"; return }; $a = [Windows.Automation.AutomationElement]::FromHandle($h).FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition); $e = @($a | Where-Object { -not $_.Current.Name }).Count; Note "${t}: $($a.Count) parts, $e without a name: $((@($a | ForEach-Object { $_.Current.Name } | Where-Object { $_ }) | Select-Object -First 30) -join ' | ')" }
[void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x10, $Z, $Z); Start-Sleep 1
Names 'DocktDock' 'dock'; Names 'Dockt' 'bar'; Names 'DocktNotch' 'notch'; Point 960 12; Start-Sleep 1; Press 960 12 1800; Names 'DocktSheet' 'open notch'; Shot "$g-notch"; Say '{ESC}'; With @() 0x5B 1500; Names 'DocktFind' 'search'; Paste 'documents' 2000; Names 'DocktFind' 'search with results'; Say '{ESC}'; Say '{ESC}'
Folder $env:USERPROFILE; Start-Sleep 1; With @() 0x5B 900; Say '{ESC}'; Say '{ESC}'
Get-ChildItem "$env:LOCALAPPDATA\Dockt\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $(Get-Content $_ -Raw)" }; exit 0
