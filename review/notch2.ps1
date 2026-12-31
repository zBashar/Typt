# Every part of the open notch pressed once.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$f = "$env:LOCALAPPDATA\Dockt\settings.txt"; Get-Process Dockt | Stop-Process -Force; Start-Sleep 2; $t = @(Get-Content $f | Where-Object { $_ -notmatch '^town=' }) + 'town=Riyadh'; [IO.File]::WriteAllLines($f, [string[]]$t); Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9
$spots = [ordered]@{ bluetooth = 716, 170; sound = 483, 360; night = 679, 360; power = 502, 412; more = 549, 412; settings = 456, 412; find = 409, 412; tray = 610, 412 }
foreach ($k in $spots.Keys) { $x = $spots[$k][0]; if ($g -eq 'ar') { $x = 1920 - $x }; Point 960 12; Start-Sleep 1; Press 960 12 1500; Press $x $spots[$k][1] 1800; Note "$k -> front $(Front)"; Shot "$g-$k"; Say '{ESC}' 500; Say '{ESC}' 500; Point 300 700; Start-Sleep 1
  Get-Process SystemSettings, Taskmgr -ErrorAction SilentlyContinue | Stop-Process -Force; if ($k -eq 'none') { Point 960 12; Start-Sleep 1; Press 960 12 1500; Press $x $spots[$k][1] 900; Say '{ESC}'; Point 300 700; Start-Sleep 1 } }
Seen; Get-ChildItem "$env:LOCALAPPDATA\Dockt\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $(Get-Content $_ -Raw)" }; exit 0
