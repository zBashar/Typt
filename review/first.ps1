# The first minutes of someone who never saw Dockt: the first start second by second, then every right click and every menu line of the dock.
. "$PSScriptRoot\common.ps1"; Fresh
DocktOff; Get-ChildItem $DF -Exclude 'version.txt' | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue; Remove-Item "$env:LOCALAPPDATA\Kashkool Kit" -Recurse -Force -ErrorAction SilentlyContinue
Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; foreach ($i in 1..12) { Start-Sleep -Milliseconds 700; Shot ('start-{0:00}' -f $i) }
Seen
function Menus($n, $x, $y) { Right $x $y 1300; Small "menu-$n" ([math]::Max(0, [math]::Min(1120, $x - 400))) ([math]::Max(0, [math]::Min(380, $y - 500))) 800 700 1; $p = @(Parts 'DocktMenu'); Note "menu ${n}: $(($p | ForEach-Object { "$($_.Kind)/$($_.Name)" }) -join ' | ')"; Say '{ESC}' 700 }
[W]::All() | Where-Object { $_ -match '^Dockt ' } | ForEach-Object { Note $_ }
$bar = @(Parts 'DocktBar'); Note "bar parts: $(($bar | ForEach-Object { "$($_.Name)@$($_.X),$($_.Y)" }) -join ' | ')"
Menus 'desktop' 1500 500; Menus 'notch' 960 26; foreach ($x in 798, 838, 878, 918, 960, 1000, 1040, 1080, 1120) { Point $x 1040; Start-Sleep -Milliseconds 900; Small "hover-$x" 560 780 800 300 1; Menus "dock-$x" $x 1040 }
Press 960 26 1800; Shot 'notch-first'; foreach ($y in 100, 200, 300) { Point 960 $y }; Say '{ESC}' 900
With @() 0x5B 1800; Shot 'start-first'; Say 'ghost of a file' 1800; Shot 'nothing-found'; Say '{ESC}' 600; Say '{ESC}' 600
With @(0x5B) 0x4C 100; Start-Sleep 1; Shot 'after-lock-key'
foreach ($k in @(0x5B, 0x41, 'win-a'), @(0x5B, 0x4E, 'win-n'), @(0x5B, 0x58, 'win-x'), @(0x5B, 0x54, 'win-t'), @(0x5B, 0x31, 'win-1'), @(0x5B, 0x42, 'win-b'), @(0x5B, 0x09, 'win-tab'), @(0x5B, 0x57, 'win-w'), @(0x5B, 0x49, 'win-i'), @(0x5B, 0xBE, 'win-dot'), @(0x5B, 0x52, 'win-r')) { With @($k[0]) $k[1] 2500; Shot $k[2]; Note "$($k[2]): front $(Front)"; Say '{ESC}' 900; if ($k[2] -eq 'win-i') { Get-Process SystemSettings -ErrorAction SilentlyContinue | Stop-Process -Force } }
Crashes; exit 0
