# Kept: a morning of ordinary work with files by keyboard; the disk is asked after each step.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Install 'Kept' 'latest'; Start-Sleep 4; if ($g -ne 'en') { Speak $g }
$d = "$env:USERPROFILE\Dune"; mkdir "$d\Cups", "$d\Menus" -Force | Out-Null; 'one' | Set-Content "$d\a menu.txt"; 'two' | Set-Content "$d\b menu.txt"; 'other' | Set-Content "$d\Menus\a menu.txt"
function Disk($t) { Note "${t}: $((Get-ChildItem $d -Recurse | ForEach-Object { $_.FullName.Substring($d.Length + 1) + $(if (-not $_.PSIsContainer) { "($((Get-Content -LiteralPath $_.FullName -Raw).Trim()))" }) }) -join ' | ') [$(Front)]" }
Note "Kept $((Get-Item "$env:ProgramFiles\Kept\Kept.exe").VersionInfo.ProductVersion)"; Folder $d; Shot "$g-0first"; Start-Sleep 3; Say '{ESC}' 600; Say '{ESC}' 600; Shot "$g-0after"; Disk 'start'
function Pick($n) { Say '{HOME}' 200; for ($i = 1; $i -lt $n; $i++) { Say '{DOWN}' 150 } }
With 0x11, 0x10 0x36 700
Pick 3; Say '^c' 400; Say '^v' 2000; Disk 'copy in the same folder'; Shot "$g-copy-same"
Say '^z' 2000; Disk 'undone'; Say '^y' 2000; Disk 'done again'; Say '^z' 2000
Pick 3; Say '^c' 400; Folder "$d\Menus"; Say '^v' 2500; Shot "$g-conflict"; Disk 'conflict asked'; Say '{ESC}' 1500; Disk 'conflict left'
Folder $d; Pick 4; Say '^x' 700; Shot "$g-cut"; Folder "$d\Cups"; Say '^v' 2500; Disk 'moved'; Shot "$g-moved"; Say '^z' 2500; Disk 'move undone'
Folder $d; With 0x11, 0x10 0x4E 1200; Shot "$g-new"; Paste 'Beans' 300; Say '{ENTER}' 1200; Disk 'new folder'; Say '^z' 2000; Disk 'new folder undone'
Pick 3; Say '{F2}' 700; Say '^a' 200; Paste 'قائمة.txt' 300; Say '{ENTER}' 1200; Disk 'renamed'; Say '^z' 1500; Disk 'rename undone'
Pick 3; Say '+{DOWN}' 300; Say '{F2}' 900; Shot "$g-rename-two"; Say '{ESC}' 600
Pick 3; Say '{F2}' 700; Say '^a' 200; Paste 'b menu.txt' 300; Say '{ENTER}' 1500; Shot "$g-rename-taken"; Disk 'taken name'; Say '{ESC}' 500; Say '{ESC}' 500
Pick 3; Say '+{DEL}' 1800; Shot "$g-forever"; Disk 'asked'; Say '{ESC}' 900; Disk 'left'
Pick 1; Say '{ENTER}' 1500; Shot "$g-into"; With 0x12 0x25 1200; Shot "$g-back"; Say '{BACKSPACE}' 1200; Shot "$g-up"
Folder $d; Say 'b' 900; Shot "$g-type-b"; Say '{F5}' 900; Say '^w' 1000; Note "after Ctrl+W $(Front)"
Folder $d; Pick 1; Say '^x' 500; Folder "$d\Cups"; Say '^v' 2500; Shot "$g-into-itself"; Note "into itself $(Front)"; Say '{ESC}' 1200; Shot "$g-into-itself-after"
Get-ChildItem "$env:LOCALAPPDATA\Kept\*crash*" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $_" }; exit 0
