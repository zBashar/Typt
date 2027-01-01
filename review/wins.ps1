# The Windows key with everything people use it for, while Dockt stands in for the taskbar; and Alt+Tab with many windows.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
function Wins { @([W]::All() | Where-Object { $_ -notmatch '^(Dockt) .*(DocktDesk|DocktWalls|DocktGlide|DocktHandle|DocktLive)' }) }
function Try1($n, $held, $k, $wait = 1500) { $a = Wins; With $held $k $wait; $b = Wins; $new = @($b | Where-Object { $a -notcontains $_ }) | Select-Object -First 4; Note "${n}: front $(Front); new: $($new -join ' ; ')"; Small "$g-$n" 0 0 1920 1080 0.4; Say '{ESC}' 500; Say '{ESC}' 400 }
foreach ($i in 1..3) { Start-Process notepad; Start-Sleep -Milliseconds 700 }; Start-Process charmap; Start-Sleep 1; Folder $env:USERPROFILE
foreach ($i in 1..4) { Try1 "win-$i" @(0x5B) (0x30 + $i) }; Try1 'win-shift-2' @(0x5B, 0x10) 0x32 2500
foreach ($p in @('T', 0x54), @('B', 0x42), @('A', 0x41), @('N', 0x4E), @('X', 0x58), @('R', 0x52), @('I', 0x49), @('S', 0x53), @('Q', 0x51), @('P', 0x50), @('K', 0x4B), @('V', 0x56), @('Z', 0x5A), @('C', 0x43), @('W', 0x57), @('H', 0x48), @('tab', 0x09), @('dot', 0xBE), @('space', 0x20), @('pause', 0x13), @('home', 0x24)) { Try1 "win-$($p[0])" @(0x5B) $p[1] }
Get-Process SystemSettings, notepad, charmap -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
foreach ($i in 1..9) { Start-Process notepad; Start-Sleep -Milliseconds 400 }; Start-Process charmap; Start-Sleep 1
[W]::keybd_event(0x12, 0, 0, 0); foreach ($k in 1..3) { [W]::keybd_event(9, 0, 0, 0); [W]::keybd_event(9, 0, 2, 0); Start-Sleep -Milliseconds 300 }; Start-Sleep 1; Shot "$g-alttab"; Say '{RIGHT}' 400; Say '{DOWN}' 400; Shot "$g-alttab-arrows"; [W]::keybd_event(0x2E, 0, 0, 0); [W]::keybd_event(0x2E, 0, 2, 0); Start-Sleep 1; Shot "$g-alttab-delete"; [W]::keybd_event(0x12, 0, 2, 0); Start-Sleep 1; Note "after Alt+Tab: $(Front), notepads left: $(@(Get-Process notepad).Count)"
With @(0x12) 0x1B 800; Note "Alt+Esc: $(Front)"; With @(0x12) 0x20 900; Shot "$g-alt-space"; Say '{ESC}'; With @(0x11, 0x12) 0x09 1300; Shot "$g-ctrl-alt-tab"; Say '{ESC}'
Crashes; exit 0
