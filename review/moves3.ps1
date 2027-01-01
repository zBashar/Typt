# Which program moves the files a second time: Windows itself writes down who touches them.
. "$PSScriptRoot\common.ps1"; Fresh
$d = "$env:USERPROFILE\Documents\DUNE carry"; $down = "$env:USERPROFILE\Downloads"; mkdir $d -Force | Out-Null
auditpol /set /subcategory:'{0CCE921D-69AE-11D9-BED3-505054503030}' /success:enable /failure:enable | ForEach-Object { Note $_ }
foreach ($f in $d, $down) { $acl = Get-Acl $f -Audit; $acl.AddAuditRule((New-Object Security.AccessControl.FileSystemAuditRule 'Everyone', 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Success,Failure')); Set-Acl $f $acl }
$dock = @(Parts 'DocktDock') | Where-Object { $_.Name -match '^Downloads' } | Select-Object -First 1
foreach ($k in 1..2) { Get-ChildItem $d, $down -File | Remove-Item -Force; foreach ($i in 1..4) { "text $i" | Set-Content "$d\file $i.txt" }; Folder $d; Say '{F5}' 900; Say '^a' 500; wevtutil cl Security
  $p = @(Parts 'KeptWindow') | Where-Object { $_.Name -like 'file 2*' } | Select-Object -First 1; $a = $p.X; Point $a $p.Y; [W]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 150; foreach ($s in 1..20) { Point ([int]($a + ($dock.X - $a) * $s / 20)) ([int]($p.Y + ($dock.Y - $p.Y) * $s / 20)) }; Start-Sleep -Milliseconds 300; $t0 = Get-Date; [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 3
  Note "round ${k}: $(@([W]::All() | Where-Object { $_ -match 'KeptWork' }) -join ' ; ')"
  Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4656, 4663, 4660; StartTime = $t0 } -ErrorAction SilentlyContinue | Sort-Object RecordId | ForEach-Object { $x = @{}; ([xml]$_.ToXml()).Event.EventData.Data | ForEach-Object { $x[$_.Name] = $_.'#text' }; if ($x.ObjectName -match 'file \d' ) { "$(($_.TimeCreated - $t0).TotalMilliseconds.ToString('0')) $($_.Id) $(Split-Path "$($x.ProcessName)" -Leaf) $(Split-Path (Split-Path $x.ObjectName) -Leaf)\$(Split-Path $x.ObjectName -Leaf) $($x.AccessMask) $($_.KeywordsDisplayNames -join '')" } } | Group-Object | Select-Object -First 130 | ForEach-Object { Note "$($_.Name) x$($_.Count)" }
  Say '{ESC}' 600; Say '{ESC}' 600 }
exit 0
