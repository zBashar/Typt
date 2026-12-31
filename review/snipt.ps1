# Snipt's settings, styles and Recent as a screen reader finds them, reached by keyboard and by Invoke.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Install 'Snipt' 'latest'; Start-Sleep 12; Say '{ESC}'; if ($g -ne 'en') { Speak $g }
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes -ErrorAction SilentlyContinue
Note "Snipt $((Get-Item "$env:ProgramFiles\Snipt\snipt.exe").VersionInfo.ProductVersion)"
$any = [Windows.Automation.Condition]::TrueCondition
function Now { try { $e = [Windows.Automation.AutomationElement]::FocusedElement.Current; "$($e.ControlType.ProgrammaticName -replace 'ControlType.')/$($e.Name)" } catch { 'none' } }
function Parts { @([Windows.Automation.AutomationElement]::FromHandle([W]::GetForegroundWindow()).FindAll('Descendants', $any)) }
function State($e) { $p = $null; if ($e.TryGetCurrentPattern([Windows.Automation.TogglePattern]::Pattern, [ref]$p)) { "=$($p.Current.ToggleState)" } elseif ($e.TryGetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern, [ref]$p)) { "=$($p.Current.IsSelected)" } elseif ($e.TryGetCurrentPattern([Windows.Automation.RangeValuePattern]::Pattern, [ref]$p)) { "=$($p.Current.Value)" } }
function Tellall($t) { $a = Parts; Note "${t} [$(Front)]: $($a.Count) parts, $(@($a | Where-Object { -not $_.Current.Name }).Count) without a name"; $l = @($a | ForEach-Object { "$($_.Current.ControlType.ProgrammaticName -replace 'ControlType.')/$($_.Current.Name)$(State $_)" }); for ($i = 0; $i -lt $l.Count; $i += 14) { Note "  $($l[$i..([math]::Min($i + 13, $l.Count - 1))] -join ' | ')" } }
function Go($match) { $e = Parts | Where-Object { $_.Current.Name -match $match } | Select-Object -First 1; if (-not $e) { Note "nothing named $match"; return }; $p = $null; if ($e.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern, [ref]$p)) { $p.Invoke() } elseif ($e.TryGetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern, [ref]$p)) { $p.Select() } elseif ($e.TryGetCurrentPattern([Windows.Automation.TogglePattern]::Pattern, [ref]$p)) { $p.Toggle() } else { Note "$match cannot be pressed" }; Start-Sleep 2 }
function Walk($t, $n, $key = '{TAB}') { $all = foreach ($i in 1..$n) { Say $key 130; Now }; Note "${t}: $($all -join ' > ')" }
Section 'menu'; With 0x11 0x2C 2000; Tellall 'menu'; Walk 'Tab' 14
Section 'settings'; Go 'Settings|الإعدادات'; Tellall 'settings'; Walk 'Tab' 40; Walk 'back' 6 '+{TAB}'
Section 'styles'; Go 'Style|Look|النمط|الشكل|المظهر|الأنماط'; Tellall 'styles'; Walk 'Tab' 30; Say '{ESC}' 900; Note "Escape: $(Front)"; Say '{ESC}'; Say '{ESC}'
Section 'recent'; With 0x11 0x2C 2000; Go 'Recent|آخر اللقطات'; Tellall 'recent empty'; Say '{ESC}'; Say '{ESC}'
foreach ($i in 1..2) { With 0x11 0x2C 2000; Go 'Full screen|الشاشة كاملة'; Start-Sleep 3; Say '{ESC}'; Say '{ESC}' }
With 0x11 0x2C 2000; Go 'Recent|آخر اللقطات'; Tellall 'recent with two'; Walk 'Tab' 10; Walk 'arrows' 4 '{RIGHT}'; $n = @(Get-ChildItem "$env:USERPROFILE\Pictures\Snipt" -ErrorAction SilentlyContinue).Count; foreach ($i in 1..8) { if ((Now) -match 'Clear|مسح') { break }; Say '{TAB}' 200 }; Note "on $(Now)"; Say '{ENTER}' 1500; Tellall 'after Enter on Clear'; Note "files $n -> $(@(Get-ChildItem "$env:USERPROFILE\Pictures\Snipt" -ErrorAction SilentlyContinue).Count)"; Say '{ESC}'; Note "Escape: $(Front)"; Say '{ESC}'
exit 0
