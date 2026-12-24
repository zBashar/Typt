//! From Kashkool to Typt, once. Typt was called Kashkool up to 1.0.1. The first start of a newer copy moves the program
//! file, its settings (see `settings::folder`), its start-up entry and its shortcuts to the new name.
//! Only names that nobody sees keep the old word (the window classes and the mutex), so that an old copy and a new one
//! never run side by side.
use crate::base::*;
use windows::Win32::Storage::FileSystem::*;
use windows::Win32::System::Com::*;
use windows::Win32::UI::Shell::*;
use windows::Win32::UI::WindowsAndMessaging::SW_SHOWNORMAL;
use windows::core::*;

fn move_startup(exe: &str) {
    if reg_text(RUN, "Kashkool").is_none() {
        return;
    }
    start_with_windows(true, exe);
    reg_remove(RUN, "Kashkool");
    // on or off in Task Manager
    let approved = "Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\StartupApproved\\Run";
    if let Some(state) = reg_bytes(approved, "Kashkool") {
        reg_write_bytes(approved, "Typt", &state);
        reg_remove(approved, "Kashkool");
    }
}

/// The shortcuts on the desktop, in Start and on the taskbar.
fn move_shortcuts(from: &str, to: &str) {
    let places = [(known_folder(&FOLDERID_Desktop), ""), (known_folder(&FOLDERID_Programs), ""), (known_folder(&FOLDERID_RoamingAppData), "\\Microsoft\\Internet Explorer\\Quick Launch\\User Pinned\\TaskBar")];
    for (i, (base, below)) in places.iter().enumerate() {
        if base.is_empty() {
            continue;
        }
        let folder = format!("{base}{below}\\");
        let names: Vec<String> = std::fs::read_dir(&folder).into_iter().flatten().flatten().map(|f| f.file_name().to_string_lossy().into_owned()).filter(|n| ends(n, ".lnk")).collect();
        for name in names {
            let file = format!("{folder}{name}");
            let ours = unsafe {
                (|| -> Result<bool> {
                    let link: IShellLinkW = CoCreateInstance(&ShellLink, None, CLSCTX_INPROC_SERVER)?;
                    let stored: IPersistFile = link.cast()?;
                    stored.Load(&h(&file), STGM_READWRITE)?;
                    let mut target = [0u16; 2048];
                    link.GetPath(&mut target, std::ptr::null_mut(), 0)?;
                    if !text(&target).eq_ignore_ascii_case(from) {
                        return Ok(false);
                    }
                    link.SetPath(&h(to))?;
                    stored.Save(&h(&file), true)?;
                    Ok(true)
                })()
                .unwrap_or(false)
            };
            // a pin on the taskbar is tied to its file name
            if ours && i < 2 && holds_any_case(&name, "kashkool") {
                _ = std::fs::rename(&file, format!("{folder}Typt.lnk"));
            }
        }
    }
}

/// The four numbers of a program file's version, and the name it gives itself.
pub fn version_of(file: &str) -> Option<(String, u64)> {
    unsafe {
        let size = GetFileVersionInfoSizeW(&h(file), None);
        if size == 0 {
            return None;
        }
        let mut block = vec![0u8; size as usize];
        GetFileVersionInfoW(&h(file), None, size, block.as_mut_ptr() as *mut _).ok()?;
        let (mut name, mut fixed, mut length) = (std::ptr::null_mut(), std::ptr::null_mut(), 0u32);
        if !VerQueryValueW(block.as_ptr() as *const _, w!("\\StringFileInfo\\040904b0\\ProductName"), &mut name, &mut length).as_bool() || length == 0 {
            return None;
        }
        let name = text(std::slice::from_raw_parts(name as *const u16, length as usize));
        if !VerQueryValueW(block.as_ptr() as *const _, w!("\\"), &mut fixed, &mut length).as_bool() || fixed.is_null() {
            return None;
        }
        let fixed = &*(fixed as *const VS_FIXEDFILEINFO);
        Some((name, (fixed.dwFileVersionMS as u64) << 32 | fixed.dwFileVersionLS as u64))
    }
}

/// 1.0.3-test.7 as Windows keeps it in the file: 1, 0, 3, 7.
pub fn own_numbers() -> u64 {
    let mut parts = crate::VERSION.split(['.', '-']).filter_map(|p| p.parse::<u64>().ok());
    let mut next = || parts.next().unwrap_or(0) & 0xFFFF;
    next() << 48 | next() << 32 | next() << 16 | next()
}

/// Another copy of this program, not newer than this one.
fn older_typt(file: &str) -> bool {
    version_of(file).is_some_and(|(name, theirs)| name == "Typt" && theirs <= own_numbers())
}

/// Kashkool.exe becomes Typt.exe and starts again under that name. True: this copy is done.
pub fn take_new_name(hidden: bool) -> bool {
    let me = own_path();
    let to = format!("{}\\Typt.exe", parent(me));
    move_startup(me);
    if !holds_any_case(leaf(me), "kashkool") {
        return false;
    }
    // the copy before the update may still be closing
    let old = format!("{me}.old");
    for _ in 0..30 {
        match std::fs::remove_file(&old) {
            Err(e) if e.kind() != std::io::ErrorKind::NotFound => std::thread::sleep(std::time::Duration::from_millis(100)),
            _ => break,
        }
    }
    let over = if older_typt(&to) { MOVEFILE_REPLACE_EXISTING } else { MOVE_FILE_FLAGS(0) };
    if unsafe { MoveFileExW(&h(me), &h(&to), over) }.is_err() {
        return false;
    }
    if !open(&to, if hidden { "restarted hidden" } else { "restarted" }, SW_SHOWNORMAL) {
        _ = std::fs::rename(&to, me);
        return false;
    }
    if starts_with_windows() {
        start_with_windows(true, &to);
    }
    move_shortcuts(me, &to);
    true
}
