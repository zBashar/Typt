# A long day in a few minutes: every part of the four apps opened and closed many times. Does memory, or the number of handles, drawing objects and threads grow without end? Does anything stay behind on the screen, or get slow?
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class Ob { [DllImport("user32")] public static extern int GetGuiResources(IntPtr p, int f); }'
function Weigh($t) { Start-Sleep 4; $o = foreach ($n in 'Dockt', 'Kept', 'snipt', 'Typt') { foreach ($p in @(Get-Process $n -ErrorAction SilentlyContinue)) { "$n $($p.Id) $([int]($p.PrivateMemorySize64 / 1MB)) MB h$($p.HandleCount) gdi$([Ob]::GetGuiResources($p.Handle, 0)) user$([Ob]::GetGuiResources($p.Handle, 1)) t$($p.Threads.Count) cpu$([int]$p.TotalProcessorTime.TotalSeconds)" } }; Note "${t}: $($o -join ' | ')" }
$mid = [int]([W]::GetSystemMetrics(0) / 2); Start-Process notepad; Start-Process notepad; Start-Sleep 3
Weigh 'begin'
foreach ($round in 1..3) {
  foreach ($i in 1..25) { With @() 0x5B 250; Say 'no' 120; Say 'te' 200; Say '{ESC}' 60; Say '{ESC}' 260 }; Weigh "$round search 25"
  foreach ($i in 1..25) { Press $mid 12 350; Say '{ESC}' 200; Point 200 600; Start-Sleep -Milliseconds 250 }; Weigh "$round notch 25"
  foreach ($i in 1..3) { foreach ($n in 0..15) { [void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x803C, [IntPtr]$n, $Z); Start-Sleep -Milliseconds 350 }; Say '{ESC}' 500 }; Weigh "$round settings 48 pages"
  foreach ($i in 1..25) { [W]::keybd_event(0x12, 0, 0, 0); [W]::keybd_event(9, 0, 0, 0); [W]::keybd_event(9, 0, 2, 0); Start-Sleep -Milliseconds 200; [W]::keybd_event(0x12, 0, 2, 0); Start-Sleep -Milliseconds 250 }; Weigh "$round alt tab 25"
  $d = @(Parts 'DocktDock') | Where-Object Name; foreach ($i in 1..15) { $p = $d[1 + $i % 3]; Right $p.X $p.Y 250; Say '{ESC}' 150 }; Weigh "$round dock menus 15"
  foreach ($s in 'Mac', 'Aero', 'Clear', 'Linux', 'Liquid Glass', 'Frosted', 'Kashkool', 'Windows') { $n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); "look=$s`r`ncolour=`r`ndark=0`r`nstamp=$n`r`nby=Kept" | Out-File "$env:LOCALAPPDATA\Kashkool Kit\style.txt" -Encoding ascii; Start-Sleep -Milliseconds 1200 }; Weigh "$round eight styles"
  foreach ($i in 1..10) { Start-Process "$env:ProgramFiles\Kept\Kept.exe" "`"$env:SystemRoot`""; [void](Until 5 { (Front) -match 'KeptWindow' }); Say '%{F4}' 400 }; Weigh "$round Kept 10 windows"
  foreach ($i in 1..20) { With 0x10 0x20 300; Say 'dune' 200; Say '{ESC}' 120; Say '{ESC}' 200 }; Weigh "$round Typt 20"
  foreach ($i in 1..15) { With @(0x5B, 0x10) 0x53 350; Say '{ESC}' 250 }; Weigh "$round Snipt 15" }
Small "$g-end" 0 0 1920 1080 0.5; Seen; $t = [Diagnostics.Stopwatch]::StartNew(); With @() 0x5B 0; [void](Until 5 { [W]::IsWindowVisible([W]::FindWindow('DocktFind', $NUL)) }); Note "search after all this comes in $($t.ElapsedMilliseconds) ms"; Say '{ESC}'; Start-Sleep 30; Weigh 'after half a minute of rest'; Crashes; Which; exit 0
