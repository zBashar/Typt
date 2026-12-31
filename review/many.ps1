# Too much of everything: 36 pinned apps, 14 windows of one program, 24 windows in Alt+Tab, large icons, the dock at the side, long names, many tasks and notes.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
DocktOff; $exe = Get-ChildItem "$env:SystemRoot\System32\*.exe" | Where-Object { $_.Name -match '^(calc|charmap|cleanmgr|cmd|control|dfrgui|dialer|eudcedit|magnify|mmc|mspaint|msinfo32|narrator|notepad|odbcad32|osk|perfmon|powershell|regedt32|resmon|write|wordpad|taskmgr|snippingtool|sndvol|sigverif|rstrui|recdisc|psr|printui|optionalfeatures|netplwiz|mstsc|msra|mblctr|iexpress|fontview|eventvwr|dxdiag|dccw|colorcpl|cliconfg|certmgr|mrt|msconfig|quickassist|slui|winver)\.exe$' } | Select-Object -First 36
[IO.File]::WriteAllLines("$DF\pins.txt", [string[]]($exe | ForEach-Object { "$($_.FullName.ToLower())`t$($_.VersionInfo.FileDescription)`t$($_.FullName)" })); Note "pins: $($exe.Count)"; [IO.File]::WriteAllLines("$DF\todo.txt", [string[]](1..60 | ForEach-Object { "Task number $_ with some words" })); [IO.File]::WriteAllLines("$DF\desk.txt", [string[]]("todo`t1400`t200`t2"))
DocktOn; Shot "$g-pins-36"; Seen; Point 960 1040; Start-Sleep 1; Shot "$g-pins-hover-middle"; Point 60 1040; Start-Sleep 1; Shot "$g-pins-hover-left"; Point 1860 1040; Start-Sleep 1; Shot "$g-pins-hover-right"; Point 960 600
Press 960 26 1800; Shot "$g-todo-60-in-the-notch"; Say '{ESC}' 700
DocktOff; Put 'dock_side=1', 'dock_size=64'; DocktOn; Shot "$g-pins-left-64"; Point 40 540; Start-Sleep 1; Shot "$g-pins-left-hover"; Right 40 540 1200; Shot "$g-pins-left-menu"; Say '{ESC}'
DocktOff; Put 'dock_side=2', 'dock_size=96'; DocktOn; Shot "$g-pins-right-96"; Point 1870 300; Start-Sleep 1; Shot "$g-pins-right-hover"
DocktOff; Put 'dock_side=0', 'dock_size=46'; [IO.File]::WriteAllLines("$DF\pins.txt", [string[]]@("$env:SystemRoot\System32\notepad.exe".ToLower() + "`tNotepad`t$env:SystemRoot\System32\notepad.exe")); DocktOn
1..14 | ForEach-Object { $f = "$env:TEMP\DUNE menu version $_ with a rather long name.txt"; [IO.File]::WriteAllText($f, "$_"); Start-Process notepad "`"$f`""; Start-Sleep -Milliseconds 700 }; Start-Sleep 2; Shot "$g-14-windows"
$x = 860; foreach ($t in 820, 860, 900) { Point $t 1040; Start-Sleep -Milliseconds 1800; Shot "$g-14-previews-$t" }; Point 960 500
Folder $env:USERPROFILE; 1..8 | ForEach-Object { Start-Process charmap; Start-Sleep -Milliseconds 400 }; Start-Sleep 1
[W]::keybd_event(0x12, 0, 0, 0); With @() 0x09 1200; Shot "$g-alt-tab-24"; foreach ($k in 1..9) { With @() 0x09 120 }; Start-Sleep 1; Shot "$g-alt-tab-24-tenth"; [W]::keybd_event(0x12, 0, 2, 0); Start-Sleep 1; Note "after Alt+Tab ten: $(Front)"
$t0 = Get-Date; With @(0x5B) 0x44 1500; Shot "$g-24-win-d"; With @(0x5B) 0x44 1500; Shot "$g-24-win-d-back"; Note "front $(Front)"
DocktOff; Put 'tiling=1', 'tile_used=1'; DocktOn; Start-Sleep 3; Shot "$g-24-tiled"; Get-Process notepad, charmap -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2; Shot "$g-24-gone"
Crashes; exit 0
