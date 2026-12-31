# The desktop's own menu with and without Dockt; names for screen readers; Tab in the settings.
. "$PSScriptRoot\common.ps1"; Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
function Menu($t) { (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 1; foreach ($i in 1..3) { Right (300 + 60 * $i) 600 2500; $m = [W]::All() | Where-Object { $_ -match '#32768|Popup|Menu|DropDown|Xaml' }; Note "$t, try ${i}: $(if ($m) { $m -join ' ; ' } else { 'NO MENU' })"; if ($i -eq 1) { Shot "$t" }; Say '{ESC}' 600 } }
Menu 'without'; Fresh; Menu 'with'; Get-Process Dockt | Stop-Process -Force; Start-Sleep 4; Menu 'gone'; Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9; Menu 'again'
Section 'names'
function Names($c, $t) { $h = [W]::FindWindow($c, $NUL); $w = [Windows.Automation.AutomationElement]::FromHandle($h); $a = $w.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition); Note "${t}: $($a.Count) parts: $((@($a | ForEach-Object { $_.Current.Name } | Where-Object { $_ }) | Select-Object -First 25) -join ' | ')" }
DocktPage 6; Names 'DocktEdit' 'settings'; Say '{ESC}'; Names 'DocktDock' 'dock'; Names 'Dockt' 'notch'; With @() 0x5B 1500; Names 'DocktFind' 'search'; Say '{ESC}'
Which
exit 0
