# Dockt: a window carried sideways at the very top, and the widgets pressed one by one.
. "$PSScriptRoot\common.ps1"
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
Add-Type -Namespace U -Name S -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfo(uint a,uint b,string c,uint d);'
[void][U.S]::SystemParametersInfo(0x25, 1, $NUL, 3)
$dir = "$env:LOCALAPPDATA\Dockt"; $f = "$dir\settings.txt"
foreach ($n in 'Kept', 'Snipt', 'Typt') { Install $n 'latest' }
$zip = "$env:TEMP\d.zip"; Invoke-WebRequest "https://api.github.com/repos/zBashar/Dockt/actions/artifacts/$env:DOCKT/zip" -Headers @{ Authorization = "Bearer $env:GH_TOKEN" } -OutFile $zip; Expand-Archive $zip "$env:TEMP\d" -Force
$p = Start-Process (Get-ChildItem "$env:TEMP\d" -Recurse -Filter Dockt-Setup.exe | Select-Object -First 1).FullName '/quiet', '/default' -PassThru; [void]$p.WaitForExit(120000); Start-Sleep 14
if (-not (Get-Process Dockt -ErrorAction SilentlyContinue)) { Note 'STOP: Dockt does not run'; exit 1 }
Note "Dockt $((Get-Item "$env:ProgramFiles\Dockt\Dockt.exe").VersionInfo.ProductVersion)"
Say '{ESC}'; Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }
function Off { Get-Process Dockt -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2 }
function On { Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9 }
function Put($pairs) { $t = @(Get-Content $f | Where-Object { $l = $_; -not ($pairs | Where-Object { $l.StartsWith(($_ -split '=')[0] + '=') }) }) + $pairs; [IO.File]::WriteAllLines($f, [string[]]$t) }
function Box($h) { $r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$r); $r }
function Where-Is($h) { $r = Box $h; "$($r.l),$($r.t) $($r.r-$r.l)x$($r.b-$r.t)" }
Off; Put 'tiling=1'; On
Folder "$env:SystemDrive\Windows"; $kept = [W]::GetForegroundWindow()
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"; '<!doctype html><title>Dune</title><body style="margin:0;background:#c96"><h1 style="margin:40px">Dune Coffee</h1>' | Out-File "$env:TEMP\dune.html"
Start-Process $edge '--no-first-run', '--no-default-browser-check', "--user-data-dir=$env:TEMP\edge", '--new-window', "file:///$($env:TEMP -replace '\\','/')/dune.html"; Start-Sleep 9; $web = [W]::GetForegroundWindow()
Start-Process notepad; Start-Sleep 4; $pad = [W]::GetForegroundWindow(); Shot 'tiled'
# Slowly along one height, there and back, without letting go; where the others stand is noted on the way.
function Along($name, $h, $down) { Section "$name, mouse $down px under the top of the window"; [void][W]::SetForegroundWindow($h); Start-Sleep 1; $r = Box $h; $x = $r.l + ($r.r - $r.l) * 0.6; $y = $r.t + $down; $to = $(if ($x -lt 960) { 1720 } else { 200 }); $rest = [W[]]@()
  $all = @{ kept = $kept; web = $web; pad = $pad }; $say = { ($all.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name) $(Where-Is $_.Value)" }) -join ' | ' }; Note "before: $(& $say)"
  Point $x $y; [W]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 80; $last = ''
  foreach ($k in 1..240) { $q = $(if ($k -le 120) { $k / 120 } else { (240 - $k) / 120 }); $mx = [int]($x + ($to - $x) * $q); [void][W]::SetCursorPos($mx, [int]$y); [W]::mouse_event(1, 0, 0, 0, $Z); Start-Sleep -Milliseconds 16
    $o = ($all.GetEnumerator() | Where-Object { $_.Value -ne $h } | Sort-Object Name | ForEach-Object { "$($_.Name) at $([int]((Box $_.Value).l / 40) * 40),$([int]((Box $_.Value).t / 40) * 40)" }) -join ', '
    if ($k % 20 -eq 0 -and $o -ne $last) { Note "  mouse at $mx,$([int]$y): $o"; $last = $o }; if ($k -eq 120) { Shot "$name-mid"; Start-Sleep -Milliseconds 500; $o = ''; } }
  [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 2; Note "after there and back: $(& $say)" }
Along 'kept-title' $kept 14; Along 'kept-rim' $kept 3; Along 'web-title' $web 10; Along 'pad-title' $pad 12; Shot 'carried'
foreach ($h in $kept, $web, $pad) { [void][W]::PostMessage($h, 0x10, $Z, $Z) }; Start-Sleep 3
Section 'the widgets'
$names = 'clock', 'calendar', 'weather', 'song', 'pc', 'todo', 'timer', 'stopwatch', 'world', 'notes', 'prayer', 'sky', 'cells', 'photo'
function State { Remove-Item "$dir\desk-state.txt" -ErrorAction SilentlyContinue; [void][W]::PostMessage([W]::FindWindow('DocktDesk', $NUL), 0x806E, $Z, $Z); [void](Until 3 { Test-Path "$dir\desk-state.txt" }); Start-Sleep -Milliseconds 80; Get-Content "$dir\desk-state.txt" -ErrorAction SilentlyContinue }
function Notch { [W]::IsWindowVisible([W]::FindWindow('DocktSheet', $NUL)) }
function Cards { (State) -match '^widget ' }
function Rest { (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 1 }
foreach ($g in 'en', 'ar') {
  Off; Put 'tiling=0', "language=$g", 'town=Riyadh'; $n = 0; [IO.File]::WriteAllLines("$dir\desk.txt", [string[]]($names | ForEach-Object { "$_`t$(1572 - 372 * [math]::Floor($n / 5))`t$(60 + 186 * ($n % 5))`t2"; $n += $(if ($_ -in 'calendar', 'todo', 'notes') { 2 } else { 1 }) })); On; Rest; Point 200 600; Shot "widgets-$g"
  if ($g -eq 'en') { State | Select-Object -First 60 | ForEach-Object { Note "  $_" } }
  foreach ($c in $names) { $l = (Cards) -match "^widget $c " | Select-Object -First 1; if (-not $l) { Note "$c is not there"; continue }; $q = $l -split ' '; $was = (Cards) -join ';'; $front = Front
    foreach ($spot in @(0.5, 0.5), @(0.5, 0.88), @(0.14, 0.16)) { $now = ((Cards) -match "^widget $c " | Select-Object -First 1) -split ' '; Press ([int]($q[2]) + ([int]$q[4] - [int]$q[2]) * $spot[0]) ([int]($q[3]) + ([int]$q[5] - [int]$q[3]) * $spot[1]) 1100; $o = Notch; $mine = ((Cards) -match "^widget $c " | Select-Object -First 1); if ($o -or (Front) -ne $front -or $mine -ne $l) { Note "$g $c pressed at $($spot -join '/'): notch open $o, card $mine (was $l), front $(Front)" }; if ($spot[0] -eq 0.5 -and $spot[1] -eq 0.5 -and $c -in 'sky', 'pc') { Shot "$g-$c-grown" }; if ($o) { Shot "$g-$c-notch"; Say '{ESC}' }
      Press 200 600 900 }
    if (((Cards) -join ';') -ne $was) { Note "$g ${c}: the cards do not stand as before: $((Cards) -join ' ')" } }
  Shot "widgets-$g-after"; Seen }
exit 0
