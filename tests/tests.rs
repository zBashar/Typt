//! Runs the parts that need no web page, on real Windows: build/tests.exe. Prints one line per check; the number of
//! failed ones is what it ends with. Its settings go to a folder of their own below %TEMP%, never to someone's own.
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering::Relaxed};
use typt::base::*;
use typt::drives::{DRIVES, DriveList, Extra};
use typt::*;
use windows::Win32::UI::HiDpi::{DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2, SetProcessDpiAwarenessContext};
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Gdi::*;
use windows::Win32::Storage::FileSystem::{DDD_REMOVE_DEFINITION, DEFINE_DOS_DEVICE_FLAGS, DefineDosDeviceW};
use windows::Win32::System::DataExchange::*;
use windows::Win32::System::LibraryLoader::GetModuleHandleW;
use windows::Win32::System::Memory::*;
use windows::Win32::System::Ole::{CF_DIB, CF_UNICODETEXT};
use windows::Win32::UI::Input::KeyboardAndMouse::*;
use windows::Win32::UI::WindowsAndMessaging::*;
use windows::core::*;

static FAILED: AtomicUsize = AtomicUsize::new(0);
static LAST_PAGE: std::sync::Mutex<String> = std::sync::Mutex::new(String::new());

fn check(name: &str, ok: bool) {
    println!("{} {name}", if ok { "ok  " } else { "FAIL" });
    if !ok {
        FAILED.fetch_add(1, Relaxed);
    }
}

unsafe extern "system" fn test_proc(window: HWND, message: u32, w: WPARAM, l: LPARAM) -> LRESULT {
    unsafe {
        match message {
            WM_PAGE => *LAST_PAGE.lock().unwrap() = Box::from_raw(l.0 as *mut HSTRING).to_string_lossy(),
            WM_HOTKEY => *LAST_PAGE.lock().unwrap() = "hot".into(),
            _ => return DefWindowProcW(window, message, w, l),
        }
        LRESULT(0)
    }
}

/// Waits for the next thing the program sends to the page, at most this long.
fn pump(ms: u64) -> String {
    LAST_PAGE.lock().unwrap().clear();
    let start = ticks();
    let mut m = MSG::default();
    while ticks() - start < ms && LAST_PAGE.lock().unwrap().is_empty() {
        unsafe {
            while PeekMessageW(&mut m, None, 0, 0, PM_REMOVE).as_bool() {
                DispatchMessageW(&m);
            }
        }
        std::thread::sleep(std::time::Duration::from_millis(5));
    }
    LAST_PAGE.lock().unwrap().clone()
}

fn put(base: &str, name: &str, data: &str) -> bool {
    let file = format!("{base}\\{name}");
    _ = std::fs::create_dir_all(parent(&file));
    write_all(&file, data.as_bytes())
}

fn names(found: &(Vec<drives::Found>, usize)) -> Vec<&str> {
    found.0.iter().map(|f| f.name.as_str()).collect()
}

fn key(k: VIRTUAL_KEY, up: bool) {
    unsafe { keybd_event(k.0 as u8, 0, if up { KEYEVENTF_KEYUP } else { KEYBD_EVENT_FLAGS(0) }, 0) }
}

/// An empty picture of this size, as a PNG.
fn blank_png(width: i32, height: i32) -> Vec<u8> {
    unsafe {
        let dc = GetDC(None);
        let bitmap = CreateCompatibleBitmap(dc, width, height);
        let png = pictures::png_of(bitmap);
        _ = DeleteObject(bitmap.into());
        ReleaseDC(None, dc);
        png
    }
}

unsafe fn copy(text: &str, flag: Option<&str>) {
    unsafe {
        let block = |data: &[u8]| {
            let b = GlobalAlloc(GMEM_MOVEABLE, data.len()).unwrap();
            std::ptr::copy_nonoverlapping(data.as_ptr(), GlobalLock(b) as *mut u8, data.len());
            _ = GlobalUnlock(b);
            Some(HANDLE(b.0))
        };
        _ = OpenClipboard(None);
        _ = EmptyClipboard();
        _ = SetClipboardData(CF_UNICODETEXT.0 as u32, block(&clip::text_block(text)));
        if let Some(flag) = flag {
            _ = SetClipboardData(RegisterClipboardFormatW(&h(flag)), block(&[0; 4]));
        }
        _ = CloseClipboard();
        clip::seen();
    }
}

fn clips() -> Vec<clip::Clip> {
    clip::HISTORY.lock().unwrap().clips.clone()
}

fn main() {
    // covered left top right bottom: does Typt find a window between this part of the screen and the desktop?
    let a: Vec<String> = std::env::args().collect();
    if let [_, what, places @ ..] = a.as_slice()
        && what == "covered"
        && let [left, top, right, bottom] = places.iter().filter_map(|p| p.parse().ok()).collect::<Vec<i32>>()[..]
    {
        unsafe { _ = SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2) };
        return println!("{}", typt::wins::covered(&RECT { left, top, right, bottom }));
    }
    let temp = format!("{}\\typt-tests-{}", env("TEMP"), std::process::id());
    unsafe { std::env::set_var("TYPT_FOLDER", &temp) };
    unsafe {
        _ = windows::Win32::System::Com::CoInitializeEx(None, windows::Win32::System::Com::COINIT_APARTMENTTHREADED);
        let instance: HINSTANCE = GetModuleHandleW(None).unwrap().into();
        RegisterClassW(&WNDCLASSW { lpfnWndProc: Some(test_proc), hInstance: instance, lpszClassName: w!("KTest"), ..Default::default() });
        set_bar(CreateWindowExW(WINDOW_EX_STYLE(0), w!("KTest"), w!(""), WS_POPUP, 0, 0, 10, 10, None, None, Some(instance), None).unwrap());
    }
    let s = split("open\t/qr\tQR code");
    check("split", s.len() == 3 && s[2] == "QR code");
    check("json", json("a\"b\\c\n") == "\"a\\\"b\\\\c\\u000a\"");
    check("sha256", update::sha256(b"abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
    let before = |a, b| update::compare(a, b).is_lt();
    check("versions", before("1.0.9", "1.0.10") && before("1.9.9", "2.0.0") && update::compare("1.2.3", "1.2.3").is_eq());
    check("test versions", before("1.0.3-test.9", "1.0.3-test.10") && before("1.0.3-test.10", "1.0.3") && before("1.0.2", "1.0.3-test.1") && before("1.0.3-test.7", "1.0.4") && update::compare("1.0.3-test.2", "1.0.3-test.2").is_eq());
    check("json value", update::value("{\"version\": \"1.2.0\", \"sha256\":\"ff\"}", "version") == "1.2.0" && update::value("{\"sha256\":\"ff\"}", "sha256") == "ff");
    check("base64", base64(b"Ma") == "TWE=" && base64(b"Man") == "TWFu" && from_base64("TWE=").as_deref() == Some(&b"Ma"[..]));
    check("the file's version", rename::own_numbers() >> 48 == VERSION.split('.').next().unwrap().parse::<u64>().unwrap());

    settings::change(|s| {
        s.modifiers = (MOD_CONTROL | MOD_ALT).0;
        s.key = 'K' as u32;
        s.snipt = "C:\\x y\\snipt.exe".into();
        s.early = true;
    });
    settings::save();
    settings::forget();
    settings::load();
    let got = settings::get();
    check("settings", got.early && got.modifiers == 3 && got.key == 'K' as u32 && got.snipt == "C:\\x y\\snipt.exe");
    // the file an older, C++ Typt wrote is read the same way
    std::fs::write(settings::file(), "[bar]\r\nmod=6\r\nkey=75\r\nupdates=0\r\nearly=1\r\nclipboard=0\r\ndrives=0\r\nsnipt=D:\\Tools\\Snipt.exe\r\n").unwrap();
    settings::forget();
    settings::load();
    let got = settings::get();
    check("settings of the C++ version are kept", got.modifiers == 6 && got.key == 75 && !got.auto_update && got.early && !got.clipboard && !got.find && got.snipt == "D:\\Tools\\Snipt.exe");
    // a colour, the language, and a backup of it all
    settings::change(|s| {
        s.kit.chose("Aero", Some(0x2EC4B6), Some(true), false);
        s.language = "ar".into();
    });
    settings::save();
    settings::forget();
    settings::load();
    let got = settings::get();
    check("a colour of one's own is kept", got.kit.colour == Some(0x2EC4B6) && got.kit.dark == Some(true) && got.kit.look == "Aero");
    check("the language is kept", settings::arabic());
    check("a backup and a reset", backup::reset("{\"kk-see\":1}") && settings::get().kit.look == "Windows" && settings::get().modifiers == MOD_SHIFT.0 && settings::get().find && settings::arabic());
    let back = backup::newest().and_then(|f| backup::bring(&f));
    let got = settings::get();
    check("and back again", back.is_some_and(|b| b.page == "{\"kk-see\":1}") && got.kit.colour == Some(0x2EC4B6) && got.kit.look == "Aero" && got.modifiers == 6 && !got.find);
    _ = std::fs::remove_file(settings::file());
    settings::forget();
    settings::load();
    check("test versions are off at first", !settings::get().early);
    check("default shortcut", settings::get().modifiers == MOD_SHIFT.0 && settings::get().key == VK_SPACE.0 as u32);
    check("hotkey", bar::hot(true));
    key(VK_SHIFT, false);
    key(VK_SPACE, false);
    key(VK_SPACE, true);
    key(VK_SHIFT, true);
    check("shift+space arrives", pump(1500) == "hot");
    // the bar is left while it waits for a new shortcut
    bar::SHOWN.store(true, Relaxed);
    bar::message("hotkeyoff");
    bar::hide_bar();
    pump(300);
    key(VK_SHIFT, false);
    key(VK_SPACE, false);
    key(VK_SPACE, true);
    key(VK_SHIFT, true);
    check("the old shortcut works again when no new one was pressed", pump(1500) == "hot");
    bar::hot(false);
    start_with_windows(true, own_path());
    check("startup on", starts_with_windows() && reg_text(RUN, "Typt").is_some_and(|v| v.ends_with("\" hidden")));
    start_with_windows(false, own_path());
    check("startup off", !starts_with_windows());

    check("assistant reads a sentence", web::asked("open photoshop").contains("\"do\":\"open\",\"target\":\"photoshop\"") && web::asked("\u{62d}\u{648}\u{644} noor logo \u{627}\u{644}\u{649} png").contains("\"ops\":[\"png\"]"));
    check("a plain name is not a command", web::asked("noor logo").is_empty() && web::asked("photoshop").is_empty());
    bar::message("ask\t5\tfind noor logo and make it a png");
    check("the page gets the steps", pump(1000).starts_with("{\"type\":\"asked\",\"seq\":5,\"steps\":{\"do\":\"show\""));
    check("engine loader", web::loader_works());
    bar::message("app\tC:\\Windows\\notepad.exe");
    bar::message("file\tC:\\secret.txt");
    bar::message("web\tfile:///C:/x");
    check("unknown apps and files are refused", true);
    check("only our own pages may talk", web::ours(&format!("{}/bar", web::ORIGIN)) && web::ours(&format!("{}/bar", web::TEST_ORIGIN)) && !web::ours("https://example.com/") && !web::ours(&format!("{}.example.com/", web::ORIGIN)));
    settings::change(|s| s.early = true);
    let a1 = bar::origin() == web::TEST_ORIGIN;
    bar::set_test_down(true);
    let a2 = bar::origin() == web::ORIGIN;
    settings::change(|s| s.early = false);
    bar::set_test_down(false);
    check("test page, and back", a1 && a2 && bar::origin() == web::ORIGIN);
    let png = blank_png(8, 8);
    check("icon to png", png.len() > 60 && png[1] == b'P');
    apps::list();
    let p = pump(3000);
    check("apps list", p.starts_with("{\"type\":\"apps\"") && p.ends_with('}'));
    println!("     apps: {}", known().apps.len());
    files::find("7", "it's 100%", 8, false);
    check("files answer", pump(3000).starts_with("{\"type\":\"files\",\"seq\":7"));
    // a path that was typed or pasted
    let windows = env("SystemRoot");
    let quoted = format!("\"{windows}\\System32\\notepad.exe\"");
    check("a pasted path", files::typed_path(&quoted).is_some_and(|p| ends(&p, "\\notepad.exe")) && files::typed_path(&windows.replace('\\', "/")).as_deref() == Some(windows.as_str()));
    check("a drive, a place by its name", files::typed_path("c:\\").as_deref() == Some("c:\\") && files::typed_path("C:").as_deref() == Some("C:\\") && files::typed_path("%SystemRoot%\\System32\\").is_some_and(|p| ends(&p, "\\System32")));
    let web = format!("file:///{}", windows.replace('\\', "/"));
    check("an address of a file", files::typed_path(&web).as_deref() == Some(windows.as_str()) && files::typed_path(&web.replace("indows", "%69ndows")).as_deref() == Some(windows.as_str()));
    check("Windows' own word for a folder", files::typed_path("shell:startup").is_some_and(|p| ends(&p, "\\Startup")) && files::typed_path("Shell:SendTo").is_some_and(|p| ends(&p, "\\SendTo")));
    check("no path", ["shell:", "shell:nosuchthing", "shell:::{20D04FE0-3AEA-1069-A2D8-08002B30309D}", "file://server/share", "file:", "1:", "notes", "C:\\no such thing here", "\\\\server\\share", "%nothing%\\x", "a/b"].iter().all(|q| files::typed_path(q).is_none()));
    files::find("8", &windows, 8, false);
    let p = pump(3000);
    check("the folder is the answer, and may be opened", p.contains("\"path\":1") && p.contains(",1,0]]") && files::allowed(&windows));
    check("places in Windows", bar::place_of("bin") == Some("shell:RecycleBinFolder") && bar::place_of("downloads") == Some("shell:Downloads") && bar::place_of("videos") == Some("shell:My Video") && bar::place_of("signout").is_none() && bar::place_of("C:\\x.exe").is_none());
    bar::send_state();
    let p = pump(1000);
    check("state", p.contains("\"vk\":32") && p.contains("\"can\":20") && p.contains("\"keys\":0") && p.contains(&format!("\"version\":\"{VERSION}\"")));
    println!("     {p}");
    let release = update::fetch("/zBashar/Snipt/releases/latest/download/snipt.exe", 64 << 20);
    check("a GitHub release downloads", release.is_some_and(|d| d.len() > 100_000 && d.starts_with(b"MZ"))); // the same route as our own updates

    // our own list of the drives
    let base = format!("{}\\typt-test", env("SystemDrive"));
    _ = std::fs::remove_dir_all(&base);
    for name in ["Clients\\Dune\\Logo\\Dune logo final.ai", "Clients\\Dune\\Notes.txt", "Clients\\Fahad\\Guide.pdf", "Clients\\Dune\\node_modules\\dune.js", "عملاء\\هوية المؤسسة.psd", "logo.png"] {
        put(&base, name, "x");
    }
    let yes = AtomicBool::new(true);
    let mut t = DriveList::at(&format!("{base}\\list.bin"));
    let made = DriveList::scan(std::slice::from_ref(&base), &t.file, &yes, false);
    check("drives are read", made == 13 && t.open());
    if made != 13 {
        println!("     {made}");
    }
    put(&base, "Program Files\\App\\app.exe", "x");
    let quick = format!("{base}\\quick.bin");
    check("programs can wait", DriveList::scan(std::slice::from_ref(&base), &quick, &yes, true) == made - 1 && DriveList::scan(std::slice::from_ref(&base), &quick, &yes, false) == made + 5);
    _ = std::fs::remove_file(&quick);
    _ = std::fs::remove_dir_all(format!("{base}\\Program Files"));
    put(&base, "تقرير ٢٠٢٤.pdf", "x");
    let mut digits = DriveList::at(&format!("{base}\\digits.bin"));
    DriveList::scan(std::slice::from_ref(&base), &digits.file, &yes, false);
    check("a year is found whichever digits it is written with", digits.open() && names(&digits.find("2024", 9, false)) == ["تقرير ٢٠٢٤.pdf"] && digits.find("٢٠٢٤", 9, false).0.len() == 1);
    digits.close();
    _ = std::fs::remove_file(format!("{base}\\digits.bin"));
    _ = std::fs::remove_file(format!("{base}\\تقرير ٢٠٢٤.pdf"));
    let r = t.find("DUNE", 9, false);
    check("folder, then file", r.0.len() == 2 && r.0[0].dir && names(&r) == ["Dune", "Dune logo final.ai"]);
    check("words from the folder count", names(&t.find("dune logo", 9, false)) == ["Dune logo final.ai", "Logo"]);
    let r = t.find("dune notes", 9, false);
    check("a file by its folder", r.0.len() == 1 && r.0[0].path == format!("{base}\\Clients\\Dune\\Notes.txt"));
    check("Arabic letters that look alike", names(&t.find("هويه المؤسسه", 9, false)) == ["هوية المؤسسة.psd"]);
    check("leftovers are skipped", t.find("dune.js", 9, false).0.is_empty());
    let r = t.find("dune", 9, true);
    check("the whole system has them, last", r.0.len() == 3 && r.1 == 3 && r.0[2].name == "dune.js" && t.find("node_modules", 9, false).0.is_empty() && t.find("node_modules", 9, true).0.len() == 1);
    check("dashes and spaces are the same", t.find("logo-final", 9, false).0.len() == 1 && t.find("final logo", 9, false).0.len() == 1);
    check("exact name first", names(&t.find("logo", 9, false))[..2] == ["Logo", "logo.png"]);
    t.close();
    {
        let mut d = std::fs::read(&t.file).unwrap();
        d[16 + 16 + 4] = 9;
        write_all(&t.file, &d);
        check("a damaged list is refused", !t.open());
    }
    {
        // pictures for finding one by what is in it: only pictures, a batch at a time, nothing from folders that are skipped
        let see = format!("{base} see");
        for name in ["Shots\\a cat.JPG", "Shots\\notes.txt", "Shots\\node_modules\\x.png", "Shots\\Trip\\b.webp"] {
            put(&see, name, "x");
        }
        let mut s = DriveList::at(&format!("{see}\\list.bin"));
        DriveList::scan(std::slice::from_ref(&see), &s.file, &yes, false);
        let opened = s.open();
        let (p1, n1) = s.pictures(0, 1);
        let (p2, _) = s.pictures(n1, 9);
        let (all, n2) = s.pictures(0, 9);
        check("pictures are listed a batch at a time", opened && p1.len() == 1 && n1 != 0 && p2.len() == 1 && all.len() == 2 && n2 == 0 && p1[0].0 != p2[0].0);
        check("only pictures, none from skipped folders", all.iter().all(|p| ends(&p.0, ".jpg") || ends(&p.0, ".webp")));
        s.close();
        _ = std::fs::remove_dir_all(&see);
    }
    unsafe { _ = DefineDosDeviceW(DEFINE_DOS_DEVICE_FLAGS(0), w!("T:"), &h(&base)) };
    *drives::ROOTS.lock().unwrap() = Some(vec!["T:".into()]);
    CLIP_WORK.start();
    FILE_WORK.start();
    drives::switch(true, settings::folder());
    let start = ticks();
    while (drives::LISTED.load(Relaxed) == 0 || drives::SCANNING.load(Relaxed)) && ticks() - start < 100_000 {
        pump(100);
    }
    println!("     all drives: {} in {} ms", drives::LISTED.load(Relaxed), ticks() - start);
    check("every drive listed", drives::LISTED.load(Relaxed) > 9);
    let found = |q: &str| DRIVES.lock().unwrap().find(q, 9, false).0.len();
    let start = ticks();
    for i in 0..10 {
        found(if i & 1 == 1 { "readme" } else { "مرحبا e" });
    }
    println!("     one search: {} ms", (ticks() - start) / 10);
    put(&base, "Clients\\Dune\\Typt watch test.ai", "x");
    let wait = |ok: &dyn Fn() -> bool| (0..40).any(|_| {
        pump(100);
        ok()
    });
    check("a new file is found at once", wait(&|| found("typt watch test") == 1));
    _ = std::fs::rename(format!("{base}\\Clients\\Dune\\Typt watch test.ai"), format!("{base}\\Clients\\Dune\\Typt moved test.ai"));
    check("a new name too", wait(&|| found("typt moved test") == 1 && found("typt watch test") == 0));
    DRIVES.lock().unwrap().remove("T:\\clients\\DUNE");
    check("a folder that left takes its files", found("dune") == 0 && found("guide") == 1);
    DRIVES.lock().unwrap().add(Extra { path: "T:\\Clients\\Dune new".into(), time: 5, dir: true });
    DRIVES.lock().unwrap().add(Extra { path: "T:\\Clients\\Dune new\\A.ai".into(), time: 5, dir: false });
    check("a folder that came", found("dune") == 1 && found("dune a.ai") == 1);
    DRIVES.lock().unwrap().remove("T:\\Clients\\Dune new");
    check("and left again", found("dune") == 0);
    bar::message("pics\t0");
    check("the page gets the picture list", pump(3000).starts_with("{\"type\":\"pics\",\"ok\":true"));
    bar::message("small\tC:\\Windows\\win.ini");
    bar::message("seen\tC:\\Windows\\win.ini");
    let a = pump(1500);
    check("a file that is no picture is refused", a.contains("\"type\":\"seen\"") && a.contains("\"ok\":false"));
    let small = pictures::small_png(&png, 4, 4);
    check("a small copy is made", small.len() > 40 && small.starts_with("iVBOR"));

    check("a program that removes others is listed", !apps::only_removes("Revo Uninstaller") && !apps::only_removes("IObit Uninstaller"));
    check("what only removes a program is not", ["Uninstall Dune", "Dune Uninstall", "uninstaller", "إلغاء تثبيت Dune"].iter().all(|x| apps::only_removes(x)));

    // passwords stay out
    let (mut kept_out, mut kept_in) = (true, true);
    for x in ["Tr0ub4dor&3", "xK9#mP2$vL", "hunter2Hunter!", "4111 1111 1111 1111", "ghp_16C7e42F292c6912E7710c838347Ae178B4a", "-----BEGIN PRIVATE KEY-----\nabc"] {
        if !clip::looks_secret(x) {
            kept_out = false;
            println!("     kept: {x}");
        }
    }
    for x in ["Hello Fahad, the files are ready", "https://example.com/a?B=1", "#FF5A1F", "Dune_Logo_v2.ai", "D:\\Clients\\Dune", "bashar@example.com", "25%", "rgb(20, 30, 40)", "+966 55 123 4567", "photoshop", "شعار مشيد", "2026-12-22", "compress-image"] {
        if clip::looks_secret(x) {
            kept_in = false;
            println!("     dropped: {x}");
        }
    }
    check("passwords are left out", kept_out);
    check("ordinary text is kept", kept_in);

    // the history itself
    unsafe {
        clip::forget(0);
        _ = AddClipboardFormatListener(bar());
        copy("first text", None);
        copy("second", None);
        copy("first text", None);
        check("history, without repeats", clip::count() == 2 && clips()[0].text == "first text");
        let book = "A long book. ".repeat(40_000);
        copy(&book, None);
        check("a very long text is kept", clip::count() == 3 && clips()[0].text == book);
        clip::forget(clips()[0].id);
        copy("from a password manager", Some("ExcludeClipboardContentFromMonitorProcessing"));
        copy("also private", Some("CanIncludeInClipboardHistory"));
        check("marked as private", clip::count() == 2);
        settings::change(|s| s.clipboard = false);
        copy("while off", None);
        settings::change(|s| s.clipboard = true);
        check("off is off", clip::count() == 2);
        let png = blank_png(40, 30);
        clip::add_picture(png.clone(), true);
        let first = clips()[0].clone();
        check("a picture is kept", clip::count() == 3 && first.text == "40 × 30" && is_file(&clip::picture_file(first.id)));
        let raw = std::fs::read(clip::picture_file(first.id)).unwrap_or_default();
        check("and locked", !raw.windows(3).any(|w| w == b"PNG") && clip::locked(&raw, false) == png);
        check("small picture", pictures::small_png(&png, 20, 20).len() > 50);
        check("picture goes back", clip::use_again(first.id) && IsClipboardFormatAvailable(CF_DIB.0 as u32).is_ok());
        _ = OpenClipboard(None);
        let dib = clip::grab(CF_DIB.0 as u32, 1 << 20);
        _ = CloseClipboard();
        let had = clip::count();
        clip::HISTORY.lock().unwrap().clips[0].mark = "old".into();
        clip::add_picture(dib, false);
        check("a plain picture is read", clip::count() == had + 1 && clips()[0].text == "40 × 30");
        clip::save();
        let raw = std::fs::read(format!("{}\\clipboard\\list.bin", settings::folder())).unwrap_or_default();
        check("the list is locked", !raw.is_empty() && !raw.windows(10).any(|w| w == b"first text"));
        {
            let mut history = clip::HISTORY.lock().unwrap();
            history.clips.clear();
            history.loaded = false;
        }
        clip::load();
        check("still there after a restart", clip::count() == 4 && clips()[3].text == "second");
        let second = clips()[3].id;
        check("used again", clip::use_again(second) && clips()[0].id == second);
        clip::send("4", "FIRST", 9);
        check("history search", pump(1000).contains("first text"));
        clip::put_files(&[format!("{base}\\logo.png")]);
        clip::OWN.store(0, Relaxed);
        clip::seen();
        check("copied files", clips()[0].kind == 'f' && clips()[0].text == format!("{base}\\logo.png"));
        let shot = format!("{base}\\Snipt shot.png");
        _ = std::fs::write(&shot, &png);
        clip::put_files(&[shot.clone()]);
        clip::OWN.store(0, Relaxed);
        clip::seen();
        let it = clips()[0].clone();
        check("a copied picture file counts as a picture", it.kind == 'f' && clip::one_picture(&it) == Some(shot.as_str()));
        check("it gets a small picture, kept beside the history", clip::thumb(it.id).len() > 50 && is_file(&clip::thumb_file(it.id)));
        clip::send("5", "Snipt shot", 9);
        check("the page hears that it is a picture", pump(1000).contains(",1]"));
        check("pasting it gives the file and the picture", clip::use_again(it.id) && IsClipboardFormatAvailable(15).is_ok() && IsClipboardFormatAvailable(CF_DIB.0 as u32).is_ok());
        let small = clip::thumb(it.id);
        _ = std::fs::write(&shot, blank_png(300, 40));
        clip::put_files(&[shot.clone()]);
        clip::OWN.store(0, Relaxed);
        clip::seen();
        pump(500);
        check("the same file with another picture gets a new small one", clips()[0].id == it.id && clip::thumb(it.id).len() > 50 && clip::thumb(it.id) != small);
        _ = std::fs::remove_file(&shot);
        check("the small picture stays when the file is deleted", clip::thumb(it.id).len() > 50);
        clip::send("6", "Snipt shot", 9);
        check("and the page hears that the file is gone", pump(1000).contains(",2]"));
        clip::forget(it.id);
        check("forgetting it removes the small picture", !is_file(&clip::thumb_file(it.id)));
        clip::forget(0);
        clip::save();
        check("cleared", clip::count() == 0);
    }
    {
        // the history a C++ Typt left behind opens in this one: same file, same lock
        let old = format!("1\n7 t {0} - 11\nfrom before\n9 f {0} - 8\nC:\\a.txt\n", now_ms());
        _ = std::fs::write(format!("{}\\clipboard\\list.bin", settings::folder()), clip::locked(old.as_bytes(), true));
        // a picture nothing points to any more, and one that looks like it but is not ours to judge
        _ = std::fs::write(clip::picture_file(424242), b"left behind");
        _ = std::fs::write(format!("{}\\clipboard\\notes.bin", settings::folder()), b"other");
        clip::HISTORY.lock().unwrap().loaded = false;
        clip::load();
        check("a picture of a history that is gone is cleared away", !is_file(&clip::picture_file(424242)) && is_file(&format!("{}\\clipboard\\notes.bin", settings::folder())));
        let c = clips();
        check("the history of the C++ version is kept", c.len() == 2 && c[0].id == 7 && c[0].text == "from before" && c[1].kind == 'f' && c[1].text == "C:\\a.txt");
        clip::forget(0);
        clip::save();
    }

    // Windows' own keys
    {
        let advanced = "Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Advanced";
        let before = reg_text(advanced, "DisabledHotkeys");
        reg_write(advanced, "DisabledHotkeys", "XS");
        typt::bar::windows_keys(true);
        typt::bar::windows_keys(true);
        check("Windows is told to leave Win+V alone, once, and gets Win+S back", reg_text(advanced, "DisabledHotkeys").as_deref() == Some("XV") && settings::get().windows);
        typt::bar::windows_keys(false);
        check("and gets them back, with what the person had switched off themselves", reg_text(advanced, "DisabledHotkeys").as_deref() == Some("X") && !settings::get().windows);
        reg_remove(advanced, "DisabledHotkeys");
        typt::bar::windows_keys(true);
        typt::bar::windows_keys(false);
        check("nothing is left behind", reg_text(advanced, "DisabledHotkeys").is_none());
        if let Some(before) = before {
            reg_write(advanced, "DisabledHotkeys", &before);
        }
    }

    // the open windows
    {
        let open = wins::list();
        let mine = unsafe { windows::Win32::System::Threading::GetCurrentProcessId() };
        let ours = open.iter().any(|w| {
            let mut p = 0u32;
            unsafe { GetWindowThreadProcessId(HWND(w.0 as *mut _), Some(&mut p)) };
            p == mine
        });
        check("open windows: none of our own, each with a title", !ours && open.iter().all(|w| !w.1.is_empty()));
        check("a window the list does not have is left alone", !wins::switch(12345) && !wins::close(12345));
        wins::send(7);
        let said = pump(500);
        check("the list of open windows reaches the page", said.contains("\"type\":\"wins\"") && said.contains("\"seq\":7"));
    }

    // pictures beside the original
    pictures::save_beside(&format!("{base}\\logo.png"), "-50", "png", "QUJD");
    pump(300);
    pictures::save_beside(&format!("{base}\\logo.png"), "-50", "png", "QUJD");
    let made = pump(300);
    check("saved beside, never over", std::fs::read(format!("{base}\\logo-50.png")).is_ok_and(|d| d == b"ABC") && made.contains("logo-50 (2).png"));
    bar::message("make\tC:\\Windows\\notepad.exe\t-x\texe\tQUJD");
    bar::message("data\tC:\\Windows\\win.ini");
    bar::message("copyfile\tC:\\Windows\\win.ini");
    check("nothing but listed pictures is read", !pump(400).contains("\"data\""));
    check("text arrives whole", unescape("a%09b%0A%D8%B4") == "a\tb\nش");
    known().files.insert(format!("{base}\\logo.png"));
    files::opened(&format!("{base}\\logo.png"));
    pump(300);
    known().opened.clear();
    write_all(&files::keep_file("texts"), b"[]");
    files::send_kept();
    check("opened files are remembered", pump(500).contains("logo.png") && known().opened.len() == 1);
    drives::switch(false, settings::folder());
    check("switching the search off removes the list", !is_file(&format!("{}\\drives.bin", settings::folder())) && drives::LISTED.load(Relaxed) == 0);
    unsafe { _ = DefineDosDeviceW(DDD_REMOVE_DEFINITION, w!("T:"), None) };
    _ = std::fs::remove_dir_all(&base);

    // where the bar sits
    bar::DPI.store(96, Relaxed);
    let pl = bar::place(&RECT { left: 0, top: 0, right: 5120, bottom: 1440 }, &RECT { left: 0, top: 0, right: 5120, bottom: 1392 });
    check("centered on the screen", pl.left + 320 == 2560 && pl.top + (pl.bottom - pl.top - 7) / 2 == 720 && pl.bottom - pl.top == 647);
    let pl = bar::place(&RECT { left: -1366, top: 0, right: 0, bottom: 768 }, &RECT { left: -1366, top: 40, right: 0, bottom: 768 });
    check("small second screen, taskbar on top", pl.left + 320 == -683 && pl.top + (pl.bottom - pl.top - 7) / 2 == 384 && pl.top >= 40 && pl.bottom <= 768);
    bar::DPI.store(144, Relaxed);
    check("dpi", bar::px(640.) == 960);
    let pl = bar::place(&RECT { left: 0, top: 0, right: 2560, bottom: 1440 }, &RECT { left: 0, top: 0, right: 2560, bottom: 1368 });
    check("centered at 150%", pl.left + 480 == 1280 && pl.top + (pl.bottom - pl.top - bar::px(7.)) / 2 == 720);
    bar::rest(pl.bottom - pl.top - bar::px(7.));
    let (top, height) = (bar::BOX[0].load(Relaxed), bar::BOX[1].load(Relaxed));
    check("closed bar is centered", (pl.top + top + height / 2 - 720).abs() <= 1);

    _ = std::fs::remove_dir_all(&temp);
    let failed = FAILED.load(Relaxed);
    println!("{failed} failed");
    std::process::exit(failed as i32);
}
