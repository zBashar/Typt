//! The bar's window: the shortcut, the tray, the page inside it, what the page may ask for, and tools in their own windows.
use crate::base::*;
use crate::web::*;
use crate::webview::*;
use crate::{apps, clip, drives, files, glass, pictures, rename, settings, snipt, update};
use std::cell::RefCell;
use std::ffi::c_void;
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, AtomicI32, AtomicIsize, AtomicU32, AtomicU64, Ordering::Relaxed};
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Dwm::*;
use windows::Win32::Graphics::Gdi::*;
use windows::Win32::System::Com::*;
use windows::Win32::System::LibraryLoader::{GetModuleHandleW, GetProcAddress};
use windows::Win32::System::Threading::*;
use windows::Win32::UI::HiDpi::*;
use windows::Win32::UI::Input::KeyboardAndMouse::*;
use windows::Win32::UI::Input::*;
use windows::Win32::UI::Shell::*;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::*;

// Only names that nobody sees keep the old word, so that an old copy and a new one never run side by side.
const CLASS: PCWSTR = w!("KashkoolBar");
const TOOL_CLASS: PCWSTR = w!("KashkoolTool");
const BACK_CLASS: PCWSTR = w!("TyptGlass");
static BACK: AtomicIsize = AtomicIsize::new(0); // the pane of glass behind the bar: a window of its own, because Windows blurs whole windows only
static ROUND: AtomicBool = AtomicBool::new(false); // Windows rounds that pane's corners (11 and later)
const ONE: PCWSTR = w!("Kashkool.OneInstance");

const T_SUSPEND: usize = 1;
const T_UPDATE: usize = 2;
const T_SNIPT: usize = 3;
const T_RETRY: usize = 4;
static BEGUN: AtomicU64 = AtomicU64::new(0);
const T_UNVEIL: usize = 5;
const T_RESTART: usize = 6;
const T_FRONT: usize = 7;
const T_CLIP: usize = 8;
const T_CLIPSAVE: usize = 9;
const T_PASTE: usize = 10;
const T_WINS: usize = 11;
const T_KEYS: usize = 12;
const T_HOT: usize = 13;
static HANDING: AtomicBool = AtomicBool::new(false); // the page is about to be given the keys
static ANSWERED: AtomicBool = AtomicBool::new(true); // the page has said something since the bar was asked for
const M_OPEN: usize = 1;
const M_SETTINGS: usize = 2;
const M_QUIT: usize = 3;

// What the window knows about itself. Only its own thread changes these.
static READY: AtomicBool = AtomicBool::new(false); // the page said it is there
static LOADED: AtomicBool = AtomicBool::new(false);
static ASKED_AT: AtomicU64 = AtomicU64::new(0); // when the page was asked for, for as long as it is on its way
static READY_AT: AtomicU64 = AtomicU64::new(0); // when it was there for the first time
static EARLY: Mutex<Vec<u16>> = Mutex::new(Vec::new()); // letters typed before the page could take them
pub static SHOWN: AtomicBool = AtomicBool::new(false);
static DARK: AtomicBool = AtomicBool::new(false);
static BUSY: AtomicBool = AtomicBool::new(false); // the page is working on a picture
static HOT_OK: AtomicBool = AtomicBool::new(false);
static HOT_WANTED: AtomicBool = AtomicBool::new(false);
/// Windows itself gave us the shortcut; otherwise Typt watches the keyboard for it.
static HOT_REAL: AtomicBool = AtomicBool::new(false);
static HOT_TRIES: AtomicU32 = AtomicU32::new(0);
static HOOK: AtomicIsize = AtomicIsize::new(0);
static HOOK_KEYS: AtomicU32 = AtomicU32::new(0);
static HOOK_DOWN: AtomicBool = AtomicBool::new(false);
/// Windows' own keys: 0 not asked for, 1 ours, 2 asked for but Windows still holds them until the next sign-in.
static KEYS: AtomicU32 = AtomicU32::new(0);
static GLASS: AtomicBool = AtomicBool::new(false); // the page is ours and drawn over nothing, so the bar can grow and shrink inside the window
static VEILED: AtomicBool = AtomicBool::new(false); // shown, but still cut down to nothing until the page has drawn itself closed: otherwise the last results flash by
static IN_FRONT: AtomicBool = AtomicBool::new(false); // the bar has had the keyboard since it opened
static TEST_DOWN: AtomicBool = AtomicBool::new(false); // the test page did not answer: the real one is used
static HIDDEN_AT: AtomicU64 = AtomicU64::new(0);
static APPS_AT: AtomicU64 = AtomicU64::new(0);
static FRONT: AtomicIsize = AtomicIsize::new(0); // the window the bar opened over: where a paste goes
static ICON: AtomicIsize = AtomicIsize::new(0);
static TASKBAR_CREATED: AtomicU32 = AtomicU32::new(0);
static CLIP_TRIES: AtomicU32 = AtomicU32::new(0);
pub static DPI: AtomicU32 = AtomicU32::new(96);
/// Where the bar sits in its window, in real pixels: top, height, width, shadow. The window is always as big as the bar
/// can get, so results never resize the page.
pub static BOX: [AtomicI32; 5] = [AtomicI32::new(0), AtomicI32::new(0), AtomicI32::new(0), AtomicI32::new(0), AtomicI32::new(0)];
static FROST: AtomicI32 = AtomicI32::new(0); // the glass look: 0 none, 1 frosted, 2 clear
static KIT: AtomicBool = AtomicBool::new(false); // the page wears the kit's styles (it asked for them); an older page keeps its own two looks

thread_local! {
    static ENVIRONMENT: RefCell<Option<ICoreWebView2Environment>> = const { RefCell::new(None) };
    static CONTROLLER: RefCell<Option<ICoreWebView2Controller>> = const { RefCell::new(None) };
    static WEB: RefCell<Option<ICoreWebView2>> = const { RefCell::new(None) };
    static SNIPT_ORDER: RefCell<String> = const { RefCell::new(String::new()) };
}

fn controller() -> Option<ICoreWebView2Controller> {
    CONTROLLER.with(|c| c.borrow().clone())
}
/// The web engine's objects are left as they are when the program ends. Handing them back while Windows is already
/// taking the program apart can hang, and a copy that hangs keeps the next one from starting.
fn let_go() {
    WEB.with(|w| std::mem::forget(w.borrow_mut().take()));
    CONTROLLER.with(|w| std::mem::forget(w.borrow_mut().take()));
    ENVIRONMENT.with(|w| std::mem::forget(w.borrow_mut().take()));
}

fn web() -> Option<ICoreWebView2> {
    WEB.with(|w| w.borrow().clone())
}
pub fn shown() -> bool {
    SHOWN.load(Relaxed)
}

/// Where the bar's page comes from.
pub fn origin() -> &'static str {
    if settings::get().early && !TEST_DOWN.load(Relaxed) { TEST_ORIGIN } else { ORIGIN }
}
pub fn set_test_down(down: bool) {
    TEST_DOWN.store(down, Relaxed);
}

fn timer(id: usize, ms: u32) {
    unsafe { SetTimer(Some(bar()), id, ms, None) };
}
fn no_timer(id: usize) {
    unsafe { _ = KillTimer(Some(bar()), id) }
}

fn navigate() {
    if let Some(web) = web() {
        ASKED_AT.store(ticks().max(1), Relaxed);
        let address = h(&format!("{}{}/bar?app", origin(), if settings::arabic() { "/ar" } else { "" }));
        unsafe { _ = web.Navigate(PCWSTR(address.as_ptr())) }
    }
}

/// Is the page still coming? Asking for it once more would call that one off and begin again.
fn coming() -> bool {
    let at = ASKED_AT.load(Relaxed);
    at != 0 && ticks().wrapping_sub(at) < 60000
}

/// A letter that came to the bar's own window: the page is not there yet, or has not been given the keys yet.
fn typed(unit: u16) {
    let mut early = EARLY.lock().unwrap();
    match unit {
        8 => _ = early.pop(),
        0..32 | 127 => return,
        _ => early.push(unit),
    }
    drop(early);
    if LOADED.load(Relaxed) {
        send_typed();
    } else {
        unsafe { _ = InvalidateRect(Some(bar()), None, true) } // they show already, see `waiting`
    }
}
fn send_typed() {
    let early = std::mem::take(&mut *EARLY.lock().unwrap());
    if !early.is_empty() {
        to_page(format!("{{\"type\":\"typed\",\"text\":{}}}", crate::wear::quoted(&String::from_utf16_lossy(&early))));
    }
}

fn focus_page() {
    // until the page is there the keys stay with the bar, so that Escape still closes it
    if LOADED.load(Relaxed) && !HANDING.swap(true, Relaxed) {
        unsafe { _ = PostMessageW(Some(bar()), WM_HAND, WPARAM(0), LPARAM(0)) }
    }
}

/// Gives the keys to the page, if the bar still has them. Never in the middle of the bar's coming to the front: the page
/// loses them again there, and a second time right after it makes the program and the page wait for each other for five
/// seconds.
fn hand_over() {
    HANDING.store(false, Relaxed);
    if shown() && LOADED.load(Relaxed) && unsafe { GetFocus() } == bar()
        && let Some(c) = controller()
    {
        unsafe { _ = c.MoveFocus(0) }
    }
}

// ---------------------------------------------------------------- shortcut and tray

/// Takes the shortcut, or lets go of it. True when it is ours now.
pub fn hot(on: bool) -> bool {
    let s = settings::get();
    unsafe {
        _ = UnregisterHotKey(Some(bar()), 1);
        let ok = on && RegisterHotKey(Some(bar()), 1, HOT_KEY_MODIFIERS(s.modifiers) | MOD_NOREPEAT, s.key).is_ok();
        HOT_REAL.store(ok, Relaxed);
        HOT_WANTED.store(on, Relaxed);
        // Someone else holds the keys right now: the copy of Typt that is just leaving after an update, or another
        // program. Typt asks again until they are free, instead of staying without its shortcut until it is restarted.
        if on && !ok {
            let tries = HOT_TRIES.fetch_add(1, Relaxed);
            timer(T_HOT, if tries < 30 { 2000 } else { 30000 });
        } else {
            HOT_TRIES.store(0, Relaxed);
            no_timer(T_HOT);
        }
        listen(on && !ok);
        let works = ok || HOOK.load(Relaxed) != 0;
        HOT_OK.store(works, Relaxed);
        works
    }
}

/// The person's shortcut opens Typt whoever else asked for the same keys. Windows gives a shortcut to one program
/// only, so while another one holds it, Typt watches the keyboard for exactly these keys, takes that one press for
/// itself and lets everything else through untouched.
fn listen(on: bool) {
    unsafe {
        let had = HOOK.swap(0, Relaxed);
        if had != 0 {
            _ = UnhookWindowsHookEx(HHOOK(had as *mut _));
        }
        if on {
            let s = settings::get();
            HOOK_KEYS.store(s.modifiers << 16 | s.key & 0xFFFF, Relaxed);
            if let Ok(hook) = SetWindowsHookExW(WH_KEYBOARD_LL, Some(heard), None, 0) {
                HOOK.store(hook.0 as isize, Relaxed);
            }
        }
    }
}

unsafe extern "system" fn heard(code: i32, w: WPARAM, l: LPARAM) -> LRESULT {
    unsafe {
        if code == 0 && (w.0 as u32 == WM_KEYDOWN || w.0 as u32 == WM_SYSKEYDOWN) {
            let key = &*(l.0 as *const KBDLLHOOKSTRUCT);
            let keys = HOOK_KEYS.load(Relaxed);
            if key.vkCode == keys & 0xFFFF {
                let down = |k: VIRTUAL_KEY| GetAsyncKeyState(k.0 as i32) < 0;
                let mut held = 0;
                if down(VK_MENU) { held |= MOD_ALT.0 }
                if down(VK_CONTROL) { held |= MOD_CONTROL.0 }
                if down(VK_SHIFT) { held |= MOD_SHIFT.0 }
                if down(VK_LWIN) || down(VK_RWIN) { held |= MOD_WIN.0 }
                if held == keys >> 16 {
                    if !HOOK_DOWN.swap(true, Relaxed) {
                        _ = PostMessageW(Some(bar()), WM_HOTKEY, WPARAM(1), LPARAM(0));
                    }
                    return LRESULT(1);
                }
            }
        } else if code == 0 {
            let key = &*(l.0 as *const KBDLLHOOKSTRUCT);
            if key.vkCode == HOOK_KEYS.load(Relaxed) & 0xFFFF {
                HOOK_DOWN.store(false, Relaxed); // let go: the next press counts again
            }
        }
        CallNextHookEx(None, code, w, l)
    }
}

const ADVANCED: &str = "Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced";

/// Writes the choice down and tells Windows to leave Win+V and Win+S alone, or to take them back. Windows reads this
/// when someone signs in, so its own keys go on working until then. Safe to do twice.
pub fn windows_keys(on: bool) {
    settings::change(|s| s.windows = on);
    settings::save();
    let had = reg_text(ADVANCED, "DisabledHotkeys").unwrap_or_default();
    // only Win+V: up to 1.1.1 Typt also took Win+S, which goes back to Windows here
    let mut now: String = had.chars().filter(|c| !"VSvs".contains(*c)).collect();
    if on {
        now.push('V');
    }
    if now.is_empty() {
        reg_remove(ADVANCED, "DisabledHotkeys");
    } else if now != had {
        reg_write(ADVANCED, "DisabledHotkeys", &now);
    }
}

/// Takes Win+V and Win+S when the person chose that, and lets go of them when not.
pub fn take_keys() -> u32 {
    unsafe {
        _ = UnregisterHotKey(Some(bar()), 2);
        _ = UnregisterHotKey(Some(bar()), 3);
        no_timer(T_KEYS);
        let mut state = 0;
        if settings::get().windows {
            let v = RegisterHotKey(Some(bar()), 2, MOD_WIN | MOD_NOREPEAT, 'V' as u32).is_ok();
            state = if v { 1 } else { 2 };
            if state == 2 {
                timer(T_KEYS, 30000); // Windows lets go of them when it starts again
            }
        }
        KEYS.store(state, Relaxed);
        state
    }
}

fn tray(what: NOTIFY_ICON_MESSAGE, message: Option<&str>) {
    let mut n = NOTIFYICONDATAW { cbSize: size_of::<NOTIFYICONDATAW>() as u32, hWnd: bar(), uID: 1, uFlags: NIF_ICON | NIF_MESSAGE | NIF_TIP, uCallbackMessage: WM_TRAY, hIcon: HICON(ICON.load(Relaxed) as *mut _), ..Default::default() };
    let put = |to: &mut [u16], text: &str| {
        let units: Vec<u16> = text.encode_utf16().take(to.len() - 1).collect();
        to[..units.len()].copy_from_slice(&units);
    };
    put(&mut n.szTip, "Typt");
    if let Some(message) = message {
        n.uFlags |= NIF_INFO;
        put(&mut n.szInfoTitle, "Typt");
        put(&mut n.szInfo, message);
        n.dwInfoFlags = NIIF_USER;
    }
    unsafe { _ = Shell_NotifyIconW(what, &n) }
}

pub fn send_state() {
    let s = settings::get();
    to_page(format!(
        "{{\"type\":\"state\",\"mod\":{},\"vk\":{},\"ok\":{},\"startup\":{},\"auto\":{},\"early\":{},\"version\":\"{}\",\"snipt\":{},\"ready\":{},\"can\":20,\"keys\":{},\"clip\":{},\"clips\":{},\"find\":{},\"count\":{},\"seen\":{},\"scan\":{}}}",
        s.modifiers,
        s.key,
        HOT_OK.load(Relaxed),
        starts_with_windows(),
        s.auto_update,
        s.early,
        crate::VERSION,
        !snipt::find().is_empty(),
        update::READY.load(Relaxed),
        KEYS.load(Relaxed),
        s.clipboard,
        clip::count(),
        s.find,
        drives::LISTED.load(Relaxed),
        drives::SEEN.load(Relaxed),
        drives::SCANNING.load(Relaxed)
    ));
}

// ---------------------------------------------------------------- the bar's window

fn dpi_of(monitor: HMONITOR) -> u32 {
    let (mut x, mut y) = (96, 96);
    unsafe { _ = GetDpiForMonitor(monitor, MDT_EFFECTIVE_DPI, &mut x, &mut y) }
    if x == 0 { 96 } else { x }
}

fn zoom() -> f32 {
    DPI.load(Relaxed) as f32 / 96.
}

pub fn px(v: f64) -> i32 {
    (v * DPI.load(Relaxed) as f64 / 96.0 + 0.5) as i32
}

fn set_box(b: [i32; 5]) {
    for (to, v) in BOX.iter().zip(b) {
        to.store(v, Relaxed);
    }
}
fn the_box() -> [i32; 5] {
    [BOX[0].load(Relaxed), BOX[1].load(Relaxed), BOX[2].load(Relaxed), BOX[3].load(Relaxed), BOX[4].load(Relaxed)]
}

/// Only the bar and its hard shadow are cut out of the window; clicks beside them reach whatever is behind.
fn shape() {
    unsafe {
        if VEILED.load(Relaxed) {
            SetWindowRgn(bar(), Some(CreateRectRgn(0, 0, 0, 0)), true);
            pane(None);
            return;
        }
        let [top, height, width, shadow, _] = the_box();
        // glass: no hard shadow, and the pane of glass sits exactly behind what is cut out
        if FROST.load(Relaxed) > 0 {
            let part = if glass::on() { glass::outline(top, width, height, zoom()) } else { CreateRectRgn(0, top, width, top + height) };
            SetWindowRgn(bar(), Some(part), true);
            pane(Some((top, height, width)));
            return;
        }
        pane(None);
        let (a, b) = (CreateRectRgn(0, top, width, top + height), CreateRectRgn(shadow, top + shadow, width + shadow, top + height + shadow));
        CombineRgn(Some(a), Some(a), Some(b), RGN_OR);
        _ = DeleteObject(b.into());
        SetWindowRgn(bar(), Some(a), true);
    }
}

/// The closed bar, in the middle of a window with this much room.
pub fn rest(room: i32) {
    set_box([(room - px(58.)) / 2, px(58.), px(640.), if crate::style::look().shape == crate::kit::Shape::Kashkool { px(6.) } else { 0 }, 0]); // only Kashkool's has a hard shadow
}

/// The middle of the closed bar and of the open one is the middle of the screen. The taskbar takes room at one end only,
/// so the bar gets the same amount less at both.
pub fn place(screen: &RECT, work: &RECT) -> RECT {
    let (cx, cy) = ((screen.left + screen.right) / 2, (screen.top + screen.bottom) / 2);
    let half = (cy - work.top - px(16.)).min(work.bottom - cy - px(16.)).min(px(320.));
    let left = cx - px(640.) / 2;
    RECT { left, top: cy - half, right: left + px(647.), bottom: cy + half + px(7.) }
}

/// Puts the kit's style on: the page gets its colours, the pane of glass its tint, the tool windows their dark or light.
fn wear() {
    let look = crate::style::look();
    DARK.store(look.dark, Relaxed);
    // Clear has no pane at all: the desktop behind it stays as it is
    let pane = look.glass && look.back != 5;
    FROST.store(pane as i32, Relaxed);
    let on = pane && frost();
    if !on {
        FROST.store(0, Relaxed);
        frost(); // takes the pane away
    }
    to_page(crate::style::message());
    to_page(format!("{{\"type\":\"glass\",\"on\":{on},\"round\":{}}}", ROUND.load(Relaxed)));
    for tool in tool_windows() {
        dark_title(tool);
    }
    if shown() {
        let mut r = RECT::default();
        unsafe { _ = GetWindowRect(bar(), &mut r) }
        ground(&r);
        shape();
    }
}

/// Clear has nothing behind its lines, so over another window the words of both would stand in each other: there the page
/// lays a ground of its own. Over the desktop it stays clear.
fn ground(r: &RECT) {
    if crate::style::look().back == 5 {
        to_page(format!("{{\"type\":\"over\",\"on\":{}}}", crate::wins::covered(r)));
    }
}

/// What the bar shows for as long as the page is not there: the plain colour of the chosen style.
fn loading_colour() -> COLORREF {
    let c = crate::style::look().base;
    COLORREF((c & 0xFF) << 16 | c & 0xFF00 | c >> 16 & 0xFF)
}

/// The name TYPT as the page draws it, 828 wide and 224 high from -18 on: straight lines but for the bow of the P.
fn letters() -> [Vec<(f32, f32)>; 5] {
    let bow = |r: f32, up: bool| (0..=16).map(move |i| {
        let a = std::f32::consts::PI * if up { 16 - i } else { i } as f32 / 16.;
        (520. + r * a.sin(), 67.5 - r * a.cos())
    });
    let mut p = vec![(396., 0.)];
    p.extend(bow(67.5, false));
    p.extend([(455., 135.), (455., 188.), (396., 188.)]);
    let mut hole = vec![(455., 59.), (455., 76.)];
    hole.extend(bow(8.5, true));
    [
        vec![(0., 0.), (165., 0.), (165., 59.), (112., 59.), (112., 188.), (53., 188.), (53., 59.), (0., 59.)],
        vec![(180., 0.), (248., 0.), (279.5, 58.), (311., 0.), (379., 0.), (309., 118.), (309., 188.), (250., 188.), (250., 118.)],
        p,
        hole,
        vec![(602., 0.), (767., 0.), (767., 59.), (714., 59.), (714., 188.), (655., 188.), (655., 59.), (602., 59.)],
    ]
}

/// What the bar shows until its page is there, which takes a while the very first time: its name, and what was typed so
/// far or that it is starting. In the places where the page will have them.
fn waiting(dc: HDC) {
    let look = crate::style::look();
    let ink = |c: u32| COLORREF((c & 0xFF) << 16 | c & 0xFF00 | c >> 16 & 0xFF);
    let [top, height, width, ..] = the_box();
    let arabic = settings::arabic();
    let (tall, wide) = (px(17.), px(17. * 828. / 224.));
    let (x, y) = (if arabic { width - px(16.) - wide } else { px(16.) }, top + (height - tall) / 2);
    unsafe {
        // drawn four times as large and made smaller, so that its edges are smooth
        let large = CreateCompatibleDC(Some(dc));
        let sheet = CreateCompatibleBitmap(dc, wide * 4, tall * 4);
        let had = SelectObject(large, sheet.into());
        let ground = CreateSolidBrush(loading_colour());
        FillRect(large, &RECT { left: 0, top: 0, right: wide * 4, bottom: tall * 4 }, ground);
        let by = tall as f32 * 4. / 224.;
        SelectObject(large, GetStockObject(NULL_PEN));
        let text = look.text.over(look.base);
        for (i, shape) in letters().iter().enumerate() {
            let points: Vec<POINT> = shape.iter().map(|(x, y)| POINT { x: (x * by) as i32, y: ((y + 18.) * by) as i32 }).collect();
            let brush = CreateSolidBrush(if i == 3 { loading_colour() } else { ink(text) });
            let old = SelectObject(large, brush.into());
            _ = Polygon(large, &points);
            SelectObject(large, old);
            _ = DeleteObject(brush.into());
        }
        let green = CreateSolidBrush(ink(if look.dark { 0x58D10E } else { 0x43A80B }));
        FillRect(large, &RECT { left: (802. * by) as i32, top: 0, right: wide * 4, bottom: tall * 4 }, green);
        SetStretchBltMode(dc, HALFTONE);
        _ = StretchBlt(dc, x, y, wide, tall, Some(large), 0, 0, wide * 4, tall * 4, SRCCOPY);
        SelectObject(large, had);
        _ = DeleteObject(green.into());
        _ = DeleteObject(ground.into());
        _ = DeleteObject(sheet.into());
        _ = DeleteDC(large);

        let typed = String::from_utf16_lossy(&EARLY.lock().unwrap());
        let (words, colour) = if typed.is_empty() { (settings::say("Starting\u{2026}", "جارٍ البدء\u{2026}").to_string(), look.dim) } else { (typed, look.text) };
        let font = CreateFontW(-px(20.), 0, 0, 0, 400, 0, 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, 0, w!("Segoe UI"));
        let old = SelectObject(dc, font.into());
        SetBkMode(dc, TRANSPARENT);
        SetTextColor(dc, ink(colour.over(look.base)));
        let gap = px(16.);
        let mut at = if arabic { RECT { left: gap, top, right: x - gap, bottom: top + height } } else { RECT { left: x + wide + gap, top, right: width - gap, bottom: top + height } };
        let side = if arabic { DT_RIGHT | DT_RTLREADING } else { DT_LEFT };
        DrawTextW(dc, &mut words.encode_utf16().collect::<Vec<_>>(), &mut at, side | DT_SINGLELINE | DT_VCENTER | DT_NOPREFIX | DT_END_ELLIPSIS);
        SelectObject(dc, old);
        _ = DeleteObject(font.into());
    }
}

/// Another language was chosen in Dockt, Kept or Snipt: Typt speaks it too. The page starts anew in it.
fn hear() {
    let s = settings::get();
    let mut seen = s.language_seen;
    let Some(language) = crate::tongue::news(&mut seen) else { return };
    settings::change(|s| (s.language, s.language_seen) = (language.into(), seen));
    settings::save();
    if READY.load(Relaxed) {
        send_language();
    }
}
fn send_language() {
    to_page(format!("{{\"type\":\"lang\",\"lang\":\"{}\"}}", if settings::arabic() { "ar" } else { "en" }));
}

/// Other settings are in the file now: everything that goes by them looks again.
fn renewed(early: bool) {
    crate::style::fresh();
    hot(true);
    let s = settings::get();
    windows_keys(s.windows);
    take_keys();
    drives::switch(s.find, settings::folder());
    wear();
    if s.early != early {
        TEST_DOWN.store(false, Relaxed);
        update::tell_installer(s.early);
    }
    send_state();
}

/// Nothing behind the page: what it leaves empty shows the desktop.
fn glass() {
    if GLASS.load(Relaxed) {
        return;
    }
    let Some(more) = controller().and_then(|c| c.cast::<ICoreWebView2Controller2>().ok()) else { return };
    unsafe {
        if more.SetDefaultBackgroundColor(Color::default()).is_err() {
            return;
        }
        GLASS.store(true, Relaxed);
        let all = CreateRectRgn(0, 0, -1, -1);
        _ = DwmEnableBlurBehindWindow(bar(), &DWM_BLURBEHIND { dwFlags: DWM_BB_ENABLE | DWM_BB_BLURREGION, fEnable: true.into(), hRgnBlur: all, ..Default::default() });
        _ = DeleteObject(all.into());
        // the loading colour is still there under the page; black counts as see-through
        let dc = GetDCEx(Some(bar()), None, DCX_CACHE);
        if !dc.is_invalid() {
            let mut r = RECT::default();
            _ = GetClientRect(bar(), &mut r);
            FillRect(dc, &r, HBRUSH(GetStockObject(BLACK_BRUSH).0));
            ReleaseDC(Some(bar()), dc);
        }
    }
}

/// The desktop behind the bar, blurred, with a little of the theme's colour over it. Windows shows that colour alone
/// where transparency is switched off. True when Windows took it.
/// Puts the pane of glass behind this part of the bar's window, or takes it away.
fn pane(at: Option<(i32, i32, i32)>) {
    let back = HWND(BACK.load(Relaxed) as *mut _);
    if back.is_invalid() {
        return;
    }
    unsafe {
        match at {
            Some((top, height, width)) if shown() => {
                let mut r = RECT::default();
                _ = GetWindowRect(bar(), &mut r);
                if glass::on() && !glass::show(back, &RECT { left: r.left, top: r.top + top, right: r.left + width, bottom: r.top + top + height }) {
                    _ = ShowWindow(back, SW_HIDE);
                    return;
                }
                _ = SetWindowPos(back, Some(bar()), r.left, r.top + top, width, height, SWP_NOACTIVATE | SWP_SHOWWINDOW | SWP_NOOWNERZORDER);
            }
            _ => _ = ShowWindow(back, SW_HIDE),
        }
    }
}

unsafe extern "system" fn back_proc(window: HWND, message: u32, w: WPARAM, l: LPARAM) -> LRESULT {
    match message {
        // never the keyboard, never the mouse: what is pressed belongs to the bar in front
        WM_MOUSEACTIVATE => LRESULT(MA_NOACTIVATE as isize),
        WM_NCHITTEST => LRESULT(HTTRANSPARENT as isize),
        _ => unsafe { DefWindowProcW(window, message, w, l) },
    }
}

fn frost() -> bool {
    #[repr(C)]
    struct Accent {
        state: i32,
        flags: i32,
        colour: u32,
        animation: i32,
    }
    #[repr(C)]
    struct Attribute {
        which: i32,
        data: *const c_void,
        size: usize,
    }
    type Set = unsafe extern "system" fn(HWND, *const Attribute) -> BOOL;
    let level = FROST.load(Relaxed);
    // alpha, blue, green, red
    let colour = match (DARK.load(Relaxed), level) {
        // a page that wears the kit's styles: the pane is the style's
        _ if KIT.load(Relaxed) => crate::style::pane(&crate::style::look()),
        (true, 2) => 0x33141211,
        (true, _) => 0x80141211,
        (false, 2) => 0x40F0F4F4,
        (false, _) => 0x8CF0F4F4,
    };
    unsafe {
        let Ok(user) = GetModuleHandleW(w!("user32.dll")) else { return false };
        let Some(set) = GetProcAddress(user, s!("SetWindowCompositionAttribute")) else { return false };
        let set = std::mem::transmute::<unsafe extern "system" fn() -> isize, Set>(set);
        let back = HWND(BACK.load(Relaxed) as *mut _);
        if back.is_invalid() {
            return false;
        }
        let try_state = |state: i32| {
            let accent = Accent { state, flags: 2, colour, animation: 0 };
            set(back, &Attribute { which: 19, data: &accent as *const _ as *const c_void, size: size_of::<Accent>() }).as_bool()
        };
        // liquid glass is drawn here and not by Windows
        let own = level > 0 && KIT.load(Relaxed) && glass::on();
        glass::own(back, own);
        if own {
            try_state(0);
            return true;
        }
        if level == 0 {
            try_state(0);
            pane(None);
            return false;
        }
        // acrylic, or the plain blur of Windows before 2018
        try_state(4) || try_state(3)
    }
}

fn fit() {
    if let Some(c) = controller() {
        let mut r = RECT::default();
        unsafe {
            _ = GetClientRect(bar(), &mut r);
            // Until its page is there the engine covers the bar with an empty sheet. It waits below the edge, in its full size.
            if !LOADED.load(Relaxed) {
                (r.top, r.bottom) = (r.bottom, r.bottom * 2);
            }
            _ = c.SetBounds(r);
        }
    }
}

/// Windows does not always let the bar take the keyboard, and then it never says that the bar lost it. So while the bar is
/// open, every mouse press on the screen is looked at too.
fn watch_mouse(on: bool) {
    let device = RAWINPUTDEVICE { usUsagePage: 1, usUsage: 2, dwFlags: if on { RIDEV_INPUTSINK } else { RIDEV_REMOVE }, hwndTarget: if on { bar() } else { HWND::default() } };
    unsafe { _ = RegisterRawInputDevices(&[device], size_of::<RAWINPUTDEVICE>() as u32) }
}

fn pressed(l: LPARAM) -> bool {
    let mut input = RAWINPUT::default();
    let mut size = size_of::<RAWINPUT>() as u32;
    unsafe {
        if GetRawInputData(HRAWINPUT(l.0 as *mut _), RID_INPUT, Some(&mut input as *mut _ as *mut c_void), &mut size, size_of::<RAWINPUTHEADER>() as u32) == u32::MAX || input.header.dwType != RIM_TYPEMOUSE.0 {
            return false;
        }
        input.data.mouse.Anonymous.Anonymous.usButtonFlags as u32 & (RI_MOUSE_LEFT_BUTTON_DOWN | RI_MOUSE_RIGHT_BUTTON_DOWN | RI_MOUSE_MIDDLE_BUTTON_DOWN) != 0
    }
}

/// The pointer is not on the bar as it is cut out right now.
fn outside() -> bool {
    unsafe {
        let (mut p, mut r) = (POINT::default(), RECT::default());
        if GetCursorPos(&mut p).is_err() || GetWindowRect(bar(), &mut r).is_err() {
            return false;
        }
        let region = CreateRectRgn(0, 0, 0, 0);
        let inside = GetWindowRgn(bar(), region) != RGN_ERROR && PtInRegion(region, p.x - r.left, p.y - r.top).as_bool();
        _ = DeleteObject(region.into());
        !inside
    }
}

/// Windows gives the keyboard to the program that had the last key press, so press nothing and ask again.
fn to_front() -> bool {
    unsafe {
        if SetForegroundWindow(bar()).as_bool() && GetForegroundWindow() == bar() {
            return true;
        }
        SendInput(&[INPUT { r#type: INPUT_MOUSE, ..Default::default() }], size_of::<INPUT>() as i32);
        _ = SetForegroundWindow(bar());
        GetForegroundWindow() == bar()
    }
}

pub fn hide_bar() {
    if !SHOWN.swap(false, Relaxed) {
        return;
    }
    EARLY.lock().unwrap().clear();
    VEILED.store(false, Relaxed);
    IN_FRONT.store(false, Relaxed);
    watch_mouse(false);
    no_timer(T_FRONT);
    no_timer(T_UNVEIL);
    answered();
    // the bar was left in the middle of recording a new shortcut: the old one works again
    if !HOT_WANTED.load(Relaxed) {
        hot(true);
    }
    unsafe { _ = ShowWindow(bar(), SW_HIDE) }
    pane(None);
    to_page("{\"type\":\"hid\"}".into());
    HIDDEN_AT.store(ticks(), Relaxed);
    timer(T_SUSPEND, 1500);
}

/// Where the bar belongs on the screen with the pointer, and how large that screen draws.
fn stand() -> (RECT, u32) {
    static LAST: (AtomicI32, AtomicU32) = (AtomicI32::new(0), AtomicU32::new(0));
    unsafe {
        let mut p = POINT::default();
        _ = GetCursorPos(&mut p);
        let monitor = MonitorFromPoint(p, MONITOR_DEFAULTTONEAREST);
        let mut about = MONITORINFO { cbSize: size_of::<MONITORINFO>() as u32, ..Default::default() };
        _ = GetMonitorInfoW(monitor, &mut about);
        let dpi = dpi_of(monitor);
        DPI.store(dpi, Relaxed);
        let r = place(&about.rcMonitor, &about.rcWork);
        let height = r.bottom - r.top;
        let room = height - px(7.);
        if height != LAST.0.swap(height, Relaxed) || dpi != LAST.1.swap(dpi, Relaxed) {
            LAST.1.store(dpi, Relaxed);
            rest(room);
        }
        (r, dpi)
    }
}

/// From here on Escape is the page's again. Before that it is taken by the program itself, see `show_bar`.
fn answered() {
    if !ANSWERED.swap(true, Relaxed) {
        unsafe { _ = UnregisterHotKey(Some(bar()), 3) }
    }
}

pub fn show_bar(view: &str) {
    // the style the programs share may be another one by now, or Windows went dark or light
    if KIT.load(Relaxed) && (crate::style::follow() || crate::style::look().dark != DARK.load(Relaxed)) {
        wear();
    }
    hear();
    unsafe {
        let front = GetForegroundWindow();
        if !front.is_invalid() && front != bar() {
            FRONT.store(front.0 as isize, Relaxed);
        }
        no_timer(T_SUSPEND);
        let (r, dpi) = stand();
        let height = r.bottom - r.top;
        let room = height - px(7.);
        ground(&r);
        // for liquid glass: what is on the screen where the bar comes, unless the bar itself has only just gone from there
        if !shown() && ticks().wrapping_sub(HIDDEN_AT.load(Relaxed)) > 60 {
            glass::look(&RECT { left: r.left, top: r.top, right: r.right, bottom: r.top + height }, dpi as f32 / 96.);
        }
        if GLASS.load(Relaxed) && LOADED.load(Relaxed) && !shown() {
            VEILED.store(true, Relaxed);
            timer(T_UNVEIL, 150);
        }
        _ = SetWindowPos(bar(), Some(HWND_TOPMOST), r.left, r.top, r.right - r.left, height, SWP_NOACTIVATE);
        shape();
        fit();
        if let Some(c) = controller() {
            _ = c.SetIsVisible(true.into()); // showing it also wakes a sleeping page
        }
        if !LOADED.load(Relaxed) && !coming() {
            navigate();
        }
        SHOWN.store(true, Relaxed);
        // a page that has not answered yet cannot close the bar: until then Escape comes to the program
        if ANSWERED.swap(false, Relaxed) {
            _ = RegisterHotKey(Some(bar()), 3, MOD_NOREPEAT, VK_ESCAPE.0 as u32);
        }
        _ = ShowWindow(bar(), SW_SHOW);
        shape(); // once more now that it shows: the pane of glass only comes with a bar that is there
        watch_mouse(true);
        IN_FRONT.store(to_front(), Relaxed);
        timer(T_FRONT, 300);
        // only while there is no page: the keys are not taken back from one that has just been given them
        if !LOADED.load(Relaxed) {
            _ = SetFocus(Some(bar()));
        }
        focus_page();
        to_page(format!("{{\"type\":\"show\",\"view\":\"{view}\",\"max\":{}}}", (room as f64 * 96.0 / dpi as f64) as i32));
        if APPS_AT.load(Relaxed) == 0 || ticks() - APPS_AT.load(Relaxed) > 300_000 || apps::outdated() {
            APPS_AT.store(ticks(), Relaxed);
            APP_WORK.add(apps::list, false);
        }
        send_state();
    }
}

/// Puts the bar away, brings back the window it opened over and presses Ctrl+V there, after a moment for that window to be ready.
fn paste_soon() {
    hide_bar();
    unsafe {
        let front = HWND(FRONT.load(Relaxed) as *mut _);
        if !front.is_invalid() && IsWindow(Some(front)).as_bool() && GetForegroundWindow() != front {
            _ = SetForegroundWindow(front);
        }
    }
    timer(T_PASTE, 90);
}

// ---------------------------------------------------------------- a tool in its own window

#[derive(Default)]
struct Tool {
    controller: Option<ICoreWebView2Controller>,
    web: Option<ICoreWebView2>,
}

unsafe fn tool_of(window: HWND) -> Option<&'static mut Tool> {
    unsafe { (GetWindowLongPtrW(window, GWLP_USERDATA) as *mut Tool).as_mut() }
}

unsafe extern "system" fn tool_proc(window: HWND, message: u32, w: WPARAM, l: LPARAM) -> LRESULT {
    unsafe {
        let controller = tool_of(window).and_then(|t| t.controller.clone());
        match message {
            WM_SIZE => {
                if let Some(c) = controller {
                    let mut r = RECT::default();
                    _ = GetClientRect(window, &mut r);
                    _ = c.SetBounds(r);
                    _ = c.SetIsVisible((w.0 as u32 != SIZE_MINIMIZED).into());
                }
                return LRESULT(0);
            }
            WM_SETFOCUS => {
                if let Some(c) = controller {
                    _ = c.MoveFocus(0);
                }
                return LRESULT(0);
            }
            WM_MOVE => {
                if let Some(c) = controller {
                    _ = c.NotifyParentWindowPositionChanged();
                }
            }
            WM_DPICHANGED => {
                let r = &*(l.0 as *const RECT);
                _ = SetWindowPos(window, None, r.left, r.top, r.right - r.left, r.bottom - r.top, SWP_NOZORDER | SWP_NOACTIVATE);
                return LRESULT(0);
            }
            WM_DESTROY => {
                let tool = SetWindowLongPtrW(window, GWLP_USERDATA, 0) as *mut Tool;
                if !tool.is_null() {
                    let tool = Box::from_raw(tool);
                    if let Some(c) = &tool.controller {
                        _ = c.Close();
                    }
                }
                return LRESULT(0);
            }
            _ => {}
        }
        DefWindowProcW(window, message, w, l)
    }
}

fn dark_title(window: HWND) {
    let dark = BOOL::from(DARK.load(Relaxed));
    unsafe { _ = DwmSetWindowAttribute(window, DWMWA_USE_IMMERSIVE_DARK_MODE, &dark as *const _ as *const c_void, 4) }
}

fn tool_windows() -> Vec<HWND> {
    let (mut all, mut last) = (Vec::new(), None);
    while let Ok(next) = unsafe { FindWindowExW(None, last, TOOL_CLASS, PCWSTR::null()) } {
        all.push(next);
        last = Some(next);
    }
    all
}

fn open_tool(path: &str, name: &str) {
    let Some(environment) = ENVIRONMENT.with(|e| e.borrow().clone()) else { return };
    if !path.starts_with('/') || path.starts_with("//") {
        return;
    }
    unsafe {
        let mut p = POINT::default();
        _ = GetCursorPos(&mut p);
        let monitor = MonitorFromPoint(p, MONITOR_DEFAULTTONEAREST);
        let mut about = MONITORINFO { cbSize: size_of::<MONITORINFO>() as u32, ..Default::default() };
        _ = GetMonitorInfoW(monitor, &mut about);
        let (dpi, r) = (dpi_of(monitor) as i32, about.rcWork);
        let (width, height) = ((r.right - r.left - 40).min(1180 * dpi / 96), (r.bottom - r.top - 40).min(800 * dpi / 96));
        let instance = GetModuleHandleW(None).unwrap_or_default();
        let Ok(window) = CreateWindowExW(WINDOW_EX_STYLE(0), TOOL_CLASS, &h(&format!("{name} · Typt")), WS_OVERLAPPEDWINDOW, r.left + (r.right - r.left - width) / 2, r.top + (r.bottom - r.top - height) / 2, width, height, None, None, Some(instance.into()), None) else { return };
        dark_title(window);
        SetWindowLongPtrW(window, GWLP_USERDATA, Box::into_raw(Box::new(Tool::default())) as isize);
        _ = ShowWindow(window, SW_SHOW);
        _ = SetForegroundWindow(window);
        let address = format!("{}{path}", origin());
        let handle = window.0 as isize;
        let made = ControllerMade::new(move |hr, c| {
            let window = HWND(handle as *mut _);
            let tool = if IsWindow(Some(window)).as_bool() { tool_of(window) } else { None };
            let Some(c) = lent::<ICoreWebView2Controller>(c).filter(|_| hr.is_ok()) else {
                if tool.is_some() {
                    _ = DestroyWindow(window);
                }
                return;
            };
            let Some(tool) = tool else {
                _ = c.Close();
                return;
            };
            let mut raw = std::ptr::null_mut::<c_void>();
            _ = c.CoreWebView2(&mut raw as *mut _ as *mut c_void);
            if raw.is_null() {
                return;
            }
            let web = ICoreWebView2::from_raw(raw);
            tame(&web, false);
            let mut r = RECT::default();
            _ = GetClientRect(window, &mut r);
            _ = c.SetBounds(r);
            _ = c.SetIsVisible(true.into());
            _ = web.AddScriptToExecuteOnDocumentCreated(w!("window.KKWIN=1"), std::ptr::null_mut());
            let address = h(&address);
            _ = web.Navigate(PCWSTR(address.as_ptr()));
            _ = c.MoveFocus(0);
            tool.controller = Some(c);
            tool.web = Some(web);
        });
        _ = environment.CreateCoreWebView2Controller(window, made.as_raw());
    }
}

// ---------------------------------------------------------------- starting again as the new version

/// `quiet`: the new copy waits for its shortcut instead of opening the bar.
fn restart(quiet: bool) {
    if !update::READY.load(Relaxed) {
        return;
    }
    let me = own_path().strip_suffix(".old").unwrap_or(own_path());
    tray(NIM_DELETE, None);
    if open(me, if quiet { "restarted hidden" } else { "restarted" }, SW_SHOWNORMAL) {
        let_go();
        std::process::exit(0);
    }
    tray(NIM_ADD, None); // the new copy did not start: carry on as this one
}

/// The bar has been closed for a while, and no tool window holds someone's work.
fn idle() -> bool {
    !shown() && ticks() - HIDDEN_AT.load(Relaxed) > 20000 && tool_windows().is_empty() && !BUSY.load(Relaxed) && !clip::DIRTY.load(Relaxed)
}

// ---------------------------------------------------------------- what the page may ask for

pub fn message(text: &str) {
    let parts = split(text);
    let arg = |i: usize| parts.get(i).cloned().unwrap_or_default();
    let int = |i: usize| number(&arg(i));
    let app = |id: &str| known().apps.contains(id);
    let switch = |i: usize| arg(i) == "1";
    answered();
    match parts[0].as_str() {
        "ready" => {
            READY.store(true, Relaxed);
            LOADED.store(true, Relaxed);
            _ = READY_AT.compare_exchange(0, ticks().max(1), Relaxed, Relaxed);
            fit();
            // a page that knows of the shared language says which one it is in, and which one was chosen in it before
            if parts.len() > 1 {
                if settings::get().language == "?" {
                    settings::change(|s| s.language = if ["en", "ar"].contains(&arg(2).as_str()) { arg(2) } else { String::new() });
                    settings::save();
                }
                hear();
                if (arg(1) == "ar") != settings::arabic() {
                    send_language();
                }
            }
            send_state();
            if shown() {
                focus_page();
                to_page("{\"type\":\"show\",\"view\":\"\",\"max\":0}".into());
                send_typed();
            }
            APPS_AT.store(ticks(), Relaxed);
            APP_WORK.add(apps::list, false);
            BUSY.store(false, Relaxed);
            FILE_WORK.add(files::send_kept, false);
        }
        // top, height, width, shadow and how round the corners are, in real pixels
        "box" => {
            let v = [int(1) as i32, int(2) as i32, int(3) as i32, int(4) as i32, int(5) as i32];
            if v[0] < 0 || v[1] < 4 || v[1] > 8000 || v[2] < 40 || v[2] > 8000 || v[3] < 0 || v[3] > 100 || v[4] < 0 || v[4] > 100 {
                return;
            }
            glass();
            let same = !VEILED.load(Relaxed) && the_box() == v;
            set_box(v);
            VEILED.store(false, Relaxed);
            no_timer(T_UNVEIL);
            if shown() && !same {
                shape();
            }
        }
        // a page from before the bar was centered
        "size" => {
            let height = int(1);
            if height > 40 && height < 2000 {
                set_box([0, px(height as f64), px(640.), px(6.), 0]);
                if shown() {
                    shape();
                }
            }
        }
        "hide" => hide_bar(),
        "ask" => {
            let steps = asked(&arg(2));
            to_page(format!("{{\"type\":\"asked\",\"seq\":{},\"steps\":{}}}", int(1), if steps.is_empty() { "null" } else { &steps }));
        }
        "app" => {
            if app(&arg(1)) {
                hide_bar();
                unsafe { _ = AllowSetForegroundWindow(ASFW_ANY) }
                open(&format!("shell:AppsFolder\\{}", arg(1)), "", SW_SHOWNORMAL);
            }
        }
        // the open windows, to switch to one or close it
        "wins" => crate::wins::send(int(1)),
        "win" => {
            hide_bar();
            unsafe { _ = AllowSetForegroundWindow(ASFW_ANY) }
            crate::wins::switch(int(1) as isize);
        }
        "winclose" => {
            crate::wins::close(int(1) as isize);
            timer(T_WINS, 350);
        }
        "icon" => {
            let id = arg(1);
            let is_app = app(&id);
            if is_app || files::allowed(&id) {
                APP_WORK.add(move || apps::send_icon(&id, is_app), false);
            }
        }
        "files" => {
            let (seq, q, most, whole) = (arg(1), arg(2), int(3), switch(4));
            let mine = number(&seq) as i32;
            files::NEWEST.store(mine, Relaxed);
            FILE_WORK.add(
                move || {
                    if files::NEWEST.load(Relaxed) == mine {
                        files::find(&seq, &q, if most > 0 { most as usize } else { 8 }, whole);
                    }
                },
                false,
            );
        }
        "file" => {
            if files::allowed(&arg(1)) {
                files::opened(&arg(1));
                hide_bar();
                unsafe { _ = AllowSetForegroundWindow(ASFW_ANY) }
                open(&arg(1), "", SW_SHOWNORMAL);
            }
        }
        "reveal" => {
            if files::allowed(&arg(1)) {
                hide_bar();
                unsafe {
                    let item = ILCreateFromPathW(&h(&arg(1)));
                    if !item.is_null() {
                        _ = SHOpenFolderAndSelectItems(item, None, 0);
                        ILFree(Some(item));
                    }
                }
            }
        }
        "snipt" => {
            if snipt::ORDERS.contains(&arg(1).as_str()) {
                if snipt::find().is_empty() {
                    send_state();
                    return to_page("{\"type\":\"nosnipt\"}".into());
                }
                hide_bar();
                SNIPT_ORDER.set(arg(1));
                timer(T_SNIPT, 90); // a moment for the bar to leave the screen
            }
        }
        "open" => {
            hide_bar();
            open_tool(&arg(1), &arg(2));
        }
        "web" => {
            hide_bar();
            // a new e-mail too, but only from the bar: no page in a tool's window may start one
            if arg(1).starts_with("mailto:") { _ = open(&arg(1), "", SW_SHOWNORMAL) } else { open_outside(&arg(1)) }
        }
        // the glass look: 0 none, 1 frosted, 2 clear. The answer says whether Windows can do it.
        // the styles of the kit. Alone: the page asks what to wear. With a name: that style was chosen here.
        "lang" => {
            let mut seen = settings::get().language_seen;
            let language = if arg(1) == "ar" { "ar" } else { "en" };
            crate::tongue::chose(language, "Typt", &mut seen);
            settings::change(|s| (s.language, s.language_seen) = (language.into(), seen));
            settings::save();
        }
        // the settings in a file of their own, back from there, or as they were in the beginning
        "backup" => {
            let early = settings::get().early;
            let said = match arg(1).as_str() {
                "save" if crate::backup::save(&arg(2)) => "saved",
                "bring" => match crate::backup::newest() {
                    None => "none",
                    Some(from) => match crate::backup::bring(&from) {
                        None => "failed",
                        Some(kept) => {
                            renewed(early);
                            FILE_WORK.add(files::send_kept, false);
                            to_page(format!("{{\"type\":\"prefs\",\"set\":{}}}", json(&kept.page)));
                            "back"
                        }
                    },
                },
                "reset" if crate::backup::reset(&arg(2)) => {
                    renewed(early);
                    to_page("{\"type\":\"prefs\",\"set\":\"{}\"}".into());
                    "reset"
                }
                _ => "failed",
            };
            to_page(format!("{{\"type\":\"backup\",\"said\":\"{said}\"}}"));
        }
        "undo" => {
            crate::style::undo();
            wear();
        }
        "made" => {
            crate::style::choose_made(&arg(1));
            wear();
        }
        "style" | "tone" | "colour" | "shade" | "universal" => {
            KIT.store(true, Relaxed);
            match (parts[0].as_str(), arg(1).as_str()) {
                ("style", "") => _ = crate::style::follow(),
                ("style", name) => crate::style::choose(Some(name), None, None, true),
                ("tone", _) => {} // a page from before the wheel
                ("colour", which) => {
                    let which = which.trim_start_matches('#');
                    let colour = u32::from_str_radix(which, 16).ok().filter(|c| which.len() == 6 && *c <= 0xFFFFFF);
                    crate::style::choose(None, Some(colour), None, int(2) != 0)
                }
                ("shade", how) => crate::style::choose(None, None, Some(match how { "dark" => Some(true), "light" => Some(false), _ => None }), true),
                _ => crate::style::universal(),
            }
            wear();
        }
        "glass" if KIT.load(Relaxed) => {}
        "theme" if KIT.load(Relaxed) => {}
        "glass" => {
            FROST.store((int(1) as i32).clamp(0, 2), Relaxed);
            // "Transparency effects" switched off in Windows' settings counts for Typt too
            let asked = reg_number("Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize", "EnableTransparency") != Some(0);
            let on = asked && frost();
            if !on {
                FROST.store(0, Relaxed);
            }
            to_page(format!("{{\"type\":\"glass\",\"on\":{on},\"round\":{}}}", ROUND.load(Relaxed)));
            if shown() {
                shape();
            }
        }
        "theme" => {
            DARK.store(arg(1) == "dark", Relaxed);
            frost();
            for tool in tool_windows() {
                dark_title(tool);
            }
        }
        "hotkeyoff" => _ = hot(false),
        "hotkeyon" => {
            hot(true);
            send_state();
        }
        "hotkey" => {
            let (modifiers, key) = (int(1) as u32 & 15, int(2));
            let old = settings::get();
            if key > 0 && key < 255 && (modifiers != 0 || (VK_F1.0 as i64..=VK_F24.0 as i64).contains(&key)) {
                settings::change(|s| (s.modifiers, s.key) = (modifiers, key as u32));
                if hot(true) {
                    settings::save();
                } else {
                    settings::change(|s| (s.modifiers, s.key) = (old.modifiers, old.key));
                    hot(true);
                    to_page("{\"type\":\"taken\"}".into());
                }
            }
            send_state();
        }
        "startup" => {
            start_with_windows(switch(1), own_path());
            send_state();
        }
        "keys" => {
            windows_keys(switch(1));
            take_keys();
            send_state();
        }
        "auto" => {
            settings::change(|s| s.auto_update = switch(1));
            settings::save();
            send_state();
        }
        "early" => {
            settings::change(|s| s.early = switch(1));
            TEST_DOWN.store(false, Relaxed);
            settings::save();
            navigate();
            update::tell_installer(switch(1));
            if switch(1) && !update::READY.load(Relaxed) {
                NET_WORK.add(|| update::check(false), true);
            }
        }
        "check" => NET_WORK.add(|| update::check(true), true),
        "restart" => {
            clip::save();
            restart(false);
        }
        "keep" => {
            let (name, value) = (arg(1), arg(2));
            if (name == "learn" || name == "texts") && value.encode_utf16().count() < 2 << 20 {
                CLIP_WORK.add(move || _ = write_all(&files::keep_file(&name), value.as_bytes()), false);
            }
        }
        "forget" => files::forget_opened(),
        "find" => {
            settings::change(|s| s.find = switch(1));
            settings::save();
            drives::switch(switch(1), settings::folder());
            send_state();
        }
        "clip" => {
            settings::change(|s| s.clipboard = switch(1));
            settings::save();
            send_state();
        }
        "clips" => clip::send(&arg(1), &arg(2), int(3).clamp(1, 300) as usize),
        "clipuse" => {
            let ok = clip::use_again(int(1) as u64);
            if switch(2) && shown() {
                if ok { paste_soon() } else { hide_bar() }
            }
        }
        "cliptext" => {
            if let Some(c) = clip::by_id(int(1) as u64) {
                to_page(format!("{{\"type\":\"cliptext\",\"text\":{}}}", json(&c.text)));
            }
        }
        "clipdel" => {
            if int(1) > 0 {
                clip::forget(int(1) as u64);
            }
        }
        "clipclear" => clip::forget(0),
        "thumb" => {
            let id = int(1) as u64;
            CLIP_WORK.add(move || clip::send_thumb(id), false);
        }
        "paste" => {
            if shown() && clip::put_text(&unescape(&arg(1))) {
                paste_soon();
            }
        }
        "copyfile" => {
            if files::allowed(&arg(1)) {
                clip::put_files(&[arg(1)]);
            }
        }
        "busy" => BUSY.store(switch(1), Relaxed),
        "pics" => {
            let after = int(1) as u32;
            FILE_WORK.add(move || pictures::send_batch(after), false);
        }
        // a picture the page remembers: is it still there?
        "seen" => {
            let path = arg(1);
            let ok = pictures::is_photo(&path) && is_file(&long(&path));
            if ok {
                known().files.insert(path.clone());
            }
            to_page(format!("{{\"type\":\"seen\",\"path\":{},\"ok\":{ok}}}", json(&path)));
        }
        "small" => {
            let path = arg(1);
            if known().pictures.contains(&path) {
                SEE_WORK.add(
                    move || {
                        unsafe { _ = SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_LOWEST) }
                        pictures::send_small(&path);
                    },
                    false,
                );
            }
        }
        "data" => {
            let path = arg(1);
            if files::allowed(&path) && pictures::is_picture(&path) {
                CLIP_WORK.add(move || pictures::send_whole(&path), false);
            }
        }
        "make" => {
            let (path, tail, extension, data) = (arg(1), arg(2), arg(3), arg(4));
            let ok = files::allowed(&path) && pictures::is_picture(&path) && tail.len() < 12 && ["png", "jpg", "webp"].contains(&extension.as_str()) && tail.chars().all(|c| c == '-' || c.is_ascii_alphanumeric());
            if ok {
                CLIP_WORK.add(move || pictures::save_beside(&path, &tail, &extension, &data), false);
            }
        }
        "quit" => unsafe { _ = DestroyWindow(bar()) },
        "sys" => {
            hide_bar();
            match arg(1).as_str() {
                "lock" => unsafe { _ = windows::Win32::System::Shutdown::LockWorkStation() },
                "sleep" => unsafe { _ = windows::Win32::System::Power::SetSuspendState(0, 0, 0) },
                "restart" => _ = open("shutdown.exe", "/r /t 0", SW_HIDE),
                "shutdown" => _ = open("shutdown.exe", "/s /t 0", SW_HIDE),
                "signout" => _ = open("shutdown.exe", "/l", SW_HIDE),
                place => {
                    if let Some(address) = place_of(place) {
                        unsafe { _ = AllowSetForegroundWindow(ASFW_ANY) }
                        open(address, "", SW_SHOWNORMAL);
                    }
                }
            }
        }
        _ => {}
    }
}

/// Places in Windows that are no file and no app, as the page names them. Nothing else can be opened this way.
pub fn place_of(name: &str) -> Option<&'static str> {
    Some(match name {
        "bin" => "shell:RecycleBinFolder",
        "wifi" => "ms-settings:network-wifi",
        "bluetooth" => "ms-settings:bluetooth",
        "display" => "ms-settings:display",
        "sound" => "ms-settings:sound",
        "apps" => "ms-settings:appsfeatures",
        "updates" => "ms-settings:windowsupdate",
        "wallpaper" => "ms-settings:personalization-background",
        "keyboard" => "ms-settings:regionlanguage",
        "mouse" => "ms-settings:mousetouchpad",
        "printers" => "ms-settings:printers",
        "power" => "ms-settings:powersleep",
        "storage" => "ms-settings:storagesense",
        "date" => "ms-settings:dateandtime",
        "downloads" => "shell:Downloads",
        "documents" => "shell:Personal",
        "pictures" => "shell:My Pictures",
        "music" => "shell:My Music",
        "videos" => "shell:My Video",
        "desktop" => "shell:Desktop",
        "pc" => "shell:MyComputerFolder",
        "colours" => "ms-settings:personalization-colors",
        "nightlight" => "ms-settings:nightlight",
        "startup" => "ms-settings:startupapps",
        "defaults" => "ms-settings:defaultapps",
        "vpn" => "ms-settings:network-vpn",
        "airplane" => "ms-settings:network-airplanemode",
        "notifications" => "ms-settings:notifications",
        "settings" => "ms-settings:",
        _ => return None,
    })
}

// ---------------------------------------------------------------- the page in the bar

fn no_engine(error: HRESULT) {
    unsafe {
        let said = settings::say(
            "Typt needs the Microsoft WebView2 engine, which this PC does not have or could not start.\n\nOpen Microsoft's download page?",
            "يحتاج Typt إلى محرك Microsoft WebView2، وهو غير موجود على هذا الكمبيوتر أو تعذّر تشغيله.\n\nهل تريد فتح صفحة التنزيل من Microsoft؟",
        );
        let text = format!("{said}\n\n({:#X})", error.0 as u32);
        if MessageBoxW(None, &h(&text), w!("Typt"), MB_YESNO | MB_ICONINFORMATION) == IDYES {
            open_outside("https://developer.microsoft.com/microsoft-edge/webview2/");
        }
        _ = DestroyWindow(bar());
    }
}

fn make_bar_view(environment: &ICoreWebView2Environment) {
    let made = ControllerMade::new(|hr, c| unsafe {
        let Some(c) = lent::<ICoreWebView2Controller>(c).filter(|_| hr.is_ok()) else { return no_engine(hr) };
        let mut raw = std::ptr::null_mut::<c_void>();
        _ = c.CoreWebView2(&mut raw as *mut _ as *mut c_void);
        if raw.is_null() {
            return no_engine(E_FAIL);
        }
        let web = ICoreWebView2::from_raw(raw);
        CONTROLLER.set(Some(c.clone()));
        WEB.set(Some(web.clone()));
        tame(&web, true);
        fit();
        // The browser part keeps work of its own back until a page of it is seen for the first time, and then takes no keys
        // for seconds. So the page counts as seen from the start, behind a window that is not there, see `suspend`.
        _ = c.SetIsVisible(true.into());
        timer(T_SUSPEND, 3000);
        let mut token = 0;
        let handler = OnMessage::new(|_, a| {
            let Some(sent) = lent::<ICoreWebView2WebMessageReceivedEventArgs>(a) else { return };
            if !ours(&got(|p| sent.Source(p))) {
                return;
            }
            let mut text = PWSTR::null();
            if sent.TryGetWebMessageAsString(&mut text).is_ok() {
                message(&owned(text));
            }
        });
        _ = web.add_WebMessageReceived(handler.as_raw(), &mut token);
        // the bar's page never leaves Kashkool
        let handler = OnStarting::new(|_, a| {
            if let Some(going) = lent::<ICoreWebView2NavigationStartingEventArgs>(a)
                && !ours(&got(|p| going.Uri(p)))
            {
                _ = going.SetCancel(true.into());
            }
        });
        _ = web.add_NavigationStarting(handler.as_raw(), &mut token);
        let handler = OnCompleted::new(|_, a| {
            let Some(done) = lent::<ICoreWebView2NavigationCompletedEventArgs>(a) else { return };
            let (mut ok, mut why) = (BOOL(0), 0);
            _ = done.IsSuccess(&mut ok);
            _ = done.WebErrorStatus(&mut why);
            // called off, because it was asked for once more: that one is still coming
            if !ok.as_bool() && why == 14 {
                return;
            }
            ASKED_AT.store(0, Relaxed);
            if ok.as_bool() {
                return;
            }
            LOADED.store(false, Relaxed);
            fit();
            // no test page: use the real one
            if settings::get().early && !TEST_DOWN.swap(true, Relaxed) {
                return navigate();
            }
            // right after a sign-in the network may still be on its way: no server, no connection, no name found
            let soon = matches!(why, 6 | 11 | 12 | 13) && ticks().wrapping_sub(BEGUN.load(Relaxed)) < 60000;
            timer(T_RETRY, if soon { 1500 } else { 15000 });
            if shown() {
                hide_bar();
                tray(NIM_MODIFY, Some(settings::say("No connection. Typt needs the internet the first time it opens.", "لا يوجد اتصال. يحتاج Typt إلى الإنترنت عند فتحه أول مرة.")));
            }
        });
        _ = web.add_NavigationCompleted(handler.as_raw(), &mut token);
        let handler = OnFailed::new(|_, _| {
            LOADED.store(false, Relaxed);
            fit();
            ASKED_AT.store(0, Relaxed);
            timer(T_RETRY, 1000);
        });
        _ = web.add_ProcessFailed(handler.as_raw(), &mut token);
        navigate(); // the page asks for the keys itself once it is there
    });
    unsafe { _ = environment.CreateCoreWebView2Controller(bar(), made.as_raw()) }
}

fn start_engine() {
    start(|made| match made {
        Ok(environment) => {
            ENVIRONMENT.set(Some(environment.clone()));
            make_bar_view(&environment);
        }
        Err(e) => no_engine(e),
    });
}

/// The page goes to sleep a while after the bar closed, so it costs nothing while nobody uses it.
fn suspend() {
    let Some(c) = controller() else { return };
    // the first ten seconds of the page are for getting everything ready
    let ready = READY_AT.load(Relaxed);
    if ready == 0 || ticks().wrapping_sub(ready) < 10000 {
        return timer(T_SUSPEND, 2000);
    }
    unsafe {
        _ = c.SetIsVisible(false.into());
        if ticks() - HIDDEN_AT.load(Relaxed) < 60000 {
            return timer(T_SUSPEND, 60000); // still fresh: it may be needed again in a moment
        }
        if let Some(web) = web().and_then(|w| w.cast::<ICoreWebView2_3>().ok()) {
            _ = web.TrySuspend(Suspended::new(|_, _| {}).as_raw());
        }
    }
}

unsafe extern "system" fn bar_proc(window: HWND, message: u32, w: WPARAM, l: LPARAM) -> LRESULT {
    unsafe {
        if message == TASKBAR_CREATED.load(Relaxed) && message != 0 {
            tray(NIM_ADD, None);
            take_keys(); // Windows' own bar started again: it may have let go of its keys
            return LRESULT(0);
        }
        match message {
            WM_HOTKEY if w.0 == 3 => hide_bar(),
            WM_HOTKEY => {
                if shown() && GetForegroundWindow() == window { hide_bar() } else { show_bar(if w.0 == 2 { "clip" } else { "" }) }
            }
            // After the screen was locked, the PC slept or another person was signed in, the keys are taken anew, so
            // that the first press works. 0x02B1 is the session message: 1 and 3 connected, 5 signed in, 8 unlocked.
            // 0x0218 is the power message: 7 and 18 woke up.
            0x02B1 | 0x0218 => {
                if (message == 0x02B1 && matches!(w.0, 1 | 3 | 5 | 8)) || (message == 0x0218 && matches!(w.0, 7 | 18)) {
                    if HOT_WANTED.load(Relaxed) {
                        hot(true); // not while a new shortcut is being recorded
                    }
                    take_keys();
                    if message == 0x02B1 && shown() {
                        hide_bar(); // what was open before the lock is not what the person came back for
                    }
                }
                if message == 0x0218 {
                    return LRESULT(1);
                }
            }
            WM_KEYS => {
                windows_keys(w.0 != 0);
                take_keys();
                if shown() {
                    send_state();
                }
            }
            WM_CLIPBOARDUPDATE => on_copy(),
            WM_LISTED => {
                if shown() {
                    send_state();
                }
            }
            WM_CLIPPED => timer(T_CLIPSAVE, 3000),
            WM_ENDSESSION => {
                if w.0 != 0 {
                    clip::save();
                }
            }
            WM_UPDATED => timer(T_RESTART, 5000),
            WM_INPUT => {
                if shown() && pressed(l) && outside() {
                    hide_bar();
                }
                return DefWindowProcW(window, message, w, l); // the default handler has to clean up after it
            }
            WM_OPEN => show_bar(if w.0 != 0 { "settings" } else { "" }),
            WM_ACTIVATE => {
                if w.0 as u32 & 0xFFFF == WA_INACTIVE && shown() {
                    hide_bar();
                }
            }
            WM_SETFOCUS => focus_page(),
            WM_HAND => hand_over(),
            WM_KEYDOWN if w.0 == VK_ESCAPE.0 as usize => hide_bar(), // only while the page is not there yet
            WM_CHAR if shown() => typed(w.0 as u16),
            WM_PAGE => {
                let json = Box::from_raw(l.0 as *mut HSTRING);
                if READY.load(Relaxed)
                    && let Some(web) = web()
                {
                    _ = web.PostWebMessageAsJson(PCWSTR(json.as_ptr()));
                }
            }
            WM_ERASEBKGND => {
                let mut r = RECT::default();
                _ = GetClientRect(window, &mut r);
                let dc = HDC(w.0 as *mut _);
                if GLASS.load(Relaxed) {
                    FillRect(dc, &r, HBRUSH(GetStockObject(BLACK_BRUSH).0));
                } else {
                    let brush = CreateSolidBrush(loading_colour());
                    FillRect(dc, &r, brush);
                    _ = DeleteObject(brush.into());
                }
                if !LOADED.load(Relaxed) {
                    waiting(dc);
                }
                return LRESULT(1);
            }
            WM_TIMER => {
                no_timer(w.0);
                on_timer(w.0);
            }
            WM_TRAY => match l.0 as u32 & 0xFFFF {
                WM_LBUTTONUP => show_bar(""),
                WM_RBUTTONUP => {
                    let menu = CreatePopupMenu().unwrap_or_default();
                    _ = AppendMenuW(menu, MF_STRING, M_OPEN, w!("Typt"));
                    _ = AppendMenuW(menu, MF_STRING, M_SETTINGS, &h(settings::say("Settings", "الإعدادات")));
                    _ = AppendMenuW(menu, MF_SEPARATOR, 0, PCWSTR::null());
                    _ = AppendMenuW(menu, MF_STRING, M_QUIT, &h(settings::say("Quit Typt", "إنهاء Typt")));
                    _ = SetMenuDefaultItem(menu, M_OPEN as u32, 0);
                    let mut p = POINT::default();
                    _ = GetCursorPos(&mut p);
                    _ = SetForegroundWindow(window);
                    let chosen = TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON, p.x, p.y, None, window, None).0 as usize;
                    _ = DestroyMenu(menu);
                    match chosen {
                        M_OPEN => show_bar(""),
                        M_SETTINGS => show_bar("settings"),
                        M_QUIT => _ = DestroyWindow(window),
                        _ => {}
                    }
                }
                _ => {}
            },
            WM_DESTROY => {
                clip::save();
                tray(NIM_DELETE, None);
                if let Some(c) = controller() {
                    _ = c.Close();
                }
                let_go();
                PostQuitMessage(0);
            }
            _ => return DefWindowProcW(window, message, w, l),
        }
        LRESULT(0)
    }
}

/// Something was copied somewhere. A busy clipboard is asked again a few times.
fn on_copy() {
    if clip::seen() {
        CLIP_TRIES.store(0, Relaxed);
    } else if CLIP_TRIES.fetch_add(1, Relaxed) < 6 {
        timer(T_CLIP, 80);
    }
}

fn on_timer(which: usize) {
    match which {
        T_SUSPEND if BUSY.load(Relaxed) => timer(T_SUSPEND, 20000),
        T_SUSPEND if !shown() => {
            glass::forget(); // the picture of the screen is not kept
            suspend()
        }
        T_CLIP => on_copy(),
        T_CLIPSAVE => CLIP_WORK.add(clip::save, false),
        T_PASTE => clip::paste_now(),
        T_WINS => crate::wins::send(0),
        T_HOT => {
            if HOT_WANTED.load(Relaxed) && !HOT_REAL.load(Relaxed) {
                hot(true);
            }
        }
        T_KEYS => {
            if take_keys() == 1 && shown() {
                send_state();
            }
        }
        T_SNIPT => snipt::run(&SNIPT_ORDER.take()),
        T_RESTART => {
            if idle() {
                restart(true);
            }
            timer(T_RESTART, 15000);
        }
        // another program came to the front without a click, or never let go of it
        T_FRONT if shown() => unsafe {
            let front = GetForegroundWindow();
            if front == bar() {
                IN_FRONT.store(true, Relaxed);
                focus_page(); // in case the keys did not get there
            } else if !front.is_invalid() && IN_FRONT.load(Relaxed) {
                return hide_bar();
            } else {
                IN_FRONT.store(to_front(), Relaxed);
                if IN_FRONT.load(Relaxed) {
                    focus_page();
                }
            }
            timer(T_FRONT, 300);
        },
        T_UNVEIL => {
            if VEILED.swap(false, Relaxed) && shown() {
                shape();
            }
        }
        T_RETRY => {
            TEST_DOWN.store(false, Relaxed);
            if !LOADED.load(Relaxed) {
                navigate();
            }
        }
        T_UPDATE => {
            let s = settings::get();
            if s.auto_update && !update::READY.load(Relaxed) {
                NET_WORK.add(|| update::check(false), true);
            }
            // an installed copy only looks whether its installer brought a new file, which costs nothing
            timer(T_UPDATE, if update::installed() { 60 * 1000 } else if s.early { 300 * 1000 } else { 24 * 3600 * 1000 });
        }
        _ => {}
    }
}

/// Ends every other running copy of this program's file name.
fn end_others() {
    use windows::Win32::System::Diagnostics::ToolHelp::*;
    unsafe {
        let name = own_path().rsplit('\\').next().unwrap_or("Typt.exe").to_lowercase();
        let Ok(all) = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0) else { return };
        let mut p = PROCESSENTRY32W { dwSize: size_of::<PROCESSENTRY32W>() as u32, ..Default::default() };
        let mut more = Process32FirstW(all, &mut p).is_ok();
        while more {
            if p.th32ProcessID != GetCurrentProcessId() && text(&p.szExeFile).to_lowercase() == name {
                if let Ok(process) = OpenProcess(PROCESS_TERMINATE, false, p.th32ProcessID) {
                    _ = TerminateProcess(process, 1);
                    _ = CloseHandle(process);
                }
            }
            more = Process32NextW(all, &mut p).is_ok();
        }
        _ = CloseHandle(all);
    }
}

pub fn run() {
    unsafe {
        let arguments: Vec<String> = std::env::args().skip(1).collect();
        let first = arguments.first().map_or("", |a| a.as_str());
        let early = first == "--signin"; // the task at the sign-in, long before Windows gets to what stands under "Run"
        if early && !wanted_at_sign_in() {
            return;
        }
        let hidden = early || arguments.iter().take(2).any(|a| a == "hidden");
        _ = CoInitializeEx(None, COINIT_APARTMENTTHREADED);
        // the installer, or Typt's own removal: Typt in place of Windows' keys, or Windows' keys back. No window.
        if first == "--default" || first == "default" {
            let on = arguments.get(1).is_some_and(|a| a == "on");
            settings::load();
            windows_keys(on);
            // a copy that runs follows at once, and keeps the choice when it saves its settings later
            if let Ok(other) = FindWindowW(CLASS, PCWSTR::null()) {
                _ = PostMessageW(Some(other), WM_KEYS, WPARAM(on as usize), LPARAM(0));
            }
            return;
        }
        let one = CreateMutexW(None, true, ONE);
        if GetLastError() == ERROR_ALREADY_EXISTS {
            if first == "restarted" {
                if let Ok(one) = one {
                    WaitForSingleObject(one, 10000);
                }
            } else {
                // The copy that runs opens its bar. Opening Typt again is what people do when it does not answer, so
                // this must always end with a bar: a copy that hangs, or that has no window any more, is ended and
                // this one takes its place.
                let mut alive = false;
                for _ in 0..16 {
                    if let Ok(other) = FindWindowW(CLASS, PCWSTR::null()) {
                        let mut answer = 0usize;
                        alive = SendMessageTimeoutW(other, WM_NULL, WPARAM(0), LPARAM(0), SMTO_ABORTIFHUNG, 3000, Some(&mut answer)).0 != 0;
                        if alive {
                            let mut id = 0;
                            GetWindowThreadProcessId(other, Some(&mut id));
                            _ = AllowSetForegroundWindow(id);
                            if !hidden {
                                _ = PostMessageW(Some(other), WM_OPEN, WPARAM((first == "settings") as usize), LPARAM(0));
                            }
                        }
                        break;
                    }
                    // no window yet: it may be starting this very moment, or leaving
                    if one.as_ref().is_ok_and(|one| WaitForSingleObject(*one, 500) != WAIT_TIMEOUT) {
                        break;
                    }
                }
                if alive {
                    return;
                }
                end_others();
                if let Ok(one) = one {
                    WaitForSingleObject(one, 5000);
                }
            }
        }
        if rename::take_new_name(hidden) {
            return;
        }
        update::remember_self();
        if !update::installed() {
            _ = std::fs::remove_file(format!("{}.old", own_path())); // in Program Files the installer clears up after itself
        }
        _ = SetCurrentProcessExplicitAppUserModelID(w!("Typt"));
        settings::load();
        update::tell_installer(settings::get().early);
        if settings::get().ran != crate::VERSION {
            // Windows remembers the pictures of programs: once per version it is told to look again
            settings::change(|s| s.ran = crate::VERSION.into());
            settings::save();
            SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, None, None);
        }
        TASKBAR_CREATED.store(RegisterWindowMessageW(w!("TaskbarCreated")), Relaxed);
        let instance: HINSTANCE = GetModuleHandleW(None).unwrap_or_default().into();
        let icon = LoadIconW(Some(instance), PCWSTR(1 as *const u16)).unwrap_or_default();
        ICON.store(icon.0 as isize, Relaxed);
        let mut class = WNDCLASSEXW { cbSize: size_of::<WNDCLASSEXW>() as u32, hInstance: instance, lpfnWndProc: Some(bar_proc), lpszClassName: CLASS, hIcon: icon, hCursor: LoadCursorW(None, IDC_ARROW).unwrap_or_default(), ..Default::default() };
        RegisterClassExW(&class);
        class.lpfnWndProc = Some(tool_proc);
        class.lpszClassName = TOOL_CLASS;
        class.hbrBackground = HBRUSH((COLOR_WINDOW.0 + 1) as usize as *mut _);
        RegisterClassExW(&class);
        let Ok(window) = CreateWindowExW(WS_EX_TOOLWINDOW | WS_EX_TOPMOST, CLASS, w!("Typt"), WS_POPUP | WS_CLIPCHILDREN, 0, 0, 647, 640, None, None, Some(instance), None) else { return };
        set_bar(window);
        class.lpfnWndProc = Some(back_proc);
        class.lpszClassName = BACK_CLASS;
        class.hbrBackground = HBRUSH(GetStockObject(BLACK_BRUSH).0); // black counts as nothing: only the blur shows
        RegisterClassExW(&class);
        if let Ok(back) = CreateWindowExW(WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE, BACK_CLASS, w!(""), WS_POPUP, 0, 0, 10, 10, None, None, Some(instance), None) {
            BACK.store(back.0 as isize, Relaxed);
            // round corners where Windows has them, and no line of its own around them: the page draws that
            let (round, none) = (2i32, 0xFFFFFFFEu32);
            ROUND.store(DwmSetWindowAttribute(back, DWMWA_WINDOW_CORNER_PREFERENCE, &round as *const _ as *const c_void, 4).is_ok(), Relaxed);
            _ = DwmSetWindowAttribute(back, DWMWA_BORDER_COLOR, &none as *const _ as *const c_void, 4);
        }
        for work in [&APP_WORK, &FILE_WORK, &SEE_WORK, &NET_WORK, &CLIP_WORK] {
            work.start();
        }
        if early {
            await_desktop();
        }
        clip::load();
        _ = std::fs::remove_file(format!("{}\\clients.txt", settings::folder())); // from the test versions that had client folders
        // the list of every drive is read on a thread of its own: a big one takes a moment, and the first bar should not wait for it
        std::thread::spawn(|| drives::switch(settings::get().find, settings::folder()));
        _ = windows::Win32::System::DataExchange::AddClipboardFormatListener(window);
        tray(NIM_ADD, None);
        _ = windows::Win32::System::RemoteDesktop::WTSRegisterSessionNotification(bar(), 0 /* this session */);
        if settings::get().windows {
            windows_keys(true); // a version up to 1.1.1 also took Win+S: that one goes back to Windows
        }
        take_keys();
        if !hot(true) {
            tray(NIM_MODIFY, Some(settings::say("Another program is using this shortcut. Close it, or pick another one in Settings.", "يستخدم برنامج آخر هذا الاختصار. أغلقه، أو اختر غيره من الإعدادات.")));
        }
        BEGUN.store(ticks(), Relaxed);
        start_engine();
        timer(T_UPDATE, 60000);
        if !hidden {
            show_bar("");
        }
        let mut m = MSG::default();
        while GetMessageW(&mut m, None, 0, 0).0 > 0 {
            _ = TranslateMessage(&m);
            DispatchMessageW(&m);
        }
        // an update that is moving its file into place right now finishes first
        std::mem::forget(update::SWAP.lock());
    }
}
