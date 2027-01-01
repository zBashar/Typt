# Real notifications of Windows through Dockt: one, five at once, long and Arabic ones, a code, focus on, the list in the notch, clearing; the volume and brightness keys; Caps Lock.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
[void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]; [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
$ps = @'
param($a, $b, $c)
[void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]; [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
$x = New-Object Windows.Data.Xml.Dom.XmlDocument; $x.LoadXml("<toast launch='go'><visual><binding template='ToastGeneric'><text>$a</text><text>$b</text></binding></visual>$c</toast>")
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe').Show([Windows.UI.Notifications.ToastNotification]::new($x))
'@; [IO.File]::WriteAllText("$env:TEMP\t.ps1", $ps, (New-Object Text.UTF8Encoding $true))
function Toast($a, $b, $c = '') { powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\t.ps1" $a $b $c 2>&1 | ForEach-Object { Note "toast says: $_" } }
function Pops { @([W]::All() | Where-Object { $_ -match 'DocktToast|DocktPop|Toast' }) -join ' ; ' }
$q = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' -ErrorAction SilentlyContinue; Note "Windows' notifications on: $($q.ToastEnabled)"
DocktOff; With 0x5B 0x4E 3000; Note "chosen: $([Windows.Automation.AutomationElement]::FocusedElement.Current.Name)"; Say ' ' 2000; Shot "$g-quiet"; Say "{ESC}" 1000; DocktOn; Toast "DUNE order" 'The new menu is ready to print.'; Start-Sleep 1; Shot "$g-one"; Note "one: $(Pops)"; $e = @(Parts 'DocktToast') | Where-Object Name; Note "its parts: $(($e | ForEach-Object { "$($_.Kind):$($_.Name)" }) -join ' | ')"; Start-Sleep 7; Note "8 s later: $(Pops)"
foreach ($k in 1..5) { Toast "Message $k" "Number $k of five, sent one after the other." }; Shot "$g-five"; Start-Sleep 8
Toast 'رسالة من دون' 'القائمة الجديدة جاهزة للطباعة، راجعها قبل الساعة 5:30 من فضلك.'; Start-Sleep 1; Small "$g-arabic" 1200 0 720 1080 0.7; Start-Sleep 6
Toast ('A very long title that goes on and on ' * 4) ('And a body with a great many words that nobody could ever read at one glance. ' * 8); Start-Sleep 1; Small "$g-long" 1200 0 720 1080 0.7; Start-Sleep 7
Toast 'Bank' 'Your code is 482913. Do not share it.'; Start-Sleep 1; Small "$g-code" 1200 0 720 1080 0.7; Shot "$g-code-whole"; Note "code: $((@(Parts 'DocktToast') | Where-Object Name | ForEach-Object Name) -join ' | ')"; Start-Sleep 6
Toast 'With buttons' 'Yes or no?' "<actions><action content='Yes' arguments='y'/><action content='Later' arguments='n'/></actions>"; Start-Sleep 1; Small "$g-buttons" 1200 0 720 1080 0.7; Start-Sleep 6
Point 960 12; Start-Sleep 1; Press 960 12 1500; Shot "$g-notch"; $n = @(Parts 'DocktNotch') | Where-Object { $_.Name -match 'otification|إشعار' } | Select-Object -First 1; Note "in the notch: $($n.Name)"; if ($n) { Press $n.X $n.Y 1500; Shot "$g-list"; Wheel 960 300 -3; Start-Sleep 1; Shot "$g-list-down" }; Say '{ESC}'; Say '{ESC}'
foreach ($k in 0xAF, 0xAE, 0xAD, 0x14) { [W]::keybd_event($k, 0, 0, 0); [W]::keybd_event($k, 0, 2, 0); Start-Sleep -Milliseconds 700; Shot "$g-key-$k"; Start-Sleep 2 }; [W]::keybd_event(0x14, 0, 0, 0); [W]::keybd_event(0x14, 0, 2, 0)
Crashes; Which; exit 0
