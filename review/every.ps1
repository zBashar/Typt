# Every switch and every choice in Dockt's settings: pressed, what it writes, a picture, pressed back.
param($pages = @(8, 11, 12, 1, 2, 13), $g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
function State { $o = @{}; foreach ($n in 'settings.txt', 'desk.txt', 'desk-look.txt') { $(if (Test-Path "$env:LOCALAPPDATA\Dockt\$n") { [IO.File]::ReadAllLines("$env:LOCALAPPDATA\Dockt\$n") }) | ForEach-Object { $i = $_.IndexOf('='); if ($i -gt 0) { $o[$_.Substring(0, $i)] = $_.Substring($i + 1) } else { $o["$n $_"] = 'line' } } }; $o }
function Changed($a, $b) { ((@($a.Keys) + @($b.Keys)) | Select-Object -Unique | Where-Object { $a[$_] -ne $b[$_] -and $_ -notmatch 'kit_seen|language_seen' } | Sort-Object | ForEach-Object { "$_`: $("$($a[$_])".PadRight(0) -replace '^(.{50}).*', '$1..') > $("$($b[$_])" -replace '^(.{50}).*', '$1..')" }) -join '; ' }
function Cut($t) { "$t" -replace '[^\p{L}\p{N} ]', '' -replace '^(.{24}).*', '$1' -replace ' ', '_' }
$win = { Rect ([W]::FindWindow('DocktEdit', $NUL)) }
Note "file: $((State).Count) lines"
foreach ($page in $pages) {
  DocktPage ($page + 1); $r = & $win; Section "page $page"; $done = @{}; $dry = 0; $side = if ($g -eq 'en') { @(($r.l + 200), $r.r) } else { @($r.l, ($r.r - 200)) }
  for ($round = 0; $round -lt 14 -and $dry -lt 2; $round++) {
    $new = 0; $seen = @(Parts 'DocktEdit' | Where-Object { $_.W -gt 4 -and $_.H -gt 4 -and $_.X -gt $side[0] -and $_.X -lt $side[1] -and $_.Y -gt $r.t + 50 -and $_.Y -lt $r.b - 12 })
    if ($round -eq 0) { Note "parts: $(($seen | ForEach-Object { "$($_.Kind)/$($_.Name)=$($_.On)" }) -join ' | ')" }
    foreach ($p in $seen | Where-Object { $_.Kind -match 'CheckBox|Radio' }) {
      $id = "$($p.Kind)/$($p.Name)"; if ($done[$id]) { continue }; $done[$id] = 1; $new++
      $now = @(Parts 'DocktEdit' | Where-Object { "$($_.Kind)/$($_.Name)" -eq $id -and $_.W -gt 4 -and $_.Y -gt $r.t + 50 -and $_.Y -lt $r.b - 12 })[0]; if (-not $now) { Note "GONE $id"; continue }
      $was = if ($p.Kind -match 'Radio') { $group = ($p.Name -split ':')[0]; @(Parts 'DocktEdit' | Where-Object { $_.Kind -match 'Radio' -and ($_.Name -split ':')[0] -eq $group -and $_.On -eq 'True' })[0] }
      $a = State; Press $now.X $now.Y 1300; $b = State; $then = @(Parts 'DocktEdit' | Where-Object { "$($_.Kind)/$($_.Name)" -eq $id })[0]
      $d = Changed $a $b; Small "$g-p$page-$(Cut $p.Name)"
      $back = ''; if ($p.Kind -match 'CheckBox' -and $then) { Press $then.X $then.Y 1300; $back = Changed $a (State) } elseif ($was -and $was.Name -ne $p.Name) { $w = @(Parts 'DocktEdit' | Where-Object { $_.Name -eq $was.Name -and $_.Kind -eq $was.Kind })[0]; if ($w -and $w.W -gt 4) { Press $w.X $w.Y 1000; $back = Changed $a (State) } }
      Note "$(if (-not $d -and -not ($p.Kind -match 'Radio' -and $p.On -eq 'True')) { 'NOTHING ' })$id [$($p.On) > $($then.On)] $d$(if ($back) { "  BACK: $back" })"
      if (-not [W]::IsWindowVisible([W]::FindWindow('DocktEdit', $NUL))) { Note "the settings closed after $id"; DocktPage ($page + 1) }
    }
    if ($new) { $dry = 0 } else { $dry++ }; Wheel ([int](($side[0] + $side[1]) / 2)) ($r.t + 330) -3
  }
}
Crashes; exit 0
