# The files icon on Dockt's dock with Kept's switch off: does every press open File Explorer, and how soon.
. "$PSScriptRoot\common.ps1"; Fresh
Start-Process "$env:ProgramFiles\Kept\Kept.exe" '--default off'; Start-Sleep 6; Get-Process Kept -ErrorAction SilentlyContinue | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }
foreach ($i in 1..12) { Point 300 300; Start-Sleep 2; Press 994 1039 50; $t = [Diagnostics.Stopwatch]::StartNew(); $ok = Until 15 { (Front) -match 'CabinetWClass' }; Note "press ${i}: $ok after $([math]::Round($t.Elapsed.TotalSeconds,1)) s, front $(Front)"; if (-not $ok) { Shot "lost$i"; Seen }; (New-Object -ComObject Shell.Application).Windows() | ForEach-Object { $_.Quit() }; Start-Sleep 2 }
exit 0
