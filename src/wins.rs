//! The windows that are open: the bar lists them, and typing a title switches to that window.
use crate::base::*;
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Dwm::{DWMWA_CLOAKED, DwmGetWindowAttribute};
use windows::Win32::System::Threading::*;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::*;

/// The program a window belongs to, without its folder and ".exe". Empty when Windows will not say.
fn program_of(window: HWND) -> String {
    let mut process = 0u32;
    unsafe {
        GetWindowThreadProcessId(window, Some(&mut process));
        let Ok(handle) = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, process) else { return String::new() };
        let mut path = [0u16; 1024];
        let mut length = path.len() as u32;
        let found = QueryFullProcessImageNameW(handle, PROCESS_NAME_WIN32, PWSTR(path.as_mut_ptr()), &mut length).is_ok();
        _ = CloseHandle(handle);
        if !found {
            return String::new();
        }
        let path = String::from_utf16_lossy(&path[..length as usize]);
        let name = path.rsplit('\\').next().unwrap_or("");
        if ends(name, ".exe") { name[..name.len() - 4].to_string() } else { name.to_string() }
    }
}

/// What Alt+Tab would show: there to see, with a title, not a helper of another window, and not ours.
fn counts(window: HWND) -> Option<String> {
    unsafe {
        if !IsWindowVisible(window).as_bool() {
            return None;
        }
        let (mut process, mut cloaked) = (0u32, 0u32);
        GetWindowThreadProcessId(window, Some(&mut process));
        if process == GetCurrentProcessId() {
            return None;
        }
        // on another desktop, or an app Windows keeps asleep
        _ = DwmGetWindowAttribute(window, DWMWA_CLOAKED, &mut cloaked as *mut _ as *mut _, 4);
        if cloaked != 0 {
            return None;
        }
        let style = GetWindowLongW(window, GWL_EXSTYLE) as u32;
        let app = style & WS_EX_APPWINDOW.0 != 0;
        if !app && (style & WS_EX_TOOLWINDOW.0 != 0 || GetWindow(window, GW_OWNER).is_ok_and(|o| !o.is_invalid())) {
            return None;
        }
        let mut title = [0u16; 512];
        let length = GetWindowTextW(window, &mut title) as usize;
        if length == 0 {
            return None;
        }
        Some(String::from_utf16_lossy(&title[..length.min(title.len())]))
    }
}

unsafe extern "system" fn each(window: HWND, to: LPARAM) -> BOOL {
    let list = unsafe { &mut *(to.0 as *mut Vec<(isize, String)>) };
    if let Some(title) = counts(window) {
        list.push((window.0 as isize, title));
    }
    (list.len() < 60).into()
}

/// The open windows, the front one first: a number for each, its title and its program.
pub fn list() -> Vec<(isize, String, String)> {
    let mut found: Vec<(isize, String)> = Vec::new();
    unsafe { _ = EnumWindows(Some(each), LPARAM(&mut found as *mut _ as isize)) }
    found.into_iter().map(|(id, title)| (id, title, program_of(HWND(id as *mut _)))).collect()
}

pub fn send(seq: i64) {
    let rows: Vec<String> = list().iter().map(|(id, title, program)| format!("[{id},{},{}]", json(title), json(program))).collect();
    to_page(format!("{{\"type\":\"wins\",\"seq\":{seq},\"list\":[{}]}}", rows.join(",")));
}

/// The page only names windows from the list: anything else is not touched.
fn known(id: isize) -> Option<HWND> {
    let window = HWND(id as *mut _);
    (id != 0 && unsafe { IsWindow(Some(window)) }.as_bool() && counts(window).is_some()).then_some(window)
}

/// Brings a window to the front, out of the taskbar first if it was put away.
pub fn switch(id: isize) -> bool {
    let Some(window) = known(id) else { return false };
    unsafe {
        if IsIconic(window).as_bool() {
            _ = ShowWindow(window, SW_RESTORE);
        }
        if SetForegroundWindow(window).as_bool() {
            return true;
        }
        // Windows lets a program bring a window forward only while it has the keyboard itself: borrow that for a moment
        let (mine, front) = (GetCurrentThreadId(), GetWindowThreadProcessId(GetForegroundWindow(), None));
        let joined = front != 0 && front != mine && AttachThreadInput(mine, front, true).as_bool();
        _ = BringWindowToTop(window);
        let done = SetForegroundWindow(window).as_bool();
        if joined {
            _ = AttachThreadInput(mine, front, false);
        }
        done
    }
}

/// Asks a window to close, as its own X would.
pub fn close(id: isize) -> bool {
    let Some(window) = known(id) else { return false };
    unsafe { PostMessageW(Some(window), WM_CLOSE, WPARAM(0), LPARAM(0)).is_ok() }
}
