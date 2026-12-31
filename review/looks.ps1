. "$PSScriptRoot\common.ps1"; InstallAll
function All4($tag) {
  Folder $env:USERPROFILE; With 0x11 0xBC 1300; Shot "$tag-kept"
  With 0x10 0x20 1200; Say 'dune' 1800; Shot "$tag-typt"; Say '{ESC}'; Say '{ESC}'; With 0x12 0x73 700
  With @() 0x5B 1500; Shot "$tag-dockt"; Say '{ESC}'; Say '{ESC}'
}
Section 'Windows turns dark while all are there'
$look = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Set-ItemProperty $look AppsUseLightTheme 0 -Type DWord; Set-ItemProperty $look SystemUsesLightTheme 0 -Type DWord
$r = [IntPtr]::Zero; [void][W]::SendMessageTimeout([IntPtr]0xffff, 0x1A, $Z, 'ImmersiveColorSet', 2, 2000, [ref]$r); Start-Sleep 3
All4 'dark'
Section 'three styles for all four'
$stamp = 4102444800
foreach ($s in 'Frosted', 'Kashkool', 'Liquid Glass') { $stamp++; Tell "look=$s`r`ncolour=`r`ndark=0`r`nstamp=$stamp`r`nby=Dockt"; All4 ($s.ToLower() -replace ' ', '') }
$stamp++; Tell "look=Windows`r`ncolour=`r`ndark=0`r`nstamp=$stamp`r`nby=Dockt"
Section 'every page of the settings of Kept'
Folder $env:USERPROFILE; With 0x11 0xBC 1300; foreach ($n in 1..4) { KeptPage $n; Shot "kept-page-$n"; $r = New-Object W+R; [void][W]::GetWindowRect([W]::GetForegroundWindow(), [ref]$r); Wheel ($r.r - 200) ($r.t + 400) -12; Shot "kept-page-$n-end" }; With 0x12 0x73 700
Section 'Arabic, chosen in each by its own switch'
foreach ($p in 'Dockt', 'Kept', 'snipt', 'Typt') { Get-Process $p -ErrorAction SilentlyContinue | Stop-Process -Force }; Start-Sleep 2
foreach ($a in 'Dockt', 'Kept') { $f = "$env:LOCALAPPDATA\$a\settings.txt"; $t = @(Get-Content $f | Where-Object { $_ -notmatch '^language=' }) + 'language=ar'; [IO.File]::WriteAllLines($f, [string[]]$t) }
Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 7
foreach ($n in 1, 2, 3, 6, 8, 10, 17) { DocktPage $n; Shot "ar-dockt-$n" }; Say '{ESC}'; Say '{ESC}'; With @() 0x5B 1500; Shot 'ar-dockt-find'; Say '{ESC}'; Say '{ESC}'
Folder $env:USERPROFILE; Shot 'ar-kept'; With 0x11 0xBC 1300; Shot 'ar-kept-settings'
exit 0
