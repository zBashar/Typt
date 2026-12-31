# Dockt: a shortcut held by another app is named; pasting into the search, at once and later; the caret of the settings.
. "$PSScriptRoot\common.ps1"; Fresh
$f = "$env:LOCALAPPDATA\Dockt\settings.txt"
function Off { Get-Process Dockt -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2 }
function On { Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9 }
function Put($pairs) { $t = @(Get-Content $f | Where-Object { $l = $_; -not ($pairs | Where-Object { $l.StartsWith(($_ -split '=')[0] + '=') }) }) + $pairs; [IO.File]::WriteAllLines($f, [string[]]$t) }
Section 'pasting'
foreach ($wait in 0, 0, 0, 1500, 1500, 1500) { Set-Clipboard "documents $(Get-Random)"; Start-Sleep -Milliseconds 300; Set-Clipboard 'documents'; With @() 0x5B 1500; if ($wait) { Start-Sleep -Milliseconds $wait } else { Set-Clipboard 'documents' }; With 0x11 0x56 1500; $h = [W]::FindWindow('DocktFind', $NUL); $a = [Windows.Automation.AutomationElement]::FromHandle($h).FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition); Note "copied at once $(-not $wait): $((@($a | ForEach-Object { $_.Current.Name }) | Select-Object -First 5) -join ' | ')"; if (-not $n) { Shot 'paste-first'; $n = 1 }; Say '{ESC}'; Say '{ESC}' }
Section 'held'
foreach ($u in 0, 1) { Off; if ($u) { Put 'tiling=1', 'tile_used=1' } else { Put 'tiling=1' }; $k = [W]::RegisterHotKey($Z, 5, 9, 0x4E); On; Note "I hold Win+Alt+N: $k; file: $((Get-Content $f | Where-Object { $_ -match '^(tiling|tile_used|tile_keys_on)=' }) -join ' ')"; DocktPage 10; Start-Sleep 1; Wheel 960 700 -30; Press 762 796 1500; Wheel 960 700 -30; Shot "held$u"; [void][W]::UnregisterHotKey($Z, 5); [void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x10, $Z, $Z); Start-Sleep 1 }
exit 0
