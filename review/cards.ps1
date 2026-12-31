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
function State { Remove-Item "$dir\desk-state.txt" -ErrorAction SilentlyContinue; [void][W]::PostMessage([W]::FindWindow('DocktDesk', $NUL), 0x806E, $Z, $Z); [void](Until 3 { Test-Path "$dir\desk-state.txt" }); Start-Sleep -Milliseconds 80; Get-Content "$dir\desk-state.txt" -ErrorAction SilentlyContinue }
function Notch { [W]::IsWindowVisible([W]::FindWindow('DocktSheet', $NUL)) }
function Cards { (State) -match '^widget ' }
function Rest { (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 1 }

function Zone($c, $w) { $hit = (State) -match "^zone $c $([regex]::Escape($w)) " | Select-Object -First 1; if (-not $hit) { Note "${c}: no $w"; return }; $q = $hit -split ' '; Press ([int]$q[4]) ([int]$q[5]) 1300 }
function Lay($name, $rows) { Section $name; Off; Put 'tiling=0', 'language=en', 'town=Riyadh'; [IO.File]::WriteAllLines("$dir\desk.txt", [string[]]($rows | ForEach-Object { $_ -replace ' ', "`t" })); On; Rest; Point 200 600; Note "before: $((Cards) -replace ' size.*' -replace 'widget ' -join ' | ')" }
function Try-Card($name, $c) { if ($c -eq 'sky') { Zone sky 'Sky 0' } else { Zone pc 'Page 1'; Start-Sleep 2; Zone pc 'App 0' }; Note "$c grown: $((Cards) -replace ' size.*' -replace 'widget ' -join ' | ') | notch $(Notch) | $((State) -match "^card $c " | Select-Object -First 1)"; Shot "$name-$c"; Press 200 600 1200; Note "$c shut: $((Cards) -replace ' size.*' -replace 'widget ' -join ' | ')" }
$full = 'clock 1572 60 2', 'calendar 1572 244 2', 'weather 1572 612 2', 'song 1572 796 2', 'world 1220 60 2', 'notes 1220 244 2', 'pc 1220 612 2', 'sky 1220 796 2'
Lay 'full columns, room at the left' $full; Try-Card 'full' 'sky'; Try-Card 'full' 'pc'
Lay 'one column, the last place free' @('clock 1572 60 2', 'weather 1572 244 2', 'pc 1572 428 2', 'sky 1572 612 2'); Try-Card 'room' 'sky'; Try-Card 'room' 'pc'
Lay 'one full column' @('clock 1572 60 2', 'weather 1572 244 2', 'pc 1572 428 2', 'song 1572 612 2', 'sky 1572 796 2'); Try-Card 'one' 'sky'; Try-Card 'one' 'pc'
Lay 'alone low down' @('sky 1000 780 2', 'pc 300 760 2'); Try-Card 'low' 'sky'; Try-Card 'low' 'pc'
Section 'a key another app holds'
Off; Put 'tiling=1'; [void][W]::RegisterHotKey($Z, 5, 9, 0x4E); [void][W]::RegisterHotKey($Z, 6, 13, 0x25)
foreach ($g in 'en', 'ar') { Off; Put "language=$g"; On; DocktPage 10; Start-Sleep 1; Wheel 960 700 -30; if ($g -eq 'en') { Press 762 796 1500 } else { Press 1068 794 1500 }; Shot "more-$g"; Wheel 960 700 -30; Shot "more-$g-down" }
exit 0
