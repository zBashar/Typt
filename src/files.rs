//! Files: answers a search from our own list of every drive. While that is off or not made yet, the search index
//! Windows keeps answers. Also what the page asks to keep, and the files opened from the bar.
use crate::base::*;
use crate::{drives, settings};
use std::sync::atomic::AtomicI32;
use windows::Win32::System::Com::*;
use windows::Win32::System::Variant::VARIANT;
use windows::Win32::UI::Shell::{SHGetPathFromIDListW, SHParseDisplayName};
use windows::core::*;

/// The newest search: older ones still waiting are skipped.
pub static NEWEST: AtomicI32 = AtomicI32::new(0);

const INVARIANT: u32 = 0x7F;

/// Calls a method or reads a property of an object that is only known by name.
unsafe fn call(object: &IDispatch, name: &str, kind: DISPATCH_FLAGS, arguments: &[VARIANT]) -> Result<VARIANT> {
    unsafe {
        let (name, mut id) = (h(name), 0);
        object.GetIDsOfNames(&GUID::zeroed(), &PCWSTR(name.as_ptr()), 1, INVARIANT, &mut id)?;
        let mut reversed: Vec<VARIANT> = arguments.iter().rev().cloned().collect();
        let parameters = DISPPARAMS { rgvarg: reversed.as_mut_ptr(), cArgs: reversed.len() as u32, ..Default::default() };
        let mut result = VARIANT::default();
        object.Invoke(id, &GUID::zeroed(), INVARIANT, kind, &parameters, Some(&mut result), None, None)?;
        Ok(result)
    }
}

unsafe fn field(rows: &IDispatch, i: i32) -> String {
    unsafe {
        (|| -> Result<String> {
            let fields = IDispatch::try_from(&call(rows, "Fields", DISPATCH_PROPERTYGET, &[])?)?;
            let item = IDispatch::try_from(&call(&fields, "Item", DISPATCH_PROPERTYGET, &[VARIANT::from(i)])?)?;
            Ok(String::from_utf16_lossy(&BSTR::try_from(&call(&item, "Value", DISPATCH_PROPERTYGET, &[])?)?))
        })()
        .unwrap_or_default()
    }
}

/// Up to eight files from the index of Windows whose name holds `q`, newest first.
fn from_windows(q: &str) -> Vec<(String, String)> {
    let mut like = String::new();
    for c in q.chars() {
        match c {
            '\'' => like += "''",
            '%' | '_' | '[' => like += &format!("[{c}]"),
            c => like.push(c),
        }
    }
    let mut found: Vec<(String, String)> = Vec::new();
    unsafe {
        _ = (|| -> Result<()> {
            let connection: IDispatch = CoCreateInstance(&CLSIDFromProgID(w!("ADODB.Connection"))?, None, CLSCTX_INPROC_SERVER)?;
            let rows: IDispatch = CoCreateInstance(&CLSIDFromProgID(w!("ADODB.Recordset"))?, None, CLSCTX_INPROC_SERVER)?;
            let question = format!("SELECT TOP 40 System.ItemPathDisplay, System.ItemNameDisplay FROM SystemIndex WHERE SCOPE='file:' AND System.FileName LIKE '%{like}%' ORDER BY System.DateModified DESC");
            let opened = call(&connection, "Open", DISPATCH_METHOD, &[VARIANT::from("Provider=Search.CollatorDSO;Extended Properties='Application=Windows';")])
                .and_then(|_| call(&rows, "Open", DISPATCH_METHOD, &[VARIANT::from(question.as_str()), VARIANT::from(connection.clone())]));
            if opened.is_ok() {
                for _ in 0..40 {
                    if found.len() >= 8 || call(&rows, "EOF", DISPATCH_PROPERTYGET, &[]).is_ok_and(|end| bool::try_from(&end).unwrap_or(true)) {
                        break;
                    }
                    let (path, name) = (field(&rows, 0), field(&rows, 1));
                    if !path.is_empty() && !holds_any_case(&path, "\\AppData\\") && !holds_any_case(&path, "\\node_modules\\") && !ends(&path, ".lnk") && !found.iter().any(|f| f.0 == path) {
                        let name = if name.is_empty() { leaf(&path).to_string() } else { name };
                        found.push((path, name));
                    }
                    if call(&rows, "MoveNext", DISPATCH_METHOD, &[]).is_err() {
                        break;
                    }
                }
            }
            _ = call(&rows, "Close", DISPATCH_METHOD, &[]);
            _ = call(&connection, "Close", DISPATCH_METHOD, &[]);
            Ok(())
        })();
    }
    found
}

/// The folder Windows calls `shell:startup`, `shell:sendto` and so on, when it is one on a drive.
fn shell_folder(word: &str) -> Option<String> {
    if !word[6..].chars().all(|c| c.is_ascii_alphanumeric() || c == ' ') || word.len() < 8 {
        return None;
    }
    unsafe {
        let mut item = std::ptr::null_mut();
        SHParseDisplayName(&HSTRING::from(word), None, &mut item, 0, None).ok()?;
        let mut path = [0u16; 260];
        let found = SHGetPathFromIDListW(item, &mut path).as_bool();
        CoTaskMemFree(Some(item as _));
        found.then(|| String::from_utf16_lossy(&path[..path.iter().position(|&c| c == 0).unwrap_or(0)]))
    }
}

/// An address of the web as it is meant: `My%20file` is `My file`.
fn plain(address: &str) -> String {
    let (b, mut out, mut i) = (address.as_bytes(), Vec::new(), 0);
    while i < b.len() {
        let sign = if b[i] == b'%' { address.get(i + 1..i + 3).and_then(|two| u8::from_str_radix(two, 16).ok()) } else { None };
        out.push(sign.unwrap_or(b[i]));
        i += if sign.is_some() { 3 } else { 1 };
    }
    String::from_utf8_lossy(&out).into_owned()
}

/// A path that was typed or pasted, when there is something at it. Also in the quotes that Windows' own "Copy as path"
/// puts around it, with the slashes of the web, as `file:///C:/..`, by Windows' own word for a folder (`shell:startup`),
/// and with a place such as %AppData% at its beginning. Never a path of
/// another computer (`\\\\name\\..`): only looking at it would already knock at that computer's door.
pub fn typed_path(q: &str) -> Option<String> {
    let q = q.trim().trim_matches('"').trim();
    let starts = |with: &str| q.get(..with.len()).is_some_and(|s| s.eq_ignore_ascii_case(with));
    let mut path = if starts("shell:") {
        shell_folder(q)?
    } else if starts("file:") {
        plain(q[5..].trim_start_matches('/'))
    } else {
        q.into()
    };
    path = path.replace('/', "\\");
    if let Some((name, rest)) = path.strip_prefix('%').and_then(|p| p.split_once('%')) {
        path = env(name) + rest;
    }
    if path.len() == 2 && path.ends_with(':') {
        path.push('\\'); // C: is the drive
    }
    let b = path.as_bytes();
    if b.len() < 3 || !b[0].is_ascii_alphabetic() || b[1] != b':' || b[2] != b'\\' || path.chars().any(|c| c < ' ') {
        return None;
    }
    while path.len() > 3 && path.ends_with('\\') {
        path.pop();
    }
    there(&path).then_some(path)
}

/// Answers the page's search number `seq`. `whole`: the whole system, Windows and the programs too.
pub fn find(seq: &str, q: &str, most: usize, whole: bool) {
    let seq = number(seq);
    if let Some(path) = typed_path(q) {
        let name = if path.len() > 3 { leaf(&path) } else { &path };
        let js = format!("{{\"type\":\"files\",\"seq\":{seq},\"total\":1,\"path\":1,\"list\":[[{},{},{},0]]}}", json(&path), json(name), !is_file(&path) as u8);
        known().files.insert(path);
        return to_page(js);
    }
    if drives::ready() {
        let (list, total) = drives::DRIVES.lock().unwrap().find(q, most.min(1000), whole);
        let mut js = format!("{{\"type\":\"files\",\"seq\":{seq},\"total\":{total},\"list\":[");
        for (i, f) in list.iter().enumerate() {
            js += &format!("{}[{},{},{},{}]", if i > 0 { "," } else { "" }, json(&f.path), json(&f.name), f.dir as u8, f.time as u64 * 1000);
        }
        {
            let mut known = known();
            if known.files.len() > 5000 {
                known.files.clear();
            }
            known.files.extend(list.into_iter().map(|f| f.path));
        }
        return to_page(js + "]}");
    }
    let found = from_windows(q);
    let mut js = format!("{{\"type\":\"files\",\"seq\":{seq},\"list\":[");
    for (i, (path, name)) in found.iter().enumerate() {
        js += &format!("{}[{},{}]", if i > 0 { "," } else { "" }, json(path), json(name));
    }
    {
        let mut known = known();
        if known.files.len() > 2000 {
            known.files.clear();
        }
        known.files.extend(found.into_iter().map(|f| f.0));
    }
    to_page(js + "]}");
}

/// The page may open this: the program listed it, or it was opened from the bar before.
pub fn allowed(path: &str) -> bool {
    let known = known();
    known.files.contains(path) || known.opened.iter().any(|p| p == path)
}

// ---------------------------------------------------------------- what the page asks to keep, and the files opened from it

fn opened_file() -> String {
    format!("{}\\opened.txt", settings::folder())
}

pub fn keep_file(name: &str) -> String {
    format!("{}\\{name}.json", settings::folder())
}

pub fn save_opened() {
    let all: String = known().opened.iter().map(|p| format!("{p}\n")).collect();
    write_all(&opened_file(), all.as_bytes());
}

/// A file was opened from the bar: it goes to the top of the list.
pub fn opened(path: &str) {
    {
        let mut known = known();
        known.opened.retain(|p| p != path);
        known.opened.insert(0, path.to_string());
        known.opened.truncate(200);
    }
    FILE_WORK.add(save_opened, false);
}

pub fn forget_opened() {
    known().opened.clear();
    FILE_WORK.add(save_opened, false);
}

/// What the page learned, its text shortcuts, and the files opened from it.
pub fn send_kept() {
    if known().opened.is_empty()
        && let Some(saved) = read_all(&opened_file(), 1 << 20)
    {
        let still: Vec<String> = String::from_utf8_lossy(&saved).lines().filter(|p| p.len() > 3 && p.as_bytes()[1] == b':' && p.is_char_boundary(3) && (!there(&p[..3]) || there(&long(p)))).map(String::from).collect(); // a drive that is unplugged today keeps its files
        known().opened.extend(still);
    }
    let read = |name: &str| read_all(&keep_file(name), 8 << 20).map_or(String::new(), |d| String::from_utf8_lossy(&d).into_owned());
    let list = known().opened.iter().map(|p| json(p)).collect::<Vec<_>>().join(",");
    to_page(format!("{{\"type\":\"kept\",\"learn\":{},\"texts\":{},\"mine\":[{list}]}}", json(&read("learn")), json(&read("texts"))));
}
