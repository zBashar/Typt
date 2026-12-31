# Kept's corrected version: a window that is open while tools arrive, its settings as a screen reader hears them, the shared language.
. "$PSScriptRoot\common.ps1"
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
$file = "$env:LOCALAPPDATA\Kashkool Kit\language.txt"
function Names($tag) {
  $root = [Windows.Automation.AutomationElement]::FromHandle([W]::GetForegroundWindow())
  $script:all = @($root.FindAll([Windows.Automation.TreeScope]::Descendants, [Windows.Automation.Condition]::TrueCondition))
  Note "$tag ($($all.Count) parts): $((($all | ForEach-Object { "$($_.Current.ControlType.ProgrammaticName -replace 'ControlType.')=$($_.Current.Name)" }) | Select-Object -First 70) -join ' | ')"
}
function Hit($name) {
  $e = $all | Where-Object { $_.Current.Name -eq $name } | Select-Object -First 1
  if (-not $e) { Note "not there: $name"; return }
  foreach ($p in $e.GetSupportedPatterns()) {
    if ($p.ProgrammaticName -match 'Invoke') { $e.GetCurrentPattern($p).Invoke(); Start-Sleep 2; Note "pressed: $name"; return }
    if ($p.ProgrammaticName -match 'SelectionItem') { $e.GetCurrentPattern($p).Select(); Start-Sleep 2; Note "chosen: $name"; return }
    if ($p.ProgrammaticName -match 'Toggle') { $e.GetCurrentPattern($p).Toggle(); Start-Sleep 2; Note "switched: $name"; return }
  }
  Note "cannot be pressed: $name"
}
Section 'K2: the tools arrive while a window is open'
Install 'Kept' 'latest'; Start-Sleep 3
Note "Kept is $((Get-Item "$env:ProgramFiles\Kept\Kept.exe").VersionInfo.ProductVersion)"
Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 1
Folder $env:USERPROFILE; $kept = [W]::GetForegroundWindow(); Shot 'k2-before'; Names 'before'
Install 'Snipt' 'latest'; Install 'Typt' 'latest'; Start-Sleep 12; Say '{ESC}'; Say '{ESC}'
Start-Process notepad; Start-Sleep 2; [void][W]::SetForegroundWindow($kept); Start-Sleep 2; Note "in front: $(Front)"; Shot 'k2-after'; Names 'after'
Section 'K1, K3, K4, K5, A1: the settings'
With 0x11 0xBC 1500; Names 'settings'; foreach ($n in 0..4) { KeptPage $n; Shot "k-page-$n"; Names "page $n" }
Section 'A3: another app chooses Arabic, then Kept chooses English'
[void](New-Item (Split-Path $file) -ItemType Directory -Force)
$n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); [IO.File]::WriteAllText($file, "language=ar`r`nstamp=$n`r`nby=Dockt`r`n"); Start-Sleep 4; Shot 'a3-arabic-open'; Names 'arabic'
With 0x12 0x73 700; Folder $env:USERPROFILE; Shot 'a3-arabic-window'; With 0x11 0xBC 1500; Shot 'a3-arabic-settings'; Names 'arabic settings'
Hit 'English'; Names 'after English'; Hit 'English'; Note "file: $((Get-Content $file) -join ' / ')"; Shot 'a3-english-again'
exit 0
