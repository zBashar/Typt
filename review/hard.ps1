# Windows as others have it: high contrast, animations off, no internet, big words, left hand. All four apps.
. "$PSScriptRoot\common.ps1"; Fresh
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class HC { [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)] public struct H { public int size; public int flags; public string scheme; }
 [DllImport("user32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern bool SystemParametersInfoW(uint a,uint p,ref H h,uint f); [DllImport("user32.dll",EntryPoint="SystemParametersInfoW")] static extern bool Set(uint a,uint p,IntPtr v,uint f);
 public static bool On(bool on){ var h=new H(); h.size=Marshal.SizeOf(typeof(H)); h.flags=on?0x7F:0x7E; h.scheme=on?"High Contrast Black":""; return SystemParametersInfoW(0x43,(uint)h.size,ref h,3); }
 public static bool Moves(bool on){ return Set(0x1043,0,new IntPtr(on?1:0),3); } }
'@
function Tour($n) {
  Point 960 700; Shot "$n-rest"; Press 960 26 1800; Small "$n-notch" 560 0 800 700 1; Say '{ESC}' 900
  With @(0x5B) 0x53 1800; Say 'note' 1500; Small "$n-search" 460 100 1000 800 1; Say '{ESC}' 700; Say '{ESC}' 700
  DocktPage 2; Small "$n-settings" 460 240 1000 640 1; DocktPage 10; Small "$n-tiling" 460 240 1000 640 1; Say '{ESC}' 600
  Right 830 1040 1300; Small "$n-dockmenu" 500 500 900 580 1; Say '{ESC}' 600
  Folder $env:USERPROFILE; Shot "$n-kept"; Right 960 560 1200; Small "$n-keptmenu" 460 240 1000 800 1; Say '{ESC}' 500; Get-Process Kept | Where-Object MainWindowHandle | ForEach-Object { [void]$_.CloseMainWindow() }; Start-Sleep 1
}
DocktOff; Put 'town=Riyadh', 'near=weather,battery'; [IO.File]::WriteAllLines("$DF\desk.txt", [string[]]("clock`t300`t200`t2", "weather`t620`t200`t2", "todo`t940`t200`t2", "calendar`t1260`t200`t2")); [IO.File]::WriteAllLines("$DF\todo.txt", [string[]]('Send the DUNE menu', 'Order beans')); DocktOn
Note "high contrast on: $([HC]::On($true))"; Start-Sleep 12; Tour 'hc'
Get-Process Typt, snipt -ErrorAction SilentlyContinue | ForEach-Object { Note "$($_.ProcessName) runs" }
With @(0x11) 0x20 2500; Say 'paper' 1500; Shot 'hc-typt'; Say '{ESC}' 700
Note "high contrast off: $([HC]::On($false))"; Start-Sleep 12; Shot 'hc-gone'
DocktOff; Remove-Item "$DF\weather.txt" -ErrorAction SilentlyContinue
Get-ChildItem "$env:ProgramFiles\Dockt\Dockt.exe", "$env:ProgramFiles\Kept\Kept.exe" | ForEach-Object { New-NetFirewallRule -DisplayName "no $($_.Name)" -Direction Outbound -Program $_.FullName -Action Block | Out-Null }; Set-NetFirewallProfile -All -Enabled True
DocktOn; Start-Sleep 15; Tour 'offline'; DocktPage 8; Start-Sleep 1; Small 'offline-about' 460 240 1000 640 1; Say '{ESC}'
Press 1080 330 1500; Small 'offline-weather' 560 160 800 500 1; Say '{ESC}'
Crashes; exit 0
