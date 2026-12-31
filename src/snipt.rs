//! Snipt: a separate program. It takes orders on its command line.
use crate::base::*;
use crate::settings;
use windows::Win32::Foundation::*;
use windows::Win32::System::Com::*;
use windows::Win32::System::Threading::*;
use windows::Win32::UI::Shell::*;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::*;

pub const ORDERS: [&str; 9] = ["area", "screen", "video", "page", "text", "colour", "again", "recent", "folder"];

/// Where Snipt is, or nothing when it is not on this PC.
pub fn find() -> String {
    // running: ask Windows where it lives
    if let Ok(window) = unsafe { FindWindowW(w!("SniptMain"), PCWSTR::null()) } {
        let path = program_of(window);
        if !path.is_empty() {
            if path != settings::get().snipt {
                settings::change(|s| s.snipt = path.clone());
                settings::save();
            }
            return path;
        }
    }
    let last = settings::get().snipt;
    if !last.is_empty() && is_file(&last) {
        return last;
    }
    // where its installer puts it
    let installed = format!("{}\\Snipt\\snipt.exe", env("ProgramFiles"));
    if is_file(&installed) {
        return installed;
    }
    // a copy without the installer: through its shortcut, the person's own or the one for the whole PC
    ["APPDATA", "ProgramData"].iter().map(|place| behind(&format!("{}\\Microsoft\\Windows\\Start Menu\\Programs\\Snipt.lnk", env(place)))).find(|target| !target.is_empty()).unwrap_or_default()
}

/// The program a shortcut leads to, if both are there.
fn behind(link: &str) -> String {
    if !is_file(link) {
        return String::new();
    }
    let target = unsafe {
        (|| -> Result<String> {
            let shortcut: IShellLinkW = CoCreateInstance(&ShellLink, None, CLSCTX_INPROC_SERVER)?;
            shortcut.cast::<IPersistFile>()?.Load(&h(link), STGM_READ)?;
            let mut target = [0u16; 2048];
            shortcut.GetPath(&mut target, std::ptr::null_mut(), 0)?;
            Ok(text(&target))
        })()
        .unwrap_or_default()
    };
    if !target.is_empty() && is_file(&target) { target } else { String::new() }
}

pub fn run(order: &str) {
    let path = find();
    if path.is_empty() {
        return;
    }
    let mut line = wide(&format!("\"{path}\" {order}"));
    let start = STARTUPINFOW { cb: size_of::<STARTUPINFOW>() as u32, ..Default::default() };
    let mut made = PROCESS_INFORMATION::default();
    unsafe {
        _ = AllowSetForegroundWindow(ASFW_ANY);
        if CreateProcessW(&h(&path), Some(PWSTR(line.as_mut_ptr())), None, None, false, PROCESS_CREATION_FLAGS(0), None, PCWSTR::null(), &start, &mut made).is_ok() {
            _ = CloseHandle(made.hThread);
            _ = CloseHandle(made.hProcess);
        }
    }
}
