//! Apps: everything in the Start menu, Store apps included, and the icons of apps and files.
use crate::base::*;
use crate::pictures;
use std::collections::BTreeSet;
use std::sync::atomic::{AtomicBool, Ordering::Relaxed};
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Gdi::DeleteObject;
use windows::Win32::UI::Shell::*;
use windows::core::*;

/// Whether the list the page has was made with Kept in place of File Explorer.
static WITH_KEPT: AtomicBool = AtomicBool::new(false);

fn kept_instead() -> bool {
    reg_text("Software\\Kept", "Program").is_some_and(|p| std::path::Path::new(&p).is_file())
}

/// Kept took the place of File Explorer, or gave it back, since the list was made: it is out of date.
pub fn outdated() -> bool {
    WITH_KEPT.load(Relaxed) != kept_instead()
}

/// A link that removes a program, and not a program for removing others, such as Revo Uninstaller.
pub fn only_removes(name: &str) -> bool {
    let name = name.trim().to_lowercase();
    name.contains("uninstall") && (name.starts_with("uninstall") || !name.contains("uninstaller")) || name.starts_with("إلغاء تثبيت") || name.starts_with("إزالة تثبيت")
}

/// Sends the page the list, and remembers it: only these may be started.
pub fn list() {
    let mut ids = BTreeSet::new();
    // folders open in Kept: File Explorer would open Kept too, so only Kept is offered
    let kept = kept_instead();
    WITH_KEPT.store(kept, Relaxed);
    let mut js = String::from("{\"type\":\"apps\",\"list\":[");
    unsafe {
        let Ok(folder) = SHCreateItemFromParsingName::<_, _, IShellItem>(w!("shell:AppsFolder"), None) else { return };
        if let Ok(all) = folder.BindToHandler::<_, IEnumShellItems>(None, &BHID_EnumItems) {
            loop {
                let mut one = [None];
                if all.Next(&mut one, None).is_err() {
                    break;
                }
                let Some(item) = one[0].take() else { break };
                let (Ok(name), Ok(id)) = (item.GetDisplayName(SIGDN_NORMALDISPLAY), item.GetDisplayName(SIGDN_PARENTRELATIVEPARSING)) else { continue };
                let (name, id) = (owned(name), owned(id));
                let document = [".txt", ".html", ".htm", ".url", ".chm", ".pdf", ".rtf"].iter().any(|x| id.rfind('.').is_some_and(|dot| id[dot..].eq_ignore_ascii_case(x)));
                if !document && !(kept && id.eq_ignore_ascii_case("Microsoft.Windows.Explorer")) && !only_removes(&name) && !id.starts_with("http") && ids.insert(id.clone()) {
                    js += &format!("{}[{},{}]", if ids.len() > 1 { "," } else { "" }, json(&id), json(&name));
                }
            }
        }
    }
    known().apps = ids;
    to_page(js + "]}");
}

/// The icon of an app or of a file, as a PNG for the page.
pub fn send_icon(id: &str, app: bool) {
    let path = if app { format!("shell:AppsFolder\\{id}") } else { id.to_string() };
    let png = unsafe {
        (|| -> Result<Vec<u8>> {
            let maker: IShellItemImageFactory = SHCreateItemFromParsingName(&h(&path), None)?;
            let bitmap = maker.GetImage(SIZE { cx: 48, cy: 48 }, SIIGBF_ICONONLY)?;
            let png = pictures::png_of(bitmap);
            _ = DeleteObject(bitmap.into());
            Ok(png)
        })()
        .unwrap_or_default()
    };
    if !png.is_empty() {
        to_page(format!("{{\"type\":\"icon\",\"id\":{},\"png\":\"{}\"}}", json(id), base64(&png)));
    }
}
