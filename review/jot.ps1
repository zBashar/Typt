# Writing on the desktop: the note, the to-do list, the world clock's city, the timer, by hand and keyboard, with long, Arabic and pasted text; what is left after leaving and after a restart.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
DocktOff; Remove-Item "$DF\note.txt", "$DF\todo.txt", "$DF\world.txt" -ErrorAction SilentlyContinue
[IO.File]::WriteAllLines("$DF\desk.txt", [string[]]("notes`t200`t120`t2", "todo`t640`t120`t2", "world`t1080`t120`t2", "timer`t1480`t120`t2", "calendar`t200`t560`t2", "prayer`t640`t560`t2")); DocktOn; Shot "$g-rest"
function Card($n) { $w = @([W]::All() | Where-Object { $_ -match 'DocktDesk' })[$n]; if ($w -match "' (-?\d+),(-?\d+) (\d+)x(\d+)") { [pscustomobject]@{ X = [int]$Matches[1]; Y = [int]$Matches[2]; W = [int]$Matches[3]; H = [int]$Matches[4]; T = $w } } }
$cards = 0..5 | ForEach-Object { Card $_ } | Where-Object { $_ } | Sort-Object Y, X; $cards | ForEach-Object { Note $_.T }
function Files($t) { foreach ($f in 'note.txt', 'todo.txt', 'world.txt', 'timer.txt') { $x = Get-Content "$DF\$f" -Raw -Encoding UTF8 -ErrorAction SilentlyContinue; if ($x) { Note "$t $f [$($x.Length)]: $($x.Substring(0, [math]::Min(260, $x.Length)) -replace "`r", '\r' -replace "`n", '\n' -replace "`t", '\t')" } } }
function See($n) { Small "$g-$n" 180 100 1740 900 0.6 }
$c = $cards | Where-Object { $_.Y -lt 400 }; $c0, $c1, $c2, $c3 = $c
Press ($c0.X + $c0.W / 2) ($c0.Y + $c0.H / 2) 800; Paste 'Call the printer' 400; Say '{ENTER}' 300; Paste 'قائمة دون الجديدة قبل الظهر' 400; Say '{ENTER}' 300; Paste ('a long line that has to wrap ' * 12) 600; See 'note'; Say '^a' 300; Say '^c' 300; Note "copied: $((Get-Clipboard -Raw).Length)"; Say '{END}' 300; Say '^z' 500; See 'note-undo'; Press 960 700 900; Files 'after the note'
Press ($c1.X + $c1.W / 2) ($c1.Y + $c1.H - 30) 800; See 'todo-open'; Paste 'Order beans' 300; Say '{ENTER}' 500; Paste 'اطلب الأكواب' 300; Say '{ENTER}' 500; Paste "one`r`ntwo`r`nthree" 300; Say '{ENTER}' 500; Paste ('very long thing to do ' * 20) 300; Say '{ENTER}' 500; foreach ($i in 1..9) { Say "thing $i{ENTER}" 250 }; See 'todo'; Files 'after the list'
Press ($c1.X + 28) ($c1.Y + 70) 900; See 'todo-done'; Files 'after a tick'; Right ($c1.X + 90) ($c1.Y + 70) 1000; Shot "$g-todo-menu"; Say '{ESC}' 500
Press ($c2.X + $c2.W / 2) ($c2.Y + $c2.H / 2) 900; See 'world-open'; Say 'riyad' 1500; See 'world-typed'; Say '{ENTER}' 900; Files 'after the world'
Press ($c3.X + $c3.W / 2) ($c3.Y + $c3.H / 2) 900; See 'timer'; Say '{ESC}'; Press 960 700; Shot "$g-end"; DocktOff; DocktOn; Shot "$g-again"; Files 'after a restart'
Crashes; exit 0
