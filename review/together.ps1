. "$PSScriptRoot\common.ps1"
Section 'install, one after the other, as a person with nothing of the kit would'
$known = [ordered]@{ Dockt = 'test'; Kept = 'latest'; Snipt = 'latest'; Typt = 'latest' }
foreach ($n in $known.Keys) { Install $n $known[$n]; Start-Sleep 8; Shot "installed-$n"; Note "in front: $(Front)" }
Start-Sleep 15
Section 'what Windows knows of them'
Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* | Where-Object Publisher -eq 'Bashar' | ForEach-Object { Note "$($_.DisplayName) | $($_.DisplayVersion) | $($_.DisplayIcon) | $($_.URLInfoAbout) | $($_.EstimatedSize)" }
Get-ScheduledTask | Where-Object TaskName -match '^(Dockt|Kept|Snipt|Typt) ' | ForEach-Object { Note "task $($_.TaskName) $($_.State)" }
$run = Get-Item HKCU:\Software\Microsoft\Windows\CurrentVersion\Run; $run.Property | ForEach-Object { Note "run $_ = $($run.GetValue($_))" }
Get-ChildItem "$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$env:APPDATA\Microsoft\Windows\Start Menu\Programs" -Filter *.lnk -Recurse | Where-Object Name -match 'Dockt|Kept|Snipt|Typt' | ForEach-Object { Note "shortcut $($_.FullName)" }
Get-ChildItem "$env:LOCALAPPDATA\Kashkool Kit" -ErrorAction SilentlyContinue | ForEach-Object { Note "kit file $($_.Name): $((Get-Content $_.FullName) -join ' ; ')" }
[W]::All() | ForEach-Object { Note "window $_" }
foreach ($n in 'Dockt', 'Kept', 'snipt', 'Typt') { $p = Get-Process $n -ErrorAction SilentlyContinue; Note "$n running: $($p.Count), $([int](($p | Measure-Object WorkingSet64 -Sum).Sum / 1MB)) MB" }
Shot 'desktop'

Section 'who holds which keys (a free one can be taken by this script)'
$keys = [ordered]@{ 'PrtSc' = 0, 0x2C; 'Ctrl+PrtSc' = 2, 0x2C; 'Shift+PrtSc' = 4, 0x2C; 'Shift+Space' = 4, 0x20; 'Ctrl+Alt+Space' = 3, 0x20; 'Ctrl+Alt+D' = 3, 0x44; 'Ctrl+Alt+K' = 3, 0x4B; 'Win+V' = 8, 0x56; 'Win+S' = 8, 0x53; 'Win+E' = 8, 0x45 }
foreach ($k in $keys.Keys) { $free = [W]::RegisterHotKey($Z, 77, $keys[$k][0], $keys[$k][1]); if ($free) { [void][W]::UnregisterHotKey($Z, 77) }; Note "$k $(if ($free) { 'free' } else { 'taken' })" }
Say '{ESC}'; Say '{ESC}'
$combos = [ordered]@{ 'shift-space' = @(0x10), 0x20; 'win-e' = @(0x5B), 0x45; 'win-v' = @(0x5B), 0x56; 'win-s' = @(0x5B), 0x53; 'win' = @(), 0x5B; 'ctrl-prtsc' = @(0x11), 0x2C; 'prtsc' = @(), 0x2C; 'win-shift-s' = @(0x5B, 0x10), 0x53; 'win-d' = @(0x5B), 0x44 }
foreach ($k in $combos.Keys) { With $combos[$k][0] $combos[$k][1] 2500; Note "$k -> in front: $(Front)"; Shot "key-$k"; if ($k -eq 'win-d') { With 0x5B 0x44 1500 } else { Say '{ESC}' 500; Say '{ESC}' 900 }; Note "after Escape: $(Front)" }
Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 2

Section 'settings of each, English'
function Pages($tag) {
  foreach ($n in 1..18) { $e = [W]::FindWindow('DocktEdit', $NUL); [void][W]::PostMessage($e, 0x803C, [IntPtr]$n, $Z); Start-Sleep -Milliseconds 1800; Shot "$tag-dockt-$n" }; Say '{ESC}'; Say '{ESC}' 1200
  Start-Process "$env:ProgramFiles\Kept\Kept.exe" "`"$env:USERPROFILE`""; Start-Sleep 4; Shot "$tag-kept"; With 0x11 0xBC 2000; Shot "$tag-kept-settings"
  $w = [Windows.Automation.AutomationElement]::FromHandle([W]::GetForegroundWindow())
  $names = $w.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name } | Where-Object { $_ }; Note "$tag kept names: $(($names | Select-Object -First 120) -join ' | ')"
  foreach ($page in 'Files', 'Windows', 'Tools', 'About', 'الملفات', 'الأدوات', 'حول') { $i = $w.FindAll('Descendants', (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty), $page)) | Select-Object -Last 1; if ($i) { $b = $i.Current.BoundingRectangle; Press ($b.X + $b.Width / 2) ($b.Y + $b.Height / 2) 1200; Shot "$tag-kept-$page" } }
  Say '{ESC}'; With 0x12 0x73 1000
  Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 5; Shot "$tag-typt-settings"; With 0x12 0x23 100; foreach ($k in 1..14) { Say '{DOWN}' 60 }; Start-Sleep 1; Shot "$tag-typt-settings-2"; foreach ($k in 1..14) { Say '{DOWN}' 60 }; Start-Sleep 1; Shot "$tag-typt-settings-3"; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
  With 0x11 0x2C 2000; Shot "$tag-snipt"; Say '{ESC}' 900
}
Pages 'en'

Section 'Typt and Snipt, when Snipt is installed but not running and Typt never met it'
function Ask($what, $n) { With 0x10 0x20 1800; Say $what 2500; Shot $n; Say '{ESC}'; Say '{ESC}' }
Ask 'screenshot' 'typt-snipt-running'; Ask 'kept' 'typt-kept'; Ask 'windows' 'typt-windows'
& "$env:ProgramFiles\Snipt\snipt.exe" quit; Start-Sleep 3; Get-Process Typt | Stop-Process -Force; Start-Sleep 2
$ini = "$env:LOCALAPPDATA\Typt\settings.ini"; Note "Typt's note of Snipt: $(Select-String snipt $ini)"; $had = Get-Content $ini; $had | Where-Object { $_ -notmatch '^snipt=' } | Set-Content $ini -Encoding unicode
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'hidden'; Start-Sleep 12; Note "snipt running: $([bool](Get-Process snipt -ErrorAction SilentlyContinue))"; Ask 'screenshot' 'typt-snipt-not-running'
Start-Process "$env:ProgramFiles\Snipt\snipt.exe" 'tray'; Start-Sleep 4; Ask 'screenshot' 'typt-snipt-again'

Section 'the end'
foreach ($n in 'Dockt', 'Kept', 'snipt', 'Typt') { $p = Get-Process $n -ErrorAction SilentlyContinue; Note "$n running: $($p.Count), $([int](($p | Measure-Object WorkingSet64 -Sum).Sum / 1MB)) MB" }
Get-ChildItem "$env:LOCALAPPDATA\Dockt\crash.txt", "$env:LOCALAPPDATA\Kept\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $($_.FullName): $(Get-Content $_ -Raw)" }
exit 0
