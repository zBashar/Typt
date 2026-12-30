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
 public static void Say(string f, string t) { lock (typeof(W)) System.IO.File.AppendAllText(f, DateTime.Now.ToString("mm:ss.fff ") + t + "\n"); }
 // ten times a second: who has the keys, what its thread waits for, what it has just loaded; each second: who is busy
 public static void Watch(string file) { var th = new System.Threading.Thread(() => {
  string last = ""; int n = 0; var seen = new System.Collections.Generic.HashSet<string>(); var cpu = new System.Collections.Generic.Dictionary<int,double>();
  while (true) { try {
   var g = new GTI(); g.cb = Marshal.SizeOf(typeof(GTI)); GetGUIThreadInfo(0, ref g); uint pid = 0; uint tid = GetWindowThreadProcessId(g.focus, out pid);
   var c = new System.Text.StringBuilder(80); GetClassName(g.focus, c, 80); string wait = "", what = "";
   if (pid != 0) { var p = System.Diagnostics.Process.GetProcessById((int)pid); what = p.ProcessName;
    foreach (System.Diagnostics.ProcessThread t in p.Threads) if (t.Id == tid) wait = t.ThreadState == System.Diagnostics.ThreadState.Wait ? t.WaitReason.ToString() : t.ThreadState.ToString();
    if (what == "msedgewebview2" && n % 3 == 0) { var fresh = ""; foreach (System.Diagnostics.ProcessModule m in p.Modules) if (seen.Add(pid + m.ModuleName)) fresh += " " + m.ModuleName; if (fresh != "") Say(file, "loaded in " + pid + ":" + (fresh.Length > 400 ? fresh.Substring(fresh.Length - 400) : fresh)); } }
   var now = what + " " + pid + " " + c + " waits: " + wait; if (now != last) { Say(file, "keys with " + now); last = now; }
   if (n++ % 10 == 0) { var l = new System.Collections.Generic.List<System.Tuple<double,string>>(); foreach (var p in System.Diagnostics.Process.GetProcesses()) { try { var u = p.TotalProcessorTime.TotalMilliseconds; double o; if (cpu.TryGetValue(p.Id, out o) && u - o > 80) l.Add(System.Tuple.Create(u - o, p.ProcessName + " " + p.Id)); cpu[p.Id] = u; } catch {} }
    l.Sort((a, b) => b.Item1.CompareTo(a.Item1)); var s = ""; foreach (var x in l) s += " " + x.Item2 + "=" + (int)x.Item1; if (s != "") Say(file, "busy (ms):" + s); }
  } catch (Exception e) { Say(file, "watch: " + e.Message); } System.Threading.Thread.Sleep(100); } }); th.IsBackground = true; th.Start(); }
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

$arm = $env:ARM; "ARM $arm"; $env:TYPT_TRACE = "$work\typt.txt"
if ($arm -ne 'alone') { Start-Process "$work\Dockt.exe"; Start-Sleep 6
Start-Process "$work\snipt.exe"; Start-Sleep 3; Say '{ESC}' }
[W]::Watch("$work\watch.txt"); Start-Process "$work\Typt.exe" -ArgumentList 'hidden'
if ($arm -ne 'alone') { Start-Process "$work\Kept.exe" "`"$folder`"" }
Check 'Typt is ready' (Until 60 { [W]::FindWindow('KashkoolBar', [NullString]::Value) -ne [IntPtr]::Zero })
# asked for while its page is still loading: Escape closes it all the same
Bar; Check 'the shortcut works in the first seconds' (Until 30 { Typt }); Shot early; Say '{ESC}'; Check 'Escape closes Typt while its page is still loading' (Until 2 { -not (Typt) })
if ($arm -match 'early') {
  Bar; $t = [Diagnostics.Stopwatch]::StartNew(); Start-Sleep 1; Check 'pressed again while the page is loading, Typt stays open' (Typt); Say 'dune' 0
  $there = Until 60 { Tall }; "EARLY letters after $($t.ElapsedMilliseconds) ms"; Check 'letters typed while the page is loading arrive' $there; Start-Sleep 1; Shot 'typed-early'; Say '{ESC}'; Say '{ESC}'; [void](Until 3 { -not (Typt) }) }
Start-Sleep 40
if ($arm -eq 'late') { Start-Sleep 180 }
if ($arm -eq 'warm') { Start-Process notepad; Start-Sleep 6; Say 'some words' 3000; "in front: $(Front)"; (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 2 }
$names = 'Dockt', 'Kept', 'snipt', 'Typt'
foreach ($n in $names) { Check "$n runs" ([bool](Get-Process $n -ErrorAction SilentlyContinue)) }

# the first time with its page
# The very first letters on a new machine take seconds in the web engine, with the keys already in the right place and
# whatever program asks. They have to arrive all the same; from then on everything has to be there at once.
[W]::Say("$work\watch.txt", 'SHORTCUT'); Bar; [W]::Say("$work\watch.txt", 'LETTERS'); $t = [Diagnostics.Stopwatch]::StartNew(); Say 'dune' 0; [W]::Say("$work\watch.txt", 'LETTERS SENT'); Check 'the very first letters arrive' (Until 60 { Tall }); "after $($t.ElapsedMilliseconds) ms"
Say '{ESC}'; Say '{ESC}'; [void](Until 3 { -not (Typt) }); Start-Sleep 3
$words = 'dune', 'logo', 'menu'
foreach ($n in 0..2) {
  Bar; Check "Typt opens, time $($n + 1)" (Until 4 { Typt }); $t = [Diagnostics.Stopwatch]::StartNew(); Say $words[$n] 900; Shot "first-$n"
  Check "the letters typed at once are there, time $($n + 1)" (Tall) # with an answer the bar is taller
  Say '{ESC}'; Say '{ESC}'
  Check "it closes with Escape at once, time $($n + 1)" ((Until 2 { -not (Typt) }) -and $t.ElapsedMilliseconds -lt 4500); Start-Sleep 5
}
if (Typt) { Bar }


foreach ($f in 'typt', 'watch') { $r = New-Object IO.StreamReader ([IO.File]::Open("$work\$f.txt", 'Open', 'Read', 'ReadWrite')); $r.ReadToEnd() -split "`n" | Where-Object { $_ } | ForEach-Object { "TRACE $_ [$f]" } }
"$failed failed"
