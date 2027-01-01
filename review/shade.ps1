# The small notch's shadow in the open notch: an own style with a strong shadow, opened by pointing and by pressing, over a light and a dark ground.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
foreach ($b in 'Windows', 'Liquid Glass', 'Clear', 'Frosted') { $n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); Tell "look=$b`r`ncolour=`r`ndark=0`r`nmade=name=Shade;base=$b;shadow=1.7`r`nstamp=$n`r`nby=Kept"; $s = $b -replace ' '
  Small "$g-$s-0small" 600 0 720 200 0.7; Point 960 12; Start-Sleep -Milliseconds 300; Small "$g-$s-1way" 200 0 1520 720 0.45; Start-Sleep 1; Press 960 12 1800; Small "$g-$s-2open" 200 0 1520 720 0.45; Say '{ESC}' 200; Point 200 600; Start-Sleep 2
  With @() 0x5B 1200; Small "$g-$s-3search" 500 0 920 720 0.45; Say '{ESC}' 600 }
Crashes; Which; exit 0
