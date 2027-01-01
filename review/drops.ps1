# Files carried onto the dock: onto an app, onto the bin, onto a folder, between two icons; out of Kept and from the desktop.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$d = "$env:USERPROFILE\Documents\DUNE carry"; mkdir $d -Force | Out-Null; foreach ($n in 'a menu.txt', 'b bin.txt', 'c folder.txt', 'd between.txt', 'e start.txt') { "text of $n" | Set-Content "$d\$n" }
Start-Process notepad; Start-Sleep 2; Say '%{F4}'
function Icon($name) { @(Parts 'DocktDock') | Where-Object { $_.Name -like "$name*" } | Select-Object -First 1 }
function Dock { Note "dock: $((@(Parts 'DocktDock') | Where-Object Name | ForEach-Object { "$($_.Name) $($_.X)" }) -join ' | ')" }
function Files { Note "left in the folder: $((Get-ChildItem $d | ForEach-Object Name) -join ', '); Downloads: $((Get-ChildItem "$env:USERPROFILE\Downloads" | ForEach-Object Name) -join ', '); bin: $(@((New-Object -ComObject Shell.Application).NameSpace(10).Items()).Count)" }
Folder $d; $r = Rect ([W]::GetForegroundWindow()); Shot "$g-open"; Dock
function Row($name) { @(Parts 'KeptWindow') | Where-Object { $_.Name -like "$name*" } | Select-Object -First 1 }
function Carry($row, $x, $y, $shot) { $p = Row $row; if (-not $p) { Note "no row $row"; return }; Point ($p.X - [int]($p.W / 2) + 60) $p.Y; $a = $p.X - [int]($p.W / 2) + 60; [W]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 150; foreach ($k in 1..25) { Point ([int]($a + ($x - $a) * $k / 25)) ([int]($p.Y + ($y - $p.Y) * $k / 25)) }; Start-Sleep 1; Shot "$g-$shot"; [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 3; Shot "$g-$shot-after"; Note "${shot}: front $(Front)"; Files }
$t = Icon 'Recycle Bin'; if (-not $t) { $t = Icon 'سلة' }; Carry 'b bin' $t.X $t.Y 'bin'
$t = Icon 'Downloads'; if (-not $t) { $t = Icon 'التنزيلات' }; Carry 'c folder' $t.X $t.Y 'folder'
Folder $d; $t = Icon 'Microsoft Edge'; Carry 'a menu' $t.X $t.Y 'app'; Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
Folder $d; $e = Icon 'Microsoft Edge'; $k = Icon 'Terminal'; Carry 'd between' ([int](($e.X + $k.X) / 2)) $e.Y 'between'; Dock
Folder $d; $s = Icon $(if ($g -eq 'ar') { 'القائمة' } else { 'Menu' }); if ($s) { Carry 'e start' $s.X $s.Y 'start' }; Dock
Folder $d; Carry 'a menu' 960 12 'notch'; Say '{ESC}'; Crashes; exit 0
