# Tries the real program on a real Windows desktop, the way a person would use it. It runs on GitHub's Windows
# machine after every build (see .github/workflows/release.yml) and needs build\Typt.exe.
#
#   1  The last C++ test version runs with settings of its own and copies something.
#   2  The new file takes its place, exactly as the updater does it. Settings, shortcut and history must still be there.
#   3  The bar opens in the middle, closes on Esc and on a click outside, finds a file, pastes from the history,
#      writes a text shortcut and shows its settings.
#   4  A copy still named Kashkool.exe renames itself.
#
# A line that starts with PIC is a picture of the screen (JPEG, base64).
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class W {
 [StructLayout(LayoutKind.Sequential)] public struct R { public int l,t,r,b; }
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string c,string n);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h,int id,uint m,uint k);
 [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h,int id);
 [DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern int GetWindowRgnBox(IntPtr h,out R r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern int GetDpiForWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern void keybd_event(byte k,byte s,uint f,IntPtr e);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr e);
}
'@
[void][W]::SetProcessDPIAware()
$NUL = [NullString]::Value
$failed = 0
function Check($name, $ok) { if ($ok) { "ok    $name" } else { "FAIL  $name"; $script:failed++ } }
function Bar { [W]::FindWindow('KashkoolBar', $NUL) }
function Open { [W]::IsWindowVisible((Bar)) }
function Owner { $p = 0; [void][W]::GetWindowThreadProcessId((Bar), [ref]$p); $p }
function Key($k) { [W]::keybd_event($k, 0, 0, 0); [W]::keybd_event($k, 0, 2, 0) }
function With($held, $k) { foreach ($h in $held) { [W]::keybd_event($h, 0, 0, 0) }; Key $k; foreach ($h in $held) { [W]::keybd_event($h, 0, 2, 0) }; Start-Sleep -Milliseconds 500 }
function Hot { With 0x11, 0x12 0x20; Start-Sleep -Milliseconds 700 }   # Ctrl+Alt+Space, the shortcut set below
function Ctl($k) { With 0x11 $k }
function Say($t, $wait = 1200) { [System.Windows.Forms.SendKeys]::SendWait($t); Start-Sleep -Milliseconds $wait }
function Copied { Ctl 0x41; Ctl 0x43; Start-Sleep 1; Get-Clipboard -Raw }
function Click($x, $y) { [void][W]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 200; [W]::mouse_event(2, 0, 0, 0, 0); [W]::mouse_event(4, 0, 0, 0, 0); Start-Sleep -Milliseconds 900 }
function Until($seconds, $test) { for ($i = 0; $i -lt $seconds * 4; $i++) { if (& $test) { return $true }; Start-Sleep -Milliseconds 250 }; $false }
function Shot($n) {
  $w = [W]::GetSystemMetrics(0); $h = [W]::GetSystemMetrics(1)
  $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $m = New-Object IO.MemoryStream; $b.Save($m, [Drawing.Imaging.ImageFormat]::Jpeg); "PIC $n " + [Convert]::ToBase64String($m.ToArray())
}
function Middle {
  $h = Bar; $w = New-Object W+R; $r = New-Object W+R; [void][W]::GetWindowRect($h, [ref]$w); [void][W]::GetWindowRgnBox($h, [ref]$r)
  # the glass look has no hard shadow: then the cut-out part is the bar alone
  $shadow = if ($script:glass) { 0 } else { [int](6 * [W]::GetDpiForWindow($h) / 96) }
  [pscustomobject]@{ x = $w.l + ($r.l + $r.r - $shadow) / 2; y = $w.t + ($r.t + $r.b - $shadow) / 2; height = $r.b - $r.t - $shadow }
}

# Windows Server has see-through surfaces switched off; a person's Windows has them on, and the glass look needs them
$look = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
"Transparency before: $((Get-ItemProperty $look -ErrorAction SilentlyContinue).EnableTransparency)"
New-Item $look -Force | Out-Null; Set-ItemProperty $look EnableTransparency 1 -Type DWord
Add-Type -Namespace N -Name S -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr h,uint m,IntPtr w,string l,uint f,uint t,out IntPtr r);'
$r = [IntPtr]::Zero; [void][N.S]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [IntPtr]::Zero, 'ImmersiveColorSet', 2, 2000, [ref]$r)
$new = (Resolve-Path build\Typt.exe).Path
$local = $env:LOCALAPPDATA
$env:KASHKOOL_STYLE = "$env:TEMP\typt shared style"; Remove-Item $env:KASHKOOL_STYLE -Recurse -Force -ErrorAction SilentlyContinue   # never someone's own shared style
$home2 = "$env:TEMP\typt try"; Remove-Item $home2 -Recurse -Force -ErrorAction SilentlyContinue; mkdir $home2 | Out-Null
$files = 'C:\Clients\Dune\Posts'; mkdir $files -Force | Out-Null
$picture = New-Object Drawing.Bitmap 1600, 900; [Drawing.Graphics]::FromImage($picture).Clear([Drawing.Color]::OrangeRed); $picture.Save("$files\Photo day.png")

# 1  the C++ version, as people have it now. Its folder still has the name from before Typt, so that move is tried too.
mkdir "$local\Kashkool" -Force | Out-Null
"[bar]`r`nearly=1`r`nupdates=0`r`nmod=3`r`nkey=32`r`n" | Out-File "$local\Kashkool\settings.ini" -Encoding ascii
$data = "$local\Typt"
# The last C++ version anyone can still download is the public 1.0.2. It has no history and no list of drives yet.
try { Invoke-WebRequest 'https://github.com/zBashar/Typt/releases/download/v1.0.2/Typt.exe' -OutFile "$home2\Typt.exe" } catch { "no C++ version: $_" }
$before = (Get-Item "$home2\Typt.exe" -ErrorAction SilentlyContinue).VersionInfo.ProductVersion
"The version before: $before"
if ($before -and $before -notlike '1.1*') {
  Start-Process "$home2\Typt.exe" -ArgumentList 'hidden'
  Check 'the C++ version starts' (Until 60 { (Bar) -ne [IntPtr]::Zero })
  $old = Owner
  Start-Sleep 12
  "Its files: $((Get-ChildItem "$local\Kashkool", $data -ErrorAction SilentlyContinue).Name -join ', ')"

  # 2  what its updater does: the running file steps aside, the new one takes its name and starts as "restarted"
  Rename-Item "$home2\Typt.exe" 'Typt.exe.old'
  Copy-Item $new "$home2\Typt.exe"
  Stop-Process -Id $old -Force; Start-Sleep 1
  Start-Process "$home2\Typt.exe" -ArgumentList 'restarted', 'hidden'
  [void](Until 280 { Test-Path "$data\drives.bin" })
  Set-Clipboard 'Hello from the history'; Start-Sleep 2
  Set-Clipboard 'copied second'; Start-Sleep 2
} else {
  "The test release is already the Rust one, or could not be fetched: starting fresh."
  Copy-Item $new "$home2\Typt.exe"
  Start-Process "$home2\Typt.exe" -ArgumentList 'hidden'
  [void](Until 280 { Test-Path "$data\drives.bin" })
  Set-Clipboard 'Hello from the history'; Start-Sleep 2
}
Check 'the Rust version starts in its place' (Until 60 { (Bar) -ne [IntPtr]::Zero })
$mine = Owner
Check 'it is the new file that runs' ((Get-Process -Id $mine).Path -eq "$home2\Typt.exe" -and (Get-Item "$home2\Typt.exe").VersionInfo.ProductVersion -like '1.1*')
Check 'the file of the version before is cleared away' (Until 20 { -not (Test-Path "$home2\Typt.exe.old") })
$ini = Get-Content "$data\settings.ini" -Raw
Check 'the settings are kept' ($ini -match 'mod=3' -and $ini -match 'key=32' -and $ini -match 'early=1' -and $ini -match 'updates=0')
Start-Sleep 15   # the page loads

# 3  the window
Start-Process notepad; Start-Sleep 5; Say 'A ' 500
Hot
Check 'the kept shortcut opens the bar' (Until 5 { Open })
Start-Sleep 1
$glass = $false; $m = Middle
if ([Math]::Abs($m.x - [W]::GetSystemMetrics(0) / 2) -gt 2) { $glass = $true; $m = Middle }
"Glass look: $glass"
$sx = [W]::GetSystemMetrics(0) / 2; $sy = [W]::GetSystemMetrics(1) / 2
"The bar's middle is $($m.x), $($m.y); the screen's is $sx, $sy; height $($m.height)"
Check 'it opens in the middle of the screen' ([Math]::Abs($m.x - $sx) -le 2 -and [Math]::Abs($m.y - $sy) -le 80 -and $m.height -gt 30)
Shot open
Say '{ESC}' 700
Check 'Esc closes it' (-not (Open))
Hot; [void](Until 5 { Open })
Click 30 ([W]::GetSystemMetrics(1) - 200)
Check 'a click outside closes it' (Until 3 { -not (Open) })

Start-Process notepad; Start-Sleep 4; Say 'B ' 500
Hot; Say 'clipboard' 1500; Say '{ENTER}' 1500; Shot history; Say 'hello' 1200; Say '{ENTER}' 1500
$got = Copied
Check "pasted from the history: [$got]" ($got -like '*Hello from the history*')
Say '{END}' 300

Hot; Say 'new text' 1500; Say '{ENTER}' 1000; Say 'tnx' 300; Say '{ENTER}' 300; Say 'Thank you' 300; Ctl 0x0D; Start-Sleep 1
Say '{ESC}' 500; Say '{ESC}' 500; Say '{ESC}' 500
if (-not (Open)) { Hot }
Say 'tnx' 1500; Shot shortcut; Say '{ENTER}' 1500
$got = Copied
Check "a text shortcut writes its text: [$got]" ($got -like '*Thank you*')
Check 'the text shortcut is saved' ((Get-Content "$data\texts.json" -Raw -ErrorAction SilentlyContinue) -like '*Thank you*')
Say '{END}' 300

Hot; Say 'photo day' 2500; Shot search; Say '{ESC}' 500
# an open window is found by its title, and Enter goes to it
if (-not (Open)) { Hot }
Say 'untitled' 2000; Shot windows; Say '{ESC}' 500
if (-not (Open)) { Hot }
Say 'photo day' 2000
Ctl 0x4B; Start-Sleep 1; Shot actions; Say '{ESC}' 600
if (-not (Open)) { Hot }
Ctl 0xBC; Start-Sleep 1; Shot settings
# the styles of the kit: Enter on the line shows all eight. Moving onto one changes nothing, Enter takes it, Ctrl+Z brings the last one back
Say '{DOWN}{DOWN}{DOWN}' 500; Say '{ENTER}' 1500; Shot style-choose
Say '{RIGHT}' 1500; Shot style-pointed
Check 'moving onto a style does not choose it' ((Get-Content "$data\settings.ini" -Raw) -notmatch 'kit_style=Mac')
Say '{ENTER}' 1500; Shot style-chosen
$ini = Get-Content "$data\settings.ini" -Raw
Check 'a style chosen here is its own' ($ini -match 'kit_style=Mac' -and $ini -match 'kit_style_follow=0')
Say '^z' 1500
Check 'and undo brings back the one before' ((Get-Content "$data\settings.ini" -Raw) -notmatch 'kit_style=Mac')
Say '{RIGHT}{RIGHT}' 1000; Say '{ENTER}' 1500
# Make it universal: the file the tools share names Typt's style
Say '{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}' 800; Say '{ENTER}' 1500
$shared = Get-Content "$env:KASHKOOL_STYLE\style.txt" -Raw -ErrorAction SilentlyContinue
"Shared: $shared"
Check 'made universal, the shared style is Typt''s' ($shared -match 'look=Liquid Glass' -and $shared -match 'by=Typt')
Check 'and Typt goes with it again' ((Get-Content "$data\settings.ini" -Raw) -match 'kit_style_follow=1')
Say '{ESC}' 600; Say '{ESC}' 600; Say '{ESC}' 600; Say '{ESC}' 600 # the page, the settings, the words, the bar
# another tool makes its style universal: Typt wears it the next time it opens
"look=Kashkool`r`ntone=0`r`ndark=0`r`naccent=`r`nstamp=4102444800`r`nby=Dockt`r`n" | Out-File "$env:KASHKOOL_STYLE\style.txt" -Encoding ascii
Start-Sleep 1; Hot; Start-Sleep 1; Shot style-kashkool
Check 'a style made universal elsewhere is taken' ((Get-Content "$data\settings.ini" -Raw) -match 'kit_style=Kashkool')
Say '{ESC}' 600; Say '{ESC}' 600
# each of the eight as it looks on a real desktop, dark and light by turns
$stamp = 4102444801; $dark = 1
foreach ($look in 'Windows', 'Mac', 'Liquid Glass', 'Aero', 'Clear', 'Linux', 'Kashkool', 'Frosted') {
  "look=$look`r`ncolour=`r`ndark=$dark`r`nstamp=$stamp`r`nby=Dockt`r`n" | Out-File "$env:KASHKOOL_STYLE\style.txt" -Encoding ascii; $stamp++; $dark = 1 - $dark
  Start-Sleep 1; Hot; Say 'photo day' 2000; Shot "eight-$($look.ToLower().Replace(' ', '-'))"
  Check "Typt wears $look" ((Get-Content "$data\settings.ini" -Raw) -match "kit_style=$look")
  Say '{ESC}' 600; Say '{ESC}' 600
}
# liquid glass, which Typt draws itself: over a dark page, a white one and a crowd of tiles, each filling the screen
$behind = @'
param($kind)
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$s = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$b = New-Object Drawing.Bitmap $s.Width, $s.Height; $g = [Drawing.Graphics]::FromImage($b)
if ($kind -eq 'busy') {
  $g.Clear([Drawing.Color]::Coral); $all = 'Crimson', 'Gold', 'SeaGreen', 'DodgerBlue', 'MediumOrchid', 'White', 'Black'
  for ($y = 0; $y * 62 -lt $s.Height; $y++) { for ($x = 0; $x * 62 -lt $s.Width; $x++) { $g.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromName($all[($x * 3 + $y * 5) % 7]))), $x * 62 + 9, $y * 62 + 9, 53, 53) } }
} else {
  $paper, $ink = if ($kind -eq 'dark') { [Drawing.Color]::FromArgb(21, 23, 28), [Drawing.Color]::FromArgb(154, 163, 181) } else { [Drawing.Color]::White, [Drawing.Color]::FromArgb(34, 34, 34) }
  $g.Clear($paper); $f = New-Object Drawing.Font 'Segoe UI', 11
  for ($y = 0; $y -lt $s.Height; $y += 24) { $g.DrawString(('Notes for the coffee brand: the cup, the invoice and the plan for March. ' * 4), $f, (New-Object Drawing.SolidBrush $ink), 4, $y) }
}
$w = New-Object Windows.Forms.Form; $w.FormBorderStyle = 'None'; $w.StartPosition = 'Manual'; $w.Bounds = $s; $w.BackgroundImage = $b; [void]$w.ShowDialog()
'@
$behind | Out-File "$env:TEMP\behind.ps1" -Encoding utf8
foreach ($kind in 'dark', 'bright', 'busy') {
  $page = Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "$env:TEMP\behind.ps1", $kind -PassThru
  Start-Sleep 5; Click 40 300
  foreach ($dark in 1, 0) {
    "look=Liquid Glass`r`ntone=0`r`ndark=$dark`r`naccent=`r`nstamp=$stamp`r`nby=Dockt`r`n" | Out-File "$env:KASHKOOL_STYLE\style.txt" -Encoding ascii; $stamp++
    Start-Sleep 1; Hot; Say 'photo day' 2500
    Check "liquid glass opens over the $kind page" (Open)
    Shot "liquid-$(if ($dark) { 'dark' } else { 'light' })-over-$kind"
    Say '{ESC}' 600; Say '{ESC}' 600
  }
  Stop-Process -Id $page.Id -Force -ErrorAction SilentlyContinue; Start-Sleep 1
}
Check 'closed at the end' (-not (Open))

# coming back from a locked screen and from sleep: the shortcut works on the first press
[void][W]::PostMessage((Bar), 0x02B1, 8, 0); [void][W]::PostMessage((Bar), 0x0218, 18, 0); Start-Sleep 1
Hot
Check 'the shortcut opens the bar on the first press after an unlock' (Open)
[void][W]::PostMessage((Bar), 0x02B1, 8, 0); Start-Sleep 1
Check 'what was open is closed when the screen is unlocked' (-not (Open))
Hot
Check 'and the shortcut opens it again at once' (Open)
Say '{ESC}' 600; Say '{ESC}' 600

# Windows' own keys: asked for the way the installer asks, while Typt runs
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$exe = (Get-Process -Id $mine).Path
Start-Process $exe -ArgumentList '--default', 'on' -Wait
Start-Sleep 2
Check 'Windows is told to leave Win+V alone' ((Get-ItemProperty $adv).DisabledHotkeys -eq 'V')
Check 'the choice is in the settings' ((Get-Content "$data\settings.ini" -Raw) -match 'windows=1')
Check 'the copy that runs is still the same one' ((Owner) -eq $mine)
# Windows reads that when its own bar starts: start it again, as a sign-in would
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Start-Sleep 8
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer; Start-Sleep 8 }
Start-Sleep 35
With 0x5B 0x56; Start-Sleep 1
$took = Open
"Win+V opens Typt after Windows started again: $took"
if ($took) { Say '{ESC}' 600; Say '{ESC}' 600 }
With 0x5B 0x53; Start-Sleep 2
$search = Open
Check 'Win+S does not open Typt' (-not $search)
Key 0x1B; Start-Sleep 1; Key 0x1B; Start-Sleep 1
With 0x5B 0x56; Start-Sleep 1; $took = Open
if ($took) { Shot winv; Say '{ESC}' 600; Say '{ESC}' 600 } else { Key 0x1B; Start-Sleep 1 }
Start-Process $exe -ArgumentList '--default', 'off' -Wait
Start-Sleep 2
Check 'Windows gets its keys back' ($null -eq (Get-ItemProperty $adv).DisabledHotkeys)
Check 'and the settings say so' ((Get-Content "$data\settings.ini" -Raw) -match 'windows=0')
Check 'closed after that' (-not (Open))

$p = Get-Process -Id $mine
"Memory: $([int]($p.PrivateMemorySize64 / 1mb)) MB private, $([int]($p.WorkingSet64 / 1mb)) MB in use, processor $([int]$p.CPU) s"
Get-ChildItem $data -File | ForEach-Object { "kept $($_.Name) $($_.Length)" }
Check 'still running' (-not $p.HasExited)

# 4  the name from before Typt
Stop-Process -Id $mine -Force; Start-Sleep 2
$k = "$env:TEMP\typt try 2"; Remove-Item $k -Recurse -Force -ErrorAction SilentlyContinue; mkdir $k | Out-Null
Copy-Item $new "$k\Kashkool.exe"
Start-Process "$k\Kashkool.exe" -ArgumentList 'hidden'
Check 'Kashkool.exe becomes Typt.exe' (Until 30 { (Test-Path "$k\Typt.exe") -and -not (Test-Path "$k\Kashkool.exe") })
Check 'and runs under the new name' (Until 30 { (Bar) -ne [IntPtr]::Zero -and (Get-Process -Id (Owner)).Path -eq "$k\Typt.exe" })
if ((Bar) -ne [IntPtr]::Zero) { Stop-Process -Id (Owner) -Force }

# 5  another program holds the same shortcut: Typt opens all the same, at start and after that program lets go
Start-Sleep 2
$held = [W]::RegisterHotKey([IntPtr]::Zero, 77, 3, 0x20)
"Another program took Ctrl+Alt+Space first: $held"
Start-Process "$k\Typt.exe" -ArgumentList 'hidden'
[void](Until 30 { (Bar) -ne [IntPtr]::Zero }); Start-Sleep 12
Check 'it starts closed' (-not (Open))
Hot
Check 'the shortcut opens Typt although another program holds the keys' (Open)
Shot taken
Hot
Check 'and closes it' (-not (Open))
[void][W]::UnregisterHotKey([IntPtr]::Zero, 77); Start-Sleep 5
Hot
Check 'it still opens once the other program let go' (Open)
Hot

# 6  the running copy hangs: opening Typt again, as from the Windows menu, ends with a bar all the same
$stuck = Owner
[void][W]::NtSuspendProcess((Get-Process -Id $stuck).Handle)
Start-Process "$k\Typt.exe"
Check 'opening Typt again replaces a copy that hangs' (Until 60 { (Bar) -ne [IntPtr]::Zero -and (Owner) -ne $stuck })
Check 'and its bar is open' (Until 30 { Open })
Check 'the copy that hung is gone' ($null -eq (Get-Process -Id $stuck -ErrorAction SilentlyContinue))
Say '{ESC}' 600; Say '{ESC}' 600
# and a copy that is fine just opens its bar
$fine = Owner
Start-Process "$k\Typt.exe"; Start-Sleep 3
Check 'opening Typt again shows the bar of the copy that runs' ((Open) -and (Owner) -eq $fine)
if ((Bar) -ne [IntPtr]::Zero) { Stop-Process -Id (Owner) -Force }

"$failed failed"
exit $failed
