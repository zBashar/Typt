//! What the page is told about the style: plain text made from plain numbers, so that it can be made and looked at
//! anywhere, also where there is no Windows.
use crate::kit::{self, Own, Shape, Tint, Tints};

/// The colour Windows lays over the blurred desktop behind the bar: alpha, blue, green, red. One flat colour for
/// whatever may be there, so as much of it as the words need over the worst.
pub fn pane(t: &Tints) -> u32 {
    let c = crate::lens::flat(t);
    ((c.a * 255.).round() as u32) << 24 | (c.rgb & 255) << 16 | (c.rgb & 0xFF00) | c.rgb >> 16
}

fn css(c: Tint) -> String {
    if c.a >= 0.999 {
        format!("#{:06X}", c.rgb)
    } else {
        format!("rgba({},{},{},{:.3})", c.rgb >> 16, c.rgb >> 8 & 255, c.rgb & 255, c.a)
    }
}

/// The name of a shape as the page knows it.
fn shape(s: Shape) -> &'static str {
    match s {
        Shape::Windows => "windows",
        Shape::Mac => "mac",
        Shape::Liquid => "liquid",
        Shape::Aero => "aero",
        Shape::Clear => "clear",
        Shape::Linux => "linux",
        Shape::Kashkool => "kashkool",
        Shape::Frosted => "frosted",
    }
}

/// What the page needs to wear the style and to offer the others: one message. `chosen`: the style that stays when
/// the one worn is only tried on; `back`: the one an undo returns to, or nothing.
pub fn message(own: &Own, t: &Tints, windows_dark: bool, chosen: &str, back: &str) -> String {
    let solid = |rgb: u32| Tint { rgb, a: 1. };
    let none = Tint { rgb: 0, a: 0. };
    let ink = if t.dark { 0xFFFFFF } else { 0 };
    let of_ink = |a: f32| Tint { rgb: ink, a };
    let flat = t.shape == Shape::Kashkool;
    let style = own.style();
    // what the rows are read on, as one solid colour
    let under = t.under();
    let vars = [
        ("--bg", solid(t.base)),
        ("--panel", solid(under)),
        ("--raise", solid(of_ink(0.11).over(under))),
        ("--ink", solid(t.text.over(under))),
        ("--muted", if t.glass { t.dim } else { solid(t.dim.over(under)) }),
        ("--accent", solid(t.accent)),
        ("--accent-ink", solid(t.on_accent)),
        ("--accent-edge", solid(t.accent_edge)),
        ("--accent-text", solid(t.accent_text)),
        ("--hair", t.field_line),
        ("--edge", if t.back == 8 { none } else { t.panel_line }),
        ("--line", if flat { solid(t.line.over(under)) } else { t.line }),
        ("--fill", t.card),
        ("--field", t.field),
        ("--lit", t.hover),
        ("--press", t.press),
        ("--sel", t.selected),
        ("--on-sel", solid(t.on_selected)),
        // the ground of the bar: the program lays the glass, the page only what is solid
        ("--veil", if t.glass { none } else { solid(t.sheet) }),
        ("--page", t.page),
        ("--film", t.film),
        ("--title", t.title),
        ("--stripe", t.stripe),
        ("--grid", t.grid),
    ];
    let vars: Vec<String> = vars.iter().map(|(name, c)| format!("\"{name}\":\"{}\"", css(*c))).collect();
    let [panel, row, card] = style.corners;
    let sizes = format!(",\"--r1\":\"{}px\",\"--r2\":\"{row}px\",\"--r3\":\"{card}px\"", row.min(6.));
    let looks: Vec<String> = kit::STYLES.iter().map(|s| format!("\"{}\"", s.name)).collect();
    // a little picture of each style for choosing: its ground, colour, words and line, its corners and its shape
    let cards: Vec<String> = kit::STYLES
        .iter()
        .map(|s| {
            let t = kit::tints(&Own { look: s.name.into(), ..own.clone() }, windows_dark, (0x005FB8, 0x60CDFF), true);
            let under = t.under();
            format!(
                "[\"#{under:06X}\",\"#{:06X}\",\"#{:06X}\",\"#{:06X}\",{},{},\"{}\",\"#{:06X}\",\"#{:06X}\"]",
                t.accent,
                t.text.over(under),
                t.panel_line.over(under),
                s.corners[0].min(15.),
                s.edge,
                shape(s.shape),
                t.sheet,
                t.accent_edge
            )
        })
        .collect();
    let shade = match own.dark { None => "auto", Some(true) => "dark", Some(false) => "light" };
    let colour = own.colour.map(|c| format!("#{c:06X}")).unwrap_or_default();
    // `tone` and `tones` are for a page from before the wheel
    format!(
        "{{\"type\":\"style\",\"look\":\"{}\",\"chosen\":\"{chosen}\",\"back\":\"{back}\",\"shape\":\"{}\",\"r\":{panel},\"tone\":0,\"tones\":[\"\"],\"colour\":\"{colour}\",\"worn\":\"#{:06X}\",\"shade\":\"{shade}\",\"dark\":{},\"follow\":{},\"flat\":{flat},\"glass\":{},\"lens\":{},\"looks\":[{}],\"cards\":[{}],\"vars\":{{{}{sizes}}}}}",
        style.name,
        shape(style.shape),
        t.accent,
        t.dark,
        own.follow,
        t.glass && t.back != 5,
        t.glass && t.back == 8,
        looks.join(","),
        cards.join(","),
        vars.join(",")
    )
}
