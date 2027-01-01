# Do the notifications of other programs really come up as cards? Watched ten times a second, with what Windows says of its own quiet.
. "$PSScriptRoot\common.ps1"; Fresh
Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public class Q { [DllImport("shell32.dll")] public static extern int SHQueryUserNotificationState(out int s); [DllImport("ntdll.dll")] public static extern int NtQueryWnfStateData(ref ulong n, IntPtr a, IntPtr b, out uint t, out uint d, ref uint z); public static string Calm() { int s; SHQueryUserNotificationState(out s); ulong n = 0x0D83063EA3BF1C75; uint t, d, z = 4; int r = NtQueryWnfStateData(ref n, IntPtr.Zero, IntPtr.Zero, out t, out d, ref z); return "state " + s + ", do not disturb " + d + " (" + r + ")"; } }'
Note "$([Q]::Calm())"; Get-Content "$DF\settings.txt" | Where-Object { $_ -match 'pop|note|own' } | ForEach-Object { Note "setting $_" }
$ps = @'
param($a, $b)
[void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]; [void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
$x = New-Object Windows.Data.Xml.Dom.XmlDocument; $x.LoadXml("<toast><visual><binding template='ToastGeneric'><text>$a</text><text>$b</text></binding></visual></toast>")
$n = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'); "notifier: $($n.Setting)"; $n.Show([Windows.UI.Notifications.ToastNotification]::new($x)); Start-Sleep 1
'@; [IO.File]::WriteAllText("$env:TEMP\t.ps1", $ps, (New-Object Text.UTF8Encoding $true))
foreach ($i in 1..5) { $p = Start-Process powershell "-NoProfile -ExecutionPolicy Bypass -File $env:TEMP\t.ps1 DUNE$i ready" -PassThru -WindowStyle Hidden -RedirectStandardOutput "$env:TEMP\o$i.txt"; $seen = @{}; foreach ($k in 1..70) { foreach ($w in [W]::All()) { if ($w -match 'DocktToast|CoreWindow|Toast' -and -not $seen[$w]) { $seen[$w] = $k; if ($w -match 'Toast') { Small "toast-$i-$k" 1100 0 820 1080 0.6 } } }; Start-Sleep -Milliseconds 100 }; Note "toast ${i}: $(Get-Content "$env:TEMP\o$i.txt") ; $(($seen.GetEnumerator() | ForEach-Object { "$($_.Value): $($_.Key)" }) -join ' ; ') ; $([Q]::Calm())"; if ($i -eq 2) { Say '^{ESC}'; Say '{ESC}' } }
Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Notifications" -ErrorAction SilentlyContinue | ForEach-Object { Note "$($_.Name) $($_.Length)" }
Crashes; exit 0
