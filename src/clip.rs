//! Clipboard history: kept on this PC, locked with the Windows account, and never what looks like a password.
use crate::base::*;
use crate::{drives, pictures, settings, update};
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, AtomicU32, Ordering};
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Gdi::*;
use windows::Win32::Security::Cryptography::*;
use windows::Win32::System::DataExchange::*;
use windows::Win32::System::Memory::*;
use windows::Win32::System::Ole::{CF_DIB, CF_HDROP, CF_UNICODETEXT, DROPEFFECT_COPY};
use windows::Win32::UI::Input::KeyboardAndMouse::*;
use windows::Win32::UI::Shell::*;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::*;

/// `kind`: t for text, f for files (one path a line), i for a picture (the text is its size).
#[derive(Clone, Default, Debug)]
pub struct Clip {
    pub id: u64,
    pub kind: char,
    pub text: String,
    pub time: u64,
    pub mark: String,
}

pub struct History {
    pub clips: Vec<Clip>,
    pub next: u64,
    pub loaded: bool,
}

pub static HISTORY: Mutex<History> = Mutex::new(History { clips: Vec::new(), next: 1, loaded: false });
/// Something changed that is not on the disk yet.
pub static DIRTY: AtomicBool = AtomicBool::new(false);
/// The clipboard as Typt itself last filled it: that is not a new copy.
pub static OWN: AtomicU32 = AtomicU32::new(0);

const MOST: usize = 300;
const MOST_PICTURES: usize = 60;
/// The longest text that is kept, in letters: some five hundred pages.
const LONGEST: usize = 1_000_000;
/// From here on a text is a long one. Those have a room of their own, so that a few of them never push out the rest.
const LONG: usize = 100_000;

fn history() -> std::sync::MutexGuard<'static, History> {
    HISTORY.lock().unwrap()
}

pub fn count() -> usize {
    history().clips.len()
}

fn folder() -> String {
    let d = format!("{}\\clipboard", settings::folder());
    _ = std::fs::create_dir(&d);
    d
}

pub fn picture_file(id: u64) -> String {
    format!("{}\\{id}.bin", folder())
}

/// The small picture shown in the list: made once, so that a list of big captures opens at once, and kept when a
/// copied picture file is later moved or deleted.
pub fn thumb_file(id: u64) -> String {
    format!("{}\\t{id}.bin", folder())
}

/// The path, when what was copied is one picture file that Windows can read.
pub fn one_picture(c: &Clip) -> Option<&str> {
    (c.kind == 'f' && !c.text.contains('\n') && [".png", ".jpg", ".jpeg", ".webp", ".bmp", ".gif"].iter().any(|x| ends(&c.text, x))).then_some(c.text.as_str())
}

/// Makes the small picture of a copied thing, if it is a picture and has none yet. Empty when there is none to make.
pub fn thumb(id: u64) -> String {
    let Some(c) = by_id(id) else { return String::new() };
    if let Some(kept) = read_all(&thumb_file(id), 1 << 20) {
        return String::from_utf8(locked(&kept, false)).unwrap_or_default();
    }
    let whole = match c.kind {
        'i' => read_all(&picture_file(id), 256 << 20).map(|kept| locked(&kept, false)),
        _ => one_picture(&c).and_then(|path| read_all(path, 96 << 20)),
    };
    let small = whole.map(|w| pictures::small_png(&w, 352, 224)).unwrap_or_default();
    if !small.is_empty() {
        _ = write_all(&thumb_file(id), &locked(small.as_bytes(), true));
    }
    small
}

/// Only this Windows account can read it back. Empty when that fails.
pub fn locked(data: &[u8], lock: bool) -> Vec<u8> {
    unsafe {
        let input = CRYPT_INTEGER_BLOB { cbData: data.len() as u32, pbData: data.as_ptr() as *mut u8 };
        let mut output = CRYPT_INTEGER_BLOB::default();
        let done = if lock { CryptProtectData(&input, w!("Typt"), None, None, None, CRYPTPROTECT_UI_FORBIDDEN, &mut output) } else { CryptUnprotectData(&input, None, None, None, None, CRYPTPROTECT_UI_FORBIDDEN, &mut output) };
        if done.is_err() || output.pbData.is_null() {
            return Vec::new();
        }
        let bytes = std::slice::from_raw_parts_mut(output.pbData, output.cbData as usize);
        let out = bytes.to_vec();
        bytes.fill(0);
        _ = LocalFree(Some(HLOCAL(output.pbData as *mut _)));
        out
    }
}

/// A guess, on purpose a wide one: one word that mixes kinds of characters the way passwords and keys do, or a payment card number.
pub fn looks_secret(text: &str) -> bool {
    let s: Vec<char> = text.trim().chars().collect();
    let whole: String = s.iter().collect();
    if whole.contains("PRIVATE KEY-----") {
        return true;
    }
    if (13..=23).contains(&s.len()) {
        let (mut sum, mut digits, mut only) = (0, 0, true);
        for &c in s.iter().rev() {
            if c == ' ' || c == '-' {
                continue;
            }
            let Some(mut d) = c.to_digit(10).filter(|_| c.is_ascii_digit()) else {
                only = false;
                break;
            };
            if digits & 1 == 1 {
                d *= 2;
                if d > 9 {
                    d -= 9;
                }
            }
            digits += 1;
            sum += d;
        }
        if only && (13..=19).contains(&digits) && sum % 10 == 0 {
            return true;
        }
    }
    if s.len() < 8 || s.len() > 200 {
        return false;
    }
    let (mut upper, mut lower, mut digit, mut symbol, mut turns, mut last) = (0, 0, 0, 0, 0, -1);
    for &c in &s {
        if c.is_whitespace() || c as u32 > 126 {
            return false;
        }
        let kind = if c.is_ascii_uppercase() {
            upper += 1;
            0
        } else if c.is_ascii_lowercase() {
            lower += 1;
            1
        } else if c.is_ascii_digit() {
            digit += 1;
            2
        } else {
            symbol += 1;
            3
        };
        turns += (kind != last) as i32;
        last = kind;
    }
    // links, paths, colours
    if whole.contains("://") || whole.starts_with("www.") || whole.starts_with("\\\\") || (s.len() > 2 && s[1] == ':' && s[2] == '\\') || s[0] == '/' || s[0] == '#' {
        return false;
    }
    let (at, dot) = (s.iter().position(|&c| c == '@'), s.iter().rposition(|&c| c == '.'));
    // an address
    if let (Some(at), Some(dot)) = (at, dot)
        && at > 0
        && dot > at + 1
        && (3..=7).contains(&(s.len() - dot))
        && !s[at + 1..].contains(&'@')
    {
        return false;
    }
    // a file name
    if let Some(dot) = dot
        && dot > 0
        && (3..=6).contains(&(s.len() - dot))
        && s[dot + 1..].iter().all(|c| c.is_alphanumeric())
        && symbol <= 4
    {
        return false;
    }
    if digit == 0 && symbol == 0 {
        return false;
    }
    let kinds = (upper > 0) as i32 + (lower > 0) as i32 + (digit > 0) as i32 + (symbol > 0) as i32;
    // the second: long keys and tokens
    if kinds >= 3 { turns >= 3 } else { s.len() >= 20 && digit > 0 && (lower > 0 || upper > 0) && turns >= 6 }
}

/// From the clipboard thread, or when closing.
pub fn save() {
    // one at a time: closing the program and the clipboard thread can both get here
    static SAVING: Mutex<()> = Mutex::new(());
    let _one = SAVING.lock().unwrap();
    let mut out = String::from("1\n");
    {
        let history = history();
        if !DIRTY.swap(false, Ordering::Relaxed) {
            return;
        }
        for c in &history.clips {
            out += &format!("{} {} {} {} {}\n{}\n", c.id, c.kind, c.time, if c.mark.is_empty() { "-" } else { &c.mark }, c.text.len(), c.text);
        }
    }
    let locked = locked(out.as_bytes(), true);
    if locked.is_empty() || !write_all(&format!("{}\\list.bin", folder()), &locked) {
        DIRTY.store(true, Ordering::Relaxed); // not on the disk yet: next time
    }
}

fn changed() {
    DIRTY.store(true, Ordering::Relaxed);
    tell(WM_CLIPPED, 0, 0);
    tell(WM_LISTED, 0, 0);
}

pub fn load() {
    let mut history = history();
    if history.loaded {
        return;
    }
    history.loaded = true;
    let list = format!("{}\\list.bin", folder());
    let Some(kept) = read_all(&list, 256 << 20).filter(|k| !k.is_empty()) else {
        if !std::path::Path::new(&list).exists() {
            sweep(&history); // no list at all: pictures of a history that is gone
        }
        return;
    };
    let d = locked(&kept, false);
    let Some(mut at) = d.iter().position(|&b| b == b'\n').map(|p| p + 1) else { return };
    let mut whole = at >= d.len();
    while at < d.len() && history.clips.len() < MOST {
        let Some(end) = d[at..].iter().position(|&b| b == b'\n').map(|p| at + p) else { break };
        let line = String::from_utf8_lossy(&d[at..end]);
        let parts: Vec<&str> = line.split(' ').collect();
        let (Some(id), Some(kind), Some(time), Some(length)) = (parts.first().and_then(|p| p.parse::<u64>().ok()), parts.get(1).and_then(|p| p.chars().next()), parts.get(2).and_then(|p| p.parse::<u64>().ok()), parts.get(4).and_then(|p| p.parse::<usize>().ok())) else { break };
        if parts.len() != 5 || length > d.len() || end + 1 + length > d.len() {
            break;
        }
        let mark = if parts[3] == "-" { String::new() } else { parts[3].to_string() };
        history.clips.push(Clip { id, kind, time, mark, text: String::from_utf8_lossy(&d[end + 1..end + 1 + length]).into_owned() });
        history.next = history.next.max(id + 1);
        at = end + 1 + length + 1;
        whole = at >= d.len() || history.clips.len() >= MOST;
    }
    if whole {
        sweep(&history);
    }
}

/// Removes picture files that no copied thing points to any more. Only called when the list was read to its end, so
/// that a list that could not be read for a moment never costs its pictures.
fn sweep(history: &History) {
    let Ok(files) = std::fs::read_dir(folder()) else { return };
    for file in files.flatten() {
        let name = file.file_name().to_string_lossy().into_owned();
        let Some(id) = name.strip_suffix(".bin").and_then(|n| n.strip_prefix('t').unwrap_or(n).parse::<u64>().ok()) else { continue };
        if !history.clips.iter().any(|c| c.id == id) {
            _ = std::fs::remove_file(file.path());
        }
    }
}

/// Forgets what is too old or too much.
fn trim(history: &mut History) {
    let (mut pictures, mut letters, mut long, old) = (0, 0, 0, now_ms().saturating_sub(30 * 86_400_000));
    let mut i = 0;
    history.clips.retain(|c| {
        // in bytes, which is near enough, and free
        let room = if c.text.len() > LONG { &mut long } else { &mut letters };
        *room += c.text.len();
        let fits = *room <= 8_000_000;
        if c.kind == 'i' {
            pictures += 1;
        }
        let keep = i < MOST && fits && c.time >= old && !(c.kind == 'i' && pictures > MOST_PICTURES);
        if keep {
            i += 1;
        } else {
            _ = std::fs::remove_file(picture_file(c.id));
            _ = std::fs::remove_file(thumb_file(c.id));
        }
        keep
    });
}

/// Puts it at the top. Something that is there already moves up instead of appearing twice.
pub fn add(mut c: Clip) {
    {
        let mut history = history();
        if let Some(i) = history.clips.iter().position(|o| o.kind == c.kind && o.text == c.text && o.mark == c.mark) {
            c.id = history.clips.remove(i).id;
        }
        if c.id == 0 {
            c.id = history.next;
            history.next += 1;
        }
        c.time = now_ms();
        history.clips.insert(0, c);
        trim(&mut history);
    }
    changed();
}

// ---------------------------------------------------------------- pictures

/// What the clipboard holds, as a .bmp file.
fn dib_file(d: &[u8]) -> Vec<u8> {
    const HEADER: usize = size_of::<BITMAPINFOHEADER>();
    if d.len() < HEADER {
        return Vec::new();
    }
    let number = |at: usize| u32::from_le_bytes(d[at..at + 4].try_into().unwrap());
    let (size, bits, compression, used) = (number(0) as usize, u16::from_le_bytes([d[14], d[15]]), number(16), number(32));
    if size < HEADER || size > d.len() || bits > 32 {
        return Vec::new();
    }
    let mut colours = if used != 0 { used } else if bits <= 8 { 1 << bits } else { 0 };
    if colours > 256 {
        colours = 0;
    }
    let offset = size + colours as usize * 4 + if compression == BI_BITFIELDS.0 && size == HEADER { 12 } else { 0 };
    if offset >= d.len() {
        return Vec::new();
    }
    let mut out = Vec::with_capacity(14 + d.len());
    out.extend_from_slice(b"BM");
    out.extend_from_slice(&((14 + d.len()) as u32).to_le_bytes());
    out.extend_from_slice(&[0; 4]);
    out.extend_from_slice(&((14 + offset) as u32).to_le_bytes());
    out.extend_from_slice(d);
    out
}

/// A copied picture. `png`: it came as a PNG, otherwise the way Windows passes pictures around.
pub fn add_picture(data: Vec<u8>, png: bool) {
    let Some(factory) = pictures::factory() else { return };
    let mut data = if png { data } else { dib_file(&data) };
    if data.is_empty() {
        return;
    }
    let Some(picture) = pictures::open(&factory, &data) else { return };
    let (x, y) = pictures::size(&picture);
    if !png {
        data = pictures::png_from(&factory, &picture);
    }
    if data.is_empty() || x == 0 {
        return;
    }
    let mut c = Clip { kind: 'i', text: format!("{x} × {y}"), mark: update::sha256(&data), ..Default::default() };
    if c.mark.is_empty() {
        return; // without its fingerprint it could be taken for another item
    }
    {
        let mut history = history();
        if let Some(o) = history.clips.iter().rev().find(|o| o.mark == c.mark) {
            c.id = o.id;
        }
        if c.id == 0 {
            c.id = history.next;
            history.next += 1;
        }
    }
    if !is_file(&picture_file(c.id)) {
        let kept = locked(&data, true);
        if kept.is_empty() || !write_all(&picture_file(c.id), &kept) {
            return;
        }
    }
    add(c);
}

// ---------------------------------------------------------------- watching

fn format_named(name: &str) -> u32 {
    unsafe { RegisterClipboardFormatW(&h(name)) }
}

fn available(format: u32) -> bool {
    unsafe { IsClipboardFormatAvailable(format).is_ok() }
}

/// One format of what is in the clipboard. Empty when it is larger than `most`. The clipboard has to be open.
pub fn grab(format: u32, most: usize) -> Vec<u8> {
    unsafe {
        let Ok(handle) = GetClipboardData(format) else { return Vec::new() };
        let block = HGLOBAL(handle.0);
        let size = GlobalSize(block);
        if size == 0 || size > most {
            return Vec::new();
        }
        let at = GlobalLock(block);
        if at.is_null() {
            return Vec::new();
        }
        let out = std::slice::from_raw_parts(at as *const u8, size).to_vec();
        _ = GlobalUnlock(block);
        out
    }
}

fn one_of(name: &str, list: &[&str]) -> bool {
    list.iter().any(|x| holds_any_case(name, x))
}

/// Something new was copied. False: the clipboard was busy, ask again in a moment.
pub fn seen() -> bool {
    unsafe {
        if !settings::get().clipboard || GetClipboardSequenceNumber() == OWN.load(Ordering::Relaxed) {
            return true;
        }
        if available(format_named("ExcludeClipboardContentFromMonitorProcessing")) || available(format_named("Clipboard Viewer Ignore")) {
            return true;
        }
        let who = GetClipboardOwner().map(|w| leaf(&program_of(w)).to_string()).unwrap_or_default();
        if one_of(&who, &["1password", "bitwarden", "keepass", "dashlane", "lastpass", "nordpass", "protonpass", "proton pass", "enpass", "roboform", "keeper", "authenticator"]) {
            return true;
        }
        if OpenClipboard(Some(bar())).is_err() {
            return false;
        }
        let (may, png_format) = (format_named("CanIncludeInClipboardHistory"), format_named("PNG"));
        if available(may) {
            let v = grab(may, 64);
            if v.len() >= 4 && v[..4] == [0; 4] {
                _ = CloseClipboard();
                return true;
            }
        }
        let mut c = Clip { kind: 't', ..Default::default() };
        let (mut picture, mut png) = (Vec::new(), false);
        if available(CF_HDROP.0 as u32) {
            if let Ok(handle) = GetClipboardData(CF_HDROP.0 as u32) {
                let drop = HDROP(handle.0);
                let count = DragQueryFileW(drop, 0xFFFF_FFFF, None);
                let mut name = [0u16; 2048];
                let mut paths = Vec::new();
                for i in 0..count.min(200) {
                    let length = DragQueryFileW(drop, i, Some(&mut name));
                    if length > 0 {
                        paths.push(String::from_utf16_lossy(&name[..length as usize]));
                    }
                }
                c.text = paths.join("\n");
                c.kind = 'f';
            }
        } else if available(CF_UNICODETEXT.0 as u32) {
            let v = grab(CF_UNICODETEXT.0 as u32, LONGEST * 2 + 2);
            let units: Vec<u16> = v.chunks_exact(2).map(|p| u16::from_le_bytes([p[0], p[1]])).collect();
            c.text = text(&units);
        }
        // design programs only draw their picture when somebody asks, which can hang them on a big artwork, so theirs are left alone
        else if !one_of(&who, &["illustrator", "photoshop", "indesign", "afterfx", "premiere", "coreldrw", "affinity", "designer.exe", "acrobat", "blender"]) {
            if available(png_format) {
                picture = grab(png_format, 64 << 20);
                png = !picture.is_empty();
            }
            if picture.is_empty() && available(CF_DIB.0 as u32) {
                picture = grab(CF_DIB.0 as u32, 140 << 20);
            }
        }
        _ = CloseClipboard();
        if !picture.is_empty() {
            CLIP_WORK.add(move || add_picture(picture, png), false);
            return true;
        }
        if c.text.chars().all(char::is_whitespace) || (c.kind == 't' && looks_secret(&c.text)) {
            return true;
        }
        let picture_file = one_picture(&c).is_some();
        // the same file may hold another picture by now: Snipt rewrites a capture that is drawn on
        if picture_file && is_file(&long(&c.text)) && let Some(id) = history().clips.iter().find(|o| o.kind == 'f' && o.text == c.text).map(|o| o.id) {
            _ = std::fs::remove_file(thumb_file(id));
        }
        add(c);
        if picture_file {
            // its small picture is made now, while the file is surely there
            if let Some(id) = history().clips.first().map(|c| c.id) {
                CLIP_WORK.add(move || _ = thumb(id), false);
            }
        }
        true
    }
}

unsafe fn block(data: &[u8]) -> Option<HGLOBAL> {
    unsafe {
        let block = GlobalAlloc(GMEM_MOVEABLE, data.len().max(1)).ok()?;
        let at = GlobalLock(block);
        if at.is_null() {
            _ = GlobalFree(Some(block));
            return None;
        }
        std::ptr::copy_nonoverlapping(data.as_ptr(), at as *mut u8, data.len());
        _ = GlobalUnlock(block);
        Some(block)
    }
}

/// Fills the clipboard with the same thing in one or more formats.
pub fn put(formats: &[(u32, Vec<u8>)]) -> bool {
    unsafe {
        let mut tries = 0;
        while OpenClipboard(Some(bar())).is_err() {
            tries += 1;
            if tries > 9 {
                return false;
            }
            std::thread::sleep(std::time::Duration::from_millis(20));
        }
        _ = EmptyClipboard();
        let mut ok = false;
        for (format, data) in formats {
            if let Some(block) = block(data) {
                if SetClipboardData(*format, Some(HANDLE(block.0))).is_ok() {
                    ok = true;
                } else {
                    _ = GlobalFree(Some(block));
                }
            }
        }
        _ = CloseClipboard();
        OWN.store(GetClipboardSequenceNumber(), Ordering::Relaxed);
        ok
    }
}

/// Text the way the clipboard holds it.
pub fn text_block(t: &str) -> Vec<u8> {
    wide(t).iter().flat_map(|u| u.to_le_bytes()).collect()
}

pub fn put_text(t: &str) -> bool {
    put(&[(CF_UNICODETEXT.0 as u32, text_block(t))])
}

pub fn put_files(files: &[String]) -> bool {
    put(&file_formats(files))
}

fn file_formats(files: &[String]) -> Vec<(u32, Vec<u8>)> {
    let head = DROPFILES { pFiles: size_of::<DROPFILES>() as u32, fWide: true.into(), ..Default::default() };
    let mut out = unsafe { std::slice::from_raw_parts(&head as *const _ as *const u8, size_of::<DROPFILES>()) }.to_vec();
    for f in files {
        out.extend(text_block(f));
    }
    out.extend([0, 0]);
    vec![(CF_HDROP.0 as u32, out), (format_named("Preferred DropEffect"), DROPEFFECT_COPY.0.to_le_bytes().to_vec())]
}

pub fn put_picture(png: &[u8]) -> bool {
    picture_formats(png).is_some_and(|formats| put(&formats))
}

/// One picture file again: the file for a folder, and the picture itself for a chat or a drawing program.
fn put_picture_file(path: &str) -> bool {
    let mut formats = file_formats(&[path.to_string()]);
    let picture = read_all(path, 48 << 20).and_then(|whole| {
        let factory = pictures::factory()?;
        let opened = pictures::open(&factory, &whole)?;
        let (x, y) = pictures::size(&opened);
        (x as u64 * y as u64 <= 40_000_000).then(|| if ends(path, ".png") { whole } else { pictures::png_from(&factory, &opened) })
    });
    if let Some(more) = picture.and_then(|png| picture_formats(&png)) {
        formats.extend(more);
    }
    put(&formats)
}

fn picture_formats(png: &[u8]) -> Option<Vec<(u32, Vec<u8>)>> {
    let factory = pictures::factory()?;
    let (x, y, mut px) = pictures::open(&factory, png).and_then(|p| pictures::pixels(&p))?;
    // programs that cannot read PNG get it on white
    for p in px.chunks_exact_mut(4) {
        let a = p[3] as u32;
        for k in &mut p[..3] {
            *k = ((*k as u32 * a + 255 * (255 - a)) / 255) as u8;
        }
        p[3] = 255;
    }
    let head = BITMAPINFOHEADER { biSize: size_of::<BITMAPINFOHEADER>() as u32, biWidth: x as i32, biHeight: y as i32, biPlanes: 1, biBitCount: 32, biCompression: BI_RGB.0, biSizeImage: px.len() as u32, ..Default::default() };
    let mut dib = unsafe { std::slice::from_raw_parts(&head as *const _ as *const u8, size_of::<BITMAPINFOHEADER>()) }.to_vec();
    dib.reserve(px.len());
    for row in px.chunks_exact(x as usize * 4).rev() {
        dib.extend_from_slice(row);
    }
    Some(vec![(format_named("PNG"), png.to_vec()), (CF_DIB.0 as u32, dib)])
}

/// Presses Ctrl+V in the window that is in front.
pub fn paste_now() {
    unsafe {
        let front = GetForegroundWindow();
        if front.is_invalid() || front == bar() {
            return;
        }
        let key = |k: VIRTUAL_KEY, up: bool| INPUT { r#type: INPUT_KEYBOARD, Anonymous: INPUT_0 { ki: KEYBDINPUT { wVk: k, dwFlags: if up { KEYEVENTF_KEYUP } else { KEYBD_EVENT_FLAGS(0) }, ..Default::default() } } };
        let mut keys = Vec::new();
        for k in [VK_SHIFT, VK_MENU, VK_LWIN, VK_RWIN] {
            if GetAsyncKeyState(k.0 as i32) < 0 {
                keys.push(key(k, true));
            }
        }
        keys.extend([key(VK_CONTROL, false), key(VK_V, false), key(VK_V, true), key(VK_CONTROL, true)]);
        SendInput(&keys, size_of::<INPUT>() as i32);
    }
}

/// The history for the page, newest first. `q`: only what holds this.
pub fn send(seq: &str, q: &str, most: usize) {
    let want = drives::fold(q);
    let mut js = format!("{{\"type\":\"clips\",\"seq\":{},\"list\":[", number(seq));
    let mut k = 0;
    for c in &history().clips {
        if k >= most {
            break;
        }
        if !want.is_empty() && !drives::fold(&c.text).contains(&want) {
            continue;
        }
        let start: String = c.text.chars().take(300).collect();
        // the fifth: 1 a picture file that is there, 2 one that was moved or deleted since
        let picture = one_picture(c).map_or(0, |path| if there(path) { 1 } else { 2 });
        js += &format!("{}[{},\"{}\",{},{},{picture}]", if k > 0 { "," } else { "" }, c.id, c.kind, json(&start), c.time);
        k += 1;
    }
    to_page(js + "]}");
}

pub fn by_id(id: u64) -> Option<Clip> {
    history().clips.iter().find(|c| c.id == id).cloned()
}

/// Forgets one, or all of them when `id` is 0.
pub fn forget(id: u64) {
    history().clips.retain(|c| {
        let drop = id == 0 || c.id == id;
        if drop {
            _ = std::fs::remove_file(picture_file(c.id));
            _ = std::fs::remove_file(thumb_file(c.id));
        }
        !drop
    });
    changed();
}

/// Puts something from the history back into the clipboard.
pub fn use_again(id: u64) -> bool {
    let Some(c) = by_id(id) else { return false };
    let ok = match c.kind {
        'i' => read_all(&picture_file(id), 256 << 20).is_some_and(|kept| put_picture(&locked(&kept, false))),
        'f' => match one_picture(&c).filter(|path| there(path)) {
            Some(path) => put_picture_file(path),
            None => put_files(&c.text.split('\n').filter(|p| !p.is_empty()).map(String::from).collect::<Vec<_>>()),
        },
        _ => put_text(&c.text),
    };
    if ok {
        add(c);
    }
    ok
}

/// A small copy of a picture in the history, for the page.
pub fn send_thumb(id: u64) {
    let small = thumb(id);
    if !small.is_empty() {
        to_page(format!("{{\"type\":\"thumb\",\"id\":{id},\"png\":\"{small}\"}}"));
    }
}
