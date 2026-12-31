# The open notch, part by part: every named part pressed once, what it is called before and after, and a picture.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }; DocktOff; Put @('town=Riyadh'); DocktOn
function Look($t) { Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' | ForEach-Object { Note "${t}: apps light $($_.AppsUseLightTheme), Windows light $($_.SystemUsesLightTheme)" } }
Look 'start'
function OpenN { Point 300 700; Start-Sleep -Milliseconds 700; Point 960 12; Start-Sleep 1; Press 960 12 1500 }
OpenN; Shot "$g-open"; $class = @('Dockt', 'DocktNotch') | Where-Object { @(Parts $_).Count -gt 3 } | Select-Object -First 1; $all = @(Parts $class) | Where-Object { $_.Name -and $_.Kind -ne 'Text' -and $_.Name -notmatch '^\d+$' }
Note "class $class, $($all.Count) parts: $(($all | ForEach-Object { "$($_.Kind):$($_.Name)@$($_.X),$($_.Y)" }) -join ' | ')"
Say '{ESC}'; $n = 0
foreach ($p in $all) { $n++; OpenN; Press $p.X $p.Y 1500; $now = @(Parts $class) | Where-Object { [math]::Abs($_.X - $p.X) -lt 4 -and [math]::Abs($_.Y - $p.Y) -lt 4 } | Select-Object -First 1; Note "$n [$($p.Name)] -> [$($now.Name)], front $(Front)"; Small "$g-t$('{0:d2}' -f $n)" 300 0 1320 760 0.4; Say '{ESC}' 400; Say '{ESC}' 400; Get-Process SystemSettings, Taskmgr -ErrorAction SilentlyContinue | Stop-Process -Force; if ($n -gt 30) { break } }
Look 'end'; OpenN; Shot "$g-after-all"; Crashes; Seen; Which; exit 0
