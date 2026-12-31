# Odd things typed into Typt: sums, units, money, times, colours, addresses, long words, Arabic digits, wrong keyboard, quick typing.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }; Start-Sleep 3
mkdir "$env:USERPROFILE\Desktop\DUNE" -Force | Out-Null; [IO.File]::WriteAllText("$env:USERPROFILE\Desktop\DUNE\DUNE menu 2027.txt", 'x')
function Ask($q, $n, $wait = 1700) { With 0x10 0x20 1100; Set-Clipboard $q; With 0x11 0x56 $wait; Small "$g-$n" 460 160 1000 760 0.7; Note "$n [$q] front $(Front)"; Say '{ESC}' 300; Say '{ESC}' 500; if ((Front) -match 'Typt') { Say '{ESC}' 400 } }
With 0x10 0x20 1500; Small "$g-empty" 460 160 1000 760 0.7; Say '{ESC}' 600
$i = 0; foreach ($q in '1/0', '0.1+0.2', '2^64', '15% of 240', '240 + 15%', '1,250.50 * 3', '٣٠٠ + ٤٥', '(2+3', 'sqrt(2)', '10 km in miles', '72 f to c', '5 kg to lb', '100 usd to sar', '3 pm riyadh in london', '#ff7a00', 'rgb(12, 200, 90)', 'https://kashkool.example/one?two=3', 'dune menu', 'DUNE  MENU', '~', '   ', '..\..\', 'C:\Windows', 'C:\Win', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', "one`r`ntwo`r`nthree", 'المفكرة', 'اعدادات', 'ىخفثحشي', 'setings', 'notpad', 'shut down', 'timer 5', '<b>bold</b> & "quotes"', '😀', 'smile', 'lock') { $i++; Ask $q ('{0:00}' -f $i) }
foreach ($n in 1..6) { With 0x10 0x20 120 }; Start-Sleep 1; Note "six times quickly: $(Front)"; Shot "$g-six-times"; Say '{ESC}' 500
With 0x10 0x20 900; Say 'n' 20; Say 'o' 20; Say 't' 20; Say 'e' 20; Say 'p' 20; Say '{ENTER}' 3000; Note "typed and entered at once: $(Front)"; Shot "$g-quick"; Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force
With 0x10 0x20 900; Say 'dune' 1500; foreach ($k in 1..14) { Say '{DOWN}' 60 }; Small "$g-down-14" 460 160 1000 760 0.7; Say '^k' 1200; Small "$g-actions" 460 160 1000 760 0.7; Say '{ESC}' 500; Say '{ESC}' 500; Say '{ESC}' 500
# the clipboard: big, empty lines, a picture, files, a password-like text
Set-Clipboard ('x' * 300000); Start-Sleep 1; Set-Clipboard "  `r`n`r`n   indented"; Start-Sleep 1; Set-Clipboard -Path "$env:USERPROFILE\Desktop\DUNE\DUNE menu 2027.txt"; Start-Sleep 1; Set-Clipboard 'اتصل بـ DUNE الساعة 5:30 (غداً)'; Start-Sleep 1; $b = New-Object Drawing.Bitmap 1600, 90; $q = [Drawing.Graphics]::FromImage($b); $q.Clear([Drawing.Color]::Orange); [Windows.Forms.Clipboard]::SetImage($b); Start-Sleep 2
With @(0x5B) 0x56 2000; Small "$g-clips" 460 160 1000 760 0.7; Note "Win+V: $(Front)"; foreach ($k in 1..4) { Say '{DOWN}' 500; Small "$g-clip-$k" 460 160 1000 760 0.7 }; Start-Process notepad; Start-Sleep 3; With @(0x5B) 0x56 1800; Say '{DOWN}' 300; Say '{ENTER}' 1500; Shot "$g-pasted"; Note "pasted into $(Front)"
Crashes; exit 0
