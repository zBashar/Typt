//! The web engine that comes with Windows (WebView2): starting it, and the rules every page of ours is held to.
use crate::base::*;
use crate::settings;
use crate::webview::*;
use std::ffi::c_void;
use windows::Win32::Foundation::*;
use windows::Win32::System::LibraryLoader::*;
use windows::core::*;

pub const ORIGIN: &str = "https://astonishing-rugelach-2c60c1.netlify.app";
pub const TEST_ORIGIN: &str = "https://test--astonishing-rugelach-2c60c1.netlify.app";

/// Microsoft's own small loader for the web engine, and the assistant: both travel inside the program.
static LOADER: &[u8] = include_bytes!("../res/WebView2Loader.dll");
static ASSISTANT: &[u8] = include_bytes!("../res/kkai.dll");

/// One small object that turns a callback of the web engine into a closure.
macro_rules! handler {
    ($name:ident, $implementation:ident, $interface:ident, $trait:ident, $a:ty, $b:ty) => {
        #[implement($interface, Agile = false)]
        pub struct $name(Box<dyn Fn($a, $b)>);
        // SAFETY: the web engine calls back only on the thread that made it.
        unsafe impl Send for $name {}
        unsafe impl Sync for $name {}
        impl $trait for $implementation {
            unsafe fn Invoke(&self, a: $a, b: $b) -> HRESULT {
                (self.0)(a, b);
                S_OK
            }
        }
        impl $name {
            pub fn new(f: impl Fn($a, $b) + 'static) -> $interface {
                $name(Box::new(f)).into()
            }
        }
    };
}
handler!(EnvironmentMade, EnvironmentMade_Impl, ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler, ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler_Impl, HRESULT, *mut c_void);
handler!(ControllerMade, ControllerMade_Impl, ICoreWebView2CreateCoreWebView2ControllerCompletedHandler, ICoreWebView2CreateCoreWebView2ControllerCompletedHandler_Impl, HRESULT, *mut c_void);
handler!(OnMessage, OnMessage_Impl, ICoreWebView2WebMessageReceivedEventHandler, ICoreWebView2WebMessageReceivedEventHandler_Impl, *mut c_void, *mut c_void);
handler!(OnStarting, OnStarting_Impl, ICoreWebView2NavigationStartingEventHandler, ICoreWebView2NavigationStartingEventHandler_Impl, *mut c_void, *mut c_void);
handler!(OnCompleted, OnCompleted_Impl, ICoreWebView2NavigationCompletedEventHandler, ICoreWebView2NavigationCompletedEventHandler_Impl, *mut c_void, *mut c_void);
handler!(OnNewWindow, OnNewWindow_Impl, ICoreWebView2NewWindowRequestedEventHandler, ICoreWebView2NewWindowRequestedEventHandler_Impl, *mut c_void, *mut c_void);
handler!(OnPermission, OnPermission_Impl, ICoreWebView2PermissionRequestedEventHandler, ICoreWebView2PermissionRequestedEventHandler_Impl, *mut c_void, *mut c_void);
handler!(OnFailed, OnFailed_Impl, ICoreWebView2ProcessFailedEventHandler, ICoreWebView2ProcessFailedEventHandler_Impl, *mut c_void, *mut c_void);
handler!(Suspended, Suspended_Impl, ICoreWebView2TrySuspendCompletedHandler, ICoreWebView2TrySuspendCompletedHandler_Impl, HRESULT, BOOL);

/// An object the web engine lent us for the length of a callback, or handed over for good.
pub unsafe fn lent<T: Interface>(raw: *mut c_void) -> Option<T> {
    unsafe { T::from_raw_borrowed(&raw).cloned() }
}

/// Text from a getter of the web engine, such as an address.
pub fn got(get: impl FnOnce(*mut PWSTR) -> HRESULT) -> String {
    let mut out = PWSTR::null();
    if get(&mut out).is_ok() { owned(out) } else { String::new() }
}

/// Only our own pages may talk to the program.
pub fn ours(address: &str) -> bool {
    address.starts_with(&format!("{ORIGIN}/")) || address.starts_with(&format!("{TEST_ORIGIN}/"))
}

/// A file that travels inside the program, put beside the settings. Empty when that fails.
fn unpack(data: &[u8], name: &str) -> String {
    let path = format!("{}\\{name}", settings::folder());
    if std::fs::read(&path).is_ok_and(|there| there == data) || std::fs::write(&path, data).is_ok() { path } else { String::new() }
}

fn library(path: &str) -> Option<HMODULE> {
    if path.is_empty() {
        return None;
    }
    unsafe { LoadLibraryExW(&h(path), None, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32).ok() }
}

type Create = unsafe extern "system" fn(PCWSTR, PCWSTR, *mut c_void, *mut c_void) -> HRESULT;

/// The way into the web engine, or the reason there is none.
pub fn entry() -> std::result::Result<Create, HRESULT> {
    unsafe {
        let found = library(&unpack(LOADER, "WebView2Loader.dll")).and_then(|l| GetProcAddress(l, s!("CreateCoreWebView2EnvironmentWithOptions")));
        match found {
            Some(f) => Ok(std::mem::transmute::<unsafe extern "system" fn() -> isize, Create>(f)),
            None => Err(GetLastError().to_hresult()),
        }
    }
}

/// Starts the web engine with its files beside the settings. `made` gets the environment, or the error.
pub fn start(made: impl Fn(std::result::Result<ICoreWebView2Environment, HRESULT>) + 'static) {
    let create = match entry() {
        Ok(create) => create,
        Err(e) => return made(Err(e)),
    };
    unsafe {
        // the listener may start with the shortcut alone, before any click on the page
        _ = windows::Win32::System::Environment::SetEnvironmentVariableW(w!("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS"), w!("--autoplay-policy=no-user-gesture-required"));
        let made = std::rc::Rc::new(made);
        let later = made.clone();
        let handler = EnvironmentMade::new(move |hr, environment| match lent::<ICoreWebView2Environment>(environment) {
            Some(environment) if hr.is_ok() => later(Ok(environment)),
            _ => later(Err(hr)),
        });
        let hr = create(PCWSTR::null(), PCWSTR(h(&format!("{}\\web", settings::folder())).as_ptr()), std::ptr::null_mut(), handler.as_raw());
        if hr.is_err() {
            made(Err(hr));
        }
    }
}

/// The rules for a page. `bar`: the bar itself; the others are tools in their own windows.
pub fn tame(web: &ICoreWebView2, bar: bool) {
    unsafe {
        let mut raw = std::ptr::null_mut::<c_void>();
        if web.Settings(&mut raw as *mut _ as *mut c_void).is_err() || raw.is_null() {
            return;
        }
        let rules = ICoreWebView2Settings::from_raw(raw);
        _ = rules.SetIsStatusBarEnabled(false.into());
        _ = rules.SetAreDevToolsEnabled(false.into());
        if bar {
            // tells the page it may draw the bar in the middle of its window and move inside it
            _ = web.AddScriptToExecuteOnDocumentCreated(w!("window.KKMID=1"), std::ptr::null_mut());
            _ = rules.SetAreDefaultContextMenusEnabled(false.into());
            _ = rules.SetIsZoomControlEnabled(false.into());
            if let Ok(more) = rules.cast::<ICoreWebView2Settings3>() {
                _ = more.SetAreBrowserAcceleratorKeysEnabled(false.into());
            }
        } else {
            _ = rules.SetIsWebMessageEnabled(false.into()); // tools are ordinary pages: they cannot talk to this program
        }
        let mut token = 0;
        // links that want a new window go to the person's own browser
        let handler = OnNewWindow::new(|_, a| {
            let Some(asked) = lent::<ICoreWebView2NewWindowRequestedEventArgs>(a) else { return };
            let address = got(|p| asked.Uri(p));
            if address.starts_with("http") {
                _ = asked.SetHandled(true.into());
                open_outside(&address);
            }
        });
        _ = web.add_NewWindowRequested(handler.as_raw(), &mut token);
        let handler = OnPermission::new(|_, a| {
            let Some(asked) = lent::<ICoreWebView2PermissionRequestedEventArgs>(a) else { return };
            let mut kind = 0;
            _ = asked.PermissionKind(&mut kind);
            // the clipboard, and the microphone only while the bar is open: the page listens and writes the words itself
            if ours(&format!("{}/", got(|p| asked.Uri(p)))) && (kind == 6 || kind == 1 && crate::bar::shown()) {
                _ = asked.SetState(1);
            }
        });
        _ = web.add_PermissionRequested(handler.as_raw(), &mut token);
    }
}

/// The assistant: a sentence in, the steps it means out, as JSON. It is a closed part (res/kkai.dll, see the README) and
/// only reads text: it opens nothing and runs nothing. The page shows the steps, and they run when the person presses Enter.
pub fn asked(sentence: &str) -> String {
    type Ask = unsafe extern "C" fn(*const u16, *mut u16, i32) -> i32;
    static ASK: std::sync::Mutex<Option<Option<Ask>>> = std::sync::Mutex::new(None);
    let mut ask = ASK.lock().unwrap(); // one sentence at a time
    let ask = ask.get_or_insert_with(|| unsafe { library(&unpack(ASSISTANT, "kkai.dll")).and_then(|l| GetProcAddress(l, s!("kk_ask"))).map(|f| std::mem::transmute::<unsafe extern "system" fn() -> isize, Ask>(f)) });
    let Some(ask) = ask else { return String::new() };
    if sentence.is_empty() || sentence.encode_utf16().count() > 200 {
        return String::new();
    }
    let mut out = vec![0u16; 8192];
    let length = unsafe { ask(wide(sentence).as_ptr(), out.as_mut_ptr(), out.len() as i32) };
    if length > 0 { String::from_utf16_lossy(&out[..(length as usize).min(out.len())]) } else { String::new() }
}

/// Whether the loader is there and has its way in. For the tests.
pub fn loader_works() -> bool {
    entry().is_ok()
}
