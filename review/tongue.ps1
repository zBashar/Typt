# Does Snipt take over the language chosen in Typt? Its hint while capturing can be seen in a picture.
. "$PSScriptRoot\common.ps1"
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
Install 'Snipt' 'test'; Install 'Typt' 'test'; [void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 12; Say '{ESC}'; Say '{ESC}'
With @() 0x2C 1800; Point 1200 600; Start-Sleep 1; Shot 'hint-before'; Say '{ESC}'; Say '{ESC}'
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 3; Press 900 576 4000; Say '{ESC}'; Say '{ESC}'; Start-Sleep 4; Note "file: $((Get-Content "$env:LOCALAPPDATA\Kashkool Kit\language.txt" -ErrorAction SilentlyContinue) -join ' / ')"
With @() 0x2C 1800; Point 1200 600; Start-Sleep 1; Shot 'hint-arabic'; Say '{ESC}'; Say '{ESC}'
exit 0
