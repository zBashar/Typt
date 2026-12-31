# Files with difficult names in the Downloads fan, the search and the Recycle Bin of Dockt.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$d = "$env:USERPROFILE\Downloads"; $long = 'Dune menu for the opening of the coffee house on Thursday evening with all the prices in riyals and the photographs of every single cup, final version, really final, corrected (3)'
$all = "$long.pdf", 'قائمة الأسعار الجديدة لمقهى ديون بعد التعديل الأخير والموافقة النهائية.docx', 'Dune & Sons 100% (copy) [v2] #1.txt', 'مقهى Dune menu نسخة 2.pdf', '☕ cups 🎉.png', 'no ending', '.hidden start', 'UPPER.TAR.GZ', "it's a 'quote'.txt", 'a.b.c.d.e.zip', 'ÅÄÖ ñ ß 日本語 한국어.txt'
foreach ($n in $all) { [IO.File]::WriteAllText("$d\$n", 'x') }; mkdir "$d\An empty folder", "$d\مجلد" -Force | Out-Null; [IO.File]::WriteAllBytes("$d\broken picture.png", [byte[]](1..200)); [IO.File]::WriteAllText("$d\empty.jpg", ''); Start-Sleep 2
$dock = @(Parts 'DocktDock'); Note "dock: $(($dock | ForEach-Object { "$($_.Name) $($_.X),$($_.Y)" }) -join ' | ')"
function Dock($re) { @($dock | Where-Object { $_.Name -match $re })[0] }
$w = Dock 'Downloads|التنزيلات'; Press $w.X $w.Y 2500; Shot "$g-fan"; Note "fan: $(((Parts 'DocktStack') | ForEach-Object { "$($_.Kind)/$($_.Name)" }) -join ' | ')"
$f = @(Parts 'DocktStack' | Where-Object { $_.Name -match '^Dune menu for' })[0]; if ($f) { Right $f.X $f.Y 1500; Shot "$g-fan-menu"; Say '{ESC}' }; Say '{ESC}'; Say '{ESC}'
foreach ($q in @('long', 'dune menu for'), @('amp', 'Dune & Sons'), @('ar', 'قائمة الأسعار'), @('mix', 'مقهى Dune'), @('emoji', '☕'), @('quote', "it's a"), @('dots', 'a.b.c')) { With @() 0x5B 1500; Paste $q[1] 2800; Shot "$g-find-$($q[0])"; Note "search $($q[0]): $(((Parts 'DocktFind') | Select-Object -Skip 1 -First 6 | ForEach-Object { $_.Name }) -join ' | ')"; Say '{ESC}'; Say '{ESC}' }
Add-Type -AssemblyName Microsoft.VisualBasic; foreach ($n in $all) { try { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile("$d\$n", 'OnlyErrorDialogs', 'SendToRecycleBin') } catch { Note "$_" } }; Start-Sleep 2
$w = Dock 'Recycle|المحذوفات'; Press $w.X $w.Y 2500; Shot "$g-bin"; Note "bin: $(((Parts 'DocktStack') | ForEach-Object { $_.Name }) -join ' | '); front $(Front)"; Say '{ESC}'; Say '{ESC}'; Get-Process Kept -ErrorAction SilentlyContinue | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }
Right $w.X $w.Y 1500; Shot "$g-bin-menu"; Say '{ESC}'; $m = Dock 'Terminal|الطرفية|المحطة'; if ($m) { Point $m.X $m.Y; Start-Sleep 2; Shot "$g-hover" }
Crashes; exit 0
