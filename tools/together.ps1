# Dockt, Kept, Snipt and Typt, each from its test version, open at the same time on one desktop: does a style
# reach all four, does each still answer its keys, and does any of them get in another's way?
# A line that starts with PIC is a picture of the screen (JPEG, base64).
$ErrorActionPreference = 'Continue'; $ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public struct GTI { public int cb, flags; public IntPtr active, focus, capture, menu, move, caret; public int l,t,r,b; }
public static class W {
 [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint t, ref GTI g);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsHungAppWindow(IntPtr h);
 public delegate bool E(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(E e, IntPtr l);
 public static string Cls(IntPtr h) { var s = new System.Text.StringBuilder(200); GetClassName(h, s, 200); uint p; GetWindowThreadProcessId(h, out p); return h + "/" + s + "/" + p; }
 public static string Hung() { var o = ""; EnumWindows((h, l) => { if (IsHungAppWindow(h)) o += Cls(h) + " "; return true; }, IntPtr.Zero); return o; }
 [StructLayout(LayoutKind.Sequential)] public struct R { public int l,t,r,b; }
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string c,string n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern int GetWindowRgnBox(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern void keybd_event(byte k,byte s,uint f,IntPtr e);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr h,uint m,IntPtr w,string l,uint f,uint t,out IntPtr r);
}
public class Files { // how many files come and go on the drive: Typt and Kept hear of each of them
 public int Count; System.IO.FileSystemWatcher w;
 public System.Collections.Concurrent.ConcurrentDictionary<string,int> Where = new System.Collections.Concurrent.ConcurrentDictionary<string,int>();
 void One(string p) { System.Threading.Interlocked.Increment(ref Count); var a = p.Split('\\'); Where.AddOrUpdate(string.Join("\\", a, 0, System.Math.Min(5, a.Length - 1)), 1, (k, v) => v + 1); }
 public Files(string root) { w = new System.IO.FileSystemWatcher(root); w.IncludeSubdirectories = true; w.InternalBufferSize = 65536; w.NotifyFilter = System.IO.NotifyFilters.FileName | System.IO.NotifyFilters.DirectoryName;
  w.Created += (s, e) => One(e.FullPath); w.Deleted += (s, e) => One(e.FullPath); w.Renamed += (s, e) => One(e.FullPath); w.EnableRaisingEvents = true; }
}
'@
[void][W]::SetProcessDPIAware()
$failed = 0
function Check($name, $ok) { if ($ok) { "ok    $name" } else { "FAIL  $name"; $script:failed++ } }
function Until($seconds, $test) { for ($i = 0; $i -lt $seconds * 4; $i++) { if (& $test) { return $true }; Start-Sleep -Milliseconds 250 }; $false }
function With($held, $k) { foreach ($h in $held) { [W]::keybd_event($h, 0, 0, 0) }; [W]::keybd_event($k, 0, 0, 0); [W]::keybd_event($k, 0, 2, 0); foreach ($h in $held) { [W]::keybd_event($h, 0, 2, 0) }; Start-Sleep -Milliseconds 900 }
function Say($t, $wait = 700) { [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds $wait }
function Front { $p = 0; [void][W]::GetWindowThreadProcessId([W]::GetForegroundWindow(), [ref]$p); (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName }
function Shot($n) {
  $w = [W]::GetSystemMetrics(0); $h = [W]::GetSystemMetrics(1)
  $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $m = New-Object IO.MemoryStream; $b.Save($m, [Drawing.Imaging.ImageFormat]::Jpeg); "PIC $n " + [Convert]::ToBase64String($m.ToArray())
}
# glass as on a person's Windows, and a desktop that is not one colour
$look = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; New-Item $look -Force | Out-Null; Set-ItemProperty $look EnableTransparency 1 -Type DWord
$r = [IntPtr]::Zero; [void][W]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [IntPtr]::Zero, 'ImmersiveColorSet', 2, 2000, [ref]$r)
Set-DisplayResolution -Width 1920 -Height 1080 -Force -ErrorAction SilentlyContinue
(New-Object -ComObject Shell.Application).MinimizeAll()

$work = "$env:TEMP\together"; mkdir "$work\dockt", "$work\kept", "$work\style" -Force | Out-Null
$env:KASHKOOL_STYLE = "$work\style"; $env:DOCKT_FOLDER = "$work\dockt"; $env:KEPT_FOLDER = "$work\kept"; $env:DOCKT_QUIET = '1'; $env:KEPT_QUIET = '1'
foreach ($n in 'Dockt', 'Kept', 'Snipt', 'Typt') {
  if ($n -eq 'Typt' -and (Test-Path 'build\Typt.exe')) { Copy-Item 'build\Typt.exe' $work; "Typt as just built"; continue }
  $file = if ($n -eq 'Snipt') { 'snipt.exe' } else { "$n.exe" }
  Invoke-WebRequest "https://github.com/zBashar/$n/releases/download/test/$file" -OutFile "$work\$file"
  "$n $((Get-Item "$work\$file").VersionInfo.ProductVersion)"
}
"island=1`r`nnotch=1`r`nlook=Windows`r`ndock=1`r`nmore=date`r`ncursors=0`r`n" | Out-File "$work\dockt\settings.txt" -Encoding ascii
"seen=1`r`npreview=1`r`n" | Out-File "$work\kept\settings.txt" -Encoding ascii
mkdir "$env:LOCALAPPDATA\Typt" -Force | Out-Null
"[bar]`r`nupdates=0`r`nmod=3`r`nkey=32`r`n" | Out-File "$env:LOCALAPPDATA\Typt\settings.ini" -Encoding ascii
$places = @{ Dockt = "$work\dockt\settings.txt"; Kept = "$work\kept\settings.txt"; Snipt = "$env:APPDATA\Snipt\snipt.ini"; Typt = "$env:LOCALAPPDATA\Typt\settings.ini" }
$folder = "$work\Dune"; mkdir "$folder\Logo", "$folder\Posts", "$folder\Menu" -Force | Out-Null; 'a', 'b' | ForEach-Object { "notes $_" | Out-File "$folder\Notes $_.txt" }

function Typt { [W]::IsWindowVisible([W]::FindWindow('KashkoolBar', [NullString]::Value)) }
function Tall { $b = New-Object W+R; [void][W]::GetWindowRgnBox([W]::FindWindow('KashkoolBar', [NullString]::Value), [ref]$b); $b.b - $b.t -gt 150 }
function Bar { With 0x11, 0x12 0x20 }        # Ctrl+Alt+Space
function Menu { With @(0x11) 0x2C }          # Ctrl+PrtSc
function Worn($n) { $t = Get-Content $places[$n] -Raw -ErrorAction SilentlyContinue; if ($t -match '(?m)^(kit_style|look)=(.+?)\s*$') { $matches[2] } else { '(none)' } }


function Go($name, [switch]$early) {
  $f = "$work\trace-$name.txt"; $env:TYPT_TRACE = $f
  Start-Process "$work\Typt.exe" -ArgumentList 'hidden'
  [void](Until 30 { [W]::FindWindow('KashkoolBar', [NullString]::Value) -ne [IntPtr]::Zero }); Start-Sleep 1
  if ($early) { Bar; Say '{ESC}' }
  $text = { $t = New-Object IO.StreamReader ([IO.File]::Open($f, 'Open', 'Read', 'ReadWrite')); $t.ReadToEnd(); $t.Close() }
  "$name ready: $(Until 60 { (& $text) -match 'page: ready' })"; Start-Sleep 5
  $h = [W]::FindWindow('KashkoolBar', [NullString]::Value); $p = 0; $th = [W]::GetWindowThreadProcessId($h, [ref]$p)
  $eng = Get-CimInstance Win32_Process -Filter "ParentProcessId=$p" | Where-Object Name -match webview
  "$name Typt $p, engine $($eng.ProcessId)"
  Bar; $t = [Diagnostics.Stopwatch]::StartNew(); [System.Windows.Forms.SendKeys]::SendWait('dune')
  while ($t.ElapsedMilliseconds -lt 8000) {
    $g = New-Object GTI; $g.cb = [Runtime.InteropServices.Marshal]::SizeOf($g); [void][W]::GetGUIThreadInfo($th, [ref]$g)
    $u = (Get-Process -Id $eng.ProcessId).Threads | Sort-Object StartTime | Select-Object -First 1
    "SEE $name $(Get-Date -Format 'mm:ss.fff') tall $(Tall) active $([W]::Cls($g.active)) focus $([W]::Cls($g.focus)) hung $([W]::Hung()) engine thread $($u.ThreadState) $($u.WaitReason)"
    Start-Sleep -Milliseconds 500
  }
  Say '{ESC}'; Say '{ESC}'; Start-Sleep 1
  (& $text) -split "`n" | ForEach-Object { "SEE $name T $_" }
  Stop-Process -Id $p; Start-Sleep 3
}
Go 'alone'; Go 'again'
Start-Process "$work\Dockt.exe"; Start-Sleep 6; Start-Process "$work\snipt.exe"; Start-Sleep 3; Say '{ESC}'; Start-Process "$work\Kept.exe" "`"$folder`""; Start-Sleep 5
Go 'all'; Go 'early' -early
