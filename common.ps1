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
 [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)] public struct DM { [MarshalAs(UnmanagedType.ByValTStr,SizeConst=32)] public string n; public short sv,dv,sz,ex; public int f,px,py,or,fo; public short c,d,y,tt,co; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=32)] public string fn; public short lp; public int bpp,w,h,fl,hz,a1,a2,a3,a4,a5,a6,a7,a8; }
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern bool EnumDisplaySettings(string d,int i,ref DM m);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int ChangeDisplaySettings(ref DM m,int f);
 [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern int GetDpiForWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern int GetDisplayConfigBufferSizes(int f,out int p,out int m);
 [DllImport("user32.dll")] public static extern int QueryDisplayConfig(int f,ref int p,byte[] pa,ref int m,byte[] ma,IntPtr z);
 [DllImport("user32.dll")] public static extern int DisplayConfigSetDeviceInfo(byte[] b);
 public static int Scale(int rel) { int p,m; GetDisplayConfigBufferSizes(2,out p,out m); var pa=new byte[72*p]; var ma=new byte[64*m]; int r=QueryDisplayConfig(2,ref p,pa,ref m,ma,IntPtr.Zero); if(r!=0) return 1000+r; var b=new byte[24]; BitConverter.GetBytes(-4).CopyTo(b,0); BitConverter.GetBytes(24).CopyTo(b,4); Array.Copy(pa,0,b,8,12); BitConverter.GetBytes(rel).CopyTo(b,20); return DisplayConfigSetDeviceInfo(b); }
 [DllImport("user32.dll")] public static extern void keybd_event(byte k,byte s,uint f,IntPtr e);
}
'@
[void][W]::SetProcessDPIAware()
$NUL=[NullString]::Value
function Bar { [W]::FindWindow('KashkoolBar',$NUL) }
function Tell($n){ $h=Bar; $w=New-Object W+R; $r=New-Object W+R; [void][W]::GetWindowRect($h,[ref]$w); [void][W]::GetWindowRgnBox($h,[ref]$r); $d=[W]::GetDpiForWindow($h); $sh=[int](6*$d/96)
 "OUT $n visible=$([W]::IsWindowVisible($h)) dpi=$d middle x=$($w.l+($r.l+$r.r-$sh)/2) y=$($w.t+($r.t+$r.b-$sh)/2) screen middle $([W]::GetSystemMetrics(0)/2),$([W]::GetSystemMetrics(1)/2) height=$($r.b-$r.t-$sh)" }
function Key($k){ [W]::keybd_event($k,0,0,0); [W]::keybd_event($k,0,2,0) }
function Post($m,$w=0){ [void][W]::PostMessage((Bar),$m,$w,0) }
function Ini($u){ mkdir "$env:LOCALAPPDATA\Kashkool" -Force | Out-Null; "[bar]`r`nearly=1`r`nupdates=$u`r`n" | Out-File "$env:LOCALAPPDATA\Kashkool\settings.ini" -Encoding ascii }
function Shot($n){ $W=[W]::GetSystemMetrics(0);$H=[W]::GetSystemMetrics(1); $b=New-Object Drawing.Bitmap $W,$H; $g=[Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0,0,0,0,$b.Size); $m=New-Object IO.MemoryStream; $b.Save($m,[Drawing.Imaging.ImageFormat]::Jpeg); "PIC $n "+[Convert]::ToBase64String($m.ToArray()) }
function Ids { (Get-Process Typt,Kashkool -ErrorAction SilentlyContinue | % Id) -join ',' }
