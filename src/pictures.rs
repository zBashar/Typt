//! Pictures: reading one, making a small copy, PNG out. The page does the drawing; this reads the original and saves
//! the result beside it. Windows' own picture code does the work.
use crate::base::*;
use windows::Win32::Foundation::*;
use windows::Win32::Graphics::Gdi::{HBITMAP, HPALETTE};
use windows::Win32::Graphics::Imaging::*;
use windows::Win32::System::Com::StructuredStorage::CreateStreamOnHGlobal;
use windows::Win32::System::Com::*;
use windows::Win32::UI::Shell::SHCreateMemStream;
use windows::core::*;

pub fn factory() -> Option<IWICImagingFactory> {
    unsafe { CoCreateInstance(&CLSID_WICImagingFactory, None, CLSCTX_INPROC_SERVER).ok() }
}

/// A picture file's bytes, opened as pixels with their own see-through part.
pub fn open(factory: &IWICImagingFactory, data: &[u8]) -> Option<IWICBitmapSource> {
    unsafe {
        let stream = SHCreateMemStream(Some(data))?;
        let decoder = factory.CreateDecoderFromStream(&stream, std::ptr::null(), WICDecodeMetadataCacheOnLoad).ok()?;
        let frame = decoder.GetFrame(0).ok()?;
        let converter = factory.CreateFormatConverter().ok()?;
        converter.Initialize(&frame, &GUID_WICPixelFormat32bppBGRA, WICBitmapDitherTypeNone, None, 0.0, WICBitmapPaletteTypeCustom).ok()?;
        converter.cast().ok()
    }
}

pub fn size(picture: &IWICBitmapSource) -> (u32, u32) {
    let (mut x, mut y) = (0, 0);
    unsafe { _ = picture.GetSize(&mut x, &mut y) }
    (x, y)
}

pub fn png_from(factory: &IWICImagingFactory, picture: &IWICBitmapSource) -> Vec<u8> {
    unsafe {
        (|| -> Result<Vec<u8>> {
            let stream = CreateStreamOnHGlobal(HGLOBAL::default(), true)?;
            let encoder = factory.CreateEncoder(&GUID_ContainerFormatPng, std::ptr::null())?;
            encoder.Initialize(&stream, WICBitmapEncoderNoCache)?;
            let mut frame = None;
            encoder.CreateNewFrame(&mut frame, std::ptr::null_mut())?;
            let frame = frame.ok_or(Error::from(E_FAIL))?;
            frame.Initialize(None)?;
            frame.WriteSource(picture, std::ptr::null())?;
            frame.Commit()?;
            encoder.Commit()?;
            let mut about = STATSTG::default();
            stream.Stat(&mut about, STATFLAG_NONAME)?;
            stream.Seek(0, STREAM_SEEK_SET, None)?;
            let mut out = vec![0u8; about.cbSize as usize];
            let mut got = 0;
            stream.Read(out.as_mut_ptr() as *mut _, out.len() as u32, Some(&mut got)).ok()?;
            out.truncate(got as usize);
            Ok(out)
        })()
        .unwrap_or_default()
    }
}

/// An icon from Windows, as a PNG.
pub fn png_of(bitmap: HBITMAP) -> Vec<u8> {
    let Some(factory) = factory() else { return Vec::new() };
    match unsafe { factory.CreateBitmapFromHBITMAP(bitmap, HPALETTE::default(), WICBitmapUsePremultipliedAlpha) } {
        Ok(picture) => picture.cast().map(|p| png_from(&factory, &p)).unwrap_or_default(),
        Err(_) => Vec::new(),
    }
}

/// A copy no larger than this, as base64 of a PNG. Empty when the file is no picture.
pub fn small_png(data: &[u8], width: u32, height: u32) -> String {
    let Some(factory) = factory() else { return String::new() };
    let Some(picture) = open(&factory, data) else { return String::new() };
    let (x, y) = size(&picture);
    let (x, y) = (x.max(1), y.max(1));
    let by = (width as f64 / x as f64).min(height as f64 / y as f64).min(1.0);
    unsafe {
        let Ok(scaler) = factory.CreateBitmapScaler() else { return String::new() };
        if scaler.Initialize(&picture, ((x as f64 * by) as u32).max(1), ((y as f64 * by) as u32).max(1), WICBitmapInterpolationModeFant).is_err() {
            return String::new();
        }
        scaler.cast().map(|s| base64(&png_from(&factory, &s))).unwrap_or_default()
    }
}

/// Its pixels, blue first, four bytes each, top row first.
pub fn pixels(picture: &IWICBitmapSource) -> Option<(u32, u32, Vec<u8>)> {
    let (x, y) = size(picture);
    let bytes = x as usize * y as usize * 4;
    if bytes == 0 || bytes > 512 << 20 {
        return None;
    }
    let mut out = vec![0u8; bytes];
    unsafe { picture.CopyPixels(std::ptr::null(), x * 4, &mut out).ok()? };
    Some((x, y, out))
}

pub fn is_picture(path: &str) -> bool {
    [".png", ".jpg", ".jpeg", ".webp", ".bmp", ".gif", ".avif", ".svg", ".pdf", ".ai"].iter().any(|x| ends(path, x))
}

/// The kinds a picture can be found by what is in it.
pub fn is_photo(path: &str) -> bool {
    [".jpg", ".jpeg", ".png", ".webp", ".bmp"].iter().any(|x| ends(path, x))
}

// Finding a picture by what is in it: the page asks for your pictures a batch at a time and for a small copy of each.
// The small copies only go to the page in this window; nothing leaves the PC.

pub fn send_batch(after: u32) {
    let ok = crate::drives::ready();
    let (list, next) = if ok { crate::drives::DRIVES.lock().unwrap().pictures(after, 200) } else { (Vec::new(), 0) };
    let mut js = format!("{{\"type\":\"pics\",\"ok\":{ok},\"next\":{next},\"list\":[");
    for (i, (path, time)) in list.iter().enumerate() {
        js += &format!("{}[{},{time}]", if i > 0 { "," } else { "" }, json(path));
    }
    known().pictures = list.into_iter().map(|p| p.0).collect();
    to_page(js + "]}");
}

pub fn send_small(path: &str) {
    let small = read_all(&long(path), 40 << 20).filter(|d| !d.is_empty()).map_or(String::new(), |d| small_png(&d, 256, 256));
    to_page(format!("{{\"type\":\"small\",\"path\":{},\"b64\":\"{small}\"}}", json(path)));
}

/// The whole file, for the page to work on.
pub fn send_whole(path: &str) {
    let data = read_all(&long(path), 60 << 20).map_or(String::new(), |d| base64(&d));
    to_page(format!("{{\"type\":\"data\",\"path\":{},\"b64\":\"{data}\"}}", json(path)));
}

/// What the page made of a picture, saved beside the original and never over a file that is there.
pub fn save_beside(path: &str, tail: &str, extension: &str, data: &str) {
    let bytes = from_base64(data).filter(|d| !d.is_empty());
    let stem = format!("{}{tail}", path.rsplit_once('.').map_or(path, |p| p.0));
    let mut saved = String::new();
    if let Some(bytes) = bytes {
        for i in 1..1000 {
            let to = if i > 1 { format!("{stem} ({i}).{extension}") } else { format!("{stem}.{extension}") };
            match std::fs::OpenOptions::new().write(true).create_new(true).open(long(&to)) {
                Ok(mut file) => {
                    if std::io::Write::write_all(&mut file, &bytes).is_ok() {
                        saved = to;
                    } else {
                        drop(file);
                        _ = std::fs::remove_file(long(&to));
                    }
                    break;
                }
                Err(e) if e.kind() == std::io::ErrorKind::AlreadyExists => continue,
                Err(_) => break,
            }
        }
    }
    if !saved.is_empty() {
        known().files.insert(saved.clone());
    }
    to_page(format!("{{\"type\":\"made\",\"path\":{},\"to\":{},\"name\":{}}}", json(path), json(&saved), json(leaf(&saved))));
}
