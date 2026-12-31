//! Settings: a small text file, the same one every version of Typt has used, so an update keeps them.
use crate::base::*;
use std::sync::{Mutex, OnceLock};
use windows::Win32::System::WindowsProgramming::*;
use windows::Win32::UI::Input::KeyboardAndMouse::{MOD_SHIFT, VK_SPACE};
use windows::core::w;

#[derive(Clone, Debug, PartialEq)]
pub struct Settings {
    /// The shortcut: which of Alt, Ctrl, Shift and Win, and the key.
    pub modifiers: u32,
    pub key: u32,
    pub auto_update: bool,
    /// Test versions, and the test page with them.
    pub early: bool,
    pub clipboard: bool,
    /// Our own list of every drive.
    pub find: bool,
    /// Win+V and Win+S open Typt in place of Windows' own clipboard history and search.
    pub windows: bool,
    /// Where Snipt was seen last.
    pub snipt: String,
    /// The style, shared with Dockt, Kept and Snipt. See `style.rs`.
    pub kit: crate::kit::Own,
    /// "en", "ar", nothing for the language of Windows, or "?": the page has not said yet which one it was in.
    pub language: String,
    /// The last choice of a language that was taken over from the other programs. See `tongue.rs`.
    pub language_seen: u64,
    /// The version that ran last.
    pub ran: String,
}

impl Default for Settings {
    fn default() -> Settings {
        Settings { modifiers: MOD_SHIFT.0, key: VK_SPACE.0 as u32, auto_update: true, early: false, clipboard: true, find: true, windows: false, snipt: String::new(), kit: crate::kit::Own::default(), language: "?".into(), language_seen: 0, ran: String::new() }
    }
}

static NOW: Mutex<Option<Settings>> = Mutex::new(None);

pub fn get() -> Settings {
    NOW.lock().unwrap().get_or_insert_with(Settings::default).clone()
}

/// Changes them in memory. `save` writes the file.
pub fn change(how: impl FnOnce(&mut Settings)) {
    how(NOW.lock().unwrap().get_or_insert_with(Settings::default));
}

fn find_folder() -> String {
    // Only the tests set this, so that they never touch someone's own settings.
    if let Ok(path) = std::env::var("TYPT_FOLDER") {
        _ = std::fs::create_dir_all(&path);
        return path;
    }
    let local = env("LOCALAPPDATA");
    let (folder, old) = (format!("{local}\\Typt"), format!("{local}\\Kashkool"));
    // Typt was called Kashkool up to 1.0.1: the folder moves once, with everything in it.
    if !there(&folder) && there(&old) {
        for _ in 0..50 {
            if std::fs::rename(&old, &folder).is_ok() {
                return folder;
            }
            std::thread::sleep(std::time::Duration::from_millis(100)); // the web engine of the copy that just closed may still hold it
        }
        return old; // next time
    }
    _ = std::fs::create_dir(&folder);
    folder
}

/// Where the program keeps its own files.
pub fn folder() -> &'static str {
    static PATH: OnceLock<String> = OnceLock::new();
    PATH.get_or_init(find_folder)
}

pub fn file() -> String {
    format!("{}\\settings.ini", folder())
}

pub fn load() {
    let (f, d) = (h(&file()), Settings::default());
    let number = |name: &str, or: u32| unsafe { GetPrivateProfileIntW(w!("bar"), &h(name), or as i32, &f) as u32 };
    let mut snipt = [0u16; 1024];
    unsafe { GetPrivateProfileStringW(w!("bar"), w!("snipt"), w!(""), Some(&mut snipt), &f) };
    let read = Settings {
        modifiers: number("mod", d.modifiers),
        key: number("key", d.key),
        auto_update: number("updates", 1) != 0,
        early: number("early", 0) != 0,
        clipboard: number("clipboard", 1) != 0,
        find: number("drives", 1) != 0,
        windows: number("windows", 0) != 0,
        snipt: text(&snipt),
        kit: {
            let mut own = crate::kit::Own::default();
            for name in ["kit_style", "kit_style_tone", "kit_style_colour", "kit_style_dark", "kit_style_follow", "kit_style_seen", "kit_style_made"] {
                let mut value = [0u16; 1024];
                unsafe { GetPrivateProfileStringW(w!("bar"), &h(name), w!(""), Some(&mut value), &f) };
                let value = text(&value);
                if !matches!(name, "kit_style" | "kit_style_colour") || !value.trim().is_empty() {
                    own.line(name, &value);
                }
            }
            own
        },
        language: {
            let mut language = [0u16; 16];
            unsafe { GetPrivateProfileStringW(w!("bar"), w!("language"), w!("?"), Some(&mut language), &f) };
            text(&language)
        },
        language_seen: {
            let mut seen = [0u16; 32];
            unsafe { GetPrivateProfileStringW(w!("bar"), w!("language_seen"), w!("0"), Some(&mut seen), &f) };
            text(&seen).parse().unwrap_or(0)
        },
        ran: {
            let mut ran = [0u16; 64];
            unsafe { GetPrivateProfileStringW(w!("bar"), w!("ran"), w!(""), Some(&mut ran), &f) };
            text(&ran)
        },
    };
    *NOW.lock().unwrap() = Some(read);
}

/// Every setting as it stands in the file: its name and its value.
pub fn lines(s: &Settings) -> Vec<(String, String)> {
    let switch = |on: bool| if on { "1" } else { "0" }.to_string();
    let mut all: Vec<(String, String)> = [
        ("mod", s.modifiers.to_string()),
        ("key", s.key.to_string()),
        ("updates", switch(s.auto_update)),
        ("early", switch(s.early)),
        ("clipboard", switch(s.clipboard)),
        ("drives", switch(s.find)),
        ("windows", switch(s.windows)),
        ("snipt", s.snipt.clone()),
        ("language", s.language.clone()),
        ("language_seen", s.language_seen.to_string()),
        ("ran", s.ran.clone()),
    ]
    .map(|(name, value)| (name.to_string(), value))
    .into();
    all.extend(s.kit.lines().lines().filter_map(|l| l.split_once('=')).map(|(name, value)| (name.to_string(), value.to_string())));
    all
}

pub fn save() {
    if !there(&file()) {
        // Windows writes the file in the old 8-bit letters unless it starts with this mark: a style may have an Arabic name
        let start: Vec<u8> = "\u{FEFF}[bar]\r\n".encode_utf16().flat_map(|u| u.to_le_bytes()).collect();
        _ = write_all(&file(), &start);
    }
    let f = h(&file());
    for (name, value) in lines(&get()) {
        unsafe { _ = WritePrivateProfileStringW(w!("bar"), &h(&name), &h(&value), &f) };
    }
}

/// Is it Arabic that Typt speaks?
pub fn arabic() -> bool {
    match get().language.as_str() {
        "ar" => true,
        "en" => false,
        _ => unsafe { windows::Win32::Globalization::GetUserDefaultUILanguage() & 0x3FF == 1 },
    }
}

/// The same words in both languages: the one that is spoken now.
pub fn say(english: &'static str, arabic_words: &'static str) -> &'static str {
    if arabic() { arabic_words } else { english }
}

/// Back to how a new copy starts. Only the tests need this.
pub fn forget() {
    *NOW.lock().unwrap() = None;
}
