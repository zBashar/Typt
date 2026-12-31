# Alarm and timer: when they ring, twice at once, while a panel is open, while something is full screen, in both languages.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
function Beside($n) { foreach ($i in 1..3) { Small "$n-$i" 460 0 1000 620 1; Start-Sleep -Milliseconds 900 } }
function At($plus) { $t = (Get-Date).AddMinutes($plus); $t.Hour * 60 + $t.Minute }
$w1 = if ($g -eq 'en') { 'Call the printer about the 200 cups for the DUNE opening on Thursday evening' } else { 'اتصل بالمطبعة بخصوص أكواب افتتاح DUNE مساء الخميس قبل الساعة الخامسة' }
DocktOff; [IO.File]::WriteAllLines("$DF\desk.txt", [string[]]("timer`t300`t300`t2", "clock`t700`t300`t2", "stopwatch`t1100`t300`t2")); [IO.File]::WriteAllLines("$DF\desk-look.txt", [string[]]('gap 16', 'all size 1'))
while ((Get-Date).Second -gt 25) { Start-Sleep 1 }
[IO.File]::WriteAllLines("$DF\alarms.txt", [string[]]("1`t$(At 1)`t0`t$w1`t", "1`t$(At 1)`t127`t`t", "1`t$(At 3)`t62`tDUNE`tnotepad.exe")); DocktOn
DocktPage 16; Small "$g-page" 460 240 1000 640 1; Say '{ESC}'
Note "it is $(Get-Date -Format HH:mm:ss)"; while ((Get-Date).Second -gt 3) { Start-Sleep -Milliseconds 300 }; Start-Sleep 1; Beside "$g-alarm"; Shot "$g-alarm-whole"
Get-Content "$DF\alarms.txt" | ForEach-Object { Note "file: $_" }; Start-Sleep 20; Small "$g-alarm-20s" 460 0 1000 620 1
Press 960 26 1500; Small "$g-alarm-pressed" 460 0 1000 620 1; Say '{ESC}' 900; Small "$g-alarm-after" 460 0 1000 620 1
# The third one opens notepad, while a program fills the screen.
Start-Process "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe" "--no-first-run", "--no-default-browser-check", "--user-data-dir=$env:TEMP\e", "--kiosk", "about:blank"
$end = (Get-Date).AddSeconds(150); while ((Get-Date) -lt $end -and -not (Get-Process notepad -ErrorAction SilentlyContinue)) { Start-Sleep -Milliseconds 500 }; Note "notepad came: $([bool](Get-Process notepad -ErrorAction SilentlyContinue)) at $(Get-Date -Format HH:mm:ss), front $(Front)"; Beside "$g-full"; Shot "$g-full-whole"
Get-Process msedge, notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2; Small "$g-after-full" 460 0 1000 620 1
# A timer of four seconds, started by its own file, then one more while the notch is open.
$now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds(); DocktOff; $f = Get-ChildItem $DF -Filter '*timer*'; Note "timer file: $($f.Name): $(if ($f) { (Get-Content $f.FullName) -join ' / ' })"
$n = if ($f) { $f.FullName } else { "$DF\timer.txt" }; [IO.File]::WriteAllLines($n, [string[]]("timer 60000 $([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() + 22000) 0", 'quick 300000 600000 1500000', 'stopwatch 0 0')); DocktOn
Beside "$g-timer-runs"; Press 960 26 1200; Small "$g-timer-notch" 460 0 1000 620 1; Start-Sleep 9; Beside "$g-timer-end"; Shot "$g-timer-end-whole"; Say '{ESC}' 900; Beside "$g-timer-closed"
Press 425 370 1200; Shot "$g-timer-card-pressed"; Get-Content $n | ForEach-Object { Note "timer: $_" }
Crashes; exit 0
