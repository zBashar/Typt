# What is new in Dockt 1.0.2, by hand: Windows+X and its menu by keyboard, Windows+1 to 9 pressed once, twice and with Shift, right clicks on the dock, arrows in a layout, tasks and the month in the notch, search for plain things.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$ar = $g -eq 'ar'
function Dock { @(Parts 'DocktDock') | Where-Object { $_.Name } }
function Menu($n) { Note "${n}: $((@(Parts 'DocktMenu') | Where-Object Name | ForEach-Object Name) -join ' | ')"; Small "$g-$n" 0 0 1920 1080 0.45 }
Note "dock: $((Dock | ForEach-Object { "$($_.Name)@$($_.X),$($_.Y)" }) -join ' | ')"
With @(0x5B) 0x58 1200; Menu 'win-x'; Say '{DOWN}' 300; Say '{DOWN}' 300; Small "$g-win-x-down" 0 0 1920 1080 0.45; Say '{ENTER}' 3000; Note "second line by Enter: $(Front)"; Say '%{F4}' 800
With @(0x5B) 0x58 900; With @(0x5B) 0x58 900; Note "Windows+X twice: menu there $([W]::IsWindowVisible([W]::FindWindow('DocktMenu', $NUL)))"; Say '{ESC}' 500
With @(0x5B) 0x58 900; Press 300 400 800; Note "a press beside it: menu there $([W]::IsWindowVisible([W]::FindWindow('DocktMenu', $NUL)))"
foreach ($i in 1..3) { Start-Process notepad; Start-Sleep -Milliseconds 700 }; Start-Sleep 2; $d = @(Dock); $at = 0; foreach ($k in 0..($d.Count - 1)) { if ($d[$k].Name -match 'Notepad') { $at = $k } }; Note "after three notepads: $(($d | ForEach-Object Name) -join ' | ')"
foreach ($i in 1..9) { With @(0x5B) (0x30 + $i) 1800; Note "Windows+${i}: $(Front)"; if ($i -eq 5) { Small "$g-win-5" 0 0 1920 1080 0.4 }; Say '{ESC}' 300 }
foreach ($i in 1..9) { With @(0x5B) (0x30 + $i) 1200; Note "once more Windows+${i}: $(Front)" }; Small "$g-after-numbers" 0 0 1920 1080 0.4
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
foreach ($p in @(Dock)) { if ($p.Name -match '^(Recycle|سلة|Downloads|التنزيلات|Apps|All apps|Start|التطبيقات|كل التطبيقات|ابدأ|Kept)') { Right $p.X $p.Y 1000; Menu "right-$($p.Name -replace '[^a-zA-Z]', '')-$($p.X)"; Say '{ESC}' 400 } }
Add-Content "$env:TEMP\old.txt" 'x'; (New-Object -ComObject Shell.Application).Namespace(10).MoveHere("$env:TEMP\old.txt", 4); Start-Sleep 3
$b = Dock | Where-Object { $_.Name -match '^(Recycle|سلة)' } | Select-Object -First 1; Right $b.X $b.Y 1000; $e = @(Parts 'DocktMenu') | Where-Object { $_.Name -match '^(Empty|إفراغ|أفرغ)' } | Select-Object -First 1; Note "emptying: $($e.Name)"; if ($e) { Press $e.X $e.Y 2500; Shot "$g-emptying"; Note "after: front $(Front); in the bin $((New-Object -ComObject Shell.Application).Namespace(10).Items().Count)" }; Say '{ESC}' 500
Point 960 12; Start-Sleep 1; Press 960 12 1500; Shot "$g-notch"; $n = @(Parts 'DocktNotch') | Where-Object Name; Note "notch: $(($n | ForEach-Object { "$($_.Name)@$($_.X),$($_.Y)" }) -join ' | ')"
foreach ($w in @('tasks', '^(Tasks|To-do|To do|المهام|مهام)'), @('month', '^(Calendar|Today|Month|التقويم|اليوم|الشهر)')) { $t = @(Parts 'DocktNotch') | Where-Object { $_.Name -match $w[1] } | Select-Object -First 1; Note "$($w[0]): $($t.Name) $($t.Kind)"; if ($t) { Press $t.X $t.Y 1500; Shot "$g-notch-$($w[0])"; if ($w[0] -eq 'tasks') { Say 'buy beans for DUNE' 400; Say '{ENTER}' 600; Paste "print the menu`r`nاتصل بالمورد`r`ncall 966" 500; Say '{ENTER}' 700; Shot "$g-notch-tasks-typed"; Note "tasks: $((@(Parts 'DocktNotch') | Where-Object Name | ForEach-Object Name | Select-Object -First 25) -join ' | ')" } } }; Say '{ESC}'; Say '{ESC}'
foreach ($q in $(if ($ar) { 'سلة المحذوفات', 'الوضع الداكن', 'سكون', 'example.com', 'C:\Windows', 'المفكرة', 'محرر السجل', 'الحاسبة', 'لوحة المفاتيح' } else { 'recycle bin', 'dark mode', 'sleep', 'example.com', 'C:\Windows', 'regedit', 'cmd', 'charmap', 'taskmgr', 'services', 'winver', 'color', 'autohide', 'wifi', 'shut down' })) { With @() 0x5B 1000; Paste $q 1300; Small "$g-find-$($q -replace '[^a-zA-Z0-9]', '')$([math]::Abs($q.GetHashCode()) % 1000)" 600 0 720 620 0.6; Say '{ESC}' 300; Say '{ESC}' 300 }
Get-Process explorer, Kept -ErrorAction SilentlyContinue | Out-Null; Crashes; Which; exit 0
