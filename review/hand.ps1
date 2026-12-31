. "$PSScriptRoot\common.ps1"; InstallAll
$docs = [Environment]::GetFolderPath('MyDocuments'); mkdir "$docs\Dune\Logo" -Force | Out-Null; 'notes' | Out-File "$docs\Dune\Dune menu.txt"
Section 'the dock: File Explorer beside Kept'
Shot 'dock-before'; [W]::All() | Where-Object { $_ -match 'DocktDock' } | ForEach-Object { Note $_ }
$r = New-Object W+R; [void][W]::GetWindowRect([W]::FindWindow('DocktDock', $NUL), [ref]$r)
Press 994 1039 3000; Note "File Explorer pressed on the dock -> $(Front)"; Seen; Shot 'dock-explorer-pressed'
Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 1
Section 'Dockt search: what it offers for each of the kit'
foreach ($w in 'snipt', 'typt', 'kept', 'dockt', 'file explorer', 'dune', 'screenshot') { With @() 0x5B 1500; Say $w 2200; Shot "find-$($w -replace ' ')"; Say '{ESC}' 300; Say '{ESC}' 900 }
With @() 0x5B 1500; Say 'dune' 2200; Say '{ENTER}' 3500; Note "Enter on dune in Dockt -> $(Front)"; Shot 'find-dune-open'
Section 'Explorer asked for a folder and a file in it'
Start-Process explorer.exe "`"$docs\Dune`""; Start-Sleep 3; Note "explorer <folder> -> $(Front)"
Start-Process explorer.exe "/select,`"$docs\Dune\Dune menu.txt`""; Start-Sleep 4; Note "explorer /select -> $(Front)"; Shot 'select'
Section 'Typt opens a folder'
With 0x10 0x20 1500; Say 'dune' 3000; Shot 'typt-dune'; Say '{ENTER}' 3500; Note "Enter on dune in Typt -> $(Front)"; Shot 'typt-dune-open'; Say '{ESC}'
Section 'Snipt: a capture, its note, its folder, its history'
With @() 0x2C 1800; Move 500 400; [W]::mouse_event(2, 0, 0, 0, $Z); foreach ($k in 1..10) { Move (500 + 40 * $k) (400 + 25 * $k) }; [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 2; Shot 'snipt-note'; Seen
Start-Process "$env:ProgramFiles\Snipt\snipt.exe" 'recent'; Start-Sleep 3; Shot 'snipt-recent'; Note "recent -> $(Front)"; Seen; Say '{ESC}'
Start-Process "$env:ProgramFiles\Snipt\snipt.exe" 'folder'; Start-Sleep 4; Shot 'snipt-folder'; Note "Snipt folder -> $(Front)"
Section "Kept's buttons for the tools"
Folder $docs; Shot 'kept-bar'
Section 'Screenshots of a program with its own dark mode and Win key while Typt is open'
With 0x10 0x20 1200; With @() 0x5B 1800; Shot 'typt-then-win'; Note "Typt open, then Win -> $(Front)"; Seen; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
With @() 0x5B 1500; With 0x10 0x20 1500; Shot 'win-then-typt'; Note "Dockt search open, then Typt -> $(Front)"; Seen; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
With @() 0x5B 1500; With @() 0x2C 1800; Shot 'win-then-prtsc'; Note "Dockt search open, then PrtSc -> $(Front)"; Say '{ESC}'; Say '{ESC}'
DocktPage 1; Note "Dockt's settings open"; With 0x10 0x20 1500; Shot 'settings-then-typt'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Section 'taken off, one at a time'
foreach ($n in 'Kept', 'Snipt', 'Typt', 'Dockt') {
  $p = Start-Process "$env:ProgramFiles\$n\Uninstall.exe" '/quiet' -PassThru; [void]$p.WaitForExit(60000); Start-Sleep 5
  Note "$n removed ($($p.ExitCode)); left: folder $(Test-Path "$env:ProgramFiles\$n"), running $([bool](Get-Process $n -ErrorAction SilentlyContinue)), run values: $(((Get-Item HKCU:\Software\Microsoft\Windows\CurrentVersion\Run).Property) -join ','), tasks: $((Get-ScheduledTask | Where-Object TaskName -match "^$n ").TaskName -join ','), shortcuts: $((Get-ChildItem "$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$env:APPDATA\Microsoft\Windows\Start Menu\Programs" -Recurse -Filter "$n.lnk").FullName -join ',')"
  Shot "without-$n"
  if ($n -eq 'Kept') { Start-Process explorer.exe "`"$docs\Dune`""; Start-Sleep 3; Note "folder without Kept -> $(Front)"; With 0x5B 0x45 3000; Note "Win+E without Kept -> $(Front)"; Press 968 1039 2500; Note "dock's File Explorer without Kept -> $(Front)"; Shot 'folder-without-kept' }
  if ($n -eq 'Snipt') { With @(0x5B, 0x10) 0x53 2500; Note "Win+Shift+S without Snipt -> $(Front)"; Say '{ESC}' }
}
exit 0
