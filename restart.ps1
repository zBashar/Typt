. ./common.ps1
Ini 1; Start-Process .\Typt.exe; Start-Sleep 15; $a=Ids; "OUT started $a"; Post 0x113 2
for($i=0;$i -lt 40 -and -not (Test-Path Typt.exe.old);$i++){ Start-Sleep 1 }; "OUT update in place after $i s"
Start-Sleep 32; "OUT bar open: same program=$((Ids) -eq $a)"; Tell open
[System.Windows.Forms.SendKeys]::SendWait('qr code'); Start-Sleep 3; Key 0x0D; Start-Sleep 4; $t=[W]::FindWindow('KashkoolTool',$NUL); "OUT tool window=$($t -ne 0)"
Start-Sleep 40; "OUT tool open, bar closed: same program=$((Ids) -eq $a)"; Tell closed
[void][W]::PostMessage($t,0x10,0,0); for($i=0;$i -lt 40 -and (Ids) -eq $a;$i++){ Start-Sleep 1 }; Start-Sleep 5; "OUT all closed: restarted after $i s, now $(Ids)"; Tell after; "OUT version $((Get-Item Typt.exe).VersionInfo.FileVersion)"
