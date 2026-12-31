# Full screen, maximized windows, virtual desktops, the taskbar given back.
. "$PSScriptRoot\common.ps1"
function Look($t) { Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' | ForEach-Object { Note "${t}: apps light $($_.AppsUseLightTheme), Windows light $($_.SystemUsesLightTheme)" } }
Look 'bare'; Shot 'bare'; Fresh; Look 'with Dockt'; Shot 'dockt'
$np = Start-Process notepad -PassThru; Start-Sleep 2; $h = $np.MainWindowHandle; [void][W]::ShowWindow($h, 3); Start-Sleep 2; $r = Rect $h; Note "maximized notepad $($r.l),$($r.t),$($r.r),$($r.b)"; Shot 'maximized'
Point 1890 8; Start-Sleep 1; Small 'maximized-corner' 1400 0 520 200 1; Press 1897 10 1500; Note "the cross in the very corner closed it: $($np.HasExited)"; if (-not $np.HasExited) { $np.Kill() }
Start-Process msedge '--no-first-run', '--start-maximized', 'https://example.com'; Start-Sleep 9; Shot 'edge'; Say '{F11}' 3000; Shot 'edge-full'; Point 960 0; Start-Sleep 2; Shot 'edge-full-top'; Point 960 1079; Start-Sleep 2; Shot 'edge-full-bottom'; Point 600 500; With @() 0x5B 1800; Shot 'edge-full-windows-key'; Say '{ESC}'; With 0x12 0x09 1500; Shot 'edge-full-alt-tab'; Say '{F11}' 2500; Shot 'edge-back'
Say '^t' 800; Press 960 4 1200; Shot 'edge-tabs-under-notch'; Say '{ESC}'; Get-Process msedge | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep 2
$a = Start-Process notepad -PassThru; Start-Sleep 2; With 0x5B, 0x11 0x44 2500; Shot 'desk2'; $b = Start-Process charmap -PassThru; Start-Sleep 2; Shot 'desk2-charmap'; With 0x12 0x09 900; Shot 'desk2-alt-tab'; With 0x5B, 0x11 0x25 2500; Shot 'desk1-again'; Note "front $(Front)"
$e = @(Parts 'DocktDock') | ForEach-Object { "$($_.Name)@$($_.X)" }; Note "dock on the first desktop: $($e -join ' | ')"
With 0x5B 0x09 2500; Shot 'task-view'; Say '{ESC}' 1000; With 0x5B, 0x11 0x27 2000; With 0x5B, 0x11 0x73 2500; Shot 'desk2-closed'; Note "front $(Front)"
$a, $b | ForEach-Object { if (-not $_.HasExited) { $_.Kill() } }
Get-Process Dockt | Sort-Object StartTime | Select-Object -Last 1 | Stop-Process -Force; Start-Sleep 5; Look 'one killed'; Shot 'one-killed'; Start-Process "$env:ProgramFiles\Dockt\Dockt.exe" '--restore'; Start-Sleep 4; Shot 'restored'; Note "Dockt runs $(@(Get-Process Dockt -ErrorAction SilentlyContinue).Count)"
Get-Process Dockt -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Process "$env:ProgramFiles\Dockt\Dockt.exe" '--restore'; Start-Sleep 5; Shot 'all-gone-restored'; Stop-Process -Name explorer -Force; Start-Sleep 12; Shot 'explorer-anew'; Look 'end'
DocktOn; Shot 'explorer-dockt'; Stop-Process -Name explorer -Force; Start-Sleep 14; Shot 'explorer-died-with-dockt'
Crashes; Which; exit 0
