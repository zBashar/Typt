param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$d = "$([Environment]::GetFolderPath('MyDocuments'))\Dune"; mkdir $d -Force | Out-Null; 'x' | Out-File "$d\Dune menu with a very long name that goes on and on until nobody can read the end of it.txt"; 'x' | Out-File "$d\قائمة ديون.txt"
foreach ($c in 'Dune Coffee', "two`r`nlines of text", ('long ' * 200), 'https://example.com/dune', '#C99664') { Set-Clipboard $c; Start-Sleep -Milliseconds 700 }
Section 'the bar'
foreach ($q in @('empty', ''), @('nothing', 'qzxqzx'), @('sum', '12.5*(3+4)'), @('zero', '5/0'), @('money', '250 usd to sar'), @('long', ('supercalifragilistic ' * 12)), @('dune', 'dune'), @('arabic', 'ديون'), @('url', 'example.com'), @('spaces', '     '), @('html', '<b>x</b><img src=x>')) { With 0x10 0x20 1500; if ($q[1]) { Paste $q[1] 3000 }; Shot "$g-bar-$($q[0])"; Say '{ESC}'; Say '{ESC}'; Note "after Escape $($q[0]): $(Front)" }
With 0x10 0x20 1500; Say 'dune' 2500; With 0x11 0x4B 1300; Shot "$g-actions"; Say '{ESC}' 900; Shot "$g-actions-closed"; Say '{ESC}'; Say '{ESC}'
Section 'the clipboard'
With 0x5B 0x56 1800; Shot "$g-clip"; Paste 'qzxqzx' 1500; Shot "$g-clip-none"; Say '{ESC}'; Say '{ESC}'
Section 'settings'
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 4; Shot "$g-set-0"; foreach ($n in 1..32) { Say '{DOWN}' 90; if ($n % 7 -eq 0) { Start-Sleep -Milliseconds 700; Shot "$g-set-$n" } }; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Section 'Snipt'
With 0x5B, 0x10 0x53 1800; Shot "$g-snipt-region"; Say '{ESC}' 900; With 0x11 0x2C 1800; Shot "$g-snipt-ctrl"; Say '{ESC}' 900
Seen; exit 0
