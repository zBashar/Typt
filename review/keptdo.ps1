# A day's work in Kept, every step compared with the disk: difficult names, conflicts, undo and redo, deep and long paths, locked files, many files.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$Wk = "$env:USERPROFILE\Work"; Remove-Item $Wk -Recurse -Force -ErrorAction SilentlyContinue; foreach ($d in 'A', 'B', 'Many', 'Empty') { mkdir "$Wk\$d" | Out-Null }
function Lists($d) { (@(Get-ChildItem -LiteralPath "$Wk\$d" -Force | Sort-Object Name | ForEach-Object { $_.Name + $(if ($_.PSIsContainer) { '\' }) }) -join ' | ') }
function S($n) { Shot "$g-$n"; Note "$n -> A: $(Lists 'A')  B: $(Lists 'B')  front $(Front)" }
foreach ($n in 'menu.txt', 'Logo final (2).png', 'a.b.c.tar.gz', '.hidden', 'قائمة الأسعار.txt', 'no extension', '100% & done #1.txt') { [IO.File]::WriteAllText("$Wk\A\$n", "one $n") }
1..3000 | ForEach-Object { [IO.File]::WriteAllText("$Wk\Many\file $_.txt", "$_") }
Folder "$Wk\A"; S 'open'
Say 'men' 900; Say '{F2}' 900; Small "$g-rename" 0 0 1920 1080 0.6; Say 'menu 2027' 300; Say '{ENTER}' 1200; S 'renamed'
Say '{F2}' 800; Set-Clipboard 'a/b:c*?'; With 0x11 0x56 700; Shot "$g-bad-signs"; Say '{ENTER}' 1000; S 'bad-signs-entered'; Say '{ESC}' 500; Say '{ESC}' 500
Say '{F2}' 800; Say 'no extension' 300; Say '{ENTER}' 1200; S 'name-taken'; Say '{ESC}' 500; Say '{ESC}' 500
With 0x11 0x5A 1200; S 'undo-1'; With 0x11 0x59 1200; S 'redo-1'
With 0x11 0x41 600; With 0x11 0x43 600; With 0x11 0x56 2500; S 'pasted-in-the-same-folder'; With 0x11 0x5A 2500; S 'and-undone'
With 0x11 0x41 600; With 0x11 0x43 600; Folder "$Wk\B"; With 0x11 0x56 2500; S 'copied-to-B'; [IO.File]::WriteAllText("$Wk\B\no extension", 'changed'); With 0x11 0x56 2500; S 'copied-again'; Say '{ESC}' 900; S 'conflict-escaped'
Say '{ESC}' 500; With 0x11 0x41 600; Say '{DELETE}' 2500; S 'deleted-all'; With 0x11 0x5A 3000; S 'delete-undone'
With @(0x11, 0x10) 0x4E 1500; S 'new-folder'; Say 'DUNE' 300; Say '{ENTER}' 1200; S 'new-folder-named'; Say '{ENTER}' 1500; S 'entered-it'; With 0x12 0x26 1500; S 'and-up'
$lock = [IO.File]::Open("$Wk\B\no extension", 'Open', 'ReadWrite', 'None'); Say 'no e' 900; Say '{DELETE}' 3000; S 'locked-deleted'; Say '{ESC}' 900; $lock.Close(); Say '{ESC}' 500
Folder "$Wk\Many"; Start-Sleep 1; Shot "$g-many"; With 0x11 0x41 900; Shot "$g-many-all"; $t = Get-Date; Say '{DELETE}' 1000; while (@(Get-ChildItem "$Wk\Many").Count -gt 0 -and ((Get-Date) - $t).TotalSeconds -lt 60) { Start-Sleep -Milliseconds 300 }; Note "3000 deleted in $([int]((Get-Date) - $t).TotalSeconds) s, left $(@(Get-ChildItem "$Wk\Many").Count)"; Shot "$g-many-deleted"; With 0x11 0x5A 1000; $t = Get-Date; while (@(Get-ChildItem "$Wk\Many").Count -lt 3000 -and ((Get-Date) - $t).TotalSeconds -lt 90) { Start-Sleep -Milliseconds 300 }; Note "back in $([int]((Get-Date) - $t).TotalSeconds) s: $(@(Get-ChildItem "$Wk\Many").Count)"; Start-Sleep 1; Shot "$g-many-back"
$deep = "$Wk\A"; 1..9 | ForEach-Object { $deep += "\a rather long folder name number $_" }; [void][IO.Directory]::CreateDirectory("\\?\$deep"); [IO.File]::WriteAllText("\\?\$deep\bottom.txt", 'x'); Note "deep path is $($deep.Length) long"; Folder $deep; Shot "$g-deep"; With @(0x11, 0x10) 0x4E 1200; Say 'inside' 300; Say '{ENTER}' 1200; Shot "$g-deep-new"; Note "deep: $((Get-ChildItem -LiteralPath "\\?\$deep" | ForEach-Object Name) -join ' | ')"
Folder "$Wk\Empty"; Shot "$g-empty"; Remove-Item "$Wk\Empty"; Start-Sleep 2; Shot "$g-folder-gone"; Note "front $(Front)"
With 0x11 0x4C 700; Say 'C:\does not exist\at all' 300; Say '{ENTER}' 1800; Shot "$g-no-such-place"; Say '{ESC}' 700
With 0x11 0x4C 700; Say '%TEMP%' 300; Say '{ENTER}' 1800; Shot "$g-temp"; With 0x11 0x4C 700; Set-Clipboard "`"$Wk\A`""; With 0x11 0x56 500; Say '{ENTER}' 1800; Shot "$g-path-in-quotes"
With 0x11 0x46 700; Say 'zzz nothing' 2500; Shot "$g-search-nothing"; Say '{ESC}' 900; Shot "$g-search-left"
Folder 'C:\Windows'; Say 'notepad' 900; Say '{F2}' 800; Say 'x.exe' 300; Say '{ENTER}' 2500; Shot "$g-not-allowed"; Note "front $(Front)"; Say '{ESC}' 900; Say '{ESC}' 900
Crashes; exit 0
