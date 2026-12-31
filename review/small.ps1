# The small ones in Typt: T5 to T8, with the real Kept's switch on and off.
. "$PSScriptRoot\common.ps1"
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
function Shut { Get-Process Kept -ErrorAction SilentlyContinue | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 2 }
Install 'Kept' 'latest'; Install 'Snipt' 'latest'; Install 'Typt' 'latest'; [void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 12; Say '{ESC}'; Say '{ESC}'; Shut
Note "Typt $((Get-Item "$env:ProgramFiles\Typt\Typt.exe").VersionInfo.ProductVersion), Snipt $((Get-Item "$env:ProgramFiles\Snipt\snipt.exe").VersionInfo.ProductVersion)"
if (-not (Get-Process Typt -ErrorAction SilentlyContinue)) { Note 'STOP: Typt does not run'; exit 1 }
Section 'T6 switch on, T5 mouse at rest'; Point 830 484; Start-Sleep 1; With 0x10 0x20 1500; Say 'file explorer' 4000; Shot 't6-on'; Point 838 488; Point 846 488; Start-Sleep 2; Shot 't5-moved'; Say '{ESC}'; Say '{ESC}'
Point 300 900; With 0x10 0x20 1500; Say 'file explorer' 3000; Say '{ENTER}' 3500; Note "Enter with the switch on, mouse away -> $(Front)"; Say '{ESC}'; Shut
Section 'T6 switch off'; Start-Process "$env:ProgramFiles\Kept\Kept.exe" '--default off'; Start-Sleep 6; Shut; Start-Sleep 5; With 0x10 0x20 1500; Say 'file explorer' 3000; Shot 't6-off'; Say '{ENTER}' 4000; Note "Enter with the switch off -> $(Front)"; (New-Object -ComObject Shell.Application).Windows() | ForEach-Object { $_.Quit() }; Say '{ESC}'
Start-Process "$env:ProgramFiles\Kept\Kept.exe" '--default on'; Start-Sleep 6; Shut
With 0x10 0x20 1500; Say 'file explorer' 3000; Shot 't6-on-again'; Say '{ESC}'; Say '{ESC}'
Section 'Ctrl+K, then Escape'; foreach ($i in 1..12) { With 0x10 0x20 900; With 0x11 0x4B 500; Say '{ESC}' 500; Say 'dune' 900; if ($i -in 1, 12) { Shot "ctrlk-$i" }; Say '{ESC}' 400; Say '{ESC}' 400; Say '{ESC}' 600; $h = [W]::FindWindow('KashkoolBar', $NUL); Note "round $i, bar still open: $([W]::IsWindowVisible($h)), front $(Front)" }
Section 'K6'; Folder $env:USERPROFILE; $r = New-Object W+R; [void][W]::GetWindowRect([W]::GetForegroundWindow(), [ref]$r); Note "Kept $((Get-Item "$env:ProgramFiles\Kept\Kept.exe").VersionInfo.ProductVersion)"; Press ($r.l + 580) ($r.t + 113) 1500; Shot 'k6'; Say '{ESC}'; Shut
Section 'T7'; Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 3; Shot 't7-1'; Wheel 960 560 -20; Shot 't7-2'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Section 'T8'; $n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 5; Folder $env:USERPROFILE; Tell "look=Frosted`r`nby=Kept`r`nstamp=$n"; With 0x10 0x20 1500; Shot 't8'; exit 0
