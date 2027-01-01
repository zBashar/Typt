# Cut and paste again and again: with the windows left open, and with one window only. Who has the keyboard, what is on the clipboard, what does the window show?
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
$d = "$env:USERPROFILE\Documents\DUNE carry"; $down = "$env:USERPROFILE\Downloads"
function New4($n) { Remove-Item "$d\*", "$down\*" -Recurse -Force -ErrorAction SilentlyContinue; mkdir $d -Force | Out-Null; foreach ($i in 1..$n) { "text $i" | Set-Content "$d\file $i.txt" } }
function Shut { foreach ($q in 1..6) { $w = Get-Process Kept -ErrorAction SilentlyContinue | Where-Object MainWindowHandle; if (-not $w) { break }; $w | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep -Milliseconds 600 } }
function Clip { try { @([Windows.Forms.Clipboard]::GetFileDropList()).Count } catch { 'busy' } }
foreach ($way in 'open', 'shut') { foreach ($k in 1..4) {
  if ($way -eq 'shut') { Shut }
  New4 12; Start-Sleep 1; Folder $d; Start-Sleep 1; $a = Front; Say '^a' 600; if ($k -eq 2) { Shot "$g-$way-marked" }; Say '^x' 700; $c = Clip
  if ($way -eq 'shut') { Shut }
  Folder $down; Start-Sleep 1; $b = Front; Say '^v' 3000; if ($k -eq 2) { Shot "$g-$way-pasted" }
  Note "$way ${k}: first $a; clipboard $c; then $b; left $(@(Get-ChildItem $d).Count), arrived $(@(Get-ChildItem $down -File).Count); $(@([W]::All() | Where-Object { $_ -match 'Kept|32770' }) -join ' ; ')"
} }
Crashes; exit 0
