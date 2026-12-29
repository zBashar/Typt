//! Small things everything else uses: text for Windows, files, the registry, messages to the page, background work.
use std::collections::{BTreeSet, VecDeque};
use std::sync::atomic::{AtomicIsize, Ordering};
use std::sync::{Condvar, Mutex, Once, OnceLock};
use windows::Win32::Foundation::*;
use windows::Win32::Storage::FileSystem::*;
use windows::Win32::System::Com::*;
use windows::Win32::System::Registry::*;
use windows::Win32::UI::Shell::*;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::{HSTRING, PCWSTR, PWSTR};

// Messages to the bar's window. A second copy that is started sends WM_OPEN to the first, whichever version that is,
// so these numbers never change.
pub const WM_TRAY: u32 = WM_APP + 1;
pub const WM_OPEN: u32 = WM_APP + 2;
pub const WM_PAGE: u32 = WM_APP + 3;
pub const WM_UPDATED: u32 = WM_APP + 6;
pub const WM_LISTED: u32 = WM_APP + 7;
/// Another copy, started with "default on" or "default off", asks this one to take or give back Windows' keys.
pub const WM_KEYS: u32 = WM_APP + 9;
pub const WM_HAND: u32 = WM_APP + 12;
/// Something in the clipboard history changed: save it in a moment.
pub const WM_CLIPPED: u32 = WM_APP + 8;

static BAR: AtomicIsize = AtomicIsize::new(0);

/// The bar's window. Every thread may send it messages.
pub fn bar() -> HWND {
    HWND(BAR.load(Ordering::Relaxed) as *mut _)
}
pub fn set_bar(window: HWND) {
    BAR.store(window.0 as isize, Ordering::Relaxed);
}
pub fn tell(message: u32, w: usize, l: isize) {
    unsafe { _ = PostMessageW(Some(bar()), message, WPARAM(w), LPARAM(l)) }
}

/// JSON for the page, from any thread. The window hands it on when the page is ready.
pub fn to_page(json: String) {
    // made ready for the page here, on whichever thread asks, so a long answer never holds the bar's own thread up
    let raw = Box::into_raw(Box::new(h(&json)));
    unsafe {
        if PostMessageW(Some(bar()), WM_PAGE, WPARAM(0), LPARAM(raw as isize)).is_err() {
            drop(Box::from_raw(raw));
        }
    }
}

pub fn h(text: &str) -> HSTRING {
    HSTRING::from(text)
}

/// With the zero at the end that Windows wants.
pub fn wide(text: &str) -> Vec<u16> {
    text.encode_utf16().chain([0]).collect()
}

/// Text up to the first zero.
pub fn text(units: &[u16]) -> String {
    let end = units.iter().position(|&c| c == 0).unwrap_or(units.len());
    String::from_utf16_lossy(&units[..end])
}

/// Text that Windows allocated for us.
pub fn owned(p: PWSTR) -> String {
    if p.is_null() {
        return String::new();
    }
    unsafe {
        let s = String::from_utf16_lossy(p.as_wide());
        CoTaskMemFree(Some(p.0 as *const _));
        s
    }
}

pub fn ticks() -> u64 {
    unsafe { windows::Win32::System::SystemInformation::GetTickCount64() }
}

/// Milliseconds since 1970.
pub fn now_ms() -> u64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(0, |d| d.as_millis() as u64)
}

pub fn env(name: &str) -> String {
    std::env::var(name).unwrap_or_default()
}

pub fn own_path() -> &'static str {
    static PATH: OnceLock<String> = OnceLock::new();
    PATH.get_or_init(|| std::env::current_exe().map(|p| p.to_string_lossy().into_owned()).unwrap_or_default())
}

/// The last part of a path.
pub fn leaf(path: &str) -> &str {
    path.rsplit('\\').next().unwrap_or(path)
}

pub fn parent(path: &str) -> &str {
    path.rsplit_once('\\').map_or("", |p| p.0)
}

/// A path of any length.
pub fn long(path: &str) -> String {
    format!("\\\\?\\{path}")
}

pub fn attributes(path: &str) -> Option<u32> {
    let a = unsafe { GetFileAttributesW(&h(path)) };
    (a != INVALID_FILE_ATTRIBUTES).then_some(a)
}

/// There is something at this path, a file or a folder.
pub fn there(path: &str) -> bool {
    attributes(path).is_some()
}

/// There is a file at this path.
pub fn is_file(path: &str) -> bool {
    attributes(path).is_some_and(|a| a & FILE_ATTRIBUTE_DIRECTORY.0 == 0)
}

pub fn ends(text: &str, end: &str) -> bool {
    text.len() >= end.len() && text.is_char_boundary(text.len() - end.len()) && text[text.len() - end.len()..].eq_ignore_ascii_case(end)
}

pub fn starts_any_case(text: &str, start: &str) -> bool {
    text.len() >= start.len() && text.is_char_boundary(start.len()) && text[..start.len()].eq_ignore_ascii_case(start)
}

pub fn holds_any_case(text: &str, part: &str) -> bool {
    // the usual case, plain letters to look for, needs no copy of the text
    if part.is_ascii() {
        return part.is_empty() || text.as_bytes().windows(part.len()).any(|w| w.eq_ignore_ascii_case(part.as_bytes()));
    }
    text.to_lowercase().contains(&part.to_lowercase())
}

/// A whole file, if it is no larger than `most`.
pub fn read_all(path: &str, most: u64) -> Option<Vec<u8>> {
    let size = std::fs::metadata(path).ok()?.len();
    if size > most {
        return None;
    }
    std::fs::read(path).ok()
}

/// All of it or none: a power cut leaves the old file.
pub fn write_all(path: &str, data: &[u8]) -> bool {
    let fresh = format!("{path}.new");
    // on the disk before it takes the old file's name, or a power cut could leave the name with nothing in it
    let whole = std::fs::File::create(&fresh).and_then(|mut f| std::io::Write::write_all(&mut f, data).and_then(|_| f.sync_all())).is_ok();
    if whole && std::fs::rename(&fresh, path).is_ok() {
        return true;
    }
    _ = std::fs::remove_file(&fresh);
    false
}

/// A string the way JSON writes it, quotes included.
pub fn json(text: &str) -> String {
    let mut out = String::with_capacity(text.len() + 2);
    out.push('"');
    for c in text.chars() {
        match c {
            '"' | '\\' => {
                out.push('\\');
                out.push(c);
            }
            c if (c as u32) < 32 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

/// What the page sends: parts with tabs between them.
pub fn split(message: &str) -> Vec<String> {
    message.split('\t').map(String::from).collect()
}

/// `%D8%B4` back to the letter it stands for.
pub fn unescape(text: &str) -> String {
    let bytes = text.as_bytes();
    let (mut out, mut i) = (Vec::with_capacity(bytes.len()), 0);
    while i < bytes.len() {
        let code = (bytes[i] == b'%' && i + 2 < bytes.len()).then(|| std::str::from_utf8(&bytes[i + 1..i + 3]).ok().and_then(|x| u8::from_str_radix(x, 16).ok())).flatten();
        match code {
            Some(byte) => {
                out.push(byte);
                i += 3;
            }
            None => {
                out.push(bytes[i]);
                i += 1;
            }
        }
    }
    String::from_utf8_lossy(&out).into_owned()
}

pub fn number(text: &str) -> i64 {
    let t = text.trim_start();
    let end = t.char_indices().find(|&(i, c)| !(c.is_ascii_digit() || (i == 0 && (c == '-' || c == '+')))).map_or(t.len(), |(i, _)| i);
    t[..end].parse().unwrap_or(0)
}

const BASE64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

pub fn base64(data: &[u8]) -> String {
    let mut out = String::with_capacity(data.len().div_ceil(3) * 4);
    for part in data.chunks(3) {
        let v = (part[0] as u32) << 16 | (*part.get(1).unwrap_or(&0) as u32) << 8 | *part.get(2).unwrap_or(&0) as u32;
        out.push(BASE64[(v >> 18) as usize] as char);
        out.push(BASE64[(v >> 12 & 63) as usize] as char);
        out.push(if part.len() > 1 { BASE64[(v >> 6 & 63) as usize] as char } else { '=' });
        out.push(if part.len() > 2 { BASE64[(v & 63) as usize] as char } else { '=' });
    }
    out
}

/// None when it is not base64 at all. Blanks and line ends are skipped.
pub fn from_base64(text: &str) -> Option<Vec<u8>> {
    let mut out = Vec::with_capacity(text.len() / 4 * 3);
    let (mut bits, mut have) = (0u32, 0);
    for b in text.bytes() {
        let v = match b {
            b'A'..=b'Z' => b - b'A',
            b'a'..=b'z' => b - b'a' + 26,
            b'0'..=b'9' => b - b'0' + 52,
            b'+' | b'-' => 62,
            b'/' | b'_' => 63,
            b'=' | b' ' | b'\r' | b'\n' | b'\t' => continue,
            _ => return None,
        };
        bits = bits << 6 | v as u32;
        have += 6;
        if have >= 8 {
            have -= 8;
            out.push((bits >> have) as u8);
        }
    }
    Some(out)
}

pub fn known_folder(id: &windows::core::GUID) -> String {
    unsafe { SHGetKnownFolderPath(id, KF_FLAG_DONT_VERIFY, None) }.map_or(String::new(), owned)
}

/// Opens a file, a program or an address the way a double click would.
pub fn open(file: &str, arguments: &str, show: SHOW_WINDOW_CMD) -> bool {
    let (file, arguments) = (h(file), h(arguments));
    let arguments = if arguments.is_empty() { PCWSTR::null() } else { PCWSTR(arguments.as_ptr()) };
    unsafe { ShellExecuteW(None, PCWSTR::null(), &file, arguments, PCWSTR::null(), show).0 as isize > 32 }
}

/// Only web addresses go to the person's browser.
pub fn open_outside(address: &str) {
    if address.starts_with("https://") || address.starts_with("http://") {
        open(address, "", SW_SHOWNORMAL);
    }
}

/// The program a window belongs to: its whole path.
pub fn program_of(window: HWND) -> String {
    use windows::Win32::System::Threading::*;
    let mut id = 0;
    unsafe {
        if window.is_invalid() || GetWindowThreadProcessId(window, Some(&mut id)) == 0 {
            return String::new();
        }
        let Ok(process) = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, id) else { return String::new() };
        let mut name = [0u16; 2048];
        let mut size = name.len() as u32;
        let got = QueryFullProcessImageNameW(process, PROCESS_NAME_WIN32, PWSTR(name.as_mut_ptr()), &mut size).is_ok();
        _ = CloseHandle(process);
        if got { String::from_utf16_lossy(&name[..size as usize]) } else { String::new() }
    }
}

// ---------------------------------------------------------------- the registry, only the person's own part

pub fn reg_text(key: &str, name: &str) -> Option<String> {
    let mut out = [0u16; 2048];
    let mut size = (out.len() * 2) as u32;
    let got = unsafe { RegGetValueW(HKEY_CURRENT_USER, &h(key), &h(name), RRF_RT_REG_SZ, None, Some(out.as_mut_ptr() as *mut _), Some(&mut size)) };
    (got == ERROR_SUCCESS).then(|| text(&out))
}

pub fn reg_number(key: &str, name: &str) -> Option<u32> {
    let (mut out, mut size) = (0u32, 4u32);
    let got = unsafe { RegGetValueW(HKEY_CURRENT_USER, &h(key), &h(name), RRF_RT_REG_DWORD, None, Some(&mut out as *mut u32 as *mut _), Some(&mut size)) };
    (got == ERROR_SUCCESS).then_some(out)
}

pub fn reg_bytes(key: &str, name: &str) -> Option<Vec<u8>> {
    let mut out = [0u8; 64];
    let mut size = out.len() as u32;
    let got = unsafe { RegGetValueW(HKEY_CURRENT_USER, &h(key), &h(name), RRF_RT_REG_BINARY, None, Some(out.as_mut_ptr() as *mut _), Some(&mut size)) };
    (got == ERROR_SUCCESS).then(|| out[..size as usize].to_vec())
}

pub fn reg_write(key: &str, name: &str, value: &str) -> bool {
    let units = wide(value);
    unsafe { RegSetKeyValueW(HKEY_CURRENT_USER, &h(key), &h(name), REG_SZ.0, Some(units.as_ptr() as *const _), units.len() as u32 * 2) == ERROR_SUCCESS }
}

pub fn reg_write_bytes(key: &str, name: &str, value: &[u8]) -> bool {
    unsafe { RegSetKeyValueW(HKEY_CURRENT_USER, &h(key), &h(name), REG_BINARY.0, Some(value.as_ptr() as *const _), value.len() as u32) == ERROR_SUCCESS }
}

pub fn reg_remove(key: &str, name: &str) {
    unsafe { _ = RegDeleteKeyValueW(HKEY_CURRENT_USER, &h(key), &h(name)) }
}

pub const RUN: &str = "Software\\Microsoft\\Windows\\CurrentVersion\\Run";

pub fn starts_with_windows() -> bool {
    reg_text(RUN, crate::NAME).is_some()
}

/// Windows starts it hidden: the bar waits for its shortcut.
pub fn start_with_windows(on: bool, exe: &str) {
    if on {
        reg_write(RUN, crate::NAME, &format!("\"{exe}\" hidden"));
    } else {
        reg_remove(RUN, crate::NAME);
    }
}

/// Asked by the task at the sign-in, which is long before Windows gets to what stands under "Run": whether this copy
/// is to start for this person at all. The value under "Run" stays the switch, and so does the list of Windows itself
/// (Settings > Apps > Startup, Task Manager), whose no is an odd first number.
pub fn wanted_at_sign_in() -> bool {
    let ours = reg_text(RUN, crate::NAME).is_some_and(|v| v.to_lowercase().contains(&own_path().to_lowercase()));
    ours && !reg_bytes("Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\StartupApproved\\Run", crate::NAME).is_some_and(|b| b.first().is_some_and(|b| b & 1 == 1))
}

/// The sign-in is so early that Windows may not have its desktop yet. Until its taskbar shows there is nowhere to put
/// a sign or a bar, so this waits for it, and never longer than a slow PC needs.
pub fn await_desktop() {
    let since = std::time::Instant::now();
    loop {
        let taskbar = unsafe { FindWindowW(windows::core::w!("Shell_TrayWnd"), None) };
        let waited = since.elapsed().as_secs();
        // There but not to be seen: something else has put it away, and that is no reason to wait on.
        if taskbar.is_ok_and(|t| unsafe { IsWindowVisible(t) }.as_bool() || waited >= 3) || waited >= 30 {
            return;
        }
        std::thread::sleep(std::time::Duration::from_millis(5));
    }
}

// ---------------------------------------------------------------- background work

type Task = Box<dyn FnOnce() + Send>;

/// One thread that does what it is given, in order. There is one per kind of work, so a slow file search never holds up app icons.
pub struct Worker {
    queue: Mutex<VecDeque<Task>>,
    wake: Condvar,
    started: Once,
}

impl Default for Worker {
    fn default() -> Self {
        Self::new()
    }
}

impl Worker {
    pub const fn new() -> Worker {
        Worker { queue: Mutex::new(VecDeque::new()), wake: Condvar::new(), started: Once::new() }
    }

    pub fn start(&'static self) {
        self.started.call_once(|| {
            std::thread::spawn(move || {
                unsafe { _ = CoInitializeEx(None, COINIT_APARTMENTTHREADED) }
                loop {
                    let task = {
                        let mut queue = self.queue.lock().unwrap();
                        loop {
                            match queue.pop_front() {
                                Some(task) => break task,
                                None => queue = self.wake.wait(queue).unwrap(),
                            }
                        }
                    };
                    task();
                }
            });
        });
    }

    /// `only`: whatever still waits is dropped, this takes its place.
    pub fn add(&'static self, task: impl FnOnce() + Send + 'static, only: bool) {
        let mut queue = self.queue.lock().unwrap();
        if only {
            queue.clear();
        }
        queue.push_back(Box::new(task));
        self.wake.notify_one();
    }
}

pub static APP_WORK: Worker = Worker::new();
pub static FILE_WORK: Worker = Worker::new();
pub static NET_WORK: Worker = Worker::new();
pub static SEE_WORK: Worker = Worker::new();
pub static CLIP_WORK: Worker = Worker::new();

// ---------------------------------------------------------------- what the program itself listed

/// Only apps and files that this program listed may be opened: the page cannot name anything else.
#[derive(Default)]
pub struct Known {
    pub apps: BTreeSet<String>,
    pub files: BTreeSet<String>,
    /// Files opened from the bar, newest first. They may be opened again without searching first.
    pub opened: Vec<String>,
    /// The pictures of the batch the page is looking at.
    pub pictures: BTreeSet<String>,
}

pub static KNOWN: Mutex<Known> = Mutex::new(Known { apps: BTreeSet::new(), files: BTreeSet::new(), opened: Vec::new(), pictures: BTreeSet::new() });

pub fn known() -> std::sync::MutexGuard<'static, Known> {
    KNOWN.lock().unwrap()
}
