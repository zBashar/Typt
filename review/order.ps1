# Letters typed right after the Windows key: does every one arrive, and in order? 120 words; what stands in the line is copied out and compared.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
function Key($k) { [W]::keybd_event($k, 0, 0, 0); [W]::keybd_event($k, 0, 2, 0) }
$words = 'control', 'charmap', 'regedit', 'powerpoint', 'background', 'the quick brown fox'; $bad = 0; $all = 0
foreach ($round in 1..5) { foreach ($w in $words) { foreach ($p in @(0, 15), @(0, 5), @(40, 25), @(120, 10)) {
  Set-Clipboard '-'; Key 0x5B; if ($p[0]) { Start-Sleep -Milliseconds $p[0] }
  foreach ($c in $w.ToUpper().ToCharArray()) { Key ([int][char]$c); Start-Sleep -Milliseconds $p[1] }
  Start-Sleep -Milliseconds 900; With @(0x11) 0x41 60; With @(0x11) 0x43 120; $is = Get-Clipboard -Raw; $all++
  if ($is -ne $w) { $bad++; Note "WRONG round $round gap $($p[0]) between $($p[1]): '$w' came as '$is' front $(Front)" }
  Say '{ESC}' 150; Say '{ESC}' 1100 } } }
Note "$($all - $bad) of $all right"
foreach ($wait in 100, 200, 300, 400, 500, 700) { foreach ($i in 1..3) { Set-Clipboard '-'; Key 0x5B; Start-Sleep 1; Say '{ESC}' $wait; Key 0x5B; foreach ($c in 'CHARMAP'.ToCharArray()) { Key ([int][char]$c); Start-Sleep -Milliseconds 20 }; Start-Sleep 1; With @(0x11) 0x41 60; With @(0x11) 0x43 120; Note "again $wait ms after Escape: '$(Get-Clipboard -Raw)'"; Say '{ESC}' 300; Say '{ESC}' 1200 } }
foreach ($i in 1..5) { Set-Clipboard '-'; Key 0x5B; Start-Sleep -Milliseconds 20; [W]::keybd_event(0x10, 0, 0, 0); Key 0x44; [W]::keybd_event(0x10, 0, 2, 0); foreach ($c in 'UNE'.ToCharArray()) { Key ([int][char]$c); Start-Sleep -Milliseconds 15 }; Key 8; Key 0x45; Start-Sleep -Milliseconds 900; With @(0x11) 0x41 60; With @(0x11) 0x43 120; Note "with Shift and Backspace: '$(Get-Clipboard -Raw)'"; Say '{ESC}' 200; Say '{ESC}' 300 }
Start-Process notepad; Start-Sleep 2; foreach ($c in 'AFTERWARDS'.ToCharArray()) { Key ([int][char]$c); Start-Sleep -Milliseconds 10 }; With @(0x11) 0x41 80; With @(0x11) 0x43 200; Note "Notepad after all this: '$(Get-Clipboard -Raw)'"; Crashes; Which; exit 0
