param($beside)
. ./common.ps1
$run='HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'; $ok='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'; $L=$env:LOCALAPPDATA
$d="$env:RUNNER_TEMP\app"; mkdir $d -Force | Out-Null; cp exe/old/Typt.exe "$d\Kashkool.exe"; if($beside){ cp exe/old/Typt.exe "$d\Typt.exe" }
Ini 0; Add-Content "$L\Kashkool\settings.ini" "key=66`r`nmod=3"
if(-not (Test-Path $run)){ New-Item $run -Force | Out-Null }; if(-not (Test-Path $ok)){ New-Item $ok -Force | Out-Null }
Set-ItemProperty $run Kashkool "`"$d\Kashkool.exe`" hidden"; New-ItemProperty $ok Kashkool -PropertyType Binary -Value ([byte[]](3,0,0,0,1,2,3,4,5,6,7,8)) -Force | Out-Null
$sh=New-Object -ComObject WScript.Shell; $desk=[Environment]::GetFolderPath('Desktop'); $prog=[Environment]::GetFolderPath('Programs'); $pin="$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"; mkdir $pin -Force | Out-Null
foreach($x in "$desk\Kashkool.lnk","$prog\Kashkool bar.lnk","$pin\Kashkool.lnk"){ $s=$sh.CreateShortcut($x); $s.TargetPath="$d\Kashkool.exe"; $s.Save() }
$s=$sh.CreateShortcut("$desk\Kashkool other.lnk"); $s.TargetPath="$env:WINDIR\notepad.exe"; $s.Save()
Start-Process "$d\Kashkool.exe" hidden; Start-Sleep 15; $o=Get-Process Kashkool; "OUT before: $($o.Name) web data=$(Test-Path $L\Kashkool\web)"; 'x' | Out-File "$L\Kashkool\web\mark.txt"
mv "$d\Kashkool.exe" "$d\Kashkool.exe.old"; cp exe/new/Typt.exe "$d\Kashkool.exe"; Start-Process "$d\Kashkool.exe" 'restarted hidden'; Start-Sleep 1; $o | Stop-Process -Force
Start-Sleep 20
"OUT files: $((ls $d).Name -join ', ')"
"OUT running: $((Get-Process Typt,Kashkool -ea 0 | % { $_.Name+' / '+$_.Description+' '+$_.FileVersion }) -join '; ') visible=$([W]::IsWindowVisible((Bar))) window=$((Bar) -ne 0)"
"OUT folders: Typt=$(Test-Path $L\Typt) Kashkool=$(Test-Path $L\Kashkool) web data kept=$(Test-Path $L\Typt\web\mark.txt) settings: $((gc $L\Typt\settings.ini) -join ' ')"
"OUT startup: Typt=$((gp $run).Typt) Kashkool=$((gp $run).Kashkool) task manager=$((gp $ok).Typt -join ',') old=$((gp $ok).Kashkool)"
foreach($x in $desk,$prog,$pin){ ls "$x\*.lnk" | ? { $_.Name -match 'typt|kashkool' } | % { "OUT shortcut $(Split-Path $x -Leaf)\$($_.Name) -> $($sh.CreateShortcut($_.FullName).TargetPath)" } }
Post 0x8002; Start-Sleep 5; Tell opened
Start-Process "$d\Typt.exe" hidden; Start-Sleep 3; "OUT second start: copies running=$(@(Get-Process Typt).Count)"
