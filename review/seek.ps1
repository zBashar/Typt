# Dockt's own search as a careful person uses it: words, slips, sums, both alphabets, the arrows, right click.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$docs = "$env:USERPROFILE\Documents"; Set-Content "$docs\DUNE menu.txt" 'x'; Set-Content "$docs\قائمة دون.txt" 'x'; Set-Content "$docs\DUNE logo final (2).svg" '<svg/>'; Start-Sleep 3
function Open1 { With @() 0x5B 1600 }
Open1; Small "$g-open" 360 40 1200 1000 0.6; Note "front $(Front); parts: $((@(Parts 'DocktFind') | ForEach-Object { "$($_.Kind):$($_.Name)" } | Select-Object -First 30) -join ' | ')"; Say '{ESC}' 700
$n = 0; foreach ($q in 'notepad', 'notpad', 'notepda', 'calc', 'control panel', 'kept', 'DUNE', 'dune logo', 'قائمة', 'المفكرة', 'الحاسبة', 'اعدادات', 'إعدادات', 'ىخفثحشي', '12*4', '15% of 200', '100 usd to sar', 'wifi', 'bluetooth', 'dark mode', 'shutdown', 'restart', 'lock', 'sleep', 'recycle bin', 'https://example.com', 'zzzqqq', '   ', 'C:\Windows', 'uninstall') { $n++; Open1; Paste $q 1700; $p = @(Parts 'DocktFind') | Where-Object { $_.Name } | ForEach-Object Name | Select-Object -First 8; Note "[$q] $($p -join ' | ')"; Small "$g-q$('{0:d2}' -f $n)" 360 40 1200 1000 0.4; Say '{ESC}' 500; if ((Front) -match 'DocktFind') { Note "  still open after one Escape"; Say '{ESC}' 500 } }
Open1; Paste 'note' 1300; Say '{DOWN}' 250; Say '{DOWN}' 250; Small "$g-down2" 360 40 1200 1000 0.5; Say '{UP}' 250; Say '{UP}' 250; Say '{UP}' 250; Small "$g-up-past" 360 40 1200 1000 0.5; Say '{END}' 250; Say '{HOME}' 250; Say 'x' 700; Small "$g-home-x" 360 40 1200 1000 0.5; Say '^a' 200; Say '{DEL}' 800; Small "$g-emptied" 360 40 1200 1000 0.5; Say '{ESC}'
Open1; Paste 'notepad' 1500; Say '{ENTER}' 2500; Note "Enter on notepad: front $(Front)"; Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process; Start-Sleep 1
Open1; Paste 'notepad' 1500; With 0x11, 0x10 0x0D 3500; Note "Ctrl+Shift+Enter: front $(Front)"; Shot "$g-as-admin"; Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process; Say '{ESC}'
Open1; Paste 'notepad' 1500; $e = @(Parts 'DocktFind') | Where-Object { $_.Name -match '^Notepad' } | Select-Object -First 1; if ($e) { Right $e.X $e.Y 900; Shot "$g-right"; Say '{ESC}' }; Say '{ESC}'
Open1; foreach ($c in 'notepad'.ToCharArray()) { Say "$c" 0 }; Start-Sleep 1; Small "$g-typed-fast" 360 40 1200 1000 0.5; Say '{ESC}'
[W]::keybd_event(0x5B, 0, 0, 0); [W]::keybd_event(0x5B, 0, 2, 0); Start-Sleep -Milliseconds 60; Say 'paint' 1500; Small "$g-typed-at-once" 360 40 1200 1000 0.5; Note "typed right after the key: front $(Front)"; Say '{ESC}'; Say '{ESC}'
Open1; With @() 0x5B 900; Note "second press closes: front $(Front)"
Open1; Press 100 500 900; Note "a click beside it closes: front $(Front)"; Shot "$g-end"
Crashes; Which; exit 0
