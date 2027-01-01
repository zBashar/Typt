# Tiling by the keyboard: Windows+arrows inside a layout, one window alone, a dialog of a tiled program, other kinds of programs, put down and up again, a program that refuses to be small, a window let go over the dock.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }; DocktOff; Put @('tiling=1', 'tile_used=1'); DocktOn
$script:n = 0; $all = @()
function Say1($t) { $k = 0; $r = $all | ForEach-Object { $k++; $_.Refresh(); if (-not $_.HasExited) { $q = Rect $_.MainWindowHandle; "$k $($q.l),$($q.t) $($q.r - $q.l)x$($q.b - $q.t)$(if ($_.MainWindowHandle -eq [W]::GetForegroundWindow()) { '*' })" } }; $script:n++; Note "${t}: $($r -join ' | ')"; Small "$g-$('{0:00}' -f $script:n)-$($t -replace '[^a-zA-Z0-9]+', '-')" 0 0 1920 1080 0.4 }
$f = "$env:TEMP\DUNE 1.txt"; '1' | Set-Content $f; $all += Start-Process notepad "`"$f`"" -PassThru; Start-Sleep 2; Say1 'one alone'
foreach ($k in 0x25, 0x27, 0x26, 0x28) { With @(0x5B) $k 1300; Say1 "one alone Win arrow $k" }
foreach ($i in 2..3) { $f = "$env:TEMP\DUNE $i.txt"; "$i" | Set-Content $f; $all += Start-Process notepad "`"$f`"" -PassThru; Start-Sleep 2 }; Say1 'three'
foreach ($k in 0x25, 0x25, 0x27, 0x26, 0x28, 0x27, 0x27) { With @(0x5B) $k 1300; Say1 "three Win arrow $k" }
foreach ($k in 0x25, 0x26) { With @(0x5B, 0x10) $k 1300; Say1 "three Win Shift arrow $k" }
foreach ($i in 1..8) { With @(0x5B) 0x25 90 }; Start-Sleep 2; Say1 'eight quick lefts'
Say '^o' 2500; Say1 'its Open window'; Note "front: $(Front)"; With @(0x5B) 0x25 1300; Say1 'Win left while the Open window is in front'; Say '{ESC}' 900
With @(0x5B) 0x5A 1500; Shot "$g-win-z"; Say '{ESC}' 500
$all += Start-Process mspaint -PassThru; Start-Sleep 4; Say1 'Paint too'; $all += Start-Process regedit -PassThru; Start-Sleep 3; Say1 'and regedit'; $c = Start-Process calc -PassThru; Start-Sleep 3; Say1 'calculator'; Note "front: $(Front)"; With @(0x5B) 0x27 1300; Say1 'Win right on the calculator'
Get-Process win32calc, CalculatorApp -ErrorAction SilentlyContinue | Stop-Process -Force
$t = Start-Process cmd -PassThru; Start-Sleep 3; Say1 'a console'; [W]::GetForegroundWindow() | Out-Null; Say 'exit{ENTER}' 1800; Say1 'the console left'
$q = Rect $all[0].MainWindowHandle; Press ($q.l + 200) ($q.t + 14) 600; With @(0x12) 0x73 1500; Say1 'first closed by Alt F4'
foreach ($p in $all) { $p.Refresh(); if (-not $p.HasExited) { [void][W]::PostMessage($p.MainWindowHandle, 0x112, [IntPtr]0xF020, $Z); Start-Sleep -Milliseconds 700 } }; Say1 'all put down'
foreach ($p in $all) { $p.Refresh(); if (-not $p.HasExited) { [void][W]::PostMessage($p.MainWindowHandle, 0x112, [IntPtr]0xF120, $Z); Start-Sleep -Milliseconds 700 } }; Start-Sleep 1; Say1 'all brought back'
foreach ($i in 1..6) { $f = "$env:TEMP\DUNE m$i.txt"; "$i" | Set-Content $f; $all += Start-Process notepad "`"$f`"" -PassThru; Start-Sleep -Milliseconds 300 }; Start-Sleep 4; Say1 'six more at once'
$all | Where-Object { -not $_.HasExited } | ForEach-Object { $_.Kill() }; Start-Sleep 2; Small "$g-none" 0 0 1920 1080 0.4; Crashes; Which; exit 0
