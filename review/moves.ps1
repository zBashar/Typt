# Several files moved at once, again and again: by drag onto a folder of the dock, and by cut and paste. Is a question asked that should not be?
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$d = "$env:USERPROFILE\Documents\DUNE carry"; $down = "$env:USERPROFILE\Downloads"
function Ask($t) { $w = @([W]::All() | Where-Object { $_ -match 'KeptWork|32770' }); Note "${t}: left $(@(Get-ChildItem $d -ErrorAction SilentlyContinue).Count), arrived $(@(Get-ChildItem $down -File).Count); windows: $($w -join ' ; ')"; if ($w) { Shot "$g-$($t -replace '\W', '_')"; Say '{ESC}' 600; Say '{ESC}' 600 } }
function New4($n) { Remove-Item "$d", "$down\*" -Recurse -Force -ErrorAction SilentlyContinue; mkdir $d -Force | Out-Null; foreach ($i in 1..$n) { "text $i" | Set-Content "$d\file $i.txt" } }
$t = @(Parts 'DocktDock') | Where-Object { $_.Name -match '^(Downloads|التنزيلات)' } | Select-Object -First 1
foreach ($k in 1..8) { New4 $(if ($k -lt 5) { 4 } else { 30 }); Get-Process Kept -ErrorAction SilentlyContinue | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep -Milliseconds 800; Folder $d; Say '^a' 500
  $p = @(Parts 'KeptWindow') | Where-Object { $_.Name -like 'file 2*' } | Select-Object -First 1; $a = $p.X; Point $a $p.Y; [W]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 150; foreach ($s in 1..20) { Point ([int]($a + ($t.X - $a) * $s / 20)) ([int]($p.Y + ($t.Y - $p.Y) * $s / 20)) }; Start-Sleep -Milliseconds $(if ($k % 2) { 900 } else { 100 }); [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 3; Ask "drag $k" }
foreach ($k in 1..5) { New4 12; Folder $d; Say '^a' 400; Say '^x' 400; Folder $down; Say '^v' 2500; Ask "paste $k" }
Crashes; exit 0
