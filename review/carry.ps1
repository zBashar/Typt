# The line between two tiled windows, pulled for ten seconds: what the screen shows, strip by strip.
# The page has a green line at its left end and a red one at its right end; the wallpaper is plain magenta.
. "$PSScriptRoot\common.ps1"
Get-Process SystemProperties* -ErrorAction SilentlyContinue | Stop-Process -Force
Add-Type -ReferencedAssemblies System.Drawing.Common, System.Drawing.Primitives, System.Collections, System.Linq, System.Threading, System.Threading.Thread, System.Runtime, System.Runtime.InteropServices, System.Console, System.Private.Windows.GdiPlus, System.Private.Windows.Core -IgnoreWarnings -WarningAction SilentlyContinue -TypeDefinition @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Threading; using System.Diagnostics;
public static class P {
 [StructLayout(LayoutKind.Sequential)] public struct R { public int l,t,r,b; }
 [StructLayout(LayoutKind.Sequential)] public struct H { public int size,w,h; public short planes,bits; public int comp,image,x,y,used,imp; }
 [DllImport("user32.dll")] static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] static extern void mouse_event(uint f,int x,int y,int d,IntPtr e);
 [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h);
 [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr d);
 [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr d,IntPtr o);
 [DllImport("gdi32.dll")] static extern bool BitBlt(IntPtr d,int x,int y,int w,int h,IntPtr s,int sx,int sy,uint rop);
 [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr d,ref H h,uint u,out IntPtr bits,IntPtr s,uint o);
 public class F { public double at; public int[] row; public int wl,wr,mx; }
 [StructLayout(LayoutKind.Sequential)] public struct PT { public int x,y; }
 [DllImport("user32.dll")] static extern bool GetCursorPos(out PT p);
 public static int Step=8;
 public static string Carry(int grip){ int moves=0,last=int.MinValue,lag=0,n=0; double still=0,at=-1; foreach(var f in Frames){ if(f.wl!=last){moves++; last=f.wl;} int d=Math.Abs(f.mx-grip-f.wl); if(d>40){ if(at<0)at=f.at; still=Math.Max(still,f.at-at); lag=Math.Max(lag,d); n++;} else at=-1; } return Frames.Count+" pictures, "+moves+" different places; behind the mouse by over 40 px in "+n+", most "+lag+" px, longest "+(int)still+" ms"; }
 public static List<F> Frames=new List<F>();
 static volatile bool going;
 public static void Go(IntPtr browser,int y,double[] xs,double[] ys,double seconds,int strip){
  Frames.Clear(); going=true; var clock=Stopwatch.StartNew();
  var look=new Thread(()=>{ IntPtr s=GetDC(IntPtr.Zero),m=CreateCompatibleDC(s),bits; var h=new H{size=40,w=1920,h=-1,planes=1,bits=32}; SelectObject(m,CreateDIBSection(m,ref h,0,out bits,IntPtr.Zero,0));
   while(going){ var f=new F{at=clock.Elapsed.TotalMilliseconds,row=new int[1920]}; BitBlt(m,0,0,1920,1,s,0,strip,0x40CC0020); Marshal.Copy(bits,f.row,0,1920); R r; GetWindowRect(browser,out r); PT c; GetCursorPos(out c); f.mx=c.x; f.wl=r.l; f.wr=r.r; Frames.Add(f); Thread.Sleep(12);} });
  SetCursorPos((int)xs[0],(int)ys[0]); mouse_event(1,1,0,0,IntPtr.Zero); Thread.Sleep(400); look.Start(); mouse_event(2,0,0,0,IntPtr.Zero); Thread.Sleep(60);
  double start=clock.Elapsed.TotalSeconds; int n=xs.Length;
  while(true){ double t=(clock.Elapsed.TotalSeconds-start)/seconds; if(t>=1)break; double p=t*(n-1); int i=(int)p; double q=p-i; SetCursorPos((int)(xs[i]+(xs[Math.Min(i+1,n-1)]-xs[i])*q),(int)(ys[i]+(ys[Math.Min(i+1,n-1)]-ys[i])*q)); mouse_event(1,0,0,0,IntPtr.Zero); Thread.Sleep(Step);}
  mouse_event(4,0,0,0,IntPtr.Zero); Thread.Sleep(1500); going=false; look.Join(); }
 static bool Red(int c){int r=c>>16&255,g=c>>8&255,b=c&255;return r>190&&g<70&&b<70;}
 static bool Bare(int c){int r=c>>16&255,g=c>>8&255,b=c&255;return r>200&&g<60&&b>200;}
 // for each picture: the widest run of bare wallpaper, and how far the red end of the page is from the first bare pixel after it
 public static string Judge(double until){
  int seen=0,nored=0,off=0,wide=0,worstOff=0,worstWide=0; double sOff=-1,lOff=0,sWide=-1,lWide=0,gapT=0,last=0; var worst="";
  foreach(var f in Frames){ if(f.at>until)break; seen++; gapT=Math.Max(gapT,f.at-last); last=f.at;
   int red=-1; for(int x=1919;x>=0;x--) if(Red(f.row[x])){red=x;break;}
   int run=0,best=0,end=0,edge=-1; for(int x=20;x<1900;x++){ if(Bare(f.row[x])){run++; if(run>best){best=run;end=x;} if(edge<0&&red>=0&&x>red)edge=x;} else run=0; }
   int d=red<0?999:edge<0?0:edge-red; if(red<0)nored++;
   if(d>14){off++; if(sOff<0)sOff=f.at; lOff=Math.Max(lOff,f.at-sOff); if(d<999)worstOff=Math.Max(worstOff,d);} else sOff=-1;
   if(best>60){wide++; if(sWide<0)sWide=f.at; lWide=Math.Max(lWide,f.at-sWide); if(best>worstWide){worstWide=best;worst=" at "+(int)f.at+" ms, x "+(end-best)+" to "+end;}} else sWide=-1; }
  return seen+" pictures (longest pause "+(int)gapT+" ms); page's end not at the window's end: "+off+" (end not seen: "+nored+", most "+worstOff+" px, longest "+(int)lOff+" ms); bare wallpaper wider than 60 px: "+wide+" (widest "+worstWide+", longest "+(int)lWide+" ms"+worst+")"; }
 // the pictures under each other, one line of 3 pixels for each: time runs down
 public static string Smear(double until){ var w=new List<int>(); double s=-1,l=0; int cut=0; foreach(var f in Frames){ if(f.at>until)break; int n=0; foreach(int c in f.row) if(Red(c))n++; w.Add(n); if(n==0)cut++; if(n>60){ if(s<0)s=f.at; l=Math.Max(l,f.at-s);} else s=-1; } w.Sort(); return "red end (14 px at rest): middle "+w[w.Count/2]+", 95 of 100 below "+w[w.Count*95/100]+", widest "+w[w.Count-1]+" px, over 60 px at most "+(int)l+" ms at a stretch; cut off in "+cut+" of "+w.Count; }
 public static void Film(string file){ int n=Math.Min(Frames.Count,700); using(var b=new System.Drawing.Bitmap(960,Math.Max(1,n*2))){ for(int i=0;i<n;i++) for(int x=0;x<960;x++){ var c=System.Drawing.Color.FromArgb(Frames[i].row[x*2]|unchecked((int)0xFF000000)); b.SetPixel(x,i*2,c); b.SetPixel(x,i*2+1,c);} b.Save(file,System.Drawing.Imaging.ImageFormat.Jpeg);} }
}
'@
Add-Type -Namespace U -Name S -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfo(uint a,uint b,string c,uint d);'
[void][U.S]::SystemParametersInfo(0x25, 1, $NUL, 3)
$b = New-Object Drawing.Bitmap 1920, 1080; $g = [Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(255, 0, 255)); $b.Save("$env:TEMP\plain.bmp", [Drawing.Imaging.ImageFormat]::Bmp); [void][U.S]::SystemParametersInfo(20, 0, "$env:TEMP\plain.bmp", 3)
foreach ($n in 'Kept', 'Snipt', 'Typt') { Install $n $(if ($n -eq 'Kept') { 'latest' } else { 'test' }) }
$z = "$env:TEMP\d.zip"; Invoke-WebRequest "https://api.github.com/repos/zBashar/Dockt/actions/artifacts/$env:DOCKT/zip" -Headers @{ Authorization = "Bearer $env:GH_TOKEN" } -OutFile $z; Expand-Archive $z "$env:TEMP\d" -Force; $p = Start-Process (Get-ChildItem "$env:TEMP\d" -Recurse -Filter Dockt-Setup.exe | Select-Object -First 1).FullName '/quiet', '/default' -PassThru; [void]$p.WaitForExit(120000)
[void](Until 60 { [W]::FindWindow('KashkoolBar', $NUL) -ne $Z }); Start-Sleep 12; Say '{ESC}'; Say '{ESC}'; Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }
if (-not (Get-Process Dockt -ErrorAction SilentlyContinue)) { Note 'STOP: Dockt does not run'; exit 1 }
Note "Dockt $((Get-Item "$env:ProgramFiles\Dockt\Dockt.exe").VersionInfo.ProductVersion), Kept $((Get-Item "$env:ProgramFiles\Kept\Kept.exe").VersionInfo.ProductVersion)"
Get-Process Dockt | Stop-Process -Force; Start-Sleep 2; $f = "$env:LOCALAPPDATA\Dockt\settings.txt"; $t = @(Get-Content $f | Where-Object { $_ -notmatch '^tiling=' }) + 'tiling=1'; [IO.File]::WriteAllLines($f, [string[]]$t); Start-Process "$env:ProgramFiles\Dockt\Dockt.exe"; Start-Sleep 8
'<!doctype html><title>Dune</title><style>html,body{margin:0;height:100%;overflow:hidden;font:22px Segoe UI}body{background:#fff}i{position:fixed;top:0;bottom:0;width:14px}#l{left:0;background:#0a0}#r{right:0;background:#f00}p{margin:30px}div{height:60px;margin:0 30px;background:repeating-linear-gradient(90deg,#246 0 40px,#8bd 40px 80px)}</style><i id=l></i><i id=r></i>' + ('<p>Dune Coffee roasts small batches every morning, and every line here has to fold again whenever the window gets another width.</p><div></div>' * 12) | Out-File "$env:TEMP\dune.html" -Encoding utf8
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"; Start-Process $edge "--no-first-run", "--no-default-browser-check", "--user-data-dir=$env:TEMP\edge", "--new-window", "file:///$($env:TEMP -replace '\\','/')/dune.html"; Start-Sleep 9
$browser = [W]::GetForegroundWindow(); Note "browser: $(Front)"; Folder $env:USERPROFILE; Start-Sleep 3; Shot 'rest'; Seen
function Handle { $e = Box $browser; $k = $(if ($e.l -lt 500) { $e.r + 1 } else { $e.l - 1 }); Point 300 500; Point $k 500; Start-Sleep -Milliseconds 1200; $r = New-Object W+R; [void][W]::GetWindowRect([W]::FindWindow('DocktHandle', $NUL), [ref]$r); @((($r.l + $r.r) / 2), (($r.t + $r.b) / 2)) }
function Box($h) { $r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$r); $r }
function Pull($name, $x, $y, $xs, $ys, $seconds) { Section $name; $half = Start-ThreadJob { param($s, $dir) Add-Type -AssemblyName System.Drawing; foreach ($i in 1..4) { Start-Sleep -Milliseconds ($s * 200); $b = New-Object Drawing.Bitmap 1920, 1080; $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0, 0, 0, 0, $b.Size); $b.Save("$dir\mid$i.jpg", [Drawing.Imaging.ImageFormat]::Jpeg) } } -ArgumentList $seconds, $env:TEMP
  [P]::Go($browser, $y, [double[]]$xs, [double[]]$ys, $seconds, 620); [void](Wait-Job $half -Timeout 20)
  Note "$name, while pulled: $([P]::Judge($seconds * 1000 + 60))"; Note "$name, smear: $([P]::Smear($seconds * 1000 + 60))"; Note "$name, with the end: $([P]::Judge(99999))"
  foreach ($i in 1..4) { if (Test-Path "$env:TEMP\mid$i.jpg") { Write-Host "PIC $name-mid$i $([Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:TEMP\mid$i.jpg")))"; Remove-Item "$env:TEMP\mid$i.jpg" } }
  [P]::Film("$env:TEMP\film.jpg"); Write-Host "PIC $name-film $([Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:TEMP\film.jpg")))"; Shot "$name-after"; $r = Box $browser; Note "browser afterwards $($r.l),$($r.t) $($r.r-$r.l)x$($r.b-$r.t)" }
$kept = [W]::GetForegroundWindow()
function Lift($name, $h, $step, $back) { Section $name; [void][W]::SetForegroundWindow($h); Start-Sleep 1; $r = Box $h; $sx = $r.l + ($r.r - $r.l) * 0.6; $sy = $r.t + 16; $to = $(if ($r.l -lt 500) { 1400 } else { 500 })
  $k = 0..200 | ForEach-Object { $q = $_ / 200; [math]::Min(1, [math]::Min($q, 1 - $q) * 3) }; [P]::Step = $step
  [P]::Go($h, 0, [double[]]($k | ForEach-Object { $sx + ($to - $sx) * $_ }), [double[]]($k | ForEach-Object { $sy + 200 * $_ }), 6, 620)
  Note "$name -> $([P]::Carry([int]($sx - $r.l)))"; Note "$name -> $([P]::Judge(99999))"; [P]::Film("$env:TEMP\film.jpg"); Write-Host "PIC $name $([Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:TEMP\film.jpg")))"; Start-Sleep 1 }
foreach ($with in 'dockt', 'alone') {
  if ($with -eq 'alone') { Get-Process Dockt | Stop-Process -Force; Start-Sleep 4; Note "Dockt runs: $([bool](Get-Process Dockt -ErrorAction SilentlyContinue))" }
  Lift "$with-browser-8" $browser 8; Lift "$with-browser-30" $browser 30; Lift "$with-kept-8" $kept 8; Lift "$with-kept-30" $kept 30
}
exit 0
