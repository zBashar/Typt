. ./common.ps1
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class C { [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y); [DllImport("user32.dll")] public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e); [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow(); }
'@
function Click($x,$y){ [void][C]::SetCursorPos($x,$y); Start-Sleep -Milliseconds 80; [C]::mouse_event(2,0,0,0,0); Start-Sleep -Milliseconds 40; [C]::mouse_event(4,0,0,0,0) }
function Vis { [W]::IsWindowVisible((Bar)) }
function Front { [C]::GetForegroundWindow() -eq (Bar) }
Ini 0; Start-Process .\Typt.exe -ArgumentList 'hidden'; Start-Sleep 14
Start-Process notepad; Start-Sleep 4
function Hot { [W]::keybd_event(0x10,0,0,0); Key 0x20; [W]::keybd_event(0x10,0,2,0) }
$ways=@{ shortcut={ Hot }; background={ Post 0x8002 } }
foreach($w in 'shortcut','background'){ $o=@{shown=0;front=0;inside=0;closed=0}; for($i=0;$i -lt 6;$i++){
  Click 100 700; Start-Sleep -Milliseconds 400; if(Vis){ Key 0x1B; Start-Sleep 1 }
  & $ways[$w]; Start-Sleep -Milliseconds 900; if(Vis){$o.shown++}; if(Front){$o.front++}
  if($i%2){ Click 450 384; Start-Sleep -Milliseconds 400; if(Vis){$o.inside++} } else {$o.inside++}
  if($i%3 -eq 0){ Click 950 200 } elseif($i%3 -eq 1){ Click 520 300 } else { Click 60 600 }
  Start-Sleep -Milliseconds 700; if(-not (Vis)){$o.closed++} }
 "OUT $w of 6: shown $($o.shown), had keyboard $($o.front), stayed on click inside $($o.inside), closed on click outside $($o.closed)" }
Hot; Start-Sleep 1; [System.Windows.Forms.SendKeys]::SendWait('figma'); Start-Sleep 2; Tell typed; Key 0x1B; Key 0x1B; Start-Sleep 1; "OUT closed by esc=$(-not (Vis))"
Hot; Start-Sleep 1; Hot; Start-Sleep 1; "OUT shortcut twice closes=$(-not (Vis))"
Hot; Start-Sleep 1; Start-Process cmd; Start-Sleep 3; "OUT other program came up: closed=$(-not (Vis)) bar in front=$(Front)"
