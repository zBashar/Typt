# T9 to T11 in the installed, public Typt; Snipt's test version put on.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; foreach ($n in 'Kept', 'Typt') { Install $n 'latest' }; Install 'Snipt' 'test'; [void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 14; Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force; Say '{ESC}'; Say '{ESC}'
Note "Snipt $((Get-Item "$env:ProgramFiles\Snipt\snipt.exe").VersionInfo.ProductVersion), Typt $((Get-Item "$env:ProgramFiles\Typt\Typt.exe").VersionInfo.ProductVersion)"; if ($g -ne 'en') { Speak $g }
$d = "$([Environment]::GetFolderPath('MyDocuments'))\Dune"; mkdir $d -Force | Out-Null; 'x' | Out-File "$d\Dune menu with a very long name that goes on and on until nobody can read the end of it.txt"; 'x' | Out-File "$d\notes.txt"; 'x' | Out-File "$d\قائمة ديون طويلة جدا لا تنتهي أبدا حتى لا يستطيع أحد قراءة نهايتها مهما حاول.txt"
foreach ($q in @('zero', '5/0'), @('day', '24/7'), @('sum', '10/4'), @('url', 'example.com'), @('path', 'https://example.com/dune?x=1'), @('file', 'notes.txt'), @('net', 'paint.net'), @('dune', 'dune'), @('arabic', 'ديون'), @('swapped', ']d,k')) { With 0x10 0x20 1500; Paste $q[1] 3000; Shot "$g-$($q[0])"; Say '{ESC}'; Say '{ESC}' }
With 0x10 0x20 1500; Paste 'example.com' 3000; Say '{ENTER}' 6000; Note "Enter on example.com -> $(Front)"; Shot "$g-opened"
exit 0
