# An alarm that opens something: on the plain desktop, then over a full screen; and the desktop's own right click menu.
. "$PSScriptRoot\common.ps1"; Fresh
function At($plus) { $t = (Get-Date).AddMinutes($plus); $t.Hour * 60 + $t.Minute }
function Watch($n, $s) { $end = (Get-Date).AddSeconds($s); $got = $false; $i = 0; while ((Get-Date) -lt $end) { $i++; if ((Get-Date).Second -lt 12 -and $i % 2) { Small "$n-$((Get-Date).ToString('HHmmss'))" 460 0 1000 620 0.6 }; if (-not $got -and (Get-Process notepad -ErrorAction SilentlyContinue)) { $got = $true; Note "${n}: notepad came $(Get-Date -Format HH:mm:ss), front $(Front)" }; Start-Sleep -Milliseconds 700 }; Note "${n}: notepad $got at the end, front $(Front)" }
DocktOff; while ((Get-Date).Second -gt 25) { Start-Sleep 1 }
[IO.File]::WriteAllLines("$DF\alarms.txt", [string[]]("1`t$(At 1)`t127`tDUNE one`tnotepad.exe", "1`t$(At 3)`t127`tDUNE two`tnotepad.exe")); DocktOn; Point 200 900
Watch 'plain' 65; Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2; Shot 'plain-after'
Start-Process "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe" "--no-first-run", "--no-default-browser-check", "--user-data-dir=$env:TEMP\e", "--kiosk", "about:blank"; Start-Sleep 5; Point 200 900
Watch 'full' 105; Shot 'full-whole'; Get-Process msedge, notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 3; Shot 'full-after'
Get-Content "$DF\alarms.txt" | ForEach-Object { Note "file $_" }
Right 1500 500 4000; Shot 'desktop-menu-with'; Note "front $(Front)"; Say '{ESC}'; DocktOff; Start-Sleep 4; Right 1500 500 4000; Shot 'desktop-menu-without'; Say '{ESC}'
Crashes; exit 0
