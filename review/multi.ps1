# Four docks at once: one on each side and two below, their menus, hovering, a maximized window between them, dragging from one to another, all four on one side.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$apps = @("app=$env:SystemRoot\System32\notepad.exe`tNotepad", "app=$env:SystemRoot\System32\calc.exe`tCalculator with a long name", "app=cmd:lock`tLock", "folder=$([Environment]::GetFolderPath('MyDocuments'))")
function Own($n, $lines) { [IO.File]::WriteAllLines("$DF\dock-$n.txt", [string[]](@('on=1') + $lines + $apps)) }
function Docks { @([W]::All() | Where-Object { $_ -match 'DocktDock' }) }
function Drag($x, $y, $a, $b) { Point $x $y; [W]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 120; foreach ($k in 1..20) { Point ([int]($x + ($a - $x) * $k / 20)) ([int]($y + ($b - $y) * $k / 20)) }; Start-Sleep 1; Shot "$g-drag-held"; [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 2 }
DocktOff; Own 2 'side=0', 'room=1', 'size=46'; Own 3 'side=1', 'room=1', 'size=60'; Own 4 'side=2', 'size=36', 'along=0.12'
DocktOn; Shot "$g-four"; Docks | ForEach-Object { Note $_ }
$i = 0; foreach ($d in Docks) { if ($d -match "' (-?\d+),(-?\d+) (\d+)x(\d+)") { $l, $t, $w, $h = [int]$Matches[1], [int]$Matches[2], [int]$Matches[3], [int]$Matches[4]; $i++; $x = [math]::Min(1900, [math]::Max(20, $l + [int]($w / 2))); $y = [math]::Min(1060, $t + [int]($h / 2)); Point $x $y; Start-Sleep 1; Shot "$g-hover-$i"; Right $x $y 1200; Shot "$g-menu-$i"; Say '{ESC}'; Say '{ESC}' } }
Start-Process notepad -WindowStyle Maximized; Start-Sleep 3; $r = Rect ([W]::GetForegroundWindow()); Note "maximized: $($r.l),$($r.t) to $($r.r),$($r.b) $(Front)"; Shot "$g-maximized"
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
$parts = @(Parts 'DocktDock') | Where-Object Name; Note "names: $(($parts | ForEach-Object { "$($_.Name) $($_.X),$($_.Y)" }) -join ' | ')"
Drag 45 480 960 1040; Shot "$g-dragged"; Get-ChildItem "$DF\dock-*.txt" | ForEach-Object { Note "$($_.Name): $((Get-Content $_) -join ' ; ')" }
DocktOff; Own 2 'side=2', 'size=46', 'along=0.15'; Own 3 'side=2', 'size=60', 'along=0.85'; Own 4 'side=2', 'size=36'; DocktOn; Shot "$g-below"; Docks | ForEach-Object { Note $_ }
DocktOff; Own 2 'side=0', 'hide=1'; Own 3 'side=1', 'hide=1', 'bare=1'; Own 4 'side=2', 'hide=1', 'along=0.12'; DocktOn; Point 960 500; Start-Sleep 2; Shot "$g-hidden"; Point 0 540; Start-Sleep 2; Shot "$g-left-out"; Point 1919 540; Start-Sleep 2; Shot "$g-right-out"; Point 230 1079; Start-Sleep 2; Shot "$g-low-out"
Crashes; Which; exit 0
