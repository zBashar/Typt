# Snipt's and Typt's corrected test versions, beside Kept and the Dockt that is out.
. "$PSScriptRoot\common.ps1"
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
$kit = "$env:LOCALAPPDATA\Kashkool Kit\language.txt"
$own = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Snipt.lnk"; $common = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs"
function Links($tag) { Note "$tag, own shortcut: $(Test-Path $own); common ones: $((Get-ChildItem $common -Recurse -Filter Snipt*.lnk -ErrorAction SilentlyContinue).Count)" }
function Version($n, $f) { Note "$n is $((Get-Item "$env:ProgramFiles\$n\$f").VersionInfo.ProductVersion)" }
function Spoken { Note "file: $((Get-Content $kit -ErrorAction SilentlyContinue) -join ' / ')"; foreach ($k in 'HKCU:\Software\Snipt', 'HKCU:\Software\Kashkool\Snipt') { $v = Get-ItemProperty $k -ErrorAction SilentlyContinue; if ($v) { Note "Snipt: $(($v.PSObject.Properties | Where-Object Name -match 'arab|lang' | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join ' ')" } } }
Section 'S1: public Snipt, then the corrected one over it'
Install 'Snipt' 'latest'; Start-Sleep 6; Links 'public 2.0.2'; Install 'Snipt' 'test'; Start-Sleep 6; Version 'Snipt' 'snipt.exe'; Links 'corrected, over it'
Section 'T1: the first seconds of Typt'
Install 'Typt' 'test'; foreach ($s in 0, 1, 2, 4, 8) { Shot "t1-after-$s"; Start-Sleep ([math]::Max(1, $s)) }; Version 'Typt' 'Typt.exe'
Install 'Kept' 'latest'; Install 'Dockt' 'test'; Start-Sleep 10; Say '{ESC}'; Say '{ESC}'
Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 1
Section 'T4: Typt finds a Snipt that is closed'
Get-Process snipt | Stop-Process -Force; Start-Sleep 1; Links 'closed'
With 0x10 0x20 1500; Say 'capture' 2500; Shot 't4-capture'; Say '{ENTER}' 4000; Note "Snipt runs again: $([bool](Get-Process snipt -ErrorAction SilentlyContinue))"; Shot 't4-after'; Say '{ESC}'; Say '{ESC}'
Section 'T2: a long name'
With 0x10 0x20 1500; Say 'file explorer' 2500; Point 830 484; Start-Sleep 2; Shot 't2-tooltip'; Say '{ESC}'; Say '{ESC}'
Section 'Settings of Typt'
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 3; Shot 'typt-settings'; Wheel 960 560 -8; Shot 'typt-settings-2'; Wheel 960 560 -20; Shot 'typt-settings-3'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 3; Press 1000 475 1800; Shot 'typt-style'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Section 'A3: Arabic chosen in Typt reaches Kept and Snipt'
Folder $env:USERPROFILE; Spoken
Start-Process "$env:ProgramFiles\Typt\Typt.exe" 'settings'; Start-Sleep 3; Press 900 576 4000; Shot 'a3-typt'; Say '{ESC}'; Say '{ESC}'; Start-Sleep 5; Shot 'a3-kept'; Spoken
Section 'Another one: English chosen elsewhere'
$n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + 5; [IO.File]::WriteAllText($kit, "language=en`r`nstamp=$n`r`nby=Kept`r`n"); Start-Sleep 6; With 0x10 0x20 1500; Say 'dune' 2000; Shot 'a3-typt-english'; Say '{ESC}'; Say '{ESC}'; Spoken
Section 'A2: the Kashkool style'
Tell "look=Kashkool`r`nby=Kept`r`nstamp=$n"; With 0x10 0x20 1500; Say 'dune' 2000; Shot 'a2-kashkool'; Say '{ESC}'; Say '{ESC}'
Section 'S1: Snipt taken off'
$p = Start-Process "$env:ProgramFiles\Snipt\Uninstall.exe" '/quiet' -PassThru; [void]$p.WaitForExit(60000); Start-Sleep 4; Links 'taken off'; Note "program left: $(Test-Path "$env:ProgramFiles\Snipt\snipt.exe")"
With @() 0x5B 1500; Say 'snipt' 2500; Shot 's1-find-after'; Say '{ESC}'; Say '{ESC}'
exit 0
