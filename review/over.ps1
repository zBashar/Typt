# The clear styles over a window full of words: Kept over Kept and over a browser, its menu, Typt, Dockt's search and settings.
param($d = 0)
. "$PSScriptRoot\common.ps1"; Fresh
$p = "$env:USERPROFILE\Dune"; mkdir "$p\Logo", "$p\Photos" -Force | Out-Null; 1..30 | ForEach-Object { 'x' | Out-File "$p\Dune menu $_.txt" }
$w = "$env:TEMP\words.html"; $l = (1..60 | ForEach-Object { "<p>Dune coffee house, line $_. The new menus come before the week ends, and the cups are ready to be seen.</p>" }) -join ''; "<title>Words</title><body style='font:20px Segoe UI;background:$(if ($d) { '#111;color:#eee' } else { '#fff' })'>$l" | Set-Content $w
$n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 60
Start-Process msedge "--start-maximized --no-first-run --app=file:///$($w -replace '\\', '/')"; Start-Sleep 7
foreach ($s in 'Clear', 'Liquid Glass', 'Aero', 'Frosted') {
  $n += 10; $k = $s -replace ' '; Tell "look=$s`r`ndark=$d`r`nby=Kept`r`nstamp=$n"; Start-Sleep 2
  Folder $p; Start-Sleep 1; Say '{ESC}'; Shot "$k-1kept"; Say '{HOME}'; With @() 0x5D 1300; Shot "$k-2menu"; Say '{ESC}'; With 0x12 0x73 900
  With 0x10 0x20 1500; Paste 'dune' 2500; Shot "$k-3typt"; Say '{ESC}'; Say '{ESC}'
  With @() 0x5B 1500; Paste 'documents' 2000; Shot "$k-4search"; Say '{ESC}'; Say '{ESC}'; Point 960 12; Start-Sleep 1; Press 960 12 1800; Shot "$k-5notch"; Say '{ESC}'; Point 300 700; Start-Sleep 1
}
$n += 10; Tell "look=Clear`r`ndark=$d`r`nby=Kept`r`nstamp=$n"; Start-Sleep 2; (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 2
Point 960 12; Start-Sleep 1; Press 960 12 1800; Shot 'Desk-notch'; Say '{ESC}'; Point 300 700; Start-Sleep 1; With @() 0x5B 1500; Paste 'documents' 2000; Shot 'Desk-search'; Say '{ESC}'; Say '{ESC}'
With 0x10 0x20 1500; Paste 'dune' 2500; Shot 'Desk-typt'; Say '{ESC}'; Say '{ESC}'; Folder $p; Start-Sleep 1; Say '{ESC}'; Shot 'Desk-kept'
Which
exit 0
