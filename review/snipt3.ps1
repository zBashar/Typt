# Snipt, third look: leaving quickly with words just written, hiding private details, a page longer than one picture, the history, what the notes say.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }; Start-Sleep 3
Note "Snipt $((Get-Item "$env:ProgramFiles\Snipt\Snipt.exe").VersionInfo.ProductVersion)"
$src = Get-Content "$PSScriptRoot\sniptdo.ps1"; foreach ($f in 'Sent', 'Pull', 'Open2') { Invoke-Expression ($src | Where-Object { $_ -match "^function $f" }) }
$html = '<title>Dune</title><meta charset=utf-8><body style="margin:40px;background:#fff;font:24px Segoe UI"><p>Card 4111 1111 1111 1111 exp 08/29</p><p>Card 4111-1111-1111-1112 is not one</p><p>IBAN SA03 8000 0000 6080 1016 7519</p><p>IBAN GB82WEST12345698765432</p><p>Call 0550123456 or +966 55 012 3456</p><p>Mail orders@dune.example, order 20270101, price 1,250.00 SAR</p><p dir=rtl>الآيبان SA0380000000608010167519 والجوال ٠٥٥٠١٢٣٤٥٦</p>' + ((1..900 | ForEach-Object { "<p>Line $_ of the long menu</p>" }) -join '')
[IO.File]::WriteAllText("$env:TEMP\private.html", $html); Start-Process "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe" "--no-first-run", "--user-data-dir=$env:TEMP\e", "--window-position=200,80", "--window-size=1300,820", "--app=file:///$($env:TEMP -replace '\\','/')/private.html"; Start-Sleep 7
function Said { @([Windows.Automation.AutomationElement]::RootElement.FindAll('Children', (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::ClassNameProperty, 'SniptWindow'))) | ForEach-Object { "[$($_.Current.Name)] " + (@($_.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name }) -join ', ') }) -join ' ; ' }
Open2; Pull 300 160 1100 700 $true; Say 't' 300; Press 760 300 500; Say 'words' 200; Say '{ESC}' 60; Say '{ESC}' 60; $null = Sent 'two-quick-escapes' -look
Open2; Pull 300 160 1100 700 $true; Say 't' 300; Press 760 300 500; Say 'words' 200; With 0x11 0x43 300; $null = Sent 'words-and-copy' -look; Say '{ESC}' 300; Say '{ESC}' 300
Open2; Pull 220 120 1400 700 $true; Say 'x' 2500; Note "tools: $(Said)"; With 0x11 0x43 300; $null = Sent 'hidden' -look; Say '{ESC}' 300; Say '{ESC}' 300
Open2; Pull 300 160 1100 700 $true; With 0x11 0x4C 500; foreach ($k in 1..14) { Start-Sleep 3; $s = Said; if ($k % 4 -eq 1) { Note "long page, $($k * 3) s: $s" }; if ($k -gt 3 -and $s -match 'note') { break } }; Note "long page ended: $(Said)"; $null = Sent 'too-long'; Say '{ESC}' 300; Say '{ESC}' 300
$h = Get-ChildItem "$env:LOCALAPPDATA\Snipt", "$env:APPDATA\Snipt" -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 20; Note "files: $(($h | ForEach-Object { "$($_.Name) $($_.Length)" }) -join ' ; ')"
Crashes; exit 0
