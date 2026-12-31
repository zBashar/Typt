# Dockt: a second and a third dock.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$f = "$env:LOCALAPPDATA\Dockt\settings.txt"; Get-Process Dockt | Stop-Process -Force; Start-Sleep 2; [IO.File]::WriteAllLines($f, [string[]](@(Get-Content $f | Where-Object { $_ -notmatch '^dock_side=' }) + 'dock_side=1')); Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9
Right 45 540 1300; Press 179 622 3000; Shot "$g-1two"; Seen; Get-ChildItem "$env:LOCALAPPDATA\Dockt" | ForEach-Object { Note $_.Name }
[W]::All() | Where-Object { $_ -match 'DocktDock|DocktEdit' } | ForEach-Object { Note $_ }
Say '{ESC}'; Start-Sleep 1; Shot "$g-2esc"; Get-Process Dockt | Stop-Process -Force; Start-Sleep 2; Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9; Shot "$g-3again"
Get-ChildItem "$env:LOCALAPPDATA\*\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $_ $(Get-Content $_ -Raw)" }; exit 0
