param($url)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class W {
 [StructLayout(LayoutKind.Sequential)] public struct R { public int l,t,r,b; }
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string c,string n);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern int GetWindowRgnBox(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,int m,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] public static extern void keybd_event(byte k,byte s,uint f,IntPtr e);
}
'@
mkdir shots | Out-Null; mkdir "$env:LOCALAPPDATA\Kashkool" -Force | Out-Null
"[bar]`r`nearly=1`r`nupdates=0`r`n" | Out-File "$env:LOCALAPPDATA\Kashkool\settings.ini" -Encoding ascii
Invoke-WebRequest $url -OutFile Typt.exe
$s=[System.Windows.Forms.Screen]::PrimaryScreen; "screen $($s.Bounds) work $($s.WorkingArea)"
function Shot($n){ $b=New-Object Drawing.Bitmap $s.Bounds.Width,$s.Bounds.Height; $g=[Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0,0,0,0,$b.Size); $m=New-Object IO.MemoryStream; $b.Save($m,[Drawing.Imaging.ImageFormat]::Jpeg); $script:pics+="PIC $n "+[Convert]::ToBase64String($m.ToArray())+"`n" }
function Tell($n){ $h=[W]::FindWindow('KashkoolBar',[NullString]::Value); $w=New-Object W+R; $r=New-Object W+R; [void][W]::GetWindowRect($h,[ref]$w); [void][W]::GetWindowRgnBox($h,[ref]$r)
 "$n visible=$([W]::IsWindowVisible($h)) window=$($w.l),$($w.t),$($w.r),$($w.b) cut=$($r.l),$($r.t),$($r.r),$($r.b) middle x=$($w.l+($r.l+$r.r-6)/2) y=$($w.t+($r.t+$r.b-6)/2) wanted $($s.Bounds.Width/2),$($s.Bounds.Height/2)" }
function Key($k){ [W]::keybd_event($k,0,0,0); [W]::keybd_event($k,0,2,0) }
$p=Start-Process .\Typt.exe -PassThru
Start-Sleep 25; Tell first; Shot first
Key 0x28; Start-Sleep -Milliseconds 120; Shot growing; Start-Sleep 2; Tell open; Shot open
Key 0x1B; Start-Sleep 1; Key 0x1B; Start-Sleep 2; Tell hidden
$h=[W]::FindWindow('KashkoolBar',[NullString]::Value); [void][W]::PostMessage($h,0x8002,0,0); Start-Sleep 2; Tell again; Shot again
$p.Kill(); $pics
