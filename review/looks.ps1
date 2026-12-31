. "$PSScriptRoot\common.ps1"; InstallAll; Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
function KeptPages($tag) { Folder $env:USERPROFILE; With 0x11 0xBC 1300; foreach ($n in 0..4) { if ($tag -eq 'ar') { $r = New-Object W+R; [void][W]::GetWindowRect([W]::GetForegroundWindow(), [ref]$r); Press ($r.l + @(377, 310, 240, 180, 125)[$n]) ($r.t + 112) 900 } else { KeptPage $n }; Shot "$tag-kept-page-$n" }; With 0x12 0x73 700 }
KeptPages 'en'
Section 'Typt: the style page, then Arabic'
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 3; Press 1000 475 1800; Shot 'typt-style'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 3; Press 900 576 4000; Shot 'ar-typt-settings'; Say '{ESC}'; Say '{ESC}'; With 0x10 0x20 1200; Say 'dune' 2000; Shot 'ar-typt'; Say '{ESC}'; Say '{ESC}'
Section 'Arabic in Dockt, Kept and Snipt'
foreach ($p in 'Dockt', 'Kept', 'snipt') { Get-Process $p -ErrorAction SilentlyContinue | Stop-Process -Force }; Start-Sleep 2
foreach ($a in 'Dockt', 'Kept') { $f = "$env:LOCALAPPDATA\$a\settings.txt"; $t = @(Get-Content $f | Where-Object { $_ -notmatch '^language=' }) + 'language=ar'; [IO.File]::WriteAllLines($f, [string[]]$t) }
Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 6; DocktPage 10; Shot 'ar-dockt-tiling'
Press 1376 306 1500; Press 1062 380 1500; Shot 'ar-dockt-main-left'
Say '{ESC}'; Say '{ESC}'; Start-Process notepad; Start-Sleep 2; KeptPages 'ar'; Folder $env:USERPROFILE; Start-Sleep 2; Shot 'ar-tiled'; Seen
exit 0
