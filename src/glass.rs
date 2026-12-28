//! Liquid glass behind the bar. Windows can blur what is behind a window, but not bend it, so for this one style Typt
//! looks at the screen just before the bar comes, and draws the sheet itself (`lens.rs`) for every size the bar has
//! while it opens. The picture stays in memory, only for as long as the bar needs it, and is never kept or sent.
//! What moves behind the open bar is therefore seen as it was when the bar came.
use crate::lens::{self, Behind};
use std::sync::Mutex;
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Gdi::*;
use windows::Win32::UI::WindowsAndMessaging::*;

struct Shot {
    at: RECT,
    scale: f32,
    px: Vec<u32>,
    behind: Option<Behind>,
    /// The size and place that is on the screen now, and whether it is dark.
    drawn: Option<(RECT, bool)>,
}
static SHOT: Mutex<Option<Shot>> = Mutex::new(None);

/// Is the chosen style the one of liquid glass, and may windows be seen through?
pub fn on() -> bool {
    let t = crate::style::look();
    t.glass && t.back == 8
}

pub fn round(scale: f32) -> f32 {
    crate::kit::PANEL * scale
}

/// A picture `w` by `h` in memory that Windows can draw into, handed to `with` together with its pixels.
unsafe fn canvas(w: i32, h: i32, with: impl FnOnce(HDC, &mut [u32])) {
    unsafe {
        let info = BITMAPINFO { bmiHeader: BITMAPINFOHEADER { biSize: size_of::<BITMAPINFOHEADER>() as u32, biWidth: w, biHeight: -h, biPlanes: 1, biBitCount: 32, ..Default::default() }, ..Default::default() };
        let mut bits = std::ptr::null_mut();
        let dc = CreateCompatibleDC(None);
        if let Ok(picture) = CreateDIBSection(Some(dc), &info, DIB_RGB_COLORS, &mut bits, None, 0) {
            let before = SelectObject(dc, picture.into());
            if !bits.is_null() {
                with(dc, std::slice::from_raw_parts_mut(bits as *mut u32, (w * h) as usize));
            }
            SelectObject(dc, before);
            _ = DeleteObject(picture.into());
        }
        _ = DeleteDC(dc);
    }
}

/// Looks at this part of the screen. The bar must not be on it.
pub fn look(at: &RECT, scale: f32) {
    let (w, h) = (at.right - at.left, at.bottom - at.top);
    if w <= 0 || h <= 0 || w > 8000 || h > 8000 {
        return;
    }
    let mut px = Vec::new();
    unsafe {
        let screen = GetDC(None);
        canvas(w, h, |dc, bits| {
            if BitBlt(dc, 0, 0, w, h, Some(screen), at.left, at.top, SRCCOPY).is_ok() {
                _ = GdiFlush();
                px = bits.iter().map(|p| p & 0xFFFFFF).collect();
            }
        });
        ReleaseDC(None, screen);
    }
    *SHOT.lock().unwrap() = if px.is_empty() { None } else { Some(Shot { at: *at, scale, px, behind: None, drawn: None }) };
}

/// Puts the sheet at `r` on the screen, in the window `back`. False when the screen could not be looked at.
pub fn show(back: HWND, r: &RECT) -> bool {
    let mut shot = SHOT.lock().unwrap();
    let Some(shot) = shot.as_mut() else { return false };
    let (w, h) = (r.right - r.left, r.bottom - r.top);
    if w <= 0 || h <= 0 {
        return false;
    }
    let look = crate::style::look();
    if shot.drawn == Some((*r, look.dark)) {
        return true;
    }
    if shot.behind.is_none() {
        let (w, h) = ((shot.at.right - shot.at.left) as usize, (shot.at.bottom - shot.at.top) as usize);
        shot.behind = Some(Behind::new(std::mem::take(&mut shot.px), w, h, shot.scale));
    }
    let Some(behind) = &shot.behind else { return false };
    let sheet = behind.sheet((r.left - shot.at.left, r.top - shot.at.top), (w as usize, h as usize), round(shot.scale), &look, false);
    let mut done = false;
    unsafe {
        canvas(w, h, |dc, bits| {
            bits.copy_from_slice(&sheet);
            let mix = BLENDFUNCTION { BlendOp: AC_SRC_OVER as u8, BlendFlags: 0, SourceConstantAlpha: 255, AlphaFormat: AC_SRC_ALPHA as u8 };
            let (to, size, from) = (POINT { x: r.left, y: r.top }, SIZE { cx: w, cy: h }, POINT::default());
            done = UpdateLayeredWindow(back, None, Some(&to), Some(&size), Some(dc), Some(&from), COLORREF(0), Some(&mix), ULW_ALPHA).is_ok();
        });
    }
    if done {
        shot.drawn = Some((*r, look.dark));
    }
    done
}

/// Forgets the screen: the bar has gone.
pub fn forget() {
    *SHOT.lock().unwrap() = None;
}

/// The window behind the bar draws itself (liquid glass), or lets Windows blur (the other glass styles).
pub fn own(back: HWND, own: bool) {
    unsafe {
        let style = GetWindowLongPtrW(back, GWL_EXSTYLE);
        let layered = WS_EX_LAYERED.0 as isize;
        if (style & layered != 0) == own {
            return;
        }
        SetWindowLongPtrW(back, GWL_EXSTYLE, if own { style | layered } else { style & !layered });
        // its corners are drawn, or cut by Windows as before
        let corners = if own { 1i32 } else { 2 };
        _ = windows::Win32::Graphics::Dwm::DwmSetWindowAttribute(back, windows::Win32::Graphics::Dwm::DWMWA_WINDOW_CORNER_PREFERENCE, &corners as *const _ as *const _, 4);
    }
    if let Some(shot) = SHOT.lock().unwrap().as_mut() {
        shot.drawn = None;
    }
}

/// The outline of the sheet, for the window with the page: clicks beside it reach what is behind.
pub fn outline(top: i32, width: i32, height: i32, scale: f32) -> HRGN {
    let cut = lens::cut(width.max(0) as usize, height.max(0) as usize, round(scale));
    unsafe {
        let all = CreateRectRgn(0, 0, 0, 0);
        let mut y = 0;
        while y < cut.len() {
            // rows that are cut in as far as each other are one piece
            let many = cut[y..].iter().take_while(|c| **c == cut[y]).count();
            let piece = CreateRectRgn(cut[y] as i32, top + y as i32, width - cut[y] as i32, top + (y + many) as i32);
            CombineRgn(Some(all), Some(all), Some(piece), RGN_OR);
            _ = DeleteObject(piece.into());
            y += many;
        }
        all
    }
}
