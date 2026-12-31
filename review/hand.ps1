. "$PSScriptRoot\common.ps1"; InstallAll; Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
$docs = [Environment]::GetFolderPath('MyDocuments'); mkdir "$docs\Dune\Logo" -Force | Out-Null; 'notes' | Out-File "$docs\Dune\Dune menu.txt"
function Shut { Get-Process Kept -ErrorAction SilentlyContinue | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 2 }
Shot 'dock-before'
Section 'the dock'
Press 994 1039 3500; Note "File Explorer on the dock -> $(Front)"; Shot 'dock-explorer'; Shut
Press 1048 1039 3500; Note "Downloads on the dock -> $(Front)"; Shot 'dock-downloads'; Say '{ESC}'; Shut
Press 1104 1039 3500; Note "Recycle Bin on the dock -> $(Front)"; Shot 'dock-bin'; Say '{ESC}'; Shut
Section 'File Explorer among the pinned of the search'
With @() 0x5B 1500; Press 1125 285 3500; Note "pinned File Explorer -> $(Front)"; Shot 'pinned-explorer'; Shut
With @() 0x5B 1500; Press 830 475 3500; Note "Documents in the search -> $(Front)"; Shut
Section 'Typt'
With 0x10 0x20 1500; Say 'file explorer' 2500; Shot 'typt-explorer'; Say '{ESC}'; Say '{ESC}'
With 0x10 0x20 1500; Say 'dune' 3000; Shot 'typt-dune'; Say '{ENTER}' 3500; Note "Enter on dune -> $(Front)"
Section "Snipt over Kept: a drag, the note, a file taken into Kept"
With @() 0x2C 1800; Point 500 400; Start-Sleep -Milliseconds 300; [W]::mouse_event(2, 0, 0, 0, $Z); foreach ($k in 1..10) { Point (500 + 40 * $k) (400 + 25 * $k) }; Shot 'snipt-drag'; [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 2; Shot 'snipt-note'; Seen
Get-ChildItem "$([Environment]::GetFolderPath('MyPictures'))\Snipt" -ErrorAction SilentlyContinue | ForEach-Object { Note "saved $($_.Name)" }
Section "Kept's buttons for the tools"
Folder "$docs\Dune"; $r = New-Object W+R; [void][W]::GetWindowRect([W]::GetForegroundWindow(), [ref]$r); Press ($r.l + 580) ($r.t + 113) 1500; Shot 'kept-snipt-menu'; Say '{ESC}'; Press ($r.l + 690) ($r.t + 113) 1500; Shot 'kept-typt-menu'; Say '{ESC}'; Shut
Section 'right click on the dock'
Right 994 1039 1500; Shot 'dock-menu-explorer'; Say '{ESC}'; Right 912 1039 1500; Shot 'dock-menu-app'; Say '{ESC}'
Section 'Snipt taken off'
$p = Start-Process "$env:ProgramFiles\Snipt\Uninstall.exe" '/quiet' -PassThru; [void]$p.WaitForExit(60000); Start-Sleep 4
$link = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Snipt.lnk"; Note "its own shortcut is still there: $(Test-Path $link)"; if (Test-Path $link) { Note "it points to $((New-Object -ComObject WScript.Shell).CreateShortcut($link).TargetPath), which exists: $(Test-Path "$env:ProgramFiles\Snipt\snipt.exe")" }
With @() 0x5B 1500; Say 'snipt' 2500; Shot 'find-snipt-after'; Say '{ESC}'; Say '{ESC}'
exit 0
