# The maker of styles by hand: every slider and switch of the page pulled to its ends, a name, undo, taken away again.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
DocktPage 1; Shot "$g-page"; foreach ($n in 0..12) { DocktPage $n; $p = @(Parts 'DocktEdit') | Where-Object Name; Note "page ${n}: $(($p | ForEach-Object { "$($_.Kind):$($_.Name)" } | Select-Object -First 60) -join ' | ')".Substring(0, 1) | Out-Null; $all = ($p | ForEach-Object Name) -join ' | '; Note "page $n [$($p.Count)] $($all.Substring(0, [math]::Min(500, $all.Length)))"; if ($all -match 'Make|own style|نمط') { Small "$g-p$n" 300 50 1320 980 0.7 } }
Crashes; exit 0
