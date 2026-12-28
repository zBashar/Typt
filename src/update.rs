//! Updates, from the project's own releases on GitHub. This is the only file that goes online.
//!
//! Next to the program, every release holds a small file that says which version it is and what its SHA-256 is. Everyone
//! gets the latest full release. With "Test versions" on, the rolling release called "test" counts too, whichever is newer.
//! The new program is checked against the SHA-256 and put in the place of the old one. Windows does not let a running
//! program be overwritten, but it can be renamed, so the old one steps aside.
use crate::base::*;
use crate::settings;
use std::sync::OnceLock;
use std::sync::atomic::{AtomicBool, Ordering};
use windows::Win32::Networking::WinHttp::*;
use windows::Win32::Security::Cryptography::*;
use windows::core::*;

/// On github.com.
pub const RELEASES: &str = "/zBashar/Typt/releases";

/// A new program is in place and waits for a restart.
pub static READY: AtomicBool = AtomicBool::new(false);
/// Held while the old file steps aside and the new one takes its place. Leaving takes it first, so that the program
/// never ends in the moment when no file has its name.
pub static SWAP: std::sync::Mutex<()> = std::sync::Mutex::new(());

struct Net(*mut std::ffi::c_void);
impl Net {
    fn of(raw: *mut std::ffi::c_void) -> Option<Net> {
        (!raw.is_null()).then_some(Net(raw))
    }
}
impl Drop for Net {
    fn drop(&mut self) {
        unsafe { _ = WinHttpCloseHandle(self.0) }
    }
}

/// A file from github.com, if it is no larger than `most`.
pub fn fetch(path: &str, most: usize) -> Option<Vec<u8>> {
    unsafe {
        let session = Net::of(WinHttpOpen(&h(&format!("Typt/{}", crate::VERSION)), WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, None, None, 0))?;
        let connection = Net::of(WinHttpConnect(session.0, w!("github.com"), 443, 0))?;
        let request = Net::of(WinHttpOpenRequest(connection.0, w!("GET"), &h(path), None, None, std::ptr::null(), WINHTTP_FLAG_SECURE | WINHTTP_FLAG_REFRESH))?;
        WinHttpSendRequest(request.0, None, None, 0, 0, 0).ok()?;
        WinHttpReceiveResponse(request.0, std::ptr::null_mut()).ok()?;
        let (mut status, mut size) = (0u32, 4u32);
        WinHttpQueryHeaders(request.0, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, None, Some(&mut status as *mut _ as *mut _), &mut size, std::ptr::null_mut()).ok()?;
        if status != 200 {
            return None;
        }
        let mut body = Vec::new();
        let mut chunk = vec![0u8; 64 * 1024];
        loop {
            let mut got = 0;
            WinHttpReadData(request.0, chunk.as_mut_ptr() as *mut _, chunk.len() as u32, &mut got).ok()?;
            if got == 0 {
                return Some(body);
            }
            body.extend_from_slice(&chunk[..got as usize]);
            if body.len() > most {
                return None;
            }
        }
    }
}

pub fn sha256(data: &[u8]) -> String {
    let mut hash = [0u8; 32];
    if unsafe { BCryptHash(BCRYPT_SHA256_ALG_HANDLE, None, data, &mut hash) }.is_err() {
        // Windows 10 before autumn 2018 wants the long way round
        let mut way = BCRYPT_ALG_HANDLE::default();
        unsafe {
            if BCryptOpenAlgorithmProvider(&mut way, BCRYPT_SHA256_ALGORITHM, None, BCRYPT_OPEN_ALGORITHM_PROVIDER_FLAGS(0)).is_err() {
                return String::new();
            }
            let done = BCryptHash(way, None, data, &mut hash).is_ok();
            _ = BCryptCloseAlgorithmProvider(way, 0);
            if !done {
                return String::new();
            }
        }
    }
    hash.iter().map(|b| format!("{b:02x}")).collect()
}

/// Enough for {"version": "1.0.0", "sha256":"..."}
pub fn value(json: &str, name: &str) -> String {
    let found = (|| {
        let after = &json[json.find(&format!("\"{name}\""))? + name.len() + 2..];
        let after = &after[after.find(':')?..];
        let after = &after[after.find('"')? + 1..];
        Some(after[..after.find('"')?].to_string())
    })();
    found.unwrap_or_default()
}

/// 1.0.3-test.2 comes after 1.0.3-test.1 and before 1.0.3.
pub fn compare(a: &str, b: &str) -> std::cmp::Ordering {
    let parts = |v: &str| {
        let (main, test) = v.split_once("-test.").map_or((v, i64::from(i32::MAX)), |(m, t)| (m, number(t)));
        let mut n: Vec<i64> = main.split('.').map(number).collect();
        n.resize(3, 0);
        n.push(test);
        n
    };
    parts(a).cmp(&parts(b))
}

fn state(what: &str, version: &str) {
    to_page(format!("{{\"type\":\"update\",\"state\":\"{what}\",\"v\":{}}}", json(version)));
}

/// The program sits where it cannot write, in Program Files: its installer put it there and keeps it up to date with a
/// task of Windows ("Typt update"). Then this program downloads nothing itself. It only notices the new file.
pub fn installed() -> bool {
    static INSTALLED: OnceLock<bool> = OnceLock::new();
    *INSTALLED.get_or_init(|| {
        let probe = format!("{}\\typt-{}.tmp", parent(own_path()), std::process::id());
        let writable = std::fs::write(&probe, b"").is_ok();
        _ = std::fs::remove_file(&probe);
        !writable
    })
}

/// What the program file looked like when this copy started.
fn stamp() -> Option<(u64, std::time::SystemTime)> {
    std::fs::metadata(own_path()).ok().map(|m| (m.len(), m.modified().unwrap_or(std::time::UNIX_EPOCH)))
}
static STARTED_AS: OnceLock<Option<(u64, std::time::SystemTime)>> = OnceLock::new();

/// Call once at the start, before anything can have replaced the file.
pub fn remember_self() {
    STARTED_AS.get_or_init(stamp);
}

/// The installer's task put a newer program where this one started from.
fn replaced() -> Option<String> {
    let then = STARTED_AS.get().copied().flatten()?;
    let now = stamp()?;
    if now == then {
        return None;
    }
    let numbers = crate::rename::version_of(own_path()).map_or(0, |v| v.1);
    let part = |shift: u32| numbers >> shift & 0xFFFF;
    Some(if part(0) != 0 { format!("{}.{}.{}-test.{}", part(48), part(32), part(16), part(0)) } else { format!("{}.{}.{}", part(48), part(32), part(16)) })
}

/// Installed copies get test versions when this file is there: the installer's task looks for it.
pub fn tell_installer(early: bool) {
    if !installed() {
        return;
    }
    let folder = format!("{}\\Typt", env("ProgramData"));
    if early {
        _ = std::fs::create_dir_all(&folder);
        _ = std::fs::write(format!("{folder}\\test-versions"), b"");
    } else {
        _ = std::fs::remove_file(format!("{folder}\\test-versions"));
    }
}

/// The newest version there is, its SHA-256 and where it lies. None when GitHub cannot be reached.
fn newest() -> Option<(String, String, String)> {
    let (mut version, mut hash, mut from, mut reached) = (String::new(), String::new(), String::new(), false);
    for way in ["/latest/download/", "/download/test/"] {
        if way == "/download/test/" && !settings::get().early {
            break;
        }
        let place = format!("{RELEASES}{way}");
        let Some(about) = fetch(&format!("{place}typt.json"), 65536) else { continue }; // there may be no test version right now
        reached = true;
        let about = String::from_utf8_lossy(&about);
        let found = value(&about, "version");
        if !found.is_empty() && (version.is_empty() || compare(&version, &found).is_lt()) {
            version = found;
            hash = value(&about, "sha256");
            from = place;
        }
    }
    reached.then_some((version, hash, from))
}

fn check_installed(asked: bool) {
    let found = |version: String| {
        READY.store(true, Ordering::Relaxed);
        state("ready", &version);
        tell(WM_UPDATED, 0, 0);
    };
    if let Some(version) = replaced() {
        return found(version);
    }
    if !asked {
        return;
    }
    state("checking", "");
    let Some((version, ..)) = newest() else { return state("offline", "") };
    if version.is_empty() || compare(crate::VERSION, &version).is_ge() {
        return state("newest", crate::VERSION);
    }
    state("loading", &version);
    // tells the updater to ask now, also for a copy that does not follow test versions; it deletes the file itself
    _ = std::fs::write(format!("{}\\Typt\\look-now", env("ProgramData")), b"");
    use std::os::windows::process::CommandExt;
    let ran = std::process::Command::new("schtasks.exe").args(["/run", "/tn", "Typt update"]).creation_flags(0x0800_0000 /* no window */).status().is_ok_and(|s| s.success());
    if !ran {
        return state("failed", "");
    }
    for _ in 0..90 {
        std::thread::sleep(std::time::Duration::from_secs(2));
        if let Some(version) = replaced() {
            return found(version);
        }
    }
    state("failed", "");
}

/// Looks for a newer version, and puts it in place when there is one. Runs on the network thread.
/// `asked`: someone pressed "Look for updates" and waits for an answer.
pub fn check(asked: bool) {
    // Only the tests of the installer set this, so that nothing changes under them.
    if !asked && std::env::var("TYPT_QUIET").is_ok() {
        return;
    }
    // one already waits for the restart: fetching it again could only fail
    if READY.load(Ordering::Relaxed) {
        return state("ready", "");
    }
    if installed() {
        return check_installed(asked);
    }
    state("checking", "");
    let Some((version, hash, from)) = newest() else { return state("offline", "") };
    if version.is_empty() || compare(crate::VERSION, &version).is_ge() {
        return state("newest", crate::VERSION);
    }
    state("loading", &version);
    let program = if hash.len() == 64 { fetch(&format!("{from}Typt.exe"), 64 << 20) } else { None };
    let Some(program) = program.filter(|p| sha256(p).eq_ignore_ascii_case(&hash)) else { return state("failed", "") };
    if !replace_self(&program) {
        return state("failed", "");
    }
    READY.store(true, Ordering::Relaxed);
    state("ready", &version);
    tell(WM_UPDATED, 0, 0);
}

/// Puts `program` where this program is. The running one keeps going under another name until it restarts.
pub fn replace_self(program: &[u8]) -> bool {
    let me = own_path();
    let (fresh, old) = (format!("{me}.new"), format!("{me}.old"));
    let whole = std::fs::File::create(&fresh).and_then(|mut f| std::io::Write::write_all(&mut f, program).and_then(|_| f.sync_all())).is_ok();
    _ = std::fs::remove_file(&old); // a running program can be renamed but not overwritten
    let _held = SWAP.lock();
    if whole && std::fs::rename(me, &old).is_ok() {
        if std::fs::rename(&fresh, me).is_ok() {
            return true;
        }
        _ = std::fs::rename(&old, me); // it did not work: the old one goes straight back
    }
    _ = std::fs::remove_file(&fresh);
    false
}
