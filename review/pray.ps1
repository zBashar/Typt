# The prayer card on the desktop after a start: do the times ever come?
. "$PSScriptRoot\common.ps1"; Fresh; Speak 'ar'
DocktOff; Put 'town=Riyadh'; [IO.File]::WriteAllLines("$DF\desk.txt", [string[]]("prayer`t300`t300`t2", "weather`t700`t300`t2", "notes`t1100`t300`t2")); [IO.File]::WriteAllLines("$DF\desk-look.txt", [string[]]('gap 16', 'all size 1'))
function Say2($t) { $w = Get-Content "$DF\weather.txt" -ErrorAction SilentlyContinue; Note "$t -> weather file: $(@($w).Count) lines, prayer lines: $(@($w | Where-Object { $_ -match '^prayer' }).Count); $(($w | Where-Object { $_ -match '^(now|prayer)' }) -join ' ; ' -replace "`t", ' '); first hours $((@($w | Where-Object { $_ -match '^hour' }) | Select-Object -First 2) -join ' ; ' -replace "`t", ' ')"; Small ($t -replace '\W+', '-') 280 280 1200 420 1 }
DocktOn; Get-ChildItem $DF | ForEach-Object { Note "  $($_.Name)" }
Start-Sleep 25; Say2 'after 35 s'; Start-Sleep 100; Say2 'after 135 s'
DocktPage 6; Start-Sleep 1; $c = @(Parts 'DocktEdit' | Where-Object { $_.Kind -eq 'CheckBox' })[-1]; Press $c.X $c.Y 1500; Press $c.X $c.Y 1500; Say '{ESC}'; Start-Sleep 12; Say2 'after a setting was changed'
DocktOff; DocktOn; Start-Sleep 25; Say2 'after another start'; Start-Sleep 60; Say2 'and a minute later'
Press 1250 400 1200; Small 'note-empty' 280 280 1200 420 1; Paste 'اتصل بالمطبعة' 800; Say '{ENTER}' 500; Small 'note-line' 280 280 1200 420 1; Paste 'DUNE' 800; Small 'note-latin' 280 280 1200 420 1
Crashes; exit 0
