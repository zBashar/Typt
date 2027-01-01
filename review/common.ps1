$ErrorActionPreference = 'Continue';  $ExecutionContext.InvokeCommand.CommandNotFoundAction = { param($n) if ($n -notmatch '^get-') { Write-Host "NOTE  UNKNOWN COMMAND $n" } }; $ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, UIAutomationClient, UIAutomationTypes
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text; using System.Collections.Generic;
public static class W {
 [StructLayout(LayoutKind.Sequential)] public struct R { public int l,t,r,b; }
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string c,string n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode,EntryPoint="PostMessageW")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int x,int y,int d,IntPtr e);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h,StringBuilder s,int n);
 [DllImport("user32.dll")] public static extern void keybd_event(byte k,byte s,uint f,IntPtr e);
 [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h,int id,uint m,uint k);
 [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h,int id);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr h,uint m,IntPtr w,string l,uint f,uint t,out IntPtr r);
 public delegate bool E(IntPtr h,IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(E e,IntPtr l);
 public static string Class(IntPtr h){var s=new StringBuilder(256);GetClassName(h,s,256);return s.ToString();}
 public static string Text(IntPtr h){var s=new StringBuilder(256);GetWindowText(h,s,256);return s.ToString();}
 public static string[] All(){var a=new List<string>();EnumWindows((h,l)=>{if(IsWindowVisible(h)){R r;GetWindowRect(h,out r);uint p;GetWindowThreadProcessId(h,out p);string n="?";try{n=System.Diagnostics.Process.GetProcessById((int)p).ProcessName;}catch{}if(r.r-r.l>2&&r.b-r.t>2)a.Add(n+" ["+Class(h)+"] '"+Text(h)+"' "+r.l+","+r.t+" "+(r.r-r.l)+"x"+(r.b-r.t));}return true;},IntPtr.Zero);return a.ToArray();}
}
'@
[void][W]::SetProcessDPIAware()
$NUL = [NullString]::Value; $Z = [IntPtr]::Zero
$jpeg = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$fine = New-Object Drawing.Imaging.EncoderParameters 1; $fine.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 88L
function Shot($n) { $w = [W]::GetSystemMetrics(0); $h = [W]::GetSystemMetrics(1); $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0, 0, 0, 0, $b.Size); $m = New-Object IO.MemoryStream; $b.Save($m, $jpeg, $fine); Write-Host ("PIC $n " + [Convert]::ToBase64String($m.ToArray())); $g.Dispose(); $b.Dispose() }
function With($held, $k, $wait = 900) { foreach ($h in $held) { [W]::keybd_event($h, 0, 0, 0) }; [W]::keybd_event($k, 0, 0, 0); Start-Sleep -Milliseconds 40; [W]::keybd_event($k, 0, 2, 0); foreach ($h in $held) { [W]::keybd_event($h, 0, 2, 0) }; Start-Sleep -Milliseconds $wait }
function Say($t, $wait = 700) { [Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds $wait }
function Front { $h = [W]::GetForegroundWindow(); $p = 0; [void][W]::GetWindowThreadProcessId($h, [ref]$p); "$((Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName) [$([W]::Class($h))] '$([W]::Text($h))'" }
function Until($s, $t) { for ($i = 0; $i -lt $s * 10; $i++) { if (& $t) { return $true }; Start-Sleep -Milliseconds 100 }; $false }
function Point($x, $y) { [void][W]::SetCursorPos($x, $y); [W]::mouse_event(1, 1, 0, 0, $Z); Start-Sleep -Milliseconds 150 }
function Press($x, $y, $wait = 900) { Point $x $y; [W]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 60; [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep -Milliseconds $wait }
function Right($x, $y, $wait = 900) { Point $x $y; [W]::mouse_event(8, 0, 0, 0, $Z); Start-Sleep -Milliseconds 60; [W]::mouse_event(16, 0, 0, 0, $Z); Start-Sleep -Milliseconds $wait }
function Note($t) { Write-Host "NOTE  $t" }
function Section($t) { Write-Host "=== $t" }
function Install($name, $tag) {
  $at = if ($tag -eq 'latest') { 'latest/download' } else { "download/$tag" }
  $f = "$env:TEMP\$name-Setup.exe"; Invoke-WebRequest "https://github.com/zBashar/$name/releases/$at/$name-Setup.exe" -OutFile $f
  $t = [Diagnostics.Stopwatch]::StartNew(); $p = Start-Process $f -ArgumentList '/quiet', '/default' -PassThru; [void]$p.WaitForExit(120000)
  Note "$name installer: left with $($p.ExitCode) after $([math]::Round($t.Elapsed.TotalSeconds,1)) s"
}
Set-DisplayResolution -Width 1920 -Height 1080 -Force -ErrorAction SilentlyContinue
$look = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; New-Item $look -Force -ErrorAction SilentlyContinue | Out-Null; Set-ItemProperty $look EnableTransparency 1 -Type DWord
$r = [IntPtr]::Zero; [void][W]::SendMessageTimeout([IntPtr]0xffff, 0x1A, $Z, 'ImmersiveColorSet', 2, 2000, [ref]$r)
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 2
function InstallAll { Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force; foreach ($n in 'Dockt', 'Kept', 'Snipt', 'Typt') { Install $n $(if ($n -eq 'Dockt') { 'test' } else { 'latest' }); Start-Sleep 3 }; [void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 10; Say '{ESC}'; Say '{ESC}'; Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 1 }
function Folder($path) { Start-Process "$env:ProgramFiles\Kept\Kept.exe" "`"$path`""; [void](Until 8 { (Front) -match 'KeptWindow' }); Start-Sleep 2 }
function KeptPage($n) { $r = New-Object W+R; [void][W]::GetWindowRect([W]::GetForegroundWindow(), [ref]$r); $x = @(377, 321, 255, 186, 125)[$n]; Press ($r.r - $x) ($r.t + 112) 900 }
function Wheel($x, $y, $by) { Point $x $y; foreach ($k in 1..[math]::Abs($by)) { [W]::mouse_event(0x0800, 0, 0, 120 * [math]::Sign($by), $Z); Start-Sleep -Milliseconds 40 }; Start-Sleep -Milliseconds 700 }
function DocktPage($n) { [void][W]::PostMessage([W]::FindWindow('DocktEdit', $NUL), 0x803C, [IntPtr]$n, $Z); Start-Sleep -Milliseconds 1500 }
function Tell($line) { $env:X = 1; "$line" | Out-File "$env:LOCALAPPDATA\Kashkool Kit\style.txt" -Encoding ascii; Start-Sleep 3 }
function Seen { [W]::All() | Where-Object { $_ -match '^(Dockt|Kept|snipt|Typt|explorer) ' -and $_ -notmatch 'EdgeUi' } | ForEach-Object { Note "  $_" } }
function Speak($g) { $n = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds(); mkdir "$env:LOCALAPPDATA\Kashkool Kit" -Force | Out-Null; [IO.File]::WriteAllText("$env:LOCALAPPDATA\Kashkool Kit\language.txt", "language=$g`r`nstamp=$n`r`nby=Dockt`r`n"); Start-Sleep 5 }
# An unpublished Dockt counts as 0.1.0 and would put the public version in its own place: its updating is held, and its file is compared at the end.
function Apart { Add-Content "$env:SystemRoot\System32\drivers\etc\hosts" "`r`n127.0.0.1 github.com`r`n127.0.0.1 objects.githubusercontent.com`r`n127.0.0.1 release-assets.githubusercontent.com"; ipconfig /flushdns | Out-Null }
function Stay { $env:DOCKT_QUIET = '1'; Get-ScheduledTask | Where-Object { $_.TaskName -like 'Dockt*' -and $_.TaskName -notlike '*start*' } | ForEach-Object { [void]($_ | Disable-ScheduledTask); Note "held: $($_.TaskName)" }; Which }
function Which { if (Test-Path "$env:ProgramFiles\Kept\Kept.exe") { Note "Kept file $((Get-Item "$env:ProgramFiles\Kept\Kept.exe").VersionInfo.ProductVersion)" }; $f = Get-Item "$env:ProgramFiles\Dockt\Dockt.exe"; Note "Dockt file $($f.VersionInfo.ProductVersion) $((Get-FileHash $f).Hash.Substring(0, 12)), running from $((Get-Process Dockt* -ErrorAction SilentlyContinue).Path -join ', ')" }
function Fresh {
  $own = $env:DOCKT -ne 'latest'
  if ($own) { $zip = "$env:TEMP\d.zip"; Invoke-WebRequest "https://api.github.com/repos/zBashar/Dockt/actions/artifacts/$env:DOCKT/zip" -Headers @{ Authorization = "Bearer $env:GH_TOKEN" } -OutFile $zip; Expand-Archive $zip "$env:TEMP\d" -Force } else { Install 'Dockt' 'latest' }
  foreach ($n in 'Kept', 'Snipt', 'Typt') { Install $n $(if ($n -eq 'Kept') { 'test' } else { 'latest' }); Start-Sleep 3 }
  if ($own) {
    Apart
    $p = Start-Process (Get-ChildItem "$env:TEMP\d" -Recurse -Filter Dockt-Setup.exe | Select-Object -First 1).FullName '/quiet', '/default' -PassThru; [void]$p.WaitForExit(120000); Stay
  }
  [void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 12; Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force; Say '{ESC}'; Say '{ESC}'; Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Note "Dockt runs: $([bool](Get-Process Dockt -ErrorAction SilentlyContinue))"
}
function Rect($h) { $r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$r); $r }
function Paste($t, $wait = 900) { Set-Clipboard $t; With 0x11 0x56 $wait }
# For the long hunt in Dockt's settings: the parts of a window, a small picture, and its files.
$DF = "$env:LOCALAPPDATA\Dockt"
function Parts($class) { $h = [W]::FindWindow($class, $NUL); if ($h -eq $Z) { return }; try { [Windows.Automation.AutomationElement]::FromHandle($h).FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $c = $_.Current; $b = $c.BoundingRectangle; if ([double]::IsNaN($b.X) -or [double]::IsInfinity($b.X) -or $b.Width -lt 1) { $b = New-Object Windows.Rect 0, 0, 0, 0 }; $on = ''; if ($c.ControlType.ProgrammaticName -match 'CheckBox') { try { $on = $_.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Current.ToggleState } catch {} } elseif ($c.ControlType.ProgrammaticName -match 'Radio|Tab') { try { $on = $_.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Current.IsSelected } catch {} }; [pscustomobject]@{ Kind = $c.ControlType.ProgrammaticName -replace 'ControlType.'; Name = $c.Name; On = "$on"; X = [int]($b.X + $b.Width / 2); Y = [int]($b.Y + $b.Height / 2); W = [int]$b.Width; H = [int]$b.Height } } } catch { Note "Parts: $_" } }
function Small($n, $l = 0, $t = 0, $w = 1920, $h = 1080, $by = 0.5) { $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($l, $t, 0, 0, $b.Size); $s = New-Object Drawing.Bitmap $b, ([int]($w * $by)), ([int]($h * $by)); $m = New-Object IO.MemoryStream; $s.Save($m, $jpeg, $fine); Write-Host ("PIC $n " + [Convert]::ToBase64String($m.ToArray())); $g.Dispose(); $b.Dispose(); $s.Dispose() }
function DocktOff { Get-Process Dockt -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2 }
function DocktOn { Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 9 }
function Put($lines) { $keys = $lines | ForEach-Object { ($_ -split '=')[0] }; $t = @(Get-Content "$DF\settings.txt" -ErrorAction SilentlyContinue | Where-Object { ($_ -split '=')[0] -notin $keys }) + $lines; [IO.File]::WriteAllLines("$DF\settings.txt", [string[]]$t) }
function Crashes { Get-ChildItem "$env:LOCALAPPDATA\*\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { Note "CRASH $_ $(Get-Content $_ -Raw)" } }
