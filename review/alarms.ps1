# Dockt: an alarm that rings, several docks, the dock at the sides.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$dir = "$env:LOCALAPPDATA\Dockt"; $f = "$dir\settings.txt"; $app = "$env:ProgramFiles\Dockt\Dockt.exe"
function Again($set) { Get-Process Dockt -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2; $k = ($set | ForEach-Object { ($_ -split '=')[0] }); $t = @(Get-Content $f | Where-Object { ($_ -split '=')[0] -notin $k }) + $set; [IO.File]::WriteAllLines($f, [string[]]$t); Start-Process $app; Start-Sleep 8 }
Get-Process Dockt | Stop-Process -Force; Start-Sleep 2
$n = (Get-Date).AddMinutes(2); $m = $n.Hour * 60 + $n.Minute; $w = if ($g -eq 'ar') { 'اتصل بالمقهى واسأل عن موعد تسليم القوائم الجديدة قبل نهاية الأسبوع' } else { 'Call the coffee house and ask when the new menus will be delivered before the week ends' }
[IO.File]::WriteAllText("$dir\alarms.txt", "1`t$m`t0`t$w`t`r`n1`t420`t62`tDune`tnotepad.exe`r`n0`t0`t0`t`t`r`n1`t1439`t127`t`t`r`n")
Start-Process $app; Start-Sleep 8; DocktPage 16; Shot "$g-alarms"; Press 760 395 1500; Shot "$g-alarm-open"; [void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x10, $Z, $Z)
Point 300 700; [void](Until 120 { (Get-Date).Minute -eq $n.Minute }); Start-Sleep 3; Shot "$g-ring"; Start-Sleep 5; Shot "$g-ring2"; Note "after the ring: $((Get-Content "$dir\alarms.txt") -join ' / ')"; Seen; Start-Sleep 20; Shot "$g-ring3"; Say '{ESC}'
if ($g -eq 'en') { Right 1163 1050 1200; Shot "$g-dockmenu"; Press 797 875 2500 } ; Shot "$g-docks2"; Section 'docks'; DocktPage 15; Shot "$g-docks-page"; Wheel 960 700 -30; Shot "$g-docks-page-b"; [void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x10, $Z, $Z); Seen
foreach ($s in 1, 2) { Again @("dock_side=$s"); Shot "$g-side$s"; Point $(if ($s -eq 1) { 45 } else { 1875 }) 540; Start-Sleep 1; Shot "$g-side$s-hover"; Right $(if ($s -eq 1) { 45 } else { 1875 }) 540 1200; Shot "$g-side$s-menu"; Say '{ESC}'; Point 960 700 }
Again @('dock_side=0', 'dock_size=80', 'dock_grow=220'); Point 960 1040; Start-Sleep 1; Shot "$g-huge"; Again @('dock_size=24', 'dock_grow=100', 'dock_gap=0'); Shot "$g-tiny"
Get-ChildItem "$env:LOCALAPPDATA\*\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $_ $(Get-Content $_ -Raw)" }; exit 0
