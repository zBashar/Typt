# All four corrected versions together. Dockt comes from its own unpublished build.
param([string]$Part = 'english')
. "$PSScriptRoot\common.ps1"
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
$kit = "$env:LOCALAPPDATA\Kashkool Kit"
function Dockt { if ($env:DOCKT -eq 'latest') { Install 'Dockt' 'latest'; return }; $z = "$env:TEMP\d.zip"; Invoke-WebRequest "https://api.github.com/repos/zBashar/Dockt/actions/artifacts/$env:DOCKT/zip" -Headers @{ Authorization = "Bearer $env:GH_TOKEN" } -OutFile $z; Expand-Archive $z "$env:TEMP\d" -Force; Apart; $f = (Get-ChildItem "$env:TEMP\d" -Recurse -Filter Dockt-Setup.exe | Select-Object -First 1).FullName; Note "Dockt setup: $((Get-FileHash $f).Hash.Substring(0,12))"; $p = Start-Process $f '/quiet', '/default' -PassThru; [void]$p.WaitForExit(120000); Stay; Note "Dockt installer left with $($p.ExitCode)" }
function Shut { Get-Process Kept -ErrorAction SilentlyContinue | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 2 }
function Stop-Kit { Get-Process Dockt, Kept, snipt, Typt -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2 }
function Settings($f) { Note "$f settings: $((Get-Content "$env:LOCALAPPDATA\$f\settings.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -match '^(language|tests|look|language_seen)=' }) -join ' ')" }
Install 'Kept' 'latest'; Install 'Snipt' 'latest'; Install 'Typt' 'latest'; Dockt
[void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 12; Say '{ESC}'; Say '{ESC}'; Shut
foreach ($a in @('Dockt', 'Dockt.exe'), @('Kept', 'Kept.exe'), @('Snipt', 'snipt.exe'), @('Typt', 'Typt.exe')) { Note "$($a[0]) $((Get-Item "$env:ProgramFiles\$($a[0])\$($a[1])").VersionInfo.ProductVersion) runs: $([bool](Get-Process ($a[1] -replace '\.exe') -ErrorAction SilentlyContinue))" }
if (-not (Get-Process Dockt -ErrorAction SilentlyContinue)) { Note 'STOP: Dockt does not run'; exit 1 }
Shot 'start'; Settings 'Dockt'
if ($Part -eq 'english') {
  Section 'D3: one icon for the files'; Press 994 1039 3500; Note "files icon on the dock -> $(Front)"; Shot 'd3-open'; Shut
  Section 'D1: the menu of an open app'; Point 912 1039; Start-Sleep 2; Right 912 1039 2000; Shot 'd1-menu'; Say '{ESC}'; Point 300 300; Start-Sleep 1; Right 994 1039 1800; Shot 'd1-menu-files'; Say '{ESC}'
  Section 'D2: the search'; foreach ($w in 'file explorer', 'explorer', 'files') { With @() 0x5B 1500; Say $w 2500; Shot "d2-$($w -replace ' ')"; Say '{ESC}'; Say '{ESC}' }
  With @() 0x5B 1500; Say 'file explorer' 2500; Say '{ENTER}' 3500; Note "Enter on file explorer -> $(Front)"; Shut
  With @() 0x5B 1500; Shot 'd3-pinned'; Say 'users' 2500; Shot 'd6-folders'; Say '{ESC}'; Say '{ESC}'
  Section "Kept's button for Dockt"; Folder $env:USERPROFILE; [void][W]::PostMessage([W]::GetForegroundWindow(), 0x112, [IntPtr]0xF030, $Z); Start-Sleep 2; $r = New-Object W+R; [void][W]::GetWindowRect([W]::GetForegroundWindow(), [ref]$r)
  $x = [math]::Max(0, $r.l) + 790; $y = [math]::Max(0, $r.t) + 113; Press $x $y 1500; Shot 'k3-menu'; Press $x ($y + 39) 2500; Note "Search from Kept -> $(Front)"; Shot 'k3-search'; Say '{ESC}'; Say '{ESC}'
  Folder $env:USERPROFILE; Press $x $y 1500; Press $x ($y + 68) 3000; Note "Settings from Kept -> $(Front)"; Shot 'k3-settings'
  Section 'Pages of Dockt'; foreach ($n in 1, 4, 8) { DocktPage $n; Shot "page-$n" }; With 0x12 0x73 700; Shut
  Section 'Keys'; With 0x5B 0x45 3000; Note "Win+E -> $(Front)"; Shut; With 0x5B 0x56 2000; Note "Win+V -> $(Front)"; Say '{ESC}'; Say '{ESC}'; With 0x10 0x20 1500; Note "Shift+Space -> $(Front)"; Say '{ESC}'; Say '{ESC}'; With 0x5B 0x53 1500; Note "Win+S -> $(Front)"; Say '{ESC}'; With @() 0x2C 1800; Note "PrtSc -> $(Front)"; Say '{ESC}'; Say '{ESC}'
  Section 'A style for all'; $n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 5; Folder $env:USERPROFILE; Tell "look=Frosted`r`nby=Kept`r`nstamp=$n"; With 0x10 0x20 1500; Shot 'all-frosted'; Say '{ESC}'; Say '{ESC}'; Shut
  Section "D9: Kept's own switch off"; Start-Process "$env:ProgramFiles\Kept\Kept.exe" '--default off'; Start-Sleep 6; Shut; Point 300 300; Shot 'd9-dock'
  Press 994 1039 4000; Note "files icon with the switch off -> $(Front)"; Shot 'd9-files'; (New-Object -ComObject Shell.Application).Windows() | ForEach-Object { $_.Quit() }; Shut
  With @() 0x5B 1500; Press 830 475 4000; Note "Documents in the search with the switch off -> $(Front)"; (New-Object -ComObject Shell.Application).Windows() | ForEach-Object { $_.Quit() }; Shut
  Press 1104 1039 3500; Note "Recycle Bin on the dock with the switch off -> $(Front)"; Shot 'd9-bin'; Say '{ESC}'; (New-Object -ComObject Shell.Application).Windows() | ForEach-Object { $_.Quit() }; Shut
  Start-Process "$env:ProgramFiles\Kept\Kept.exe" '--default on'; Start-Sleep 6; Shut; Press 994 1039 3500; Note "files icon with the switch on again -> $(Front)"; Shut; Start-Sleep 1; Shot 'd11-after-close'
  Section 'Taking off'; foreach ($a in 'Kept', 'Snipt', 'Typt', 'Dockt') { $p = Start-Process "$env:ProgramFiles\$a\Uninstall.exe" '/quiet' -PassThru; [void]$p.WaitForExit(60000); Start-Sleep 5; Shot "off-$a"; Note "$a left: files $(Test-Path "$env:ProgramFiles\$a\$a.exe"), shortcuts $((Get-ChildItem "$env:ProgramData\Microsoft\Windows\Start Menu\Programs", "$env:APPDATA\Microsoft\Windows\Start Menu\Programs" -Recurse -Filter "$a*.lnk" -ErrorAction SilentlyContinue).Count)" }
} else {
  Section 'A3: Arabic chosen in Typt'; Folder $env:USERPROFILE; Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 3; Press 900 576 4000; Say '{ESC}'; Say '{ESC}'; Start-Sleep 5; Shot 'ar-kept'; Settings 'Dockt'; Note ((Get-Content "$kit\language.txt" -ErrorAction SilentlyContinue) -join ' / '); Shut
  With @() 0x5B 1500; Shot 'ar-search'; Say '{ESC}'; Say '{ESC}'
  Start-Process "$env:ProgramFiles\Dockt\Dockt.exe" '--settings'; Start-Sleep 4; foreach ($n in 1, 4, 7, 8, 10) { DocktPage $n; Shot "ar-page-$n" }
  Section 'D5: where the large window goes'; Press 960 385 2000; Shot 'ar-chosen'; Note ((Get-Content "$env:LOCALAPPDATA\Dockt\settings.txt" | Where-Object { $_ -match '^(tiling|layout)=' }) -join ' ')
  DocktPage 10; Start-Process notepad; Start-Sleep 3; Folder $env:USERPROFILE; Start-Sleep 3; Shot 'ar-tiled'; Seen
  Section 'English chosen in Dockt'; Start-Process "$env:ProgramFiles\Dockt\Dockt.exe" '--settings'; Start-Sleep 4; DocktPage 7; Shot 'ar-language'
}
Which
exit 0
