# The calendar, cursors and wallpapers and what Quit gives back; dragging in the settings; a second dock.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }; DocktOff; Put @('town=Riyadh'); DocktOn
function Cur($t) { $c = Get-ItemProperty 'HKCU:\Control Panel\Cursors'; $d = Get-ItemProperty 'HKCU:\Control Panel\Desktop'; Note "${t}: arrow '$($c.Arrow)' hand '$($c.Hand)' scheme '$($c.'(default)')' size $($c.CursorBaseSize); wallpaper '$($d.WallPaper)' style $($d.WallpaperStyle)" }
Cur 'start'; foreach ($pg in 8, 9, 11, 12) { DocktPage $pg; Note "page ${pg}: $((@(Parts 'DocktEdit') | Where-Object { $_.Name } | ForEach-Object { "$($_.Kind):$($_.Name)@$($_.X),$($_.Y)" } | Select-Object -Skip 18 -First 30) -join ' | ')" }
DocktPage 9; Small "$g-cursors" 460 240 1000 640 0.8; Press 980 420 2500; Cur 'a cursor pressed'; Small "$g-cursors-on" 460 240 1000 640 0.8; Say '{ESC}'
DocktPage 12; Start-Sleep 3; Small "$g-walls" 460 240 1000 640 0.8; Press 980 520 5000; Cur 'a wallpaper pressed'; Shot "$g-wall-on"; DocktPage 12; Start-Sleep 1; Small "$g-walls-on" 460 240 1000 640 0.8; $e = @(Parts 'DocktEdit') | Where-Object { $_.Name -match '^(Restore my wallpaper|استعادة خلفيتي)' } | Select-Object -First 1; Note "restore my wallpaper: $($e.Name)"; if ($e) { Press $e.X $e.Y 4000; Cur 'restored by the button'; Shot "$g-wall-back" }; Say '{ESC}'
DocktPage 9; Start-Sleep 1; $e = @(Parts 'DocktEdit') | Where-Object { $_.Name -match '^(Quit|إنهاء)$' } | Select-Object -First 1; Press $e.X $e.Y 5000; Cur 'after Quit'; DocktOn; Cur 'Dockt again'
Point 960 12; Start-Sleep 1; Press 960 12 1500; $days = @(Parts 'Dockt') + @(Parts 'DocktNotch') | Where-Object { $_.Name }; Note "notch: $(($days | ForEach-Object { "$($_.Kind):$($_.Name)@$($_.X),$($_.Y)" }) -join ' | ')"
foreach ($at in @(980, 250), @(900, 220), @(1010, 170), @(960, 80)) { Press $at[0] $at[1] 1300; Small "$g-cal-$($at[0])-$($at[1])" 300 0 1320 760 0.5; Note "press $at front $(Front)" }; Wheel 960 220 -2; Start-Sleep 1; Small "$g-cal-wheel" 300 0 1320 760 0.5; Right 960 220 900; Small "$g-cal-right" 300 0 1320 760 0.5; Say '{ESC}'; Say '{ESC}'
Crashes; Which; exit 0
