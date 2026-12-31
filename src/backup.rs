//! The settings kept in a file of their own in Documents, brought back from there, or as they were in the beginning.
//! The same in Dockt, Kept and Snipt. The page keeps a few settings itself: it hands them over as one line of JSON.
use crate::base::*;
use crate::settings;
use windows::Win32::System::SystemInformation::GetLocalTime;
use windows::Win32::System::WindowsProgramming::WritePrivateProfileStringW;
use windows::Win32::UI::Shell::{FOLDERID_Documents, FOLDERID_Downloads, KF_FLAG_DEFAULT, SHGetKnownFolderPath};
use windows::core::{GUID, w};

const NAME: &str = "Typt backup ";
/// What belongs to this PC and this copy of Typt, and does not travel with the settings.
const OWN: [&str; 5] = ["ran", "snipt", "kit_style_seen", "language_seen", "language"];

fn known(folder: &GUID) -> Option<String> {
    // Only the tests set this, so that they never touch someone's own Documents.
    if std::env::var_os("TYPT_FOLDER").is_some() {
        return Some(settings::folder().to_string());
    }
    unsafe {
        let path = SHGetKnownFolderPath(folder, KF_FLAG_DEFAULT, None).ok()?;
        let said = path.to_string().ok();
        windows::Win32::System::Com::CoTaskMemFree(Some(path.0 as *const _));
        said
    }
}

/// The settings by their names in the file, as they are now.
fn now() -> Vec<(String, String)> {
    settings::lines(&settings::get()).into_iter().filter(|(name, _)| !OWN.contains(&name.as_str())).collect()
}

/// A backup as it is read: the settings, what the page keeps, and the text shortcuts.
#[derive(Debug, PartialEq, Default)]
pub struct Kept {
    pub lines: Vec<(String, String)>,
    pub page: String,
    pub texts: String,
}

pub fn read(text: &str) -> Option<Kept> {
    let mut lines = text.trim_start_matches('\u{FEFF}').lines();
    if lines.next()?.trim() != "[typt]" {
        return None;
    }
    let mut kept = Kept::default();
    for (name, value) in lines.filter_map(|l| l.split_once('=')) {
        match name.trim() {
            "page" => kept.page = value.trim().into(),
            "texts" => kept.texts = value.trim().into(),
            name if !OWN.contains(&name) => kept.lines.push((name.into(), value.trim().into())),
            _ => {}
        }
    }
    Some(kept)
}

/// Keeps the settings in Documents. True: they are there.
pub fn save(page: &str) -> bool {
    let Some(folder) = known(&FOLDERID_Documents) else { return false };
    let t = unsafe { GetLocalTime() };
    let mut out = String::from("\u{FEFF}[typt]\r\n");
    for (name, value) in now() {
        out += &format!("{name}={value}\r\n");
    }
    let texts = std::fs::read_to_string(crate::files::keep_file("texts")).unwrap_or_default();
    for (name, value) in [("page", page), ("texts", &texts)] {
        if value.starts_with('{') && !value.contains(['\r', '\n']) {
            out += &format!("{name}={value}\r\n");
        }
    }
    write_all(&format!("{folder}\\{NAME}{:04}-{:02}-{:02} {:02}.{:02}.{:02}.ini", t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond), out.as_bytes())
}

/// The newest backup in Documents or Downloads.
pub fn newest() -> Option<String> {
    [&FOLDERID_Documents, &FOLDERID_Downloads]
        .into_iter()
        .filter_map(known)
        .filter_map(|folder| std::fs::read_dir(folder).ok())
        .flat_map(|all| all.flatten())
        .map(|e| e.path())
        .filter(|p| p.file_name().and_then(|n| n.to_str()).is_some_and(|n| n.starts_with(NAME) && n.ends_with(".ini")))
        .max_by_key(|p| p.file_name().map(|n| n.to_owned()))
        .and_then(|p| p.into_os_string().into_string().ok())
}

/// Brings a backup back. What the page kept is handed on to it.
pub fn bring(from: &str) -> Option<Kept> {
    let kept = read(&std::fs::read_to_string(from).ok()?)?;
    let file = h(&settings::file());
    for (name, value) in &kept.lines {
        unsafe { _ = WritePrivateProfileStringW(w!("bar"), &h(name), &h(value), &file) };
    }
    settings::load();
    if !kept.texts.is_empty() {
        _ = write_all(&crate::files::keep_file("texts"), kept.texts.as_bytes());
    }
    Some(kept)
}

/// Every setting as it was in the beginning, after a backup. The language, the choice of versions, the text shortcuts and
/// what Typt learned stay.
pub fn reset(page: &str) -> bool {
    if !save(page) {
        return false;
    }
    let now = settings::get();
    settings::change(|s| *s = settings::Settings { early: now.early, snipt: now.snipt, language: now.language, language_seen: now.language_seen, ran: now.ran, ..Default::default() });
    settings::save();
    true
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_backup_leaves_out_what_belongs_to_this_pc() {
        let kept = read("\u{FEFF}[typt]\r\nmod=4\r\nsnipt=C:\\x.exe\r\nran=1.0\r\npage={\"a\":1}\r\ntexts={\"tnx\":\"a=b\"}\r\n").unwrap();
        assert_eq!(kept, Kept { lines: vec![("mod".into(), "4".into())], page: "{\"a\":1}".into(), texts: "{\"tnx\":\"a=b\"}".into() });
        assert!(read("[snipt]\r\nmod=4").is_none() && read("").is_none());
    }
}
