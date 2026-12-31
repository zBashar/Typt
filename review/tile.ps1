# Tiling by hand: windows dragged by their titles, pulled at their edges, put down, brought back, closed; the layouts from the notch; off again.
. "$PSScriptRoot\common.ps1"; Fresh; DocktOff; Put @('tiling=1', 'tile_used=1'); DocktOn
function Drag($x, $y, $to, $down, $wait = 1600) { Point $x $y; [W]::mouse_event(2, 0, 0, 0, $Z); foreach ($k in 1..24) { [void][W]::SetCursorPos([int]($x + ($to - $x) * $k / 24), [int]($y + ($down - $y) * $k / 24)); [W]::mouse_event(1, 1, 0, 0, $Z); Start-Sleep -Milliseconds 25 }; Start-Sleep -Milliseconds 400; Small "drag-$script:n" 0 0 1920 1080 0.4; [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep -Milliseconds $wait; $script:n++ }
$script:n = 1; $all = @()
function Say1($t) { $k = 0; $r = $all | ForEach-Object { $k++; $_.Refresh(); if (-not $_.HasExited) { $q = Rect $_.MainWindowHandle; "$k $($q.l),$($q.t) $($q.r - $q.l)x$($q.b - $q.t)" } }; Note "${t}: $($r -join ' | ')"; Shot ($t -replace '[^a-z0-9]+', '-') }
Note "tiling lines: $((Get-Content "$DF\settings.txt" | Where-Object { $_ -match '^tile|layout' }) -join ' ; ')"
foreach ($k in 1..5) { $f = "$env:TEMP\DUNE $k.txt"; "$k" | Set-Content $f; $all += Start-Process notepad "`"$f`"" -PassThru; Start-Sleep 2 }; Say1 'five open'
$q = Rect $all[0].MainWindowHandle; $w = Rect $all[4].MainWindowHandle; Drag ($q.l + 200) ($q.t + 14) ([int](($w.l + $w.r) / 2)) ([int](($w.t + $w.b) / 2)); Say1 'first dragged onto fifth'
$q = Rect $all[1].MainWindowHandle; Drag ($q.l + 200) ($q.t + 14) 20 700; Say1 'second dragged to the left edge'
$q = Rect $all[2].MainWindowHandle; Drag ($q.l + 200) ($q.t + 14) 960 4; Say1 'third dragged onto the notch'
$q = Rect $all[1].MainWindowHandle; Drag ($q.r - 9) ([int](($q.t + $q.b) / 2)) ($q.r + 160) ([int](($q.t + $q.b) / 2)); Say1 'an edge pulled out'; $q = Rect $all[1].MainWindowHandle; Drag ($q.r - 9) ([int](($q.t + $q.b) / 2)) 60 ([int](($q.t + $q.b) / 2)); Say1 'an edge pulled far too small'
$q = Rect $all[3].MainWindowHandle; Press ($q.l + 200) ($q.t + 14) 60; Press ($q.l + 200) ($q.t + 14) 1800; Say1 'double click on a title'; Press ($q.l + 200) ($q.t + 14) 60; Press ($q.l + 200) ($q.t + 14) 1800; Say1 'double click again'
$q = Rect $all[3].MainWindowHandle; Press ($q.r - 125) ($q.t + 14) 1800; Say1 'the fourth put down'; $e = @(Parts 'DocktDock') | Where-Object { $_.Name -match '^Notepad' } | Select-Object -First 1; Press $e.X $e.Y 1800; Shot 'dock-pressed-with-five'; Say '{ESC}'; With 0x12 0x09 1500; Say1 'after Alt Tab'
$q = Rect $all[2].MainWindowHandle; Press ($q.r - 25) ($q.t + 14) 2000; Say1 'third closed'; $c = Start-Process charmap -PassThru; Start-Sleep 2; Say1 'a small tool open'; With 0x5B 0x44 1800; Say1 'Win D'; With 0x5B 0x44 1800; Say1 'Win D again'
foreach ($k in 0x25, 0x27, 0x26, 0x28) { With @(0x5B, 0x12) $k 1300; Say1 "Win Alt arrow $k" }
$a = Start-Process notepad -WindowStyle Maximized -PassThru; $all += $a; Start-Sleep 2; Say1 'one that starts maximized'
$c.Kill(); DocktOff; DocktOn; Say1 'Dockt anew with the windows open'; Put @('tiling=0'); DocktOff; Put @('tiling=0'); DocktOn; Say1 'tiling off'
$all | ForEach-Object { if (-not $_.HasExited) { $_.Kill() } }; Crashes; Which; exit 0
