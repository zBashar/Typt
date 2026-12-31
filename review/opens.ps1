# Kept in place of a program's Open and Save windows: what hands do from habit.
. "$PSScriptRoot\common.ps1"; Fresh
$d = "$env:USERPROFILE\Documents\DUNE files"; mkdir "$d\inside" -Force | Out-Null; 'one' | Set-Content "$d\DUNE menu.txt"; 'two' | Set-Content "$d\a second.txt"; 'three' | Set-Content "$d\inside\deep.txt"; 'x' | Set-Content "$d\logo.svg"
$np = $null
function OpenW($file) { Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1; $script:np = Start-Process notepad "`"$d\$file`"" -PassThru; Start-Sleep 2; Say '^o' 2600 }
function After($t) { Start-Sleep 1; $np.Refresh(); $w = [W]::All() | Where-Object { $_ -match '#32770|KeptWindow' }; Note "${t}: front $(Front); notepad '$($np.MainWindowTitle)'; windows: $($w -join ' ; ')" }
OpenW 'DUNE menu.txt'; After 'opened'; Shot 'open-first'
Say 'a second.txt' 800; Shot 'open-typed'; Say '{ENTER}' 1500; After 'typed a name at once, Enter'
OpenW 'DUNE menu.txt'; Paste "$d\inside\deep.txt" 800; Shot 'open-pasted'; Say '{ENTER}' 2000; After 'pasted a path at once, Enter'; Shot 'open-pasted-after'; Say '{ESC}'; Say '{ESC}'
OpenW 'DUNE menu.txt'; Say '{ENTER}' 2500; After 'Enter with nothing chosen'; Shot 'open-enter'; Say '{ESC}' 900; Say '{ESC}' 900; After 'then Escape twice'
OpenW 'DUNE menu.txt'; Paste "`"$d\a second.txt`"" 500; Say '{ENTER}' 1800; After 'a path in quotation marks'; Say '{ESC}'; Say '{ESC}'
OpenW 'DUNE menu.txt'; Paste "$d\inside" 500; Say '{ENTER}' 1800; After 'a folder as path'; Shot 'open-folder'; Say '{ESC}'; Say '{ESC}'
OpenW 'DUNE menu.txt'; Paste 'not there.txt' 500; Say '{ENTER}' 1800; After 'a name that is not there'; Shot 'open-missing'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
OpenW 'DUNE menu.txt'; Say '{DOWN}' 300; Say '{DOWN}' 300; Shot 'open-arrows'; Say '{ENTER}' 1800; After 'arrows and Enter'; Say '{ESC}'; Say '{ESC}'
OpenW 'DUNE menu.txt'; Say '{ESC}' 1200; After 'Escape'
Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; $script:np = Start-Process notepad -PassThru; Start-Sleep 2; Say 'hello' 300; Say '^s' 2600; After 'saving'; Shot 'save-first'; Say 'DUNE new' 600; Shot 'save-typed'; Say '{ENTER}' 1800; After 'a name typed, Enter'; Note "saved: $((Get-ChildItem "$env:USERPROFILE\Documents" -Recurse -Filter 'DUNE new*' | ForEach-Object FullName) -join ' | ')"
Say ' more' 300; Say '^+s' 2600; After 'save as'; Say 'a:b?c' 500; Say '{ENTER}' 1800; After 'a name Windows does not allow'; Shot 'save-bad'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Say '^+s' 2600; Paste "$d\DUNE menu.txt" 500; Say '{ENTER}' 2000; After 'over a file that is there'; Shot 'save-over'; Say '{ESC}' 900; Shot 'save-over-esc'; After 'Escape on the question'; Say '{ESC}'; Note "the file still says: $(Get-Content "$d\DUNE menu.txt")"
Say '^+s' 2600; Paste "$d\new folder\x.txt" 500; Say '{ENTER}' 2000; After 'into a folder that is not there'; Shot 'save-nofolder'; Say '{ESC}'; Say '{ESC}'; Say '{ESC}'
Crashes; Which; exit 0
