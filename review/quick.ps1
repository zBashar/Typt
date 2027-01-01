# Muscle memory: the Windows key and a name typed at once, Enter without waiting. Is the right program opened every time, and is a letter lost?
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
function Key($k) { [W]::keybd_event($k, 0, 0, 0); [W]::keybd_event($k, 0, 2, 0) }
function Fast($word, $gap, $tail) { Key 0x5B; if ($gap) { Start-Sleep -Milliseconds $gap }; foreach ($c in $word.ToUpper().ToCharArray()) { Key ([int][char]$c); Start-Sleep -Milliseconds 15 }; if ($tail) { Start-Sleep -Milliseconds $tail }; Key 0x0D }
$right = 0; $all = 0
foreach ($round in 1..3) { foreach ($p in @('notepad', 'notepad'), @('charmap', 'charmap'), @('calc', 'calc|ApplicationFrame|win32calc'), @('wordpad', 'wordpad|Search|msedge'), @('paint', 'paint|mspaint'), @('control', 'explorer|Kept|control'), @('regedit', 'regedit'), @('cmd', 'cmd|Terminal|conhost')) { foreach ($gap in 0, 60) { if ($round -gt 1 -and $gap) { continue }
  $before = @(Get-Process | ForEach-Object Id); $f0 = Front; Fast $p[0] $gap $(if ($round -eq 3) { 150 } else { 0 }); Start-Sleep -Milliseconds 2300; $f = Front; $ok = $f -match "^($($p[1]))"; $all++; if ($ok) { $right++ }
  Note "$round $($p[0]) gap ${gap}: $(if ($ok) { 'right' } else { 'WRONG' }) -> $f"; if (-not $ok) { Small "$g-$round-$($p[0])-$gap" 0 0 1920 1080 0.45 }; Say '{ESC}' 200; Say '{ESC}' 200
  Get-Process | Where-Object { $before -notcontains $_.Id -and $_.ProcessName -match 'notepad|charmap|calc|paint|regedit|cmd|msedge|control|wordpad|SystemSettings' } | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 500 } } }
Note "$right of $all right"
foreach ($k in 1..6) { Key 0x5B; Start-Sleep -Milliseconds (120 * $k); Key 0x5B; Start-Sleep 1; Note "Windows key twice, $(120 * $k) ms apart: $(@([W]::All() | Where-Object { $_ -match 'DocktFind' }) -join '') front $(Front)"; Say '{ESC}' 300 }
Crashes; exit 0
