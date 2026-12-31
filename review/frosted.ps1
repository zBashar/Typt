# T8: the line around Typt's bar in the Frosted style, light and dark, over a light and a dark window.
. "$PSScriptRoot\common.ps1"
Install 'Kept' 'latest'; Install 'Typt' 'latest'; [void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 12; Say '{ESC}'; Say '{ESC}'
[void](New-Item "$env:LOCALAPPDATA\Kashkool Kit" -ItemType Directory -Force); Folder $env:USERPROFILE; $n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 5
foreach ($d in 0, 1) { $n += 10; Tell "look=Frosted`r`ndark=$d`r`nby=Dockt`r`nstamp=$n"; Start-Sleep 2; With 0x10 0x20 1500; Shot "t8-$d"; Say '{ESC}'; Say '{ESC}' }
Note ((Get-Content "$env:LOCALAPPDATA\Kashkool Kit\style.txt") -join ' / '); exit 0
