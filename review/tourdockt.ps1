param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
Section "settings $g"
foreach ($n in 0..17) { DocktPage $n; Shot "$g-set$n-a"; Wheel 960 700 -40; Shot "$g-set$n-b" }; Say '{ESC}'; Say '{ESC}' 1200
Section 'the search'
$long = 'supercalifragilistic ' * 12
foreach ($q in @('empty', ''), @('nothing', 'qzxqzx'), @('sum', '12.5*(3+4)/0'), @('money', '250 usd to sar'), @('long', $long), @('arabic', 'المستندات'), @('settings', 'bluetooth'), @('kept', 'kept'), @('docs', 'documents'), @('down', 'downl'), @('pics', 'الصور'), @('desk', 'سطح'), @('city', 'time in singapore'), @('mixed', 'dune cup')) { With @() 0x5B 1500; if ($q[1]) { Paste $q[1] 2500 }; Shot "$g-find-$($q[0])"; Say '{ESC}'; Say '{ESC}' }
Section 'the notch'
Point 960 12; Start-Sleep 2; Shot "$g-notch-hover"; Press 960 12 1800; Shot "$g-notch-open"; Say '{ESC}'; Point 300 500; Start-Sleep 1
Right 960 12 1500; Shot "$g-notch-menu"; Say '{ESC}'; Point 300 500; Start-Sleep 1
Section 'the dock'
Point 994 1039; Start-Sleep 2; Shot "$g-dock-hover"; Right 700 1070 1300; Shot "$g-dock-empty-menu"; Say '{ESC}'; Right 994 1039 1500; Shot "$g-dock-menu"; Say '{ESC}'; Right 300 600 1500; Shot "$g-desktop-menu"; Say '{ESC}'
With 0x5B 0x41 1800; Shot "$g-win-a"; Say '{ESC}'; With 0x5B 0x4E 1800; Shot "$g-win-n"; Say '{ESC}'; With @() 0xAF 900; Shot "$g-volume"
Seen; Get-ChildItem "$env:LOCALAPPDATA\Dockt\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $(Get-Content $_ -Raw)" }; Which
exit 0
