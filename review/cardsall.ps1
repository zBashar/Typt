# All fourteen desktop widgets, three sizes, filled in, and each pressed once.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$sets = @(@('clock', 'calendar', 'weather', 'song', 'pc', 'todo', 'timer', 'stopwatch', 'world', 'notes', 'prayer', 'sky', 'cells', 'photo'))[0]
$todo = 'Send the DUNE menu', 'Print 200 cups for the opening on Thursday evening, and ask about the lids too', 'اتصل بالمطبعة قبل الظهر', 'Pay the photographer', 'Order beans', 'Paint the door', 'Clean the machine', 'Write the sign'
foreach ($s in '0.64', '0.8', '1') {
  DocktOff; Put 'town=Riyadh', 'near=weather,battery'; [IO.File]::WriteAllLines("$DF\todo.txt", [string[]]$todo); $x = 200; $y = 70; $i = 0
  [IO.File]::WriteAllLines("$DF\desk.txt", [string[]]($sets | ForEach-Object { "$_`t$(200 + 360 * [math]::Floor($i / 3))`t$(70 + 330 * ($i % 3))`t2"; $i++ })); [IO.File]::WriteAllLines("$DF\desk-look.txt", [string[]]("gap 16", "all size $s"))
  DocktOn; Point 960 1000; Start-Sleep 3; Shot "$g-$s-rest"
  Note "size ${s}: $(([W]::All() | Where-Object { $_ -match 'DocktDesk' } | ForEach-Object { ($_ -replace "^.*'Dockt ", '') }) -join ' | ')"
  if ($s -ne '0.8') { foreach ($w in [W]::All() | Where-Object { $_ -match 'DocktDesk' }) { if ($w -match "'([^']*)' (-?\d+),(-?\d+) (\d+)x(\d+)") { $n, $l, $t, $ww, $hh = $Matches[1], [int]$Matches[2], [int]$Matches[3], [int]$Matches[4], [int]$Matches[5]
        Press ($l + [int]($ww * 0.5)) ($t + 14) 1500; $q = @([W]::All() | Where-Object { $_.Contains("'$n'") })[0]; if ($q -match "' (-?\d+),(-?\d+) (\d+)x(\d+)") { Small "$g-$s-press-$($n -replace '\W', '_')" ([int]$Matches[1]) ([int]$Matches[2]) ([int]$Matches[3]) ([int]$Matches[4]) 1 }; Point 960 1000; Say '{ESC}' 900; Press 30 700 900 } } }
}
Right 1000 200 1200; Shot "$g-menu"; Say '{ESC}'
Crashes; exit 0
