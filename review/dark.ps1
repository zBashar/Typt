# Dark Windows, and everything by the keyboard alone.
. "$PSScriptRoot\common.ps1"; Fresh
Set-ItemProperty $look AppsUseLightTheme 0 -Type DWord; Set-ItemProperty $look SystemUsesLightTheme 0 -Type DWord; $r0 = [IntPtr]::Zero; [void][W]::SendMessageTimeout([IntPtr]0xffff, 0x1A, $Z, 'ImmersiveColorSet', 2, 2000, [ref]$r0); Start-Sleep 5
$d = "$env:USERPROFILE\Dune"; mkdir "$d\Logo" -Force | Out-Null; 'x' | Out-File "$d\Dune menu.txt"
foreach ($n in 0, 2, 3, 5, 6, 10, 11, 13, 16) { DocktPage $n; Shot "dockt-$n" }
Section 'Dockt settings by keyboard'
Press 960 250 700; Note "front $(Front)"; foreach ($k in 1..3) { Say '{TAB}' 400; Shot "dockt-tab$k" }; Say '{DOWN}' 400; Shot 'dockt-down'; Say '{ESC}' 900; Note "settings shown after Escape: $([W]::IsWindowVisible([W]::FindWindow('DocktEdit', $NUL)))"; Say '{ESC}' 900; Note "after a second: $([W]::IsWindowVisible([W]::FindWindow('DocktEdit', $NUL)))"
[void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x10, $Z, $Z); Start-Sleep 1
Section 'the search, typed at once'
foreach ($i in 1..5) { With @() 0x5B 150; foreach ($c in 0x4B, 0x45, 0x50, 0x54) { [W]::keybd_event($c, 0, 0, 0); [W]::keybd_event($c, 0, 2, 0); Start-Sleep -Milliseconds 40 }; Start-Sleep 1; Shot "typed$i"; Say '{ESC}'; Say '{ESC}' }
Point 960 12; Start-Sleep 2; Shot 'notch'; Point 300 500; Start-Sleep 1; Right 300 600 1500; Shot 'desktop-menu'; Say '{ESC}'; Right 994 1039 1500; Shot 'dock-menu'; Say '{ESC}'; Right 300 1030 1300; Shot 'beside-dock'; Say '{ESC}'
Section 'Kept'
Folder $d; Shot 'kept'; foreach ($k in 1..6) { Say '{TAB}' 350; Shot "kept-tab$k" }; Say '{ESC}'; With 0x11 0xBC 1300; Shot 'kept-settings'; foreach ($k in 1..3) { Say '{TAB}' 350 }; Shot 'kept-settings-tab'; Say '{ESC}' 900; Shot 'kept-settings-esc'
$w = [Windows.Automation.AutomationElement]::FromHandle([W]::GetForegroundWindow()); With 0x12 0x73 900
Section 'Typt'
With 0x10 0x20 1500; Say 'dune' 2500; Shot 'typt'; foreach ($k in 1..2) { Say '{TAB}' 400; Shot "typt-tab$k" }; Say '{ESC}'; Say '{ESC}'; Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 4; Shot 'typt-settings'; Say '{ESC}'; Say '{ESC}'
Section 'Alt+Tab'
Folder $d; Start-Process notepad; Start-Sleep 3; [W]::keybd_event(0x12, 0, 0, 0); With @() 9 700; Shot 'alt-tab'; [W]::keybd_event(0x12, 0, 2, 0); Start-Sleep 1; Note "after Alt+Tab $(Front)"
exit 0
