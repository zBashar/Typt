# Names for a style of one's own: odd signs, very long, taken, only spaces; then what the other three apps show.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
function Mine($n) { Get-Content "$env:LOCALAPPDATA\Kashkool Kit\own.txt" -Encoding utf8 -ErrorAction SilentlyContinue | ForEach-Object { Note "$n kept: $($_.Substring(0, [math]::Min(150, $_.Length)))" } }
function All { @(Parts 'DocktEdit') | Where-Object { $_.Name } }
function Spot($match) { foreach ($k in 1..16) { $p = All | Where-Object { $_.Name -match $match } | Select-Object -Last 1; $e = Rect ([W]::FindWindow('DocktEdit', $NUL)); if ($p -and $p.Y -gt $e.t + 60 -and $p.Y -lt $e.b - 30) { return $p }; Wheel ([int](($e.l + $e.r) / 2 + 150)) ([int](($e.t + $e.b) / 2)) $(if ($p -and $p.Y -le $e.t + 60) { 2 } else { -2 }) } }
DocktPage 1; Start-Sleep 1; $s = Spot '^(See-through|الشفافية)'; if ($s) { Press ($s.X + 60) $s.Y 900 }
$save = Spot '^(Save|حفظ)'; Note "save: $($save.Name)@$($save.X),$($save.Y)"; Shot "$g-before"
Note "near: $((All | Where-Object { [math]::Abs($_.Y - $save.Y) -lt 60 } | ForEach-Object { "$($_.Kind):$($_.Name)@$($_.X),$($_.Y) $($_.W)x$($_.H)" }) -join ' | ')"
$field = All | Where-Object { [math]::Abs($_.Y - $save.Y) -lt 40 -and $_.Kind -match 'Edit|edit|Field' } | Select-Object -First 1; if (-not $field) { $field = All | Where-Object { [math]::Abs($_.Y - $save.Y) -lt 40 -and $_.Name -notmatch '^(Save|حفظ)' } | Sort-Object W -Descending | Select-Object -First 1 }; Note "field: $($field.Name) at $($field.X),$($field.Y)"
$k = 0; foreach ($t in 'DUNE', 'DUNE; base=Mac = "x" | <b>', '   ', 'dune', ('A very long name for a style ' * 5), 'ديون الليل 🌙', 'DUNE') { $k++; $v = Spot '^(Save|Saved|حفظ|حُفظ|تم الحفظ)'; if (-not $v) { Note "no save button any more"; $y = $field.Y } else { $y = $v.Y }; Press $field.X $y 500; Say '^a' 300; Paste $t 600; $shown = $v; if ($v) { Press $v.X $v.Y 1300 } else { Say '{ENTER}' 1300 }; Small "$g-name-$k" 0 0 1920 1080 0.5; Mine "$k [$($t.Substring(0, [math]::Min(20, $t.Length)))]" }
Say '{ESC}'; Start-Sleep 1; Start-Process "$env:ProgramFiles\Kept\Kept.exe"; Start-Sleep 4; Say '^,' 1500; Shot "$g-kept"; Crashes; Which; exit 0
