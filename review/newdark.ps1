# The new parts of Dockt in dark and light, in the styles: the menu of the Windows key, search with and without results, Alt+Tab, the open notch, a notification, the dock's menu.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$P = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
foreach ($i in 1..3) { Start-Process notepad; Start-Sleep 1 }; Start-Process mspaint; Start-Sleep 3
foreach ($look in 'Windows', 'Mac', 'Liquid Glass', 'Aero', 'Clear', 'Linux', 'Kashkool', 'Frosted') { foreach ($d in 1, 0) {
  Set-ItemProperty $P AppsUseLightTheme (1 - $d) -Type DWord; Set-ItemProperty $P SystemUsesLightTheme (1 - $d) -Type DWord
  $n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); Tell "look=$look`r`ncolour=`r`ndark=$d`r`nstamp=$n`r`nby=Kept"; $s = "$g-$($look -replace ' ', '')-$(if ($d) { 'dark' } else { 'light' })"
  With @(0x5B) 0x58 1000; Small "$s-1menu" 0 300 960 780 0.5; Say '{ESC}' 400
  With @() 0x5B 900; Paste 'note' 1300; Small "$s-2find" 600 0 720 620 0.5; Say '{ESC}' 300; Say '{ESC}' 300
  [W]::keybd_event(0x12, 0, 0, 0); [W]::keybd_event(9, 0, 0, 0); [W]::keybd_event(9, 0, 2, 0); Start-Sleep -Milliseconds 900; Small "$s-3alttab" 300 200 1320 680 0.45; Say '{ESC}' 100; [W]::keybd_event(0x12, 0, 2, 0); Start-Sleep -Milliseconds 400
  Press 960 12 1500; Small "$s-4notch" 400 0 1120 620 0.5; Say '{ESC}' 300; Point 200 500; Start-Sleep -Milliseconds 700 } }
Crashes; Which; exit 0
