# The person's own wallpaper comes back: twice in a row, with its file deleted meanwhile, and as a plain colour. Cursors by name, and Quit.
. "$PSScriptRoot\common.ps1"
Add-Type 'using System; using System.Runtime.InteropServices; public static class Wp { [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfoW(uint a, uint b, string c, uint d); }'
Fresh
function Cur($t) { $c = Get-ItemProperty 'HKCU:\Control Panel\Cursors'; $d = Get-ItemProperty 'HKCU:\Control Panel\Desktop'; $b = New-Object Drawing.Bitmap 1, 1; $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(300, 1000, 0, 0, $b.Size); Note "${t}: arrow '$($c.Arrow)' size $($c.CursorBaseSize); wallpaper '$($d.WallPaper)'; colour at 300,1000 $($b.GetPixel(0,0).Name); kept: $((Get-Content "$DF\wallpaper-before.txt" -ErrorAction SilentlyContinue) -join ' ; ')" }
function Take($name) { DocktPage 12; Start-Sleep 2; $e = @(Parts 'DocktEdit') | Where-Object { $_.Name -like $name } | Select-Object -First 1; if ($e) { Press $e.X $e.Y 5000 } else { Note "no $name" }; Say '{ESC}' 700 }
function Back1 { DocktPage 12; Start-Sleep 2; $e = @(Parts 'DocktEdit') | Where-Object { $_.Name -eq 'Restore my wallpaper' } | Select-Object -First 1; if ($e) { Press $e.X $e.Y 5000 } else { Note 'no button to go back' }; Say '{ESC}' 700 }
$own = "$env:USERPROFILE\Downloads\my own.png"; $b = New-Object Drawing.Bitmap 1920, 1080; $g = [Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(200, 30, 60)); $b.Save($own)
[void][Wp]::SystemParametersInfoW(20, 0, $own, 3); Start-Sleep 3; Cur 'my own'
Take 'Aero*Light'; Cur 'Aero light on'; Back1; Cur 'back once'; Take 'Mac*Dark'; Cur 'Mac dark on'; Take 'Aero*Dark'; Cur 'Aero dark on'; Back1; Cur 'back twice'
[void][Wp]::SystemParametersInfoW(20, 0, $own, 3); Start-Sleep 3; Remove-Item $own; Cur 'its file deleted'; Take 'Aero*Light'; Cur 'Aero light on'; Back1; Cur 'back without the file'; Shot 'own-deleted'
[void][Wp]::SystemParametersInfoW(20, 0, '', 3); Start-Sleep 3; Cur 'plain colour'; Take 'Aero*Light'; Cur 'Aero light on'; Back1; Cur 'back to the colour'; Shot 'plain'
DocktPage 9; Start-Sleep 1; $e = @(Parts 'DocktEdit') | Where-Object { $_.Name -eq 'Slim black' } | Select-Object -First 1; Press $e.X $e.Y 3000; Cur 'Slim black'; Small 'cursors' 460 240 1000 640 1; $e = @(Parts 'DocktEdit') | Where-Object { $_.Name -eq 'Larger' } | Select-Object -First 1; Note "larger: $($e.Name)"; if ($e) { Press $e.X $e.Y 3000; Cur 'larger' }
$e = @(Parts 'DocktEdit') | Where-Object { $_.Name -eq 'Quit' } | Select-Object -First 1; Press $e.X $e.Y 6000; Cur 'after Quit'; DocktOn; Cur 'Dockt again'; DocktOff; Start-Sleep 3; Cur 'killed'
Crashes; Which; exit 0
