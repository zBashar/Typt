# Snipt, third look: leaving quickly with words just written, hiding private details, a page longer than one picture, the history, what the notes say.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }; Start-Sleep 3
Note "Snipt $((Get-Item "$env:ProgramFiles\Snipt\Snipt.exe").VersionInfo.ProductVersion)"
$src = Get-Content "$PSScriptRoot\sniptdo.ps1"; foreach ($f in 'Sent', 'Pull', 'Open2') { Invoke-Expression ($src | Where-Object { $_ -match "^function $f" }) }
$html = '<title>Dune</title><meta charset=utf-8><body style="margin:40px;background:#fff;font:24px Segoe UI"><p>4532 0151 1283 0366</p><p>Card 4532 0151 1283 0366 exp 08/29 cvc 123</p><p>Card: 5425-2334-3010-9903</p><p>4532015112830366</p><p>Amex 3782 822463 10005</p><p>Card 4111 1111 1111 1111</p><p>Mada 5888 4567 8901 2340 ends</p><p>Not a card 4532 0151 1283 0367</p><p style="font:16px Segoe UI">Small 4532 0151 1283 0366 and 5425233430109903</p><p style="font:14px Consolas">Visa ending 0366, number 4532 0151 1283 0366, thanks</p>'
[IO.File]::WriteAllText("$env:TEMP\private.html", $html); Start-Process "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe" "--no-first-run", "--user-data-dir=$env:TEMP\e", "--window-position=200,80", "--window-size=1300,820", "--app=file:///$($env:TEMP -replace '\\','/')/private.html"; Start-Sleep 7
function Said { @([Windows.Automation.AutomationElement]::RootElement.FindAll('Children', (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::ClassNameProperty, 'SniptWindow'))) | ForEach-Object { "[$($_.Current.Name)] " + (@($_.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name }) -join ', ') }) -join ' ; ' }
Open2; Pull 220 120 1400 700 $true; Say 'x' 2500; Note "tools: $(Said)"; With 0x11 0x43 300; $null = Sent 'hidden' -look; Say '{ESC}' 300; Say '{ESC}' 300
Crashes; exit 0
