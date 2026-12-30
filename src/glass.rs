//! Liquid and frosted glass behind the bar. Windows can blur what is behind a window, but not bend it, nor
//! give it a grain or rounder corners than its own, so for these two styles Typt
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
    /// The size and place that is on the screen now, and what the pane is made of.
    drawn: Option<(RECT, u32)>,
    /// The whole of it as frosted glass, and for which colours that was made.
    milk: Option<(u32, Vec<u32>)>,
}
static SHOT: Mutex<Option<Shot>> = Mutex::new(None);

/// Is the chosen style one that is drawn here, and may windows be seen through?
pub fn on() -> bool {
    let t = crate::style::look();
    // Windows blurs by an amount of its own, so what someone made is drawn here too
    t.glass && (t.back == 8 || t.back == 4 || t.back != 5 && crate::style::made())
}

pub fn round(scale: f32) -> f32 {
    crate::style::look().panel_radius * scale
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
    *SHOT.lock().unwrap() = if px.is_empty() { None } else { Some(Shot { at: *at, scale, px, behind: None, drawn: None, milk: None }) };
}

/// Frosted glass: what is behind, far out of focus, under the pane of the style and with its grain.
fn frost(px: &[u32], w: usize, h: usize, scale: f32, look: &crate::kit::Tints) -> Vec<u32> {
    // a quarter of the size is plenty for what is out of focus
    const SMALL: usize = 4;
    let (sw, sh) = (w.div_ceil(SMALL), h.div_ceil(SMALL));
    let mut small = vec![[0f32; 3]; sw * sh];
    for (i, to) in small.iter_mut().enumerate() {
        let (x0, y0) = (i % sw * SMALL, i / sw * SMALL);
        let mut n = 0.;
        for y in y0..(y0 + SMALL).min(h) {
            for x in x0..(x0 + SMALL).min(w) {
                let p = px[y * w + x];
                for (c, to) in to.iter_mut().enumerate() {
                    *to += (p >> (16 - 8 * c) & 255) as f32;
                }
                n += 1.;
            }
        }
        *to = to.map(|c| c / n);
    }
    // three passes each way come close to the soft blur of a lens
    let reach = ((look.blur as f32 * scale / 7.).round() as usize).max(1);
    let pass = |from: &[[f32; 3]], w: usize, h: usize| {
        // blurs along the rows and hands the picture back turned, so that two passes do both ways
        let mut to = vec![[0f32; 3]; w * h];
        for y in 0..h {
            let row = &from[y * w..(y + 1) * w];
            let at = |x: isize| row[x.clamp(0, w as isize - 1) as usize];
            let mut sum = [0f32; 3];
            for x in -(reach as isize)..=reach as isize {
                (0..3).for_each(|c| sum[c] += at(x)[c]);
            }
            for x in 0..w as isize {
                to[x as usize * h + y] = sum.map(|c| c / (2 * reach + 1) as f32);
                (0..3).for_each(|c| sum[c] += at(x + reach as isize + 1)[c] - at(x - reach as isize)[c]);
            }
        }
        to
    };
    for _ in 0..3 {
        small = pass(&pass(&small, sw, sh), sh, sw);
    }
    let veils: Vec<f32> = (0..=256).map(|v: u32| look.veil(v.min(255) * 0x010101)).collect();
    let pane = [16, 8, 0].map(|s| (look.pane.rgb >> s & 255) as f32);
    for p in &mut small {
        let grey = p[0] * 0.3 + p[1] * 0.59 + p[2] * 0.11;
        let much = veils[grey as usize] + (veils[grey as usize + 1] - veils[grey as usize]) * grey.fract();
        for c in 0..3 {
            let vivid = (grey + (p[c] - grey) * crate::kit::VIVID).clamp(0., 255.);
            p[c] = vivid + (pane[c] - vivid) * much;
        }
    }
    let grain = crate::style::grain();
    let speck = scale.round().max(1.) as u32;
    let mut out = Vec::with_capacity(w * h);
    for y in 0..h {
        let fy = ((y as f32 + 0.5) / SMALL as f32 - 0.5).clamp(0., sh as f32 - 1.);
        let (y0, y1) = (fy as usize * sw, (fy as usize + 1).min(sh - 1) * sw);
        for x in 0..w {
            let fx = ((x as f32 + 0.5) / SMALL as f32 - 0.5).clamp(0., sw as f32 - 1.);
            let (x0, x1) = (fx as usize, (fx as usize + 1).min(sw - 1));
            let (tx, ty) = (fx.fract(), fy.fract());
            let speck = crate::kit::grain(x as u32 / speck, y as u32 / speck, grain) as f32;
            let mut p = 0;
            for c in 0..3 {
                let top = small[y0 + x0][c] * (1. - tx) + small[y0 + x1][c] * tx;
                let low = small[y1 + x0][c] * (1. - tx) + small[y1 + x1][c] * tx;
                p = p << 8 | (top * (1. - ty) + low * ty + speck).round().clamp(0., 255.) as u32;
            }
            out.push(p);
        }
    }
    out
}

/// The piece of `all` at `from`, with round corners and nothing outside them.
fn cut_from(all: &[u32], w: usize, h: usize, from: (i32, i32), size: (usize, usize), round: f32) -> Vec<u32> {
    let mut out = Vec::with_capacity(size.0 * size.1);
    let round = round.min(size.1 as f32 / 2.);
    for y in 0..size.1 {
        for x in 0..size.0 {
            let at = ((from.0 + x as i32).clamp(0, w as i32 - 1) as usize, (from.1 + y as i32).clamp(0, h as i32 - 1) as usize);
            let p = all[at.1 * w + at.0];
            let near = |v: usize, all: usize| (round - 0.5 - (v.min(all - 1 - v) as f32)).max(0.);
            let a = (round + 0.5 - near(x, size.0).hypot(near(y, size.1))).clamp(0., 1.);
            let part = |s: u32| (((p >> s & 255) as f32 * a).round() as u32) << s;
            out.push(((a * 255.).round() as u32) << 24 | part(16) | part(8) | part(0));
        }
    }
    out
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
    let made = (look.back as u32) << 24 ^ look.pane.rgb ^ look.pane.a.to_bits().rotate_left(7) ^ (look.blur as u32) << 16 ^ crate::style::grain().to_bits().rotate_left(3) ^ look.panel_radius.to_bits().rotate_left(11);
    if shot.drawn == Some((*r, made)) {
        return true;
    }
    let (all_w, all_h) = ((shot.at.right - shot.at.left) as usize, (shot.at.bottom - shot.at.top) as usize);
    let from = (r.left - shot.at.left, r.top - shot.at.top);
    let sheet = if look.back == 4 {
        if shot.milk.as_ref().is_none_or(|m| m.0 != made) {
            shot.milk = Some((made, frost(&shot.px, all_w, all_h, shot.scale, &look)));
        }
        let Some((_, milk)) = &shot.milk else { return false };
        cut_from(milk, all_w, all_h, from, (w as usize, h as usize), round(shot.scale))
    } else {
        let behind = shot.behind.get_or_insert_with(|| Behind::new(shot.px.clone(), all_w, all_h, shot.scale));
        behind.sheet(from, (w as usize, h as usize), round(shot.scale), &look, false)
    };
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
        shot.drawn = Some((*r, made));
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
    let round = round(scale).min(height as f32 / 2.);
    let cut: Vec<usize> = if crate::style::look().back == 8 {
        lens::cut(width.max(0) as usize, height.max(0) as usize, round)
    } else {
        let deep = |y: i32| (round - (y.min(height - 1 - y) as f32 + 0.5)).max(0.);
        (0..height.max(0)).map(|y| (round - (round * round - deep(y).powi(2)).max(0.).sqrt()) as usize).collect()
    };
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
