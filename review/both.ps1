# Two things at the same time in Dockt.
. "$PSScriptRoot\common.ps1"; Fresh
function Now($t) { Small ($t -replace '\W+', '-') 0 0 1920 1080 0.6; Note "$t -> $(([W]::All() | Where-Object { $_ -match '^Dockt' } | ForEach-Object { $_ -replace '^Dockt ', '' }) -join ' ; '); front $(Front)" }
function Clean { Say '{ESC}'; Say '{ESC}'; Point 300 600; Start-Sleep 1 }
Now 'rest'; $dock = @(Parts 'DocktDock'); $bin = $dock[-1]; $app = $dock[1]
Point 960 12; Start-Sleep 1; Press 960 12 1500; With @() 0x5B 1500; Now 'notch open, then the Windows key'; Clean
With @() 0x5B 1300; Press 960 12 1500; Now 'search open, then the notch pressed'; Clean
Right $bin.X $bin.Y 1200; With @() 0x5B 1300; Now 'dock menu, then the Windows key'; Clean
Right $bin.X $bin.Y 1200; Press 960 12 1500; Now 'dock menu, then the notch'; Clean
With @() 0x5B 1300; With 0x11 0x1B 200; With @() 0xAF 700; Now 'search open and the volume key'; Clean
Point 960 12; Start-Sleep 1; Press 960 12 1500; With @() 0xAF 700; Now 'notch open and the volume key'; Clean
Folder $env:USERPROFILE; Start-Process notepad; Start-Sleep 3
[W]::keybd_event(0x12, 0, 0, $Z); With @() 9 900; Now 'Alt+Tab held'; With @() 0x5B 900; Now 'Alt+Tab held, then the Windows key'; [W]::keybd_event(0x12, 0, 2, $Z); Start-Sleep 1; Now 'Alt let go'; Clean
[W]::keybd_event(0x12, 0, 0, $Z); With @() 9 900; [W]::keybd_event(0x12, 0, 2, $Z); Start-Sleep -Milliseconds 80; [W]::keybd_event(0x12, 0, 0, $Z); With @() 9 60; [W]::keybd_event(0x12, 0, 2, $Z); Start-Sleep 1; Now 'Alt+Tab twice, quickly'
With @() 0x5B 1300; $n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 60; mkdir "$env:LOCALAPPDATA\Kashkool Kit" -Force | Out-Null; Tell "look=Kashkool`r`ndark=1`r`nby=Kept`r`nstamp=$n"; Now 'search open, another style'; Clean
Point 960 12; Start-Sleep 1; Press 960 12 1500; Tell "look=Mac`r`ndark=0`r`nby=Kept`r`nstamp=$($n + 9)"; Now 'notch open, another style'; Speak 'ar'; Now 'notch open, another language'; Clean; Speak 'en'
DocktPage 2; With @() 0x5B 1300; Now 'settings open, then the search'; Clean; DocktPage 2; Press $app.X $app.Y 3000; Now 'settings open, an app started from the dock'
foreach ($i in 1..15) { With @() 0x5B 60 }; Start-Sleep 2; Now 'the Windows key 15 times, quickly'; Clean
foreach ($i in 1..10) { Press 960 12 70 }; Start-Sleep 2; Now 'the notch pressed 10 times, quickly'; Clean
foreach ($i in 1..8) { Press $bin.X $bin.Y 90 }; Start-Sleep 2; Now 'the bin pressed 8 times, quickly'; Clean
Now 'at the end'; Crashes; exit 0
