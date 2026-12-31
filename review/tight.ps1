# Other screens at 100 percent: 1366x768, 1280x720, 1024x768 and a wide one. All that opens must fit.
. "$PSScriptRoot\common.ps1"; Fresh
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class SC { [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)] public struct D { [MarshalAs(UnmanagedType.ByValTStr,SizeConst=32)] public string n; public ushort sv,dv,size,ex; public uint fields; public int px,py; public uint o,fo; public short color,duplex,yres,tt,collate; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=32)] public string form; public ushort logpix; public uint bpp,w,h,flags,freq,a,b,c,d,e,f,g,i; }
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern bool EnumDisplaySettingsW(string n,int m,ref D d); [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int ChangeDisplaySettingsW(ref D d,uint f);
 public static string All(){ var s=""; var d=new D(); d.size=(ushort)Marshal.SizeOf(typeof(D)); for(int i=0;EnumDisplaySettingsW(null,i,ref d);i++){ var t=d.w+"x"+d.h; if(!s.Contains(t+" ")) s+=t+" "; } return s; }
 public static int To(uint w,uint h){ var d=new D(); d.size=(ushort)Marshal.SizeOf(typeof(D)); EnumDisplaySettingsW(null,-1,ref d); d.w=w; d.h=h; d.fields=0x180000; return ChangeDisplaySettingsW(ref d,0); } }
'@
Note "possible: $([SC]::All())"
DocktOff; [IO.File]::WriteAllLines("$DF\desk.txt", [string[]]("clock`t300`t200`t2", "calendar`t1500`t700`t2", "todo`t1100`t100`t2")); DocktOn
foreach ($s in @(1366, 768), @(1280, 720), @(1024, 768), @(2560, 1080), @(1080, 1920)) {
  $w, $h = $s; $n = "${w}x$h"; Note "$n -> $([SC]::To($w, $h))"; Start-Sleep 6; if ([W]::GetSystemMetrics(0) -ne $w) { Note 'not possible here'; continue }
  $m = [int]($w / 2); Shot "$n-rest"; Seen; Press $m 26 2000; Shot "$n-notch"; Say '{ESC}' 700; Point 5 ($h / 2); Start-Sleep 1
  With @() 0x5B 1800; Shot "$n-start"; Say 'note' 1500; Shot "$n-search"; Say '{ESC}' 600; Say '{ESC}' 600
  DocktPage 10; Shot "$n-settings"; Say '{ESC}' 600; Right ($m - 100) ($h - 40) 1300; Shot "$n-menu"; Say '{ESC}' 600
  Folder $env:USERPROFILE; Shot "$n-kept"; Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 1
}
Note "back -> $([SC]::To(1920, 1080))"; Start-Sleep 6; Shot 'back'; Seen
# the corners, each with something to do
DocktOff; Put 'corners=2,3,4,5'; DocktOn; Start-Process notepad; Start-Sleep 3; $k = 0; foreach ($p in @(0, 0), @(1919, 0), @(0, 1079), @(1919, 1079)) { foreach ($twice in 1, 2) { Point 960 600; Start-Sleep 1; [void][W]::SetCursorPos($p[0], $p[1]); [W]::mouse_event(1, 0, 0, 0, $Z); Start-Sleep -Milliseconds 2200; Shot "corner-$k-$twice"; Note "corner $k-$twice front $(Front)" }; $k++ }
Crashes; exit 0
