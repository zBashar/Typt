# The maker of styles by hand: colours, every slider to its ends, names that are empty, odd, long and taken, twin, delete, undo, and how the rest of Dockt looks then.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$ar = $g -eq 'ar'; function L($e, $a) { if ($ar) { $a } else { $e } }
function Find1($name) { @(Parts 'DocktEdit') | Where-Object { $_.Name -eq $name -or $_.Name -like "$name,*" } | Select-Object -Last 1 }
function Go($name) { foreach ($k in 1..14) { $p = Find1 $name; if (-not $p) { Note "no part named $name"; return }; $e = Rect ([W]::FindWindow('DocktEdit', $NUL)); if ($p.Y -gt $e.t + 70 -and $p.Y -lt $e.b - 40 -and $p.H -gt 2) { return $p }; Wheel ([int](($e.l + $e.r) / 2 + 150)) ([int](($e.t + $e.b) / 2)) $(if ($p.Y -gt $e.b - 40 -or $p.H -le 2) { -2 } else { 2 }); Start-Sleep -Milliseconds 700 }; $p }
function Tick($name, $wait = 900) { $p = Go $name; if ($p) { Press $p.X $p.Y $wait } }
function Mine { Get-Content "$env:LOCALAPPDATA\Kashkool Kit\own.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "kept: $_" } }
function Worn { Note "worn: $((Get-Content "$env:LOCALAPPDATA\Kashkool Kit\style.txt" -ErrorAction SilentlyContinue) -join ' ; ') / $((Get-Content "$DF\settings.txt" | Where-Object { $_ -match '^(made|look|wears)' }) -join ' ; ')" }
DocktPage 1; Shot "$g-page"; $all = @(Parts 'DocktEdit') | Select-Object -Skip 19; Note "parts: $(($all | ForEach-Object { "$($_.Kind):$($_.Name) $($_.X),$($_.Y) $($_.W)x$($_.H)" }) -join ' | ')"
foreach ($n in @(@('See-through', 'الشفافية'), @('Corners', 'الزوايا'), @('Shadow', 'ظل'), @('Glow', 'التوهج'))) { $p = Go (L $n[0] $n[1]); if ($p) { Press ($p.X + [int]($p.W / 2) - 70) $p.Y 700 } }
Shot "$g-knobs"; Worn
$name = L 'Name' 'الاسم'; $save = L 'Save' 'حفظ'
Tick $save; Shot "$g-save-empty"; Mine
foreach ($t in 'DUNE; base=Mac = "x"', 'DUNE', ('A very long name for a style of my own ' * 4)) { Tick $name; Say '^a' 300; Paste $t 700; Tick $save 1200; Note "after saving [$($t.Substring(0, [math]::Min(24, $t.Length)))]"; Mine }; Shot "$g-saved"
Tick $name; Say '^a' 300; Paste 'DUNE' 600; Shot "$g-taken"; Tick $save 1200; Mine; Shot "$g-taken-saved"
Tick (L 'Delete style' 'حذف النمط') 1300; Shot "$g-deleted"; Mine; $u = Go (L 'Undo' 'تراجع'); if ($u) { Press $u.X $u.Y 1300 }; Mine; Worn; Shot "$g-undone"
Say '{ESC}'; Say '{ESC}'; With @() 0x5B 1500; Say 'note' 1500; Shot "$g-search"; Say '{ESC}'; Say '{ESC}'; Point 960 12; Start-Sleep 1; Press 960 12 1500; Shot "$g-notch"
Crashes; exit 0
