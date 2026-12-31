# Snipt's menu and Typt by the keyboard alone, and what a screen reader finds. Snipt's newest public version.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; foreach ($n in 'Snipt', 'Typt') { Install $n 'latest' }; [void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 14; Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force; Say '{ESC}'; Say '{ESC}'; if ($g -ne 'en') { Speak $g }
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes -ErrorAction SilentlyContinue
Note "Snipt $((Get-Item "$env:ProgramFiles\Snipt\snipt.exe").VersionInfo.ProductVersion), Typt $((Get-Item "$env:ProgramFiles\Typt\Typt.exe").VersionInfo.ProductVersion)"
function Now { try { $e = [Windows.Automation.AutomationElement]::FocusedElement.Current; "$($e.ControlType.ProgrammaticName -replace 'ControlType.')/$($e.Name)" } catch { 'none' } }
function Walk($t, $n, $key = '{TAB}') { $all = foreach ($i in 1..$n) { Say $key 110; Now }; $u = @($all | Select-Object -Unique); Note "${t}: $($u.Count) stops: $($u -join ' | ')" }
function Names($h, $t) { if ($h -eq $Z) { Note "${t}: no window"; return }; $a = [Windows.Automation.AutomationElement]::FromHandle($h).FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition); $e = @($a | Where-Object { -not $_.Current.Name }); Note "${t}: $($a.Count) parts, $($e.Count) without a name ($((@($e | ForEach-Object { $_.Current.ControlType.ProgrammaticName -replace 'ControlType.' }) | Group-Object | ForEach-Object { "$($_.Count) $($_.Name)" }) -join ', ')): $((@($a | ForEach-Object { "$($_.Current.ControlType.ProgrammaticName -replace 'ControlType.')/$($_.Current.Name)" }) | Select-Object -First 70) -join ' | ')" }
Section 'Snipt menu'
With 0x11 0x2C 2000; Note "front $(Front)"; [W]::All() | Where-Object { $_ -match '^snipt' } | ForEach-Object { Note "  $_" }; Names ([W]::GetForegroundWindow()) 'Snipt menu'; Walk 'Tab in the menu' 20; Walk 'arrows' 8 '{DOWN}'; Say '{ESC}' 900; Note "after Escape $(Front)"
Section 'Typt'
With 0x10 0x20 1500; Names ([W]::GetForegroundWindow()) 'Typt'; Walk 'Tab in the bar' 14; Shot "$g-bar-tab"; Say '{ESC}'; Say '{ESC}'
With 0x10 0x20 1500; Paste 'notepad' 2000; Names ([W]::GetForegroundWindow()) 'Typt with results'; Say '{DOWN}' 400; Note "down: $(Now)"; Shot "$g-down"; With 0x11 0x4B 1300; Shot "$g-actions"; Note "actions: $(Now)"; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 5; Names ([W]::GetForegroundWindow()) 'Typt settings'; Shot "$g-settings"; Say '{TAB}' 300; Shot "$g-settings-tab1"; Say '{TAB}{TAB}{TAB}' 300; Shot "$g-settings-tab4"; Walk 'Tab in the settings' 50; Shot "$g-settings-end"; Walk 'arrows in the settings' 20 '{DOWN}'; Shot "$g-settings-down"; Say '{ESC}' 900; Note "after Escape $(Front)"; Say '{ESC}'
exit 0
