# Kept: Tab through the window and the settings, what holds the focus and whether its ring shows.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Install 'Kept' 'latest'; Start-Sleep 4; if ($g -ne 'en') { Speak $g }
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes -ErrorAction SilentlyContinue
function Now { try { $e = [Windows.Automation.AutomationElement]::FocusedElement.Current; "$($e.ControlType.ProgrammaticName -replace 'ControlType.')/$($e.Name)" } catch { 'none' } }
$d = "$env:USERPROFILE\Dune"; mkdir "$d\Cups", "$d\Many" -Force | Out-Null; foreach ($n in 0, 1, 2, 3, 11, 100, 900) { [IO.File]::WriteAllBytes("$d\size $n.txt", (New-Object byte[] $n)) }; 1..600 | ForEach-Object { [IO.File]::WriteAllText("$d\Many\Dune cup $_.txt", 'x') }
Folder $d; Start-Sleep 3; Say '{ESC}' 700; Say '{ESC}' 700; With 0x11, 0x10 0x36 900; Shot "$g-sizes"
foreach ($i in 1..26) { Say '{TAB}' 220; Note "tab $i $(Now)"; if ($i -in 1, 3, 6, 10, 14, 18) { Shot "$g-tab$i" } }; foreach ($i in 1..4) { Say '+{TAB}' 220; Note "back $i $(Now)" }
Folder $d; With 0x11 0x46 900; Paste 'dune cup' 3000; Shot "$g-search"; Say '{ESC}'; Say '{ESC}'
With 0x11 0xBC 1300; foreach ($i in 1..40) { Say '{TAB}' 160; Note "set $i $(Now)"; if ($i -in 2, 8, 16, 26) { Shot "$g-set$i" } }; Say '{ESC}' 900
$n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 60
foreach ($s in 'Mac', 'Windows', 'Aero', 'Liquid Glass') { $n += 10; Tell "look=$s`r`ndark=0`r`nby=Dockt`r`nstamp=$n"; Folder $d; Say '{HOME}' 500; Shot "$g-pick-$($s -replace ' ')" }
Get-ChildItem "$env:LOCALAPPDATA\*\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $_ $(Get-Content $_ -Raw)" }; exit 0
