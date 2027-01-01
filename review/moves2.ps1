# Who moves the files twice? The same request to Kept without a drag; a drag onto Kept's own side list; a drag onto the dock with Kept's request counted.
. "$PSScriptRoot\common.ps1"; Fresh
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; public class CD { [StructLayout(LayoutKind.Sequential)] struct D { public IntPtr d; public int n; public IntPtr p; }
[DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr FindWindowW(string c,string t); [DllImport("user32.dll")] static extern IntPtr SendMessageW(IntPtr h,uint m,IntPtr w,ref D l);
public static long Ask(string t){ var d=new D(); d.d=(IntPtr)2; d.n=t.Length*2; d.p=Marshal.StringToHGlobalUni(t); return (long)SendMessageW(FindWindowW("KeptHome",null),0x4A,IntPtr.Zero,ref d); } }
'@
$d = "$env:USERPROFILE\Documents\DUNE carry"; $down = "$env:USERPROFILE\Downloads"
function Ask($t) { $w = @([W]::All() | Where-Object { $_ -match 'KeptWork|32770' }); Note "${t}: left $(@(Get-ChildItem $d -ErrorAction SilentlyContinue).Count), arrived $(@(Get-ChildItem $down -File).Count); windows: $($w -join ' ; ')"; if ($w) { Shot "$($t -replace '\W', '_')"; Say '{ESC}' 600; Say '{ESC}' 600 } }
function New4($n) { Get-ChildItem $d, $down -File -ErrorAction SilentlyContinue | Remove-Item -Force; mkdir $d -Force | Out-Null; foreach ($i in 1..$n) { "text $i" | Set-Content "$d\file $i.txt" }; Start-Sleep 1 }
foreach ($k in 1..5) { New4 $(if ($k -lt 3) { 4 } else { 30 }); $a = [CD]::Ask("move`n$down`n" + ((Get-ChildItem $d | ForEach-Object FullName) -join "`n")); Start-Sleep 3; Ask "asked $k answer $a" }
Folder $d
foreach ($k in 1..3) { New4 4; $a = [CD]::Ask("move`n$down`n" + ((Get-ChildItem $d | ForEach-Object FullName) -join "`n")); Start-Sleep 3; Ask "asked with its window $k answer $a" }
function Drag($t, $slow) { Say '{F5}' 900; Say '^a' 500; $p = @(Parts 'KeptWindow') | Where-Object { $_.Name -like 'file 2*' } | Select-Object -First 1; if (-not $p) { Note 'no row'; return }; $a = $p.X; Point $a $p.Y; [W]::mouse_event(2, 0, 0, 0, $Z); Start-Sleep -Milliseconds 150; foreach ($s in 1..20) { Point ([int]($a + ($t.X - $a) * $s / 20)) ([int]($p.Y + ($t.Y - $p.Y) * $s / 20)) }; Start-Sleep -Milliseconds 700; [W]::mouse_event(4, 0, 0, 0, $Z); Start-Sleep 3 }
$side = @(Parts 'KeptWindow') | Where-Object { $_.Name -match '^Downloads' } | Select-Object -First 1; Note "side: $($side.Name) $($side.X),$($side.Y)"
foreach ($k in 1..4) { New4 4; Drag $side; Ask "own side list $k" }
$dock = @(Parts 'DocktDock') | Where-Object { $_.Name -match '^Downloads' } | Select-Object -First 1
foreach ($k in 1..3) { New4 4; Drag $dock; Ask "dock $k" }
Start-Process explorer.exe; Start-Sleep 1; Crashes; exit 0
