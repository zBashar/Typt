. ./common.ps1
$m=New-Object W+DM; $m.sz=[Runtime.InteropServices.Marshal]::SizeOf($m); $l=@(); for($i=0;[W]::EnumDisplaySettings($NUL,$i,[ref]$m);$i++){ $l+="$($m.w)x$($m.h)" }; "OUT modes "+(($l|select -Unique) -join ' ')
Ini 0; Start-Process .\Typt.exe -ArgumentList 'restarted','hidden'; Start-Sleep 15; Tell quiet-start
$want=@($l|select -Unique|sort {[int]($_ -split 'x')[0]*10000/[int]($_ -split 'x')[1]} -Descending|select -First 1)+@($l|select -Unique|sort {[int]($_ -split 'x')[0]} -Descending|select -First 1)
foreach($x in $want){ $p=$x -split 'x'; [void][W]::EnumDisplaySettings($NUL,-1,[ref]$m); $m.w=[int]$p[0]; $m.h=[int]$p[1]; $m.fl=0; $m.f=0x180000; "OUT set $x -> $([W]::ChangeDisplaySettings([ref]$m,0))"; Start-Sleep 3; Post 0x8002; Start-Sleep 2; Tell "$x"; Key 0x28; Start-Sleep 2; Tell "$x-open"; Shot $x; Key 0x1B; Key 0x1B; Start-Sleep 1
 foreach($s in 1,2){ "OUT scale step $s -> $([W]::Scale($s))"; Start-Sleep 3; Post 0x8002; Start-Sleep 3; Tell "$x-step$s"; Key 0x28; Start-Sleep 2; Tell "$x-step$s-open"; if($s -eq 2){Shot "$x-s"}; Key 0x1B; Key 0x1B; Start-Sleep 1 }; [void][W]::Scale(0); Start-Sleep 2 }
