# Dockt, Kept, Snipt and Typt, each from its test version, open at the same time on one desktop: does a style
# reach all four, does each still answer its keys, and does any of them get in another's way?
# A line that starts with PIC is a picture of the screen (JPEG, base64).
$ErrorActionPreference = 'Continue'; $ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class W {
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
function Bar { With 0x11, 0x12 0x20 }        # Ctrl+Alt+Space
function Menu { With @(0x11) 0x2C }          # Ctrl+PrtSc
function Worn($n) { $t = Get-Content $places[$n] -Raw -ErrorAction SilentlyContinue; if ($t -match '(?m)^(kit_style|look)=(.+?)\s*$') { $matches[2] } else { '(none)' } }

Start-Process "$work\Dockt.exe"; Start-Sleep 6
Start-Process "$work\snipt.exe"; Start-Sleep 3; Say '{ESC}'
$env:TYPT_TRACE = "$work\trace.txt"; Start-Process "$work\Typt.exe" -ArgumentList 'hidden'
Start-Process "$work\Kept.exe" "`"$folder`""
Check 'Typt is ready' (Until 60 { [W]::FindWindow('KashkoolBar', [NullString]::Value) -ne [IntPtr]::Zero })
# asked for while its page is still loading: Escape closes it all the same
Bar; Check 'the shortcut works in the first seconds' (Until 30 { Typt }); Shot early; Say '{ESC}'; Check 'Escape closes Typt while its page is still loading' (Until 2 { -not (Typt) })
Start-Sleep 40
$names = 'Dockt', 'Kept', 'snipt', 'Typt'
foreach ($n in $names) { Check "$n runs" ([bool](Get-Process $n -ErrorAction SilentlyContinue)) }

# what Typt does in the seconds after it is asked for: does the program answer, is there a bar cut out, who has the keys
function Watch($what) {
  $h = [W]::FindWindow('KashkoolBar', [NullString]::Value); $t = [Diagnostics.Stopwatch]::StartNew()
  $web = { (Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Measure-Object CPU -Sum).Sum }; $cpu = & $web; $own = (Get-Process Typt | Measure-Object CPU -Sum).Sum
  while ($t.ElapsedMilliseconds -lt 8000) {
    $at = $t.ElapsedMilliseconds; $r = [IntPtr]::Zero; $answer = [W]::SendMessageTimeout($h, 0, [IntPtr]::Zero, $null, 2, 5000, [ref]$r) -ne [IntPtr]::Zero; $took = $t.ElapsedMilliseconds - $at
    $b = New-Object W+R; [void][W]::GetWindowRgnBox($h, [ref]$b)
    "WATCH $what $at ms: visible $([W]::IsWindowVisible($h)), answers $answer after $took ms, cut out $($b.l) $($b.t) $($b.r) $($b.b), front $(Front), page used $([math]::Round((& $web) - $cpu, 1)) s, program $([math]::Round((Get-Process Typt | Measure-Object CPU -Sum).Sum - $own, 1)) s"
    if ($at -gt 2500 -and -not $script:asked) { $script:asked = $true; Shot "watch-$what" }
    Start-Sleep -Milliseconds 400
  }
}
Watch 'before'; Bar; Check 'Typt opens' (Until 4 { Typt }); Say 'dune' 1300; Shot 'watch-typed'; Say '{ESC}'; Say '{ESC}'; Check 'Typt closes with Escape the first time' (Until 3 { -not (Typt) }); $asked = $false; Watch 'escaped'
$t = New-Object IO.StreamReader ([IO.File]::Open("$work\trace.txt", 'Open', 'Read', 'ReadWrite')); ($t.ReadToEnd() -split "`n") | ForEach-Object { "TRACE $_" }
if (Typt) { Bar }

# 1  each one of the eight, given to all as "Make it universal" does it
$stamp = 4102444800; $dark = 1
foreach ($look in 'Windows', 'Mac', 'Liquid Glass', 'Aero', 'Clear', 'Linux', 'Kashkool', 'Frosted') {
  $stamp++; $dark = 1 - $dark
  "look=$look`r`ncolour=`r`ndark=$dark`r`nstamp=$stamp`r`nby=Kept`r`n" | Out-File "$work\style\style.txt" -Encoding ascii
  Start-Sleep 4
  $file = $look.ToLower().Replace(' ', '-')
  Bar; $open = Until 4 { Typt }; Say 'dune' 1300; Shot "$file-typt"
  Say '{ESC}'; Say '{ESC}'; $shut = Until 3 { -not (Typt) }
  Menu; Start-Sleep 1; $snipt = (Front) -eq 'snipt'; Shot "$file-snipt"; Say '{ESC}' 900
  $all = foreach ($n in 'Dockt', 'Kept', 'Snipt', 'Typt') { "$n $(Worn $n)" }
  Check "$look reaches all four: $($all -join ', ')" (-not ($all | Where-Object { $_ -notmatch " $look$" }))
  Check "$look`: Typt opens and closes, Snipt's menu opens ($open, $shut, $snipt; in front: $(Front))" ($open -and $shut -and $snipt)
}

# 2  chosen by hand in Typt and made universal there: the others go with it
Bar; [void](Until 4 { Typt }); With @(0x11) 0xBC; Start-Sleep 2
Say '{DOWN}{DOWN}{DOWN}' 800; Say '{ENTER}' 2000; Shot page; Say '{LEFT}' 1200; Shot pointed; Say '{ENTER}' 1500; Shot chosen
Say '{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}' 800; Say '{ENTER}' 1500
Say '{ESC}'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Start-Sleep 4; Menu; Start-Sleep 1; Say '{ESC}'
"Shared: $((Get-Content "$work\style\style.txt") -join ' ')"
$mine = Worn 'Typt'; $all = foreach ($n in 'Dockt', 'Kept', 'Snipt', 'Typt') { "$n $(Worn $n)" }
Check "chosen in Typt, worn by all: $($all -join ', ')" ($mine -ne 'Frosted' -and -not ($all | Where-Object { $_ -notmatch " $mine$" }))

# 3  still well after all that
foreach ($n in $names) {
  $p = Get-Process $n -ErrorAction SilentlyContinue | Sort-Object WorkingSet64 -Descending | Select-Object -First 1
  Check "$n still runs and answers: $([int]($p.WorkingSet64 / 1MB)) MB" ($p -and $p.Responding)
}
# the first time Typt and Kept read every drive for their search; after that all four must be quiet
$files = New-Object Files 'C:\'
foreach ($round in 1..6) {
  $files.Count = 0
  $before = @{}; foreach ($n in $names) { $before[$n] = (Get-Process $n | Measure-Object CPU -Sum).Sum }; Start-Sleep 20
  $used = foreach ($n in $names) { [math]::Round(((Get-Process $n | Measure-Object CPU -Sum).Sum - $before[$n]) * 5, 1) }
  "At rest, % of one core: $((0..3 | ForEach-Object { "$($names[$_]) $($used[$_])" }) -join ', '); files that came or went: $($files.Count)"
  if (($used | Measure-Object -Maximum).Maximum -lt 1) { break }
}
"Where: $(($files.Where.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8 | ForEach-Object { "$($_.Key) $($_.Value)" }) -join '; ')"
foreach ($n in 'Typt', 'Kept') { "$n, its busiest threads (seconds): $(((Get-Process $n).Threads | Sort-Object TotalProcessorTime -Descending | Select-Object -First 5 | ForEach-Object { [math]::Round($_.TotalProcessorTime.TotalSeconds, 1) }) -join ', ')" }
Get-ChildItem "$work\dockt\crash.txt", "$work\kept\crash.txt" -ErrorAction SilentlyContinue | ForEach-Object { "FAIL  $($_.FullName): $(Get-Content $_ -Raw)"; $failed++ }
Shot end
"$failed failed"; exit [int]($failed -gt 0)
