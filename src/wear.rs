//! What the page is told about the style: plain text made from plain numbers, so that it can be made and looked at
//! anywhere, also where there is no Windows.
use crate::kit::{self, Own, Shape, Tint, Tints};

/// The colour Windows lays over the blurred desktop behind the bar: alpha, blue, green, red.
pub fn pane(t: &Tints) -> u32 {
    let much = (t.pane.a.max(0.45) * 255.).round() as u32;
    let c = t.pane.rgb;
    much << 24 | (c & 255) << 16 | (c & 0xFF00) | c >> 16
}

fn css(c: Tint) -> String {
    if c.a >= 0.999 {
        format!("#{:06X}", c.rgb)
    } else {
        format!("rgba({},{},{},{:.3})", c.rgb >> 16, c.rgb >> 8 & 255, c.rgb & 255, c.a)
    }
}

/// What the page needs to wear the style and to offer the others: one message. `windows_dark`: a style that is chosen
/// starts light or dark as it is meant, and most go with Windows.
pub fn message(own: &Own, t: &Tints, windows_dark: bool) -> String {
    let solid = |rgb: u32| Tint { rgb, a: 1. };
    let ink = if t.dark { 0xFFFFFF } else { 0 };
    let of_ink = |a: f32| Tint { rgb: ink, a };
    let flat = t.shape == Shape::Kashkool;
    // what the words stand on, as one solid colour
    let under = if t.glass { t.ground } else { t.sheet };
    let mut vars = vec![
        ("--bg", solid(if t.glass { t.ground } else { t.base })),
        ("--panel", solid(under)),
        ("--raise", solid(of_ink(0.11).over(under))),
        ("--ink", solid(t.text.over(under))),
        ("--muted", if t.glass { t.dim } else { solid(t.dim.over(under)) }),
        ("--accent", solid(t.accent)),
        ("--accent-ink", solid(t.on_accent)),
        ("--hair", of_ink(if flat { 0.2 } else { 0.14 })),
    ];
    if !flat {
        vars.extend([
            ("--edge", if t.glass { t.panel_line } else { of_ink(0.14) }),
            ("--line", of_ink(if t.dark { 0.1 } else { 0.12 })),
            ("--fill", of_ink(if t.dark { 0.08 } else { 0.06 })),
            // Windows lays most of the pane's colour over the desktop; the page adds the rest
            ("--veil", if t.glass { Tint { rgb: t.pane.rgb, a: 0.2 } } else { solid(t.sheet) }),
        ]);
    }
    // liquid glass is drawn by the program, edge and all: the page lays nothing over it but shades and light
    let lens = t.glass && t.back == 8;
    if lens {
        let none = Tint { rgb: 0, a: 0. };
        vars.extend([("--edge", none), ("--veil", none), ("--line", t.line), ("--fill", t.card), ("--lit", t.hover), ("--press", t.press)]);
        let mut seen = std::collections::HashSet::new();
        vars = vars.into_iter().rev().filter(|v| seen.insert(v.0)).collect();
        vars.reverse();
    }
    let vars: Vec<String> = vars.iter().map(|(name, c)| format!("\"{name}\":\"{}\"", css(*c))).collect();
    let sizes = if flat { String::new() } else { format!(",\"--r1\":\"{}px\",\"--r2\":\"{}px\"", kit::CHIP, t.radius.clamp(4., 12.)) };
    let looks: Vec<String> = kit::STYLES.iter().map(|s| format!("\"{}\"", s.name)).collect();
    // a little picture of each style for choosing: its ground, its main colour and its words
    let cards: Vec<String> = kit::STYLES
        .iter()
        .map(|s| {
            let t = kit::tints(&Own { look: s.name.into(), dark: None, ..Own::default() }, windows_dark, (0x005FB8, 0x60CDFF), true, None);
            format!("[\"#{:06X}\",\"#{:06X}\",\"#{:06X}\"]", if t.glass { t.ground } else { t.sheet }, t.accent, t.text.over(if t.glass { t.ground } else { t.sheet }))
        })
        .collect();
    let tones: Vec<String> = kit::TONES.iter().map(|p| if *p == 0 { "\"\"".to_string() } else { format!("\"#{:06X}\"", kit::PALETTES[*p].1[if t.dark { 5 } else { 4 }]) }).collect();
    let shade = match own.dark { None => "auto", Some(true) => "dark", Some(false) => "light" };
    format!(
        "{{\"type\":\"style\",\"look\":\"{}\",\"tone\":{},\"shade\":\"{shade}\",\"dark\":{},\"follow\":{},\"flat\":{flat},\"glass\":{},\"lens\":{lens},\"looks\":[{}],\"cards\":[{}],\"tones\":[{}],\"vars\":{{{}{sizes}}}}}",
        own.style().name,
        kit::TONES.iter().position(|p| *p == own.tone).unwrap_or(0),
        t.dark,
        own.follow,
        t.glass,
        looks.join(","),
        cards.join(","),
        tones.join(","),
        vars.join(",")
    )
}
