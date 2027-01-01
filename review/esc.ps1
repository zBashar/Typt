# Escape with the mouse still on the notch: does it stay shut? And the other ways to leave it: the same press again, a press beside it, Windows key.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
function Times($t) { foreach ($m in 250, 500, 900, 1500) { Start-Sleep -Milliseconds $m; Small "$g-$t-$m" 200 0 1520 420 0.3 } }
Press 960 12 1800; Small "$g-0open" 200 0 1520 420 0.3; Say '{ESC}' 0; Times '1esc-on-it'; Point 300 700; Start-Sleep 2
Point 960 12; Start-Sleep 2; Small "$g-0hover" 200 0 1520 420 0.3; Say '{ESC}' 0; Times '2hover-esc'; Point 300 700; Start-Sleep 2
Press 960 12 1800; Point 700 200; Start-Sleep -Milliseconds 500; Say '{ESC}' 0; Times '3esc-within'; Point 300 700; Start-Sleep 2
Press 960 12 1800; Press 300 700 0; Times '4beside'; Press 960 12 1800; With @() 0x5B 0; Times '5windows-key'; Say '{ESC}' 200; Say '{ESC}' 0; Times '6then-esc'; Crashes; exit 0
