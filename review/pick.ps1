# Kept: Tab through the window and the settings, what holds the focus and whether its ring shows.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Install 'Kept' 'latest'; Start-Sleep 4; if ($g -ne 'en') { Speak $g }
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes -ErrorAction SilentlyContinue
function Now { try { $e = [Windows.Automation.AutomationElement]::FocusedElement.Current; "$($e.ControlType.ProgrammaticName -replace 'ControlType.')/$($e.Name)" } catch { 'none' } }
$d = "$env:USERPROFILE\Dune"; mkdir "$d\Cups", "$d\Many" -Force | Out-Null; foreach ($n in 0, 1, 2, 3, 11, 100, 900) { [IO.File]::WriteAllBytes("$d\size $n.txt", (New-Object byte[] $n)) }; 1..600 | ForEach-Object { [IO.File]::WriteAllText("$d\Many\Dune cup $_.txt", 'x') }
Folder $d; Start-Sleep 3; Say '{ESC}' 700; Say '{ESC}' 700; With 0x11, 0x10 0x36 900; Shot "$g-sizes"
mkdir "$env:LOCALAPPDATA\Kashkool Kit" -Force | Out-Null
$n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 60
foreach ($s in 'Mac', 'Windows', 'Aero', 'Liquid Glass') { $n += 10; Tell "look=$s`r`ndark=0`r`nby=Dockt`r`nstamp=$n"; Folder $d; Say '{HOME}' 500; Shot "$g-pick-$($s -replace ' ')" }
Get-ChildItem "$env:LOCALAPPDATA\*\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $_ $(Get-Content $_ -Raw)" }; exit 0
