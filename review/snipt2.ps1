# Snipt, second look: words in both languages on a picture, saving, a recording of three seconds, pins, quick use one after the other.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }; Start-Sleep 4
$src = Get-Content "$PSScriptRoot\sniptdo.ps1"; Invoke-Expression ($src | Where-Object { $_ -match '^\$html' }); Invoke-Expression ($src | Where-Object { $_ -match '^\[IO.File\]' }); Start-Sleep 7
foreach ($f in 'Sent', 'Pull', 'Open2') { Invoke-Expression ($src | Where-Object { $_ -match "^function $f" }) }
function Drag($x, $y, $a, $b) { Pull $x $y $a $b }
function Tools { @([W]::All() | Where-Object { $_ -match '^snipt ' }) -join ' ; ' }
Open2; Pull 300 160 1100 700 $true; Note "tools: $(Tools)"; Say 't' 300; Press 420 450 700; Say 'typed words' 700; Press 800 640 500; Say '{ENTER}' 1200; $null = Sent 'typed' -look; Say '{ESC}' 400; Say '{ESC}' 400
Open2; Pull 300 160 1100 700 $true; Say 't' 300; Press 420 450 700; Set-Clipboard 'اتصل بـ DUNE الساعة 5:30'; Start-Sleep -Milliseconds 400; With 0x11 0x56 800; Press 800 640 500; Say '{ENTER}' 1200; $null = Sent 'pasted' -look; Say '{ESC}' 400; Say '{ESC}' 400
Open2; Pull 300 160 1100 700 $true; Say 't' 300; Press 420 450 700; Say 'one' 300; Say '+{ENTER}' 300; Say 'two' 300; Say '{ENTER}' 900; Note "after Enter in words: $(Tools)"; Say '{ENTER}' 1200; $null = Sent 'two-lines' -look; Say '{ESC}' 400; Say '{ESC}' 400
$before = Get-ChildItem $env:USERPROFILE -Recurse -Include *.png, *.jpg -ErrorAction SilentlyContinue | ForEach-Object FullName
Open2; Pull 300 160 700 500 $true; With 0x11 0x53 3500; Note "saving: front $(Front), $(Tools)"; Shot "$g-save"; Get-ChildItem $env:USERPROFILE -Recurse -Include *.png, *.jpg -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notin $before } | ForEach-Object { Note "saved $($_.FullName) $($_.Length)" }; Say '{ESC}' 500; Say '{ESC}' 500; Say '{ESC}' 500
With @(0x5B, 0x10) 0x52 2000; Pull 300 160 900 600; Start-Sleep 2; Note "record: $(Tools)"; Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$b = @(Parts 'SniptWindow'); $rec = [W]::All() | Where-Object { $_ -match "Snipt recorder' (-?\d+),(-?\d+) (\d+)x(\d+)" } | Select-Object -First 1; if ($rec -match "recorder' (-?\d+),(-?\d+) (\d+)x(\d+)") { $l, $t0, $w, $h = [int]$Matches[1], [int]$Matches[2], [int]$Matches[3], [int]$Matches[4]; $el = [Windows.Automation.AutomationElement]::FromHandle([W]::FindWindow($NUL, 'Snipt recorder')).FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition); Note "bar: $(($el | ForEach-Object { "$($_.Current.Name)@$([int]$_.Current.BoundingRectangle.X),$([int]$_.Current.BoundingRectangle.Y)" }) -join ' | ')"
  $r = $el | Where-Object { $_.Current.Name -match '^(Record|تسجيل|سجّل|بدء)' } | Select-Object -First 1; if ($r) { $q = $r.Current.BoundingRectangle; Press ($q.X + $q.Width / 2) ($q.Y + $q.Height / 2) 3500 } else { Press ($l + $w - 60) ($t0 + $h / 2) 3500 }; Note "recording: $(Tools)"; With @(0x5B, 0x10) 0x52 5000; Note "after: $(Tools)"; Shot "$g-after-record" }
Get-ChildItem $env:USERPROFILE -Recurse -Include *.mp4 -ErrorAction SilentlyContinue | ForEach-Object { Note "video $($_.FullName) $($_.Length)" }
Say '{ESC}' 500; foreach ($k in 1..4) { Open2; Pull (300 + 40 * $k) 200 (600 + 40 * $k) (400 + 10 * $k); $null = Sent "quick-$k" }; Note "notes: $(Tools)"
Open2; Pull 300 160 700 500 $true; With 0x11 0x50 1500; Note "pinned: $(Tools)"; Point 500 330; Wheel 500 330 3; Note "after the wheel: $(Tools)"; Drag 500 330 1500 700; Note "moved: $(Tools)"; Press 1500 700 300; Say '{ESC}' 900; Note "after Esc: $(Tools)"
Crashes; exit 0
