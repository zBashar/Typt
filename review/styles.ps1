# All eight styles over the four apps, in the places people look at most.
param($d = 0, $g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$dir = "$env:LOCALAPPDATA\Dockt"; $f = "$dir\settings.txt"
Get-Process Dockt | Stop-Process -Force; Start-Sleep 2; $t = @(Get-Content $f | Where-Object { $_ -notmatch '^town=' }) + 'town=Riyadh'; [IO.File]::WriteAllLines($f, [string[]]$t)
[IO.File]::WriteAllLines("$dir\desk.txt", [string[]]('clock 1572 60 2', 'calendar 1572 244 2', 'weather 1572 612 2', 'song 1572 796 2', 'world 1220 60 2', 'notes 1220 244 2', 'pc 1220 612 2', 'sky 1220 796 2' | ForEach-Object { $_ -replace ' ', "`t" })); Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9
$n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 60; $p = "$env:USERPROFILE\Dune"; mkdir "$p\Logo", "$p\Photos" -Force | Out-Null; 'x' | Out-File "$p\Dune menu.txt"
foreach ($s in 'Windows', 'Mac', 'Liquid Glass', 'Aero', 'Clear', 'Linux', 'Kashkool', 'Frosted') {
  $n += 10; $k = $s -replace ' '; Tell "look=$s`r`ndark=$d`r`nby=Kept`r`nstamp=$n"; Start-Sleep 2
  Point 960 12; Start-Sleep 1; Press 960 12 1800; Shot "$k-1notch"; Say '{ESC}'; Point 300 500; Start-Sleep 1
  With @() 0x5B 1500; Paste 'documents' 2000; Shot "$k-2search"; Say '{ESC}'; Say '{ESC}'
  DocktPage 6; Shot "$k-3dockt"; [void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x10, $Z, $Z); Start-Sleep 1
  Folder $p; Say '^a' 500; With 0x11 0xBC 1300; KeptPage 1; Shot "$k-4kept"; Say '{ESC}' 900; Say '{HOME}'; With @() 0x5D 1300; Shot "$k-5menu"; Say '{ESC}'
  With 0x10 0x20 1500; Paste 'dune' 2200; Shot "$k-6typt"; Say '{ESC}'; Say '{ESC}'; With 0x12 0x73 700
}
Seen; Get-ChildItem "$env:LOCALAPPDATA\*\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $_ $(Get-Content $_ -Raw)" }; exit 0
