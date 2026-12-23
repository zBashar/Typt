. ./common.ps1
$L="$env:LOCALAPPDATA\Typt"; Ini 0
function Hot { [W]::keybd_event(0x10,0,0,0); Key 0x20; [W]::keybd_event(0x10,0,2,0); Start-Sleep -Milliseconds 900 }
function Ctl($k){ [W]::keybd_event(0x11,0,0,0); Key $k; [W]::keybd_event(0x11,0,2,0); Start-Sleep -Milliseconds 400 }
function Say($t,$w=1200){ [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds $w }
"OUT os $((Get-CimInstance Win32_OperatingSystem).Caption)"
Start-Process .\Typt.exe -ArgumentList 'hidden'; Start-Sleep 25
Start-Process notepad; Start-Sleep 5
Hot; Start-Sleep 2; Tell open; Shot open
Ctl 0xBC; Start-Sleep 1; Say '{DOWN 7}' 500; Shot settings; Say '{ENTER}' 800; Shot switched; Say '{ESC}' 700; if([W]::IsWindowVisible((Bar))){ Say '{ESC}' 700 }
"OUT closed=$(-not [W]::IsWindowVisible((Bar)))"
Hot; Start-Sleep 4; Tell listening; Shot listening
Hot; Start-Sleep 2; "OUT hotkey closed=$(-not [W]::IsWindowVisible((Bar)))"; Start-Sleep 2; Shot closedwhilelistening
Say 'typed into notepad' 1500; Shot notepad
Hot; Start-Sleep 4; Shot again
Say 'hello' 1500; Tell typed; Shot typed
Say '{ESC}' 800; if([W]::IsWindowVisible((Bar))){ Say '{ESC}' 800 }; Start-Sleep 2; "OUT closed after=$(-not [W]::IsWindowVisible((Bar)))"; Shot after
