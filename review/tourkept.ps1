param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$d = "$env:USERPROFILE\Dune"; mkdir "$d\Empty folder", "$d\A folder with a very long name that goes on and on until nobody can read the end of it any more, really\Second\Third\Fourth\Fifth", "$d\Many" -Force | Out-Null
'x' | Out-File "$d\A file with a very long name that goes on and on until nobody can read the end of it, version 2 final final.txt"; 'x' | Out-File "$d\قائمة المشروبات الجديدة للمقهى.txt"; 'x' | Out-File "$d\no extension"; '' | Out-File "$d\Zero.txt" -NoNewline; 'x' | Out-File "$d\ملف mixed نص and English 2026.txt"
1..600 | ForEach-Object { [IO.File]::WriteAllText("$d\Many\Dune cup $_.txt", 'x') }; $b = New-Object Drawing.Bitmap 1600, 900; $q = [Drawing.Graphics]::FromImage($b); $q.Clear([Drawing.Color]::SandyBrown); $b.Save("$d\Dune wide.png"); Compress-Archive "$d\Zero.txt" "$d\Dune.zip"
Set-Content "$d\Locked.txt" 'x'; (Get-Item "$d\Locked.txt").IsReadOnly = $true
Note "Kept $((Get-Item "$env:ProgramFiles\Kept\Kept.exe").VersionInfo.ProductVersion)"; Start-Process "$env:ProgramFiles\Kept\Kept.exe" "`"$d`""; [void](Until 8 { (Front) -match 'KeptWindow' }); Start-Sleep -Milliseconds 300; With 0x11 0xBC 300; Shot "$g-cold1"; Start-Sleep -Milliseconds 700; Shot "$g-cold2"; Start-Sleep 2; Shot "$g-cold3"; Say '{ESC}'; Folder $d; $k = [W]::GetForegroundWindow(); $r = Rect $k; Note "window $($r.l),$($r.t) $($r.r-$r.l)x$($r.b-$r.t)"; Shot "$g-home"
Folder "$d\Many"; Say '{HOME}'; Say ' ' 1500; Shot "$g-one-byte"; Say '{ESC}'; Folder $d
foreach ($v in 1..8) { With 0x11, 0x10 (0x30 + $v) 900; Shot "$g-view$v" }; With 0x11, 0x10 0x36 700
Say '{HOME}'; Say '{F2}' 900; Shot "$g-rename"; Say 'Empty*folder?' 900; Shot "$g-rename-bad"; Say 'x' 500; Shot "$g-rename-next"; Say '?' 700; Say '{ENTER}' 1000; Shot "$g-rename-bad-after"; Say '{ESC}'
Say '{HOME}'; Say ' ' 1500; Shot "$g-space-folder"; Say ' ' 900; Say '{END}' ; Say ' ' 1500; Shot "$g-space-file"; Say '{ESC}'
Say '^a'; Shot "$g-all"; With 0x12 0x0D 1800; Shot "$g-properties-many"; Say '{ESC}'
With 0x11 0x46 900; Paste 'qzxqzx' 2500; Shot "$g-search-none"; Say '{ESC}'; Say '{ESC}'; With 0x11 0x46 900; Paste 'dune cup' 2500; Shot "$g-search-many"; Say '{ESC}'; Say '{ESC}'
With 0x11 0x4C 900; Paste "$d\Not there" 500; Say '{ENTER}' 1500; Shot "$g-path-wrong"; Say '{ESC}'; Say '{ESC}'
Folder "$d\Empty folder"; Shot "$g-empty"; $r = Rect ([W]::GetForegroundWindow()); Right ($r.l + 700) ($r.t + 500) 1500; Shot "$g-menu-empty"; Say '{ESC}'
Folder ((Get-ChildItem $d -Recurse -Directory | Where-Object Name -eq 'Fifth').FullName); Shot "$g-deep"
Folder "$d\Many"; Say '{END}' 1000; Shot "$g-many-end"; Folder 'C:\Windows\System32\config'; Shot "$g-no-right"
Folder $d; Say '{HOME}'; Say '{DOWN}'; With @() 0x5D 1500; Shot "$g-menu-file"; Say '{ESC}'; Say '{END}'; Say '{DEL}' 1500; Shot "$g-deleted"; Say '^z' 1500; Shot "$g-undone"
foreach ($n in 1..12) { With 0x11 0x54 250 }; Start-Sleep 1; Shot "$g-tabs"; Section 'settings'; With 0x11 0xBC 1300; foreach ($n in 0..4) { KeptPage $n; Shot "$g-set$n-a"; Wheel 960 600 -30; Shot "$g-set$n-b" }
Seen; exit 0
