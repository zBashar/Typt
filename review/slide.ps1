param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
foreach ($x in 620, 679, 725) { $y = 360; $q = $x; if ($g -eq 'ar') { $q = 1920 - $x }; Point 960 12; Start-Sleep 1; Press 960 12 1500; Press $q $y 2500; Point 960 600; Start-Sleep 1; Shot "$g-$x"; Note "at $q`: $((Get-Content "$env:LOCALAPPDATA\Dockt\settings.txt" | Where-Object { $_ -match '^(night|warm)' }) -join ' ')"; Say '{ESC}'; Say '{ESC}'; Point 300 700; Start-Sleep 1 }
DocktPage 2; Wheel 960 700 -10; Shot "$g-page"; exit 0
