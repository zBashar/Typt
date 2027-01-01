# Windows' own scale changed while the four apps run: 125, 150, 175 percent and back. Everything that opens must fit, be sharp and stand where it belongs; then animations off in Windows and the high contrast of Windows.
param($g = 'en')
. "$PSScriptRoot\common.ps1"; Fresh; if ($g -ne 'en') { Speak $g }
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class Dpi {
  [StructLayout(LayoutKind.Sequential)] struct L { public uint lo; public int hi; }
  [StructLayout(LayoutKind.Sequential)] struct P { public L a; public uint id, mode, flags; public L ta; public uint tid, tm, tech, rot, sc; public uint r1, r2, so; public int av; public uint tf; public uint fl; }
  [StructLayout(LayoutKind.Sequential)] struct G { public int type, size; public L a; public uint id; public int min, cur, max; }
  [StructLayout(LayoutKind.Sequential)] struct S { public int type, size; public L a; public uint id; public int step; }
  [DllImport("user32")] static extern int GetDisplayConfigBufferSizes(uint f, out uint p, out uint m);
  [DllImport("user32")] static extern int QueryDisplayConfig(uint f, ref uint p, IntPtr pa, ref uint m, IntPtr ma, IntPtr t);
  [DllImport("user32")] static extern int DisplayConfigGetDeviceInfo(ref G g);
  [DllImport("user32")] static extern int DisplayConfigSetDeviceInfo(ref S s);
  public static string Set(int step, bool set) {
    uint p, m; GetDisplayConfigBufferSizes(2, out p, out m); IntPtr pa = Marshal.AllocHGlobal(72 * (int)p), ma = Marshal.AllocHGlobal(64 * (int)m);
    int q = QueryDisplayConfig(2, ref p, pa, ref m, ma, IntPtr.Zero); var l = (L)Marshal.PtrToStructure(pa, typeof(L)); uint id = (uint)Marshal.ReadInt32(pa, 8);
    var g = new G { type = -3, size = 32, a = l, id = id }; int a = DisplayConfigGetDeviceInfo(ref g); string o = "query " + q + " get " + a + " min " + g.min + " cur " + g.cur + " max " + g.max;
    if (set) { var s = new S { type = -4, size = 24, a = l, id = id, step = step }; o += " set " + step + ": " + DisplayConfigSetDeviceInfo(ref s); } return o; }
  [DllImport("user32")] public static extern int GetDpiForSystem();
  [DllImport("user32")] public static extern int GetDpiForWindow(IntPtr h);
  [DllImport("user32", CharSet = CharSet.Unicode)] public static extern bool SystemParametersInfo(int a, int b, IntPtr c, int d);
}
'@
Note "scale: $([Dpi]::Set(0, $false))"; $min = if ([Dpi]::Set(0, $false) -match 'min (-?\d+)') { [int]$matches[1] } else { 0 }
function Look($t) { Start-Sleep 3; Note "$t dpi of the dock: $([Dpi]::GetDpiForWindow([W]::FindWindow('DocktDock', $NUL)))"; Seen; Small "$g-$t-rest" 0 0 1920 1080 0.5
  With @() 0x5B 1300; Small "$g-$t-start" 0 0 1920 1080 0.5; Paste 'note' 1200; Small "$g-$t-find" 0 0 1920 1080 0.5; Say '{ESC}' 300; Say '{ESC}' 300; Press ([int]([W]::GetSystemMetrics(0) / 2)) 12 1600; Small "$g-$t-notch" 0 0 1920 1080 0.5; Say '{ESC}' 300; Say '{ESC}' 300
  DocktPage 5; Small "$g-$t-settings" 0 0 1920 1080 0.5; Say '{ESC}' 500; With 0x10 0x20 1500; Paste '5/2' 1500; Small "$g-$t-typt" 0 0 1920 1080 0.5; Say '{ESC}' 300; Say '{ESC}' 300
  $d = @(Parts 'DocktDock') | Where-Object Name | Select-Object -Skip 1 -First 1; if ($d) { Right $d.X $d.Y 900; Small "$g-$t-menu" 0 0 1920 1080 0.5; Say '{ESC}' 400 }
  With @(0x5B, 0x10) 0x53 1500; Small "$g-$t-snipt" 0 0 1920 1080 0.5; Say '{ESC}' 300; Say '{ESC}' 300 }
Folder $env:USERPROFILE; foreach ($k in 1, 2, 3) { Note ([Dpi]::Set($min + $k, $true)); Look "$(100 + 25 * $k)" }; Note ([Dpi]::Set($min, $true)); Look 'back'
[void][Dpi]::SystemParametersInfo(0x1043, 0, $Z, 3); Start-Sleep 1; With @() 0x5B 150; Small "$g-still-start" 0 0 1920 1080 0.5; Say '{ESC}' 150; Press 960 12 150; Small "$g-still-notch" 0 0 1920 1080 0.5; Say '{ESC}' 300; [void][Dpi]::SystemParametersInfo(0x1043, 0, [IntPtr]1, 3)
Crashes; Which; exit 0
