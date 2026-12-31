# Dockt's tiling keys: an old installation is updated, the keys work, Ctrl+Alt stays with the programs, the Windows key alone.
. "$PSScriptRoot\common.ps1"
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
Add-Type -Namespace U -Name S -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfo(uint a,uint b,string c,uint d);'
[void][U.S]::SystemParametersInfo(0x25, 1, $NUL, 3)
$f = "$env:LOCALAPPDATA\Dockt\settings.txt"
function Keys($t) { Note "$t $((Get-Content $f | Where-Object { $_ -match '^(tile_keys|win_keys|tiling)=' }) -join '  ')" }
function Off { Get-Process Dockt -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2 }
function On { Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9 }
function Put($pairs) { $t = @(Get-Content $f | Where-Object { $l = $_; -not ($pairs | Where-Object { $l.StartsWith(($_ -split '=')[0] + '=') }) }) + $pairs; [IO.File]::WriteAllLines($f, [string[]]$t) }
function Ver { (Get-Item "$env:ProgramFiles\Dockt\Dockt.exe").VersionInfo.ProductVersion }
function Free($m, $k) { $ok = [W]::RegisterHotKey($Z, 91, $m, $k); if ($ok) { [void][W]::UnregisterHotKey($Z, 91) }; $ok }
function Held($m) { -join (@(65..90 + 48..57 | Where-Object { -not (Free $m $_) } | ForEach-Object { [char]$_ + ' ' }) + @(@{37 = 'Left'; 38 = 'Up'; 39 = 'Right'; 40 = 'Down'; 13 = 'Enter'; 187 = 'Plus'; 189 = 'Minus'; 36 = 'Home' }.GetEnumerator() | Where-Object { -not (Free $m $_.Key) } | ForEach-Object { $_.Value + ' ' })) }
function Box($h) { $r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$r); $r }
function Where-Is($h) { $r = Box $h; "$($r.l),$($r.t) $($r.r-$r.l)x$($r.b-$r.t)" }
function Finder { [W]::IsWindowVisible([W]::FindWindow('DocktFind', $NUL)) }
foreach ($n in 'Kept', 'Snipt', 'Typt') { Install $n 'latest' }
Note "taken with Ctrl+Alt before Dockt: $(Held 3); Ctrl+Alt+Shift: $(Held 7)"
Section 'an older installation'
Install 'Dockt' 'test'; Start-Sleep 10; Note "Dockt $(Ver)"; Off; Put 'tiling=1'; On
Note "old version takes with Ctrl+Alt: $(Held 3); Ctrl+Alt+Shift: $(Held 7)"; Keys 'before:'
# one key chosen by the person: next layout becomes Ctrl+Alt+G
Off; $l = (Get-Content $f | Where-Object { $_ -match '^tile_keys=' }) -replace '3\+76', '3+71'; Put $l; On; Keys 'one chosen:'
Section 'updated'
$zip = "$env:TEMP\d.zip"; Invoke-WebRequest "https://api.github.com/repos/zBashar/Dockt/actions/artifacts/$env:DOCKT/zip" -Headers @{ Authorization = "Bearer $env:GH_TOKEN" } -OutFile $zip; Expand-Archive $zip "$env:TEMP\d" -Force
$p = Start-Process (Get-ChildItem "$env:TEMP\d" -Recurse -Filter Dockt-Setup.exe | Select-Object -First 1).FullName '/quiet', '/default' -PassThru; [void]$p.WaitForExit(120000); Start-Sleep 12
if (-not (Get-Process Dockt -ErrorAction SilentlyContinue)) { Note 'Dockt was not running after the update'; On }
Note "Dockt $(Ver)"; Note "Ctrl+Alt taken: $(Held 3); with Shift: $(Held 7); Win+Alt: $(Held 9); Win+Ctrl+Alt: $(Held 11); Win+Alt+Shift: $(Held 13)"; Keys 'file:'
Off; $l = (Get-Content $f | Where-Object { $_ -match '^tile_keys=' }) -replace '3\+71', '9+78'; Put $l; On; Keys 'with the usual ones:'; Off; On; Keys 'started again:'
Say '{ESC}'; Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }
Section 'the keys'
@'
Add-Type -AssemblyName System.Windows.Forms
foreach ($n in 'DUNE one', 'DUNE two') { $w = New-Object Windows.Forms.Form; $w.Text = $n; $w.Width = 700; $w.Height = 600; $w.KeyPreview = $true; $w.Add_KeyDown({ param($s, $e) "$($s.Text): $($e.KeyData)" | Out-File "$env:TEMP\heard.txt" -Append }); $w.Show() }
[Windows.Forms.Application]::Run()
'@ | Out-File "$env:TEMP\forms.ps1"
$shop = Start-Process pwsh '-NoProfile', '-WindowStyle', 'Hidden', '-File', "$env:TEMP\forms.ps1" -PassThru
[void](Until 20 { [W]::FindWindow($NUL, 'DUNE two') -ne $Z }); Start-Sleep 5; $a = [W]::FindWindow($NUL, 'DUNE one'); $b = [W]::FindWindow($NUL, 'DUNE two')
function Two($t) { Note "$t | one $(Where-Is $a) | two $(Where-Is $b) | front $(Front) | search $(Finder)" }
[void][W]::SetForegroundWindow($a); Start-Sleep 1; Two 'at rest'; Shot 'keys-rest'
$toB = $(if ((Box $a).l -lt (Box $b).l) { 39 } else { 37 }); $toA = 76 - $toB
With 0x5B, 0x11, 0x12 $toB 1200; Two 'Win+Ctrl+Alt+arrow'
With 0x5B, 0x12, 0x10 $toA 1500; Two 'Win+Alt+Shift+arrow'
With 0x5B, 0x12 0x4F 1500; Two 'Win+Alt+O'; Shot 'keys-out'; With 0x5B, 0x12 0x4F 1500; Two 'and again'
With 0x5B, 0x12 0x4E 1500; Two 'Win+Alt+N'; With 0x5B, 0x12 0x4E 1500; Two 'Win+Alt+N'; Shot 'keys-layout'
With 0x5B, 0x12 0x24 1500; Two 'Win+Alt+Home'; With 0x5B, 0x12 0xBB 1500; Two 'Win+Alt+plus'; With 0x5B, 0x12 0xBD 1500; Two 'Win+Alt+minus'
Remove-Item "$env:TEMP\heard.txt" -ErrorAction SilentlyContinue
foreach ($k in 0x46, 0x4C, 0x54, 0x0D, 0x25, 0xBB) { With 0x11, 0x12 $k 400 }; foreach ($k in 0x25, 0x27) { With 0x11, 0x12, 0x10 $k 400 }
Two 'after the Ctrl+Alt keys'; Get-Content "$env:TEMP\heard.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -notmatch 'ControlKey|Menu|ShiftKey' } | ForEach-Object { Note "  program heard $_" }
With 0x5B, 0x12 0x5A 2500; Two 'Win+Alt+Z'; Note "while off, taken: Win+Alt $(Held 9); Win+Ctrl+Alt $(Held 11); Win+Alt+Shift $(Held 13)"; With 0x5B, 0x12 0x5A 2500; Two 'on again'
Section 'a key another app holds'
Off; [void][W]::RegisterHotKey($Z, 5, 9, 0x4E); On; foreach ($g in 'en', 'ar') { if ($g -eq 'ar') { Off; Put 'language=ar'; On }; DocktPage 10; Start-Sleep 1; Shot "taken-$g"; Wheel 960 700 -30; Shot "taken-$g-down" }; [void][W]::UnregisterHotKey($Z, 5); [void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x10, $Z, $Z)
Section 'the Windows key alone'
function Alone($t, $n) { $all = foreach ($i in 1..$n) { [void][W]::SetForegroundWindow($a); Start-Sleep -Milliseconds 700; [W]::keybd_event(0x5B, 0, 0, 0); Start-Sleep -Milliseconds 50; $c = [Diagnostics.Stopwatch]::StartNew(); [W]::keybd_event(0x5B, 0, 2, 0); $ok = $false; while ($c.ElapsedMilliseconds -lt 3000) { if (Finder) { $ok = $true; break }; Start-Sleep -Milliseconds 3 }; $(if ($ok) { [int]$c.ElapsedMilliseconds } else { 'NEVER' }); Start-Sleep -Milliseconds 500; Say '{ESC}' 700; if (Finder) { Say '{ESC}' 700 } }; Note "${t}: search seen after (ms) $($all -join ' ')" }
Alone 'quiet' 12
$busy = 1..([Environment]::ProcessorCount) | ForEach-Object { Start-ThreadJob { $e = [DateTime]::Now.AddSeconds(35); while ([DateTime]::Now -lt $e) { } } -ThrottleLimit 16 }
Alone 'every core busy' 12
Seen; exit 0
