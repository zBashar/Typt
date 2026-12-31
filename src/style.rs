//! The style: Typt wears the same styles as Dockt, Kept and Snipt, under the same names (`kit.rs`, the same file
//! in all of them), and goes with the one they share until someone chooses a style in Typt itself.
//! The page draws the bar, so the program hands it every colour of the style; the page only wears them.
use crate::base::*;
use crate::kit::{self, Own, Tints};
use crate::settings;
use std::sync::Mutex;
use std::sync::atomic::{AtomicU64, Ordering::Relaxed};
use windows::Win32::Foundation::ERROR_SUCCESS;
use windows::Win32::System::Registry::{HKEY_CURRENT_USER, RRF_RT_REG_BINARY, RegGetValueW};
use windows::core::w;

/// When the shared file was last looked at.
static WRITTEN: AtomicU64 = AtomicU64::new(0);

/// What was chosen before, newest last, for the way back; and how it was before a colour began to be pulled.
static BEFORE: Mutex<Vec<Own>> = Mutex::new(Vec::new());
static PULLED: Mutex<Option<Own>> = Mutex::new(None);

fn own() -> Own {
    settings::get().kit
}

/// Windows' accent colour, the shade for light and the one for dark.
fn accent() -> (u32, u32) {
    let mut shades = [0u8; 32];
    let mut size = 32u32;
    let key = w!("Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Accent");
    let got = unsafe { RegGetValueW(HKEY_CURRENT_USER, key, w!("AccentPalette"), RRF_RT_REG_BINARY, None, Some(shades.as_mut_ptr() as *mut _), Some(&mut size)) };
    let shade = |at: usize| (shades[at] as u32) << 16 | (shades[at + 1] as u32) << 8 | shades[at + 2] as u32;
    if got == ERROR_SUCCESS && size == 32 { (shade(16), shade(4)) } else { (0x005FB8, 0x60CDFF) }
}

const THEMES: &str = "Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize";
fn windows_dark() -> bool {
    reg_number(THEMES, "AppsUseLightTheme") == Some(0)
}

/// Every colour and size of the style as it is now.
pub fn look() -> Tints {
    let dark = windows_dark();
    // "Transparency effects" switched off in Windows' settings counts for Typt too
    let see_through = reg_number(THEMES, "EnableTransparency") != Some(0);
    kit::tints(&own(), dark, accent(), see_through)
}

/// Is the style that is worn one that someone made?
pub fn made() -> bool {
    own().worn().is_some()
}

/// How much grain lies on the frosted glass.
pub fn grain() -> f32 {
    own().style().grain
}

/// The colour Windows lays over the blurred desktop behind the bar: alpha, blue, green, red.
pub fn pane(t: &Tints) -> u32 {
    crate::wear::pane(t)
}

/// What the page needs to wear the style and to offer the others: one message.
pub fn message() -> String {
    let back = BEFORE.lock().unwrap().last().map(|o| crate::wear::called(o.style().name)).unwrap_or("");
    crate::wear::message(&own(), &look(), windows_dark(), back, &kit::saved())
}

/// Goes with the style the programs share, if it is another one now. True: Typt looks different from here on.
pub fn follow() -> bool {
    let written = kit::written();
    if WRITTEN.swap(written, Relaxed) == written {
        return false;
    }
    let mut own = own();
    if !own.take() {
        return false;
    }
    settings::change(|s| s.kit = own);
    settings::save();
    true
}

/// The settings are other ones now, from a backup or as they were in the beginning: looks at the shared style anew, and
/// there is nothing to go back to.
pub fn fresh() {
    WRITTEN.store(0, Relaxed);
    BEFORE.lock().unwrap().clear();
    *PULLED.lock().unwrap() = None;
    follow();
}

/// A style chosen in Typt itself: its name, or a colour from the wheel (`Some(None)`: the style's own), or light and
/// dark. `keep`: write it down; not while a colour is still being pulled over the wheel.
pub fn choose(look: Option<&str>, colour: Option<Option<u32>>, dark: Option<Option<bool>>, keep: bool) {
    let (colour, dark) = (colour.unwrap_or(own().colour), dark.unwrap_or(own().dark));
    change(keep, |own| match look {
        Some(name) => own.chose(name, colour, dark, false),
        None => own.tuned(colour, dark, false), // one that someone made stays, with another colour
    });
}

/// One that someone made, by its name.
pub fn choose_made(name: &str) {
    if let Some(made) = kit::saved().into_iter().find(|m| m.name == name) {
        change(true, |own| own.chose_made(&made, false));
    }
}

fn change(keep: bool, how: impl FnOnce(&mut Own)) {
    let mut own = own();
    let was = own.clone();
    how(&mut own);
    let before = PULLED.lock().unwrap().take().unwrap_or(was);
    if !keep {
        *PULLED.lock().unwrap() = Some(before);
    } else if (&before.look, before.colour, before.dark, &before.made) != (&own.look, own.colour, own.dark, &own.made) {
        let mut all = BEFORE.lock().unwrap();
        all.push(before);
        if all.len() > 20 {
            all.remove(0);
        }
    }
    settings::change(|s| s.kit = own);
    if keep {
        settings::save();
    }
}

/// Takes the last choice back: the style, its colour, light or dark, and whether Typt went with the others.
pub fn undo() {
    let Some(before) = BEFORE.lock().unwrap().pop() else { return };
    settings::change(|s| s.kit = before);
    settings::save();
}

/// "Make it universal": Dockt, Kept and Snipt take Typt's style.
pub fn universal() {
    let mut own = own();
    own.universal("Typt");
    WRITTEN.store(kit::written(), Relaxed);
    settings::change(|s| s.kit = own);
    settings::save();
}
