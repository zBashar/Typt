//! What the page is told about the style: plain text made from plain numbers, so that it can be made and looked at
//! anywhere, also where there is no Windows.
use crate::kit::{self, Made, Own, Shape, Tint, Tints};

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

/// The name of a style for the page. One that Dockt handed over before it was saved there has none yet: a space, which
/// the page shows as "Unnamed".
pub fn called(name: &str) -> &str {
    if name.trim().is_empty() { " " } else { name }
}

/// Words someone typed, safe between quotes.
pub fn quoted(words: &str) -> String {
    let safe: String = words.chars().filter(|c| !c.is_control()).map(|c| if c == '"' || c == '\\' { format!("\\{c}") } else { c.to_string() }).collect();
    format!("\"{safe}\"")
}

/// A little picture of a style for choosing: its ground, colour, words and line, its corners and its shape.
fn small_picture(own: &Own, windows_dark: bool) -> String {
    let (s, t) = (own.style(), kit::tints(own, windows_dark, (0x005FB8, 0x60CDFF), true));
    let under = t.under();
    format!(
        "[\"#{under:06X}\",\"#{:06X}\",\"#{:06X}\",\"#{:06X}\",{},{},\"{}\",\"#{:06X}\",\"#{:06X}\",\"{}\"]",
        t.accent,
        t.text.over(under),
        t.panel_line.over(under),
        s.corners[0].min(15.),
        s.edge,
        shape(s.shape),
        t.sheet,
        t.accent_edge,
        drawn(own, &t)
    )
}

/// The picture on the tile of a style (`little.rs`), as SVG without a double quote or a backslash in it.
fn drawn(own: &Own, t: &Tints) -> String {
    let (wide, high) = (148., 62.);
    let (all, letters) = crate::little::picture(own, t, wide, high);
    let mut out = format!("<svg viewBox='0 0 {wide} {high}' aria-hidden='true'>");
    for (i, p) in all.iter().enumerate() {
        let fill = if p.from == p.to {
            css(p.from)
        } else {
            // the names are the same in every picture, so they say what they are made of
            let name = format!("k{i}-{:x}{:x}{:x}{:x}", p.from.rgb, p.to.rgb, (p.from.a * 99.) as u32, (p.to.a * 99.) as u32);
            out += &format!("<linearGradient id='{name}' x2='1' y2='1'><stop stop-color='{}'/><stop offset='1' stop-color='{}'/></linearGradient>", css(p.from), css(p.to));
            format!("url(#{name})")
        };
        out += &format!("<rect x='{:.1}' y='{:.1}' width='{:.1}' height='{:.1}' rx='{:.1}' fill='{fill}'/>", p.l, p.t, p.r - p.l, p.b - p.t, p.round);
        if p.thick > 0. && p.line.a > 0. {
            let half = p.thick / 2.;
            out += &format!("<rect x='{:.2}' y='{:.2}' width='{:.2}' height='{:.2}' rx='{:.1}' fill='none' stroke='{}' stroke-width='{:.2}'/>", p.l + half, p.t + half, p.r - p.l - p.thick, p.b - p.t - p.thick, (p.round - half).max(0.), css(p.line), p.thick);
        }
    }
    let font = if letters.mono { "Consolas,monospace" } else { "Segoe UI,sans-serif" };
    out + &format!("<text x='{:.1}' y='{:.1}' font-family='{font}' font-size='{:.1}' font-weight='600' fill='#{:06X}'>Aa</text></svg>", letters.x, letters.y, letters.size, letters.ink)
}

/// What the page needs to wear the style and to offer the others: one message. `back`: the one an undo returns to, or
/// nothing. `saved`: the ones someone made.
pub fn message(own: &Own, t: &Tints, windows_dark: bool, back: &str, saved: &[Made]) -> String {
    let solid = |rgb: u32| Tint { rgb, a: 1. };
    let none = Tint { rgb: 0, a: 0. };
    let ink = if t.dark { 0xFFFFFF } else { 0 };
    let of_ink = |a: f32| Tint { rgb: ink, a };
    let flat = t.shape == Shape::Kashkool && !t.glass;
    let style = own.style();
    // what the rows are read on, as one solid colour
    let under = t.under();
    // Frosted has no line around it, and the light bar was lost over a light window; one who made a style without a line keeps it so
    let bare = t.shape == Shape::Frosted && t.panel_line.a <= 0. && own.worn().is_none_or(|m| m.line.is_none());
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
        ("--edge", if t.back == 8 { none } else if bare { of_ink(if t.dark { 0.16 } else { 0.2 }) } else { t.panel_line }),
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
    let cards: Vec<String> = kit::STYLES.iter().map(|s| small_picture(&Own { look: s.name.into(), made: None, ..own.clone() }, windows_dark)).collect();
    // the ones someone made; the one that is worn is there also when it was never saved here
    let mut all: Vec<&Made> = saved.iter().collect();
    let worn = own.worn();
    if let Some(worn) = worn.filter(|w| !all.iter().any(|m| m.name == w.name)) {
        all.push(worn);
    }
    let mine: Vec<String> = all.iter().map(|m| quoted(called(&m.name))).collect();
    let its = |m: &Made| {
        let mut own = Own::default();
        own.chose_made(m, false);
        small_picture(&own, windows_dark)
    };
    let mine_cards: Vec<String> = all.iter().map(|m| its(m)).collect();
    // what a made style changes that the page draws by itself for each of the eight
    let made = worn.map_or(String::new(), |m| {
        let on = |b: Option<bool>| b.map_or("null".to_string(), |b| b.to_string());
        let shine = m.shine.map_or("null".to_string(), |s| s.to_string());
        format!(
            ",\"own\":{},\"made\":{{\"line\":{},\"mono\":{},\"capitals\":{},\"bold\":{},\"shine\":{shine},\"glow\":{},\"speed\":{}}}",
            quoted(called(&m.name)),
            style.edge,
            on(m.mono),
            on(m.capitals),
            on(m.bold),
            t.glow,
            m.speed.unwrap_or(1.)
        )
    });
    let shade = match own.dark { None => "auto", Some(true) => "dark", Some(false) => "light" };
    let colour = own.colour.map(|c| format!("#{c:06X}")).unwrap_or_default();
    // `tone` and `tones` are for a page from before the wheel
    format!(
        "{{\"type\":\"style\",\"look\":\"{}\",\"back\":{},\"shape\":\"{}\",\"r\":{panel},\"tone\":0,\"tones\":[\"\"],\"colour\":\"{colour}\",\"worn\":\"#{:06X}\",\"shade\":\"{shade}\",\"dark\":{},\"follow\":{},\"flat\":{flat},\"glass\":{},\"lens\":{},\"looks\":[{}],\"cards\":[{}],\"mine\":[{}],\"mineCards\":[{}]{made},\"vars\":{{{}{sizes}}}}}",
        own.look,
        quoted(back),
        shape(style.shape),
        t.accent,
        t.dark,
        own.follow,
        t.glass && t.back != 5,
        t.glass && t.back == 8,
        looks.join(","),
        cards.join(","),
        mine.join(","),
        mine_cards.join(","),
        vars.join(",")
    )
}
