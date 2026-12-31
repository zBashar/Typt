# Tiling with real programs: dialogs, fixed windows, full screen, closing, minimising, Win+D. Every step is measured.
. "$PSScriptRoot\common.ps1"; Fresh
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class T { [StructLayout(LayoutKind.Sequential)] public struct R { public int l,t,r,b; }
 [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h,int a,out R r,int s); [DllImport("dwmapi.dll",EntryPoint="DwmGetWindowAttribute")] static extern int Cloak(IntPtr h,int a,out int r,int s);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n); [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h); [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h,int n); [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h,uint n);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h); [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h,StringBuilder s,int n); [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h,StringBuilder s,int n); [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint p); delegate bool E(IntPtr h,IntPtr l); [DllImport("user32.dll")] static extern bool EnumWindows(E e,IntPtr l);
 static string Class(IntPtr h){var s=new StringBuilder(256);GetClassName(h,s,256);return s.ToString();} static string Text(IntPtr h){var s=new StringBuilder(256);GetWindowText(h,s,256);return s.ToString();}
 public static object[][] Now(){ var a=new List<object[]>(); EnumWindows((h,l)=>{ if(!IsWindowVisible(h)||IsIconic(h)) return true; var c=Class(h); uint p; GetWindowThreadProcessId(h,out p); string n=""; try{n=System.Diagnostics.Process.GetProcessById((int)p).ProcessName;}catch{} int k; Cloak(h,14,out k,4); if(k!=0||n=="Dockt"||n=="Typt"||n=="snipt"||c=="Progman"||c=="WorkerW"||c.StartsWith("Shell_")||c=="KeptHome") return true; if((GetWindowLong(h,-20)&0x80)!=0) return true; R r; DwmGetWindowAttribute(h,9,out r,16); if(r.r-r.l<8) return true; a.Add(new object[]{h,n,Text(h),r.l,r.t,r.r,r.b,(GetWindowLong(h,-16)&0x40000)!=0,GetWindow(h,4)!=IntPtr.Zero,IsZoomed(h)}); return true; },IntPtr.Zero); return a.ToArray(); } }
'@
function State($what, $wait = 2200) { Start-Sleep -Milliseconds $wait; $all = [T]::Now(); $tiled = @($all | Where-Object { $_[7] -and -not $_[8] }); $bad = @()
  foreach ($i in 0..([math]::Max(0, $tiled.Count - 1))) { if (-not $tiled.Count) { break }; $a = $tiled[$i]; if ($a[3] -lt -1 -or $a[4] -lt -1 -or $a[5] -gt 1921 -or $a[6] -gt 1081) { $bad += "OUT $($a[1])" }; foreach ($k in ($i + 1)..($tiled.Count)) { if ($k -ge $tiled.Count) { break }; $b = $tiled[$k]; $w = [math]::Min($a[5], $b[5]) - [math]::Max($a[3], $b[3]); $h = [math]::Min($a[6], $b[6]) - [math]::Max($a[4], $b[4]); if ($w -gt 2 -and $h -gt 2) { $bad += "OVER $($a[1])/$($b[1]) ${w}x$h" } } }
  Note "$what -> $(($all | ForEach-Object { "$($_[1])$(if (-not $_[7]) { '(fixed)' })$(if ($_[8]) { '(owned)' })$(if ($_[9]) { '(max)' }) $($_[3]),$($_[4]) $($_[5] - $_[3])x$($_[6] - $_[4])" }) -join ' | ')  $(if ($bad) { "!! $($bad -join ', ')" } else { 'fine' }); front $(Front)"; Small ($what -replace '\W+', '-') }
function H($n) { @([T]::Now() | Where-Object { $_[1] -eq $n })[0][0] }
DocktOff; Put 'tiling=1', 'tile_used=1'; DocktOn; State 'nothing open'
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"; '<title>Dune</title><body style="background:#dce8f5;font:30px Segoe UI"><h1>DUNE</h1><p>Coffee house</p><button onclick="document.documentElement.requestFullscreen()">Full</button>' | Out-File "$env:TEMP\d.html"
Start-Process notepad; State 'one notepad' 4000
Start-Process $edge "--no-first-run", "--no-default-browser-check", "--user-data-dir=$env:TEMP\e", "--new-window", "file:///$($env:TEMP -replace '\\','/')/d.html"; State 'and edge' 8000
Start-Process "$env:ProgramFiles\Kept\Kept.exe" "`"$env:USERPROFILE`""; State 'and kept' 4500
Start-Process regedit; State 'and regedit' 3500
Start-Process charmap; State 'and charmap, a fixed dialog' 3000
Start-Process taskmgr; State 'and task manager' 4500
Start-Process mmc 'services.msc'; State 'and services' 6000
$n = H 'notepad'; [void][W]::SetForegroundWindow($n); Start-Sleep 1; Say 'dune' 500; Say '^s' 2500; State 'notepad asks where to save'; Say '{ESC}' 800
[void][T]::ShowWindow((H 'msedge'), 3); State 'edge made large'; [void][T]::ShowWindow((H 'msedge'), 9); State 'edge back'
[void][W]::SetForegroundWindow((H 'msedge')); Start-Sleep 1; Say '{F11}' 2500; State 'edge full screen'; Say '{F11}' 2500; State 'edge full screen left'
$k = H 'Kept'; [void][T]::ShowWindow($k, 6); State 'kept put away'; [void][T]::ShowWindow($k, 9); State 'kept back'
Say '^{ESC}' 300; Say '{ESC}'; With @() 0x5B 1300; Say '{ESC}'; State 'search opened and closed'
With 0x5B 0x44 2500; State 'Win+D'; With 0x5B 0x44 2500; State 'Win+D again'
With 0x5B 0x44 2500; Start-Process notepad; State 'Win+D, then a new notepad' 4000
With 0x5B 0x25 1500; State 'Win+Left'; With 0x5B 0x26 1500; State 'Win+Up'; With 0x5B 0x28 1500; State 'Win+Down'
Get-Process regedit, taskmgr, mmc -ErrorAction SilentlyContinue | Stop-Process -Force; State 'three closed at once'
1..6 | ForEach-Object { Start-Process "$env:ProgramFiles\Kept\Kept.exe" "`"C:\Windows`""; Start-Sleep -Milliseconds 300 }; State 'six windows of kept in two seconds' 6000
Get-Process Kept | Stop-Process -Force; State 'kept killed'
Shot 'end'; Crashes; exit 0
