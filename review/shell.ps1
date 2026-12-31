# Windows' desktop program restarts while Dockt runs; the terminal over the whole screen; double click on titles; a window's own edges.
. "$PSScriptRoot\common.ps1"; Fresh
function Where1($t) { $d = Rect ([W]::FindWindow('DocktDock', $NUL)); $b = [W]::FindWindow('Shell_TrayWnd', $NUL); $q = Rect $b; $w = [Windows.Forms.Screen]::PrimaryScreen; Add-Type -AssemblyName PresentationFramework; $a = [Windows.SystemParameters]::WorkArea; Note "${t}: dock $($d.l),$($d.t),$($d.r),$($d.b); work area $($a.X),$($a.Y),$($a.Right),$($a.Bottom); taskbar $($q.l),$($q.t),$($q.r),$($q.b); note file $(Get-Content "$DF\taskbar.txt" -ErrorAction SilentlyContinue)" }
Where1 'before'; Stop-Process -Name explorer -Force; foreach ($s in 3, 5, 8, 14, 30) { Start-Sleep $s; Where1 "explorer gone, +$s" }; Shot 'after-shell'
$n = Start-Process notepad -WindowStyle Maximized -PassThru; Start-Sleep 3; $r = Rect $n.MainWindowHandle; Note "maximized notepad $($r.l),$($r.t),$($r.r),$($r.b)"; Shot 'after-shell-max'; $n.Kill(); Start-Sleep 1
DocktOff; DocktOn; Where1 'Dockt anew'; Shot 'dockt-anew'
$t = Get-Process WindowsTerminal -ErrorAction SilentlyContinue | Where-Object MainWindowHandle | Select-Object -First 1; Note "terminal: $($t.Id) $($t.MainWindowTitle)"
if ($t) { [void][W]::SetForegroundWindow($t.MainWindowHandle); Start-Sleep 1; Note "front $(Front)"; Say '{F11}' 3000; $r = Rect $t.MainWindowHandle; Note "terminal full $($r.l),$($r.t),$($r.r),$($r.b), front $(Front)"; Shot 'terminal-full'; Say '{F11}' 2500; Shot 'terminal-back' }
Start-Process msedge '--no-first-run', '--start-fullscreen', 'https://example.com'; Start-Sleep 9; Shot 'edge-start-full'; Say '%{F4}' 1500; Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force
Crashes; Which; exit 0
