# Every part of the open notch pressed once.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$f = "$env:LOCALAPPDATA\Dockt\settings.txt"; Get-Process Dockt | Stop-Process -Force; Start-Sleep 2; $t = @(Get-Content $f | Where-Object { $_ -notmatch '^town=' }) + 'town=Riyadh'; [IO.File]::WriteAllLines($f, [string[]]$t); Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9
$spots = [ordered]@{ network = 520, 175; bluetooth = 716, 175; focus = 483, 245; awake = 679, 245; timer = 520, 315; tiling = 679, 315; sound = 483, 382; night = 679, 382; power = 502, 445; more = 549, 445; day = 960, 260; weather = 1190, 70; moon = 1190, 250; notices = 960, 430; screentime = 1210, 450; cpu = 1400, 70; memory = 1400, 190; graphics = 1400, 310; disk = 1430, 410 }
foreach ($k in $spots.Keys) { $x = $spots[$k][0]; if ($g -eq 'ar') { $x = 1920 - $x }; Point 960 12; Start-Sleep 1; Press 960 12 1500; Press $x $spots[$k][1] 1800; Note "$k -> front $(Front)"; Shot "$g-$k"; Say '{ESC}' 500; Say '{ESC}' 500; Point 300 700; Start-Sleep 1
  Get-Process SystemSettings, Taskmgr -ErrorAction SilentlyContinue | Stop-Process -Force; if ($k -in 'focus', 'awake', 'tiling', 'night') { Point 960 12; Start-Sleep 1; Press 960 12 1500; Press $x $spots[$k][1] 900; Say '{ESC}'; Point 300 700; Start-Sleep 1 } }
Section 'pages with something to add'
DocktPage 16; Press 700 400 1500; Shot "$g-alarm1"; DocktPage 15; Shot "$g-apps"; DocktPage 13; Press 745 325 2500; Shot "$g-widget-on"
Seen; Get-ChildItem "$env:LOCALAPPDATA\Dockt\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $(Get-Content $_ -Raw)" }; exit 0
