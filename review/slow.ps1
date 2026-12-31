# Why Dockt's installer takes half a minute when other apps of ours are there: who runs meanwhile.
param($first = 'Kept')
. "$PSScriptRoot\common.ps1"; foreach ($a in ($first -split ',')) { Install $a 'latest' }; Start-Sleep 5
$f = "$env:TEMP\Dockt-Setup.exe"; Invoke-WebRequest 'https://github.com/zBashar/Dockt/releases/latest/download/Dockt-Setup.exe' -OutFile $f
$t = [Diagnostics.Stopwatch]::StartNew(); $p = Start-Process $f '/quiet', '/default' -PassThru; $was = ''
while (-not $p.HasExited -and $t.Elapsed.TotalSeconds -lt 60) { $now = (Get-CimInstance Win32_Process | Where-Object { $_.Name -match '^(Dockt|Kept|snipt|Typt|setup|Uninstall|schtasks|MsMpEng|explorer|consent)' -and $_.Name -notmatch 'MsMp' } | ForEach-Object { "$($_.ProcessId) $($_.CommandLine)" }) -join ' ; '; if ($now -ne $was) { Note "$([math]::Round($t.Elapsed.TotalSeconds,1)) s: $now"; $was = $now }; Start-Sleep -Milliseconds 200 }
Note "with ${first}: $([math]::Round($t.Elapsed.TotalSeconds,1)) s, code $($p.ExitCode)"; Get-Content "$env:LOCALAPPDATA\Dockt\start.txt" -ErrorAction SilentlyContinue | Select-Object -First 30 | ForEach-Object { Note $_ }; exit 0
