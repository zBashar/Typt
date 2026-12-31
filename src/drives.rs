//! Every drive: a list of names of our own, so a search needs neither the Windows index nor administrator rights.
//!
//! The list is one file, used straight from the disk's memory: a record per file or folder, then all the names. A folder's
//! children sit together and always after the folder itself, so one walk from start to end knows every parent before its
//! children. Windows tells us what changes afterwards, and once a day the list is made again.
use crate::base::*;
use std::collections::{BTreeMap, BTreeSet};
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicUsize, Ordering};
use std::sync::{Condvar, Mutex};
use windows::Win32::Foundation::*;
use windows::Win32::Storage::FileSystem::*;
use windows::Win32::System::IO::{CancelIoEx, DeviceIoControl};
use windows::Win32::System::Ioctl::*;
use windows::Win32::System::Memory::*;
use windows::Win32::System::SystemServices::{IO_REPARSE_TAG_MOUNT_POINT, IO_REPARSE_TAG_SYMLINK};
use windows::Win32::System::Threading::*;
use windows::core::PCWSTR;

/// `first`: the first child of a folder, EMPTY for a folder without any, 0 for a file.
#[repr(C)]
#[derive(Clone, Copy)]
pub struct Node {
    name: u32,
    parent: u32,
    time: u32,
    first: u32,
}
const HEAD: usize = 16; // the magic word, how many nodes, how many bytes of names
const NODE: usize = size_of::<Node>();
const EMPTY: u32 = 0xFFFF_FFFF;
const MAGIC: &[u8; 8] = b"TYPTIX01";

/// How many are in the list, and how many have been read so far while the drives are being read.
pub static LISTED: AtomicU32 = AtomicU32::new(0);
pub static SEEN: AtomicU32 = AtomicU32::new(0);
pub static FIND_ON: AtomicBool = AtomicBool::new(false);
pub static SCANNING: AtomicBool = AtomicBool::new(false);
static SCAN_NOW: AtomicBool = AtomicBool::new(false);

/// The search is on and there is a list to search.
pub fn ready() -> bool {
    FIND_ON.load(Ordering::Relaxed) && LISTED.load(Ordering::Relaxed) > 0
}

#[derive(Clone, Debug)]
pub struct Found {
    pub path: String,
    pub name: String,
    pub dir: bool,
    pub time: u32,
}
#[derive(Clone)]
pub struct Extra {
    pub path: String,
    pub time: u32,
    pub dir: bool,
}
#[derive(Clone)]
pub struct Change {
    pub path: String,
    pub added: bool,
}

/// Seconds since 1970 from what Windows counts since 1601.
fn seconds(t: FILETIME) -> u32 {
    let s = ((t.dwHighDateTime as u64) << 32 | t.dwLowDateTime as u64) / 10_000_000;
    if s > 11_644_473_600 { (s - 11_644_473_600) as u32 } else { 0 }
}

fn lower(c: char) -> char {
    let mut l = c.to_lowercase();
    match (l.next(), l.next()) {
        (Some(one), None) => one,
        _ => c,
    }
}

/// The same letters the page treats as the same.
pub fn fold(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    for c in text.chars() {
        out.push(match c {
            '\u{64B}'..='\u{652}' | '\u{640}' => continue,
            '\u{623}' | '\u{625}' | '\u{622}' => '\u{627}',
            '\u{629}' => '\u{647}',
            '\u{649}' => '\u{64A}',
            '\u{660}'..='\u{669}' => char::from(b'0' + (c as u32 - 0x660) as u8),
            c => lower(c),
        });
    }
    out
}

fn same_name(a: &str, b: &str) -> bool {
    a.len() == b.len() && a.eq_ignore_ascii_case(b) || a.chars().map(lower).eq(b.chars().map(lower))
}

/// Never in the list: the bin, Windows' second copies of its own files, and what cannot be opened.
fn unlisted(name: &str) -> bool {
    name.is_empty() || name.starts_with('$') || name.starts_with("~$") || ["System Volume Information", "WinSxS", "desktop.ini", "Thumbs.db", "pagefile.sys", "hiberfil.sys", "swapfile.sys"].iter().any(|x| name.eq_ignore_ascii_case(x))
}

/// Listed, but shown only when the whole system is searched: folders of Windows and of programs that nobody looks into every day.
fn deep(name: &[u8], top: bool) -> bool {
    const ANYWHERE: [&str; 4] = ["appdata", "node_modules", ".git", "__pycache__"];
    const AT_THE_TOP: [&str; 7] = ["windows", "windows.old", "programdata", "recovery", "perflogs", "msocache", "config.msi"];
    if name.len() < 4 || name.len() > 12 {
        return false;
    }
    let is = |x: &&str| name.eq_ignore_ascii_case(x.as_bytes());
    ANYWHERE.iter().any(is) || top && AT_THE_TOP.iter().any(is)
}

fn skip_name(name: &str, top: bool) -> bool {
    unlisted(name) || deep(name.as_bytes(), top) || ends(name, ".lnk") || ends(name, ".tmp")
}

/// Links would list the same files twice, or for ever.
fn skip_found(attributes: u32, tag: u32) -> bool {
    let both = FILE_ATTRIBUTE_HIDDEN.0 | FILE_ATTRIBUTE_SYSTEM.0;
    attributes & both == both || attributes & FILE_ATTRIBUTE_REPARSE_POINT.0 != 0 && (tag == IO_REPARSE_TAG_SYMLINK || tag == IO_REPARSE_TAG_MOUNT_POINT)
}

fn skip_path(path: &str) -> bool {
    path.get(3..).unwrap_or("").split('\\').filter(|p| !p.is_empty()).enumerate().any(|(i, part)| skip_name(part, i == 0))
}

/// One entry of a folder, as Windows hands it out.
struct Entry {
    name: String,
    time: u32,
    dir: bool,
    attributes: u32,
    tag: u32,
}

/// What is in a folder. Nothing when it cannot be read.
fn read_folder(path: &str, mut each: impl FnMut(Entry)) {
    unsafe {
        let mut d = WIN32_FIND_DATAW::default();
        let pattern = wide(&format!("{}\\*", long(path)));
        let Ok(handle) = FindFirstFileExW(PCWSTR(pattern.as_ptr()), FindExInfoBasic, &mut d as *mut _ as *mut _, FindExSearchNameMatch, None, FIND_FIRST_EX_LARGE_FETCH) else { return };
        loop {
            let name = text(&d.cFileName);
            if name != "." && name != ".." {
                each(Entry { name, time: seconds(d.ftLastWriteTime), dir: d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY.0 != 0, attributes: d.dwFileAttributes, tag: d.dwReserved0 });
            }
            if FindNextFileW(handle, &mut d).is_err() {
                break;
            }
        }
        _ = FindClose(handle);
    }
}

/// The list file, in memory for as long as this lives.
struct Map {
    file: HANDLE,
    map: HANDLE,
    view: *const u8,
    count: u32,
    names: u32,
}
unsafe impl Send for Map {}
impl Drop for Map {
    fn drop(&mut self) {
        unsafe {
            if !self.view.is_null() {
                _ = UnmapViewOfFile(MEMORY_MAPPED_VIEW_ADDRESS { Value: self.view as *mut _ });
            }
            if !self.map.0.is_null() {
                _ = CloseHandle(self.map);
            }
            _ = CloseHandle(self.file);
        }
    }
}

#[derive(Default)]
pub struct DriveList {
    map: Option<Map>,
    /// What changed since the list was made.
    gone: BTreeSet<u32>,
    extra: BTreeMap<String, Extra>,
    /// Changes made while the drives are being read.
    during: Vec<Change>,
    pub file: String,
}

pub static DRIVES: Mutex<DriveList> = Mutex::new(DriveList { map: None, gone: BTreeSet::new(), extra: BTreeMap::new(), during: Vec::new(), file: String::new() });

struct Hit<'a> {
    rank: i32,
    time: u32,
    i: u32,
    extra: Option<&'a Extra>,
    deep: bool,
}

impl DriveList {
    pub fn at(file: &str) -> DriveList {
        DriveList { file: file.into(), ..Default::default() }
    }
    pub fn count(&self) -> u32 {
        self.map.as_ref().map_or(0, |m| m.count)
    }
    pub fn extras(&self) -> usize {
        self.extra.len()
    }
    fn nodes(&self) -> &[Node] {
        match &self.map {
            Some(m) => unsafe { std::slice::from_raw_parts(m.view.add(HEAD) as *const Node, m.count as usize) },
            None => &[],
        }
    }
    fn names(&self) -> &[u8] {
        match &self.map {
            Some(m) => unsafe { std::slice::from_raw_parts(m.view.add(HEAD + m.count as usize * NODE), m.names as usize) },
            None => &[],
        }
    }
    /// The name of an entry, as its bytes.
    fn name(&self, i: u32) -> &[u8] {
        let (n, names) = (self.nodes(), self.names());
        let start = n[i as usize].name as usize;
        let end = if (i as usize) + 1 < n.len() { n[i as usize + 1].name as usize } else { names.len() };
        &names[start..end - 1]
    }
    fn path(&self, mut i: u32) -> String {
        let n = self.nodes();
        let mut parts = vec![self.name(i)];
        loop {
            i = n[i as usize].parent;
            if i == 0 {
                break;
            }
            parts.push(self.name(i));
        }
        parts.iter().rev().map(|p| String::from_utf8_lossy(p)).collect::<Vec<_>>().join("\\")
    }
    pub fn close(&mut self) {
        self.map = None;
        self.gone.clear();
        self.extra.clear();
    }
    /// Checks everything once, so a damaged file can never lead outside itself.
    pub fn open(&mut self) -> bool {
        self.close();
        unsafe {
            let Ok(file) = CreateFileW(&h(&self.file), FILE_GENERIC_READ.0, FILE_SHARE_READ | FILE_SHARE_DELETE, None, OPEN_EXISTING, FILE_FLAGS_AND_ATTRIBUTES(0), None) else { return false };
            let mut map = Map { file, map: HANDLE::default(), view: std::ptr::null(), count: 0, names: 0 };
            let mut size = 0i64;
            if GetFileSizeEx(file, &mut size).is_err() || size < HEAD as i64 {
                return false;
            }
            let Ok(mapping) = CreateFileMappingW(file, None, PAGE_READONLY, 0, 0, PCWSTR::null()) else { return false };
            map.map = mapping;
            map.view = MapViewOfFile(mapping, FILE_MAP_READ, 0, 0, 0).Value as *const u8;
            if map.view.is_null() {
                return false;
            }
            let head = std::slice::from_raw_parts(map.view, HEAD);
            let number = |at: usize| u32::from_le_bytes(head[at..at + 4].try_into().unwrap());
            let (count, names) = (number(8), number(12));
            if &head[..8] != MAGIC || count == 0 || names == 0 || size as u64 != HEAD as u64 + count as u64 * NODE as u64 + names as u64 {
                return false;
            }
            map.count = count;
            map.names = names;
            self.map = Some(map);
        }
        let (n, names) = (self.nodes(), self.names());
        let whole = names[names.len() - 1] == 0 && n[0].parent == 0 && (1..n.len()).all(|i| (n[i].parent as usize) < i && n[i].name > n[i - 1].name && (n[i].name as usize) < names.len() && (n[i].first == EMPTY || (n[i].first as usize) < n.len()));
        if !whole {
            self.close();
        }
        whole
    }

    /// Reads the drives from the top down into a new file; returns how many it listed.
    /// `quick`: only people's own files, without Windows and the programs.
    pub fn scan(roots: &[String], to: &str, on: &AtomicBool, quick: bool) -> u32 {
        struct Job {
            at: u32,
            path: String,
            top: bool,
            found: Mutex<Vec<Entry>>,
        }
        SEEN.store(0, Ordering::Relaxed);
        let mut told = 0;
        let mut nodes = vec![Node { name: 0, parent: 0, time: 0, first: EMPTY }];
        let mut names = vec![0u8];
        let add = |nodes: &mut Vec<Node>, names: &mut Vec<u8>, name: &str, parent: u32, time: u32, dir: bool| {
            nodes.push(Node { name: names.len() as u32, parent, time, first: if dir { EMPTY } else { 0 } });
            names.extend_from_slice(name.as_bytes());
            names.push(0);
        };
        let name_at = |names: &[u8], at: u32| {
            let rest = &names[at as usize..];
            String::from_utf8_lossy(&rest[..rest.iter().position(|&b| b == 0).unwrap_or(rest.len())]).into_owned()
        };
        for root in roots {
            if nodes[0].first == EMPTY {
                nodes[0].first = 1;
            }
            add(&mut nodes, &mut names, root, 0, 0, true);
        }
        let quiet = unsafe { GetThreadPriority(GetCurrentThread()) } < THREAD_PRIORITY_BELOW_NORMAL.0;
        let mut i = 1;
        // some folders at a time, read side by side and then added in order
        while i < nodes.len() && nodes.len() < 6_000_000 {
            let mut jobs = Vec::new();
            while i < nodes.len() && jobs.len() < 1024 {
                if nodes[i].first == EMPTY {
                    let mut path = name_at(&names, nodes[i].name);
                    let mut k = i;
                    loop {
                        k = nodes[k].parent as usize;
                        if k == 0 {
                            break;
                        }
                        path = format!("{}\\{path}", name_at(&names, nodes[k].name));
                    }
                    jobs.push(Job { at: i as u32, path, top: nodes[i].parent == 0, found: Mutex::new(Vec::new()) });
                }
                i += 1;
            }
            let next = AtomicUsize::new(0);
            let work = |background: bool| {
                if background {
                    unsafe { _ = SetThreadPriority(GetCurrentThread(), THREAD_MODE_BACKGROUND_BEGIN) }
                }
                while on.load(Ordering::Relaxed) {
                    let Some(job) = jobs.get(next.fetch_add(1, Ordering::Relaxed)) else { break };
                    let mut found = Vec::new();
                    read_folder(&job.path, |e| {
                        let skip = if quick { skip_name(&e.name, job.top) || job.top && starts_any_case(&e.name, "Program Files") } else { unlisted(&e.name) };
                        if !skip && !skip_found(e.attributes, e.tag) {
                            found.push(e);
                        }
                    });
                    *job.found.lock().unwrap() = found;
                }
            };
            if jobs.len() < 8 {
                work(false);
            } else {
                std::thread::scope(|s| {
                    for _ in 0..if quiet { 2 } else { 12 } {
                        s.spawn(|| work(quiet));
                    }
                });
            }
            if !on.load(Ordering::Relaxed) {
                return 0;
            }
            for job in &jobs {
                for e in job.found.lock().unwrap().iter() {
                    if nodes[job.at as usize].first == EMPTY {
                        nodes[job.at as usize].first = nodes.len() as u32;
                    }
                    add(&mut nodes, &mut names, &e.name, job.at, e.time, e.dir);
                }
            }
            SEEN.store(nodes.len() as u32, Ordering::Relaxed);
            if LISTED.load(Ordering::Relaxed) == 0 && ticks() - told > 1500 {
                told = ticks();
                tell(WM_LISTED, 0, 0);
            }
        }
        let mut out = Vec::with_capacity(HEAD + nodes.len() * NODE + names.len());
        out.extend_from_slice(MAGIC);
        out.extend_from_slice(&(nodes.len() as u32).to_le_bytes());
        out.extend_from_slice(&(names.len() as u32).to_le_bytes());
        out.extend_from_slice(unsafe { std::slice::from_raw_parts(nodes.as_ptr() as *const u8, nodes.len() * NODE) });
        out.extend_from_slice(&names);
        if std::fs::write(to, &out).is_err() {
            _ = std::fs::remove_file(to);
            return 0;
        }
        nodes.len() as u32 - 1
    }

    /// 0 when it is not in the list.
    fn lookup(&self, path: &str) -> u32 {
        let n = self.nodes();
        if n.is_empty() {
            return 0;
        }
        let mut at = 0u32;
        for part in path.split('\\').filter(|p| !p.is_empty()) {
            let mut c = n[at as usize].first;
            if c == EMPTY || c == 0 {
                return 0;
            }
            let mut hit = 0;
            while (c as usize) < n.len() && n[c as usize].parent == at {
                if std::str::from_utf8(self.name(c)).is_ok_and(|name| same_name(name, part)) {
                    hit = c;
                    break;
                }
                c += 1;
            }
            if hit == 0 || self.gone.contains(&hit) {
                return 0;
            }
            at = hit;
        }
        at
    }
    fn key(path: &str) -> String {
        path.chars().map(lower).collect()
    }
    pub fn remove(&mut self, path: &str) {
        let i = self.lookup(path);
        if i != 0 {
            self.gone.insert(i);
        }
        let mut key = Self::key(path);
        self.extra.remove(&key);
        key.push('\\');
        // only the neighbours in the list can be below it
        let below: Vec<String> = self.extra.range(key.clone()..).take_while(|(k, _)| k.starts_with(&key)).map(|(k, _)| k.clone()).collect();
        for k in below {
            self.extra.remove(&k);
        }
    }
    pub fn add(&mut self, e: Extra) {
        if self.lookup(&e.path) == 0 {
            self.extra.insert(Self::key(&e.path), e);
        }
    }

    /// Which of the words are in a name. Plain letters are compared byte by byte, anything else letter by letter.
    fn has(name: &[u8], words: &[String], ascii: bool) -> u8 {
        let mut found = 0;
        if !ascii && !name.is_ascii() {
            let folded = fold(&String::from_utf8_lossy(name));
            for (k, word) in words.iter().enumerate() {
                if folded.contains(word.as_str()) {
                    found |= 1 << k;
                }
            }
            return found;
        }
        for (k, word) in words.iter().enumerate() {
            let q = word.as_bytes();
            if q.len() <= name.len() && name.windows(q.len()).any(|w| w[0].to_ascii_lowercase() == q[0] && w.iter().zip(q).all(|(a, b)| a.to_ascii_lowercase() == *b)) {
                found |= 1 << k;
            }
        }
        found
    }
    fn kind(name: &str, list: &[&str]) -> bool {
        name.rsplit_once('.').is_some_and(|(_, e)| list.iter().any(|x| e.eq_ignore_ascii_case(x)))
    }
    /// my_logo-final and "my logo final" are the same.
    fn plain(text: &str) -> String {
        text.replace(['-', '_'], " ")
    }
    /// 0 at the start, 1 at the start of a word, 2 inside one.
    fn word_at(name: &str, word: &str) -> i32 {
        let mut best = 2;
        for (at, _) in name.char_indices() {
            if name[at..].starts_with(word) {
                if at == 0 {
                    return 0;
                }
                if !name[..at].chars().next_back().is_some_and(char::is_alphanumeric) {
                    best = 1;
                }
            }
        }
        best
    }
    /// Lower is better: how well the name fits, then what kind of file it is and how lately it changed.
    fn rank(name: &str, q: &str, words: &[String], dir: bool, all: bool, path: &str, time: u32, now: u32, whole: bool, deep: bool) -> i32 {
        const WANTED: [&str; 25] = ["ai", "psd", "psb", "indd", "pdf", "eps", "svg", "fig", "png", "jpg", "jpeg", "webp", "tif", "tiff", "mp4", "mov", "prproj", "aep", "docx", "doc", "xlsx", "pptx", "ttf", "otf", "zip"];
        const DULL: [&str; 30] = ["dll", "log", "json", "js", "ts", "map", "xml", "ini", "dat", "bin", "cache", "sys", "mui", "manifest", "cat", "pdb", "h", "hpp", "cpp", "cs", "py", "pyc", "pyi", "lib", "obj", "etl", "db", "yml", "yaml", "md"];
        let f = Self::plain(&fold(name));
        let mut r = 40;
        if f.contains(q) {
            let dot = if dir { None } else { f.rfind('.') };
            r = match Self::word_at(&f, q) {
                0 if f.len() == q.len() || dot == Some(q.len()) => 0,
                0 => 10,
                1 => 20,
                _ => 32,
            };
        } else if all {
            r = if words.iter().any(|w| Self::word_at(&f, &Self::plain(w)) == 2) { 32 } else { 23 };
        }
        if dir {
            r -= 3;
        } else if Self::kind(name, &WANTED) {
            r -= 2;
        } else if Self::kind(name, &DULL) {
            r += 9;
        }
        if time != 0 && now > time {
            r -= if now - time < 7 * 86400 { 3 } else if now - time < 60 * 86400 { 1 } else { 0 };
        }
        if deep {
            r += 12;
        } else if holds_any_case(path, "\\Program Files") || path.contains("\\.") {
            r += if whole { 6 } else { 15 };
        }
        r
    }

    /// The pictures in your own folders, a batch at a time, for finding one by what is in it.
    /// Returns them with where the next batch starts: 0 when this was the last.
    pub fn pictures(&self, after: u32, most: usize) -> (Vec<(String, u32)>, u32) {
        let n = self.nodes();
        let (mut out, mut next) = (Vec::new(), 0);
        let mut under = vec![false; n.len()];
        let mut gone = self.gone.iter().peekable();
        for i in 1..n.len() {
            let parent = n[i].parent as usize;
            let mut skip = under[parent];
            if gone.peek().is_some_and(|&&g| g as usize == i) {
                skip = true;
                gone.next();
            }
            if skip {
                under[i] = true;
                continue;
            }
            let name = self.name(i as u32);
            if n[i].first != 0 {
                under[i] = parent != 0 && (deep(name, n[parent].parent == 0) || name.first() == Some(&b'.'));
                continue;
            }
            if i as u32 <= after || parent == 0 || name.len() < 5 || !std::str::from_utf8(name).is_ok_and(crate::pictures::is_photo) {
                continue;
            }
            if out.len() == most {
                return (out, next);
            }
            out.push((self.path(i as u32), n[i].time));
            next = i as u32;
        }
        (out, 0)
    }

    /// `whole`: also what `deep` names, shortcuts and leftovers. Returns the best ones and how many fit in all.
    pub fn find(&self, query: &str, most: usize, whole: bool) -> (Vec<Found>, usize) {
        let folded = fold(query);
        let mut words: Vec<String> = folded.split(' ').filter(|w| !w.is_empty()).take(6).map(String::from).collect();
        let mut i = 0;
        while i < words.len() && words.len() < 6 {
            let cut = words[i].char_indices().skip(1).find(|&(_, c)| c == '-' || c == '_').map(|(at, _)| at);
            if let Some(cut) = cut.filter(|&cut| cut + 1 < words[i].len()) {
                let second = words[i][cut + 1..].to_string();
                words[i].truncate(cut);
                words.push(second);
            }
            i += 1;
        }
        if words.is_empty() {
            return (Vec::new(), 0);
        }
        // a number may be written with the other digits in a name: 2024 finds ٢٠٢٤ too
        let ascii = words.iter().all(|w| w.is_ascii() && !w.bytes().any(|b| b.is_ascii_digit()));
        let q = Self::plain(&folded).trim_matches(' ').to_string();
        let all = ((1u32 << words.len()) - 1) as u8;
        let now = (now_ms() / 1000) as u32;
        let n = self.nodes();
        let mut hits: Vec<Hit> = Vec::new();
        let mut under = vec![0u8; n.len()]; // 128: gone, 64: deep, the rest: the words in the folders above
        let mut gone = self.gone.iter().peekable();
        for i in 1..n.len() {
            let parent = n[i].parent as usize;
            let mut up = under[parent];
            if gone.peek().is_some_and(|&&g| g as usize == i) {
                up |= 128;
                gone.next();
            }
            if up & 128 != 0 || !whole && up & 64 != 0 {
                under[i] = up & 192;
                continue;
            }
            let name = self.name(i as u32);
            let dir = n[i].first != 0;
            if dir && up & 64 == 0 && parent != 0 && deep(name, n[parent].parent == 0) {
                up |= 64;
                if !whole {
                    under[i] = 64;
                    continue;
                }
            }
            let has = Self::has(name, &words, ascii);
            if dir {
                under[i] = up | has;
            }
            if has == 0 || (up | has) & 63 != all || parent == 0 {
                continue;
            }
            let left = !dir && name.len() > 4 && (name[name.len() - 4..].eq_ignore_ascii_case(b".lnk") || name[name.len() - 4..].eq_ignore_ascii_case(b".tmp"));
            if left && !whole {
                continue;
            }
            hits.push(Hit { rank: (has != all) as i32, time: n[i].time, i: i as u32, extra: None, deep: left || up & 64 != 0 });
        }
        for e in self.extra.values() {
            let (folder, name) = e.path.rsplit_once('\\').unwrap_or(("", &e.path));
            let has = Self::has(name.as_bytes(), &words, ascii);
            if has != 0 && has | Self::has(folder.as_bytes(), &words, ascii) == all {
                hits.push(Hit { rank: (has != all) as i32, time: e.time, i: 0, extra: Some(e), deep: false });
            }
        }
        let total = hits.len();
        // a very common word: rank only the newest ones
        if hits.len() > 20000 {
            hits.select_nth_unstable_by(20000, |x, y| x.deep.cmp(&y.deep).then(x.rank.cmp(&y.rank)).then(y.time.cmp(&x.time)));
            hits.truncate(20000);
        }
        let is_dir = |h: &Hit| h.extra.map_or_else(|| n[h.i as usize].first != 0, |e| e.dir);
        let path_of = |h: &Hit| h.extra.map_or_else(|| self.path(h.i), |e| e.path.clone());
        for h in &mut hits {
            let path = path_of(h);
            h.rank = Self::rank(leaf(&path), &q, &words, is_dir(h), h.rank == 0, &path, h.time, now, whole, h.deep);
        }
        hits.sort_unstable_by(|x, y| x.rank.cmp(&y.rank).then(y.time.cmp(&x.time)).then(x.i.cmp(&y.i)));
        let mut out: Vec<Found> = hits.iter().take(most).map(|h| {
            let path = path_of(h);
            Found { name: leaf(&path).to_string(), path, dir: is_dir(h), time: h.time }
        }).collect();
        if whole {
            // changes in there are not followed, only listed once a day
            out.retain(|f| there(&long(&f.path)) || unsafe { GetLastError() } == ERROR_ACCESS_DENIED);
        }
        (out, total)
    }
}

static WATCHED: Mutex<BTreeMap<String, isize>> = Mutex::new(BTreeMap::new());
static SCAN_WAIT: (Mutex<()>, Condvar) = (Mutex::new(()), Condvar::new());
/// The tests search a small folder that plays a drive.
pub static ROOTS: Mutex<Option<Vec<String>>> = Mutex::new(None);

/// A USB drive is listed but not watched: an open handle would stop Windows from ejecting it.
fn external(root: &str) -> bool {
    unsafe {
        let Ok(drive) = CreateFileW(&h(&format!("\\\\.\\{root}")), 0, FILE_SHARE_READ | FILE_SHARE_WRITE, None, OPEN_EXISTING, FILE_FLAGS_AND_ATTRIBUTES(0), None) else { return false };
        let query = STORAGE_PROPERTY_QUERY { PropertyId: StorageDeviceProperty, ..Default::default() };
        let mut answer = [0u64; 128];
        let mut got = 0;
        let ok = DeviceIoControl(drive, IOCTL_STORAGE_QUERY_PROPERTY, Some(&query as *const _ as *const _), size_of::<STORAGE_PROPERTY_QUERY>() as u32, Some(answer.as_mut_ptr() as *mut _), 1024, Some(&mut got), None).is_ok();
        _ = CloseHandle(drive);
        if !ok || (got as usize) < size_of::<STORAGE_DEVICE_DESCRIPTOR>() {
            return false;
        }
        let about = &*(answer.as_ptr() as *const STORAGE_DEVICE_DESCRIPTOR);
        about.BusType == BusTypeUsb || about.RemovableMedia != 0
    }
}

fn roots() -> Vec<String> {
    if let Some(playing) = ROOTS.lock().unwrap().clone() {
        return playing;
    }
    let present = unsafe { GetLogicalDrives() };
    (0..26u8).filter(|i| present >> i & 1 != 0).map(|i| format!("{}:", (b'A' + i) as char)).filter(|r| unsafe { GetDriveTypeW(&h(&format!("{r}\\"))) } == 3 /* a fixed disk */).collect()
}

fn ask_scan() {
    let _held = SCAN_WAIT.0.lock().unwrap(); // or the scan thread could miss it between looking and sleeping
    SCAN_NOW.store(true, Ordering::Relaxed);
    SCAN_WAIT.1.notify_all();
}

/// A folder that appeared may already be full.
fn add_tree(path: &str, out: &mut Vec<Extra>) {
    unsafe {
        let mut about = WIN32_FILE_ATTRIBUTE_DATA::default();
        if GetFileAttributesExW(&h(&long(path)), GetFileExInfoStandard, &mut about as *mut _ as *mut _).is_err() || skip_found(about.dwFileAttributes, 0) {
            return;
        }
        let dir = about.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY.0 != 0;
        let mut at = out.len();
        out.push(Extra { path: path.into(), time: seconds(about.ftLastWriteTime), dir });
        if !dir {
            return;
        }
        if about.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT.0 != 0 {
            let mut d = WIN32_FIND_DATAW::default();
            if let Ok(found) = FindFirstFileW(&h(&long(path)), &mut d) {
                _ = FindClose(found);
                if skip_found(d.dwFileAttributes, d.dwReserved0) {
                    out.truncate(at);
                    return;
                }
            }
        }
        while at < out.len() && out.len() < 20000 {
            if out[at].dir {
                let folder = out[at].path.clone();
                read_folder(&folder, |e| {
                    if !skip_name(&e.name, false) && !skip_found(e.attributes, e.tag) {
                        out.push(Extra { path: format!("{folder}\\{}", e.name), time: e.time, dir: e.dir });
                    }
                });
            }
            at += 1;
        }
        if out.len() >= 20000 {
            ask_scan();
        }
    }
}

fn changed(c: Change) {
    let mut fresh = Vec::new();
    if c.added {
        add_tree(&c.path, &mut fresh);
    }
    let mut drives = DRIVES.lock().unwrap();
    if SCANNING.load(Ordering::Relaxed) {
        drives.during.push(c.clone());
    }
    if c.added {
        for e in fresh {
            drives.add(e);
        }
    } else {
        drives.remove(&c.path);
    }
    if drives.extra.len() > 30000 {
        ask_scan();
    }
}

/// Windows tells this thread about every file that comes, goes or gets another name on the drive.
fn watch(root: String) {
    unsafe {
        let Ok(folder) = CreateFileW(&h(&format!("{root}\\")), FILE_LIST_DIRECTORY.0, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, None, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, None) else { return };
        {
            let mut watched = WATCHED.lock().unwrap();
            if watched.contains_key(&root) {
                _ = CloseHandle(folder);
                return;
            }
            watched.insert(root.clone(), folder.0 as isize);
        }
        let folder = folder.0 as isize;
        std::thread::spawn(move || {
            let folder = HANDLE(folder as *mut _);
            let mut notes = vec![0u32; 16384];
            let mut got = 0;
            while FIND_ON.load(Ordering::Relaxed) && ReadDirectoryChangesW(folder, notes.as_mut_ptr() as *mut _, notes.len() as u32 * 4, true, FILE_NOTIFY_CHANGE_FILE_NAME | FILE_NOTIFY_CHANGE_DIR_NAME, Some(&mut got), None, None).is_ok() {
                if got == 0 {
                    ask_scan(); // too much at once to be told about
                    continue;
                }
                let mut at = notes.as_ptr() as *const u8;
                loop {
                    let note = &*(at as *const FILE_NOTIFY_INFORMATION);
                    let name = String::from_utf16_lossy(std::slice::from_raw_parts(note.FileName.as_ptr(), note.FileNameLength as usize / 2));
                    let path = format!("{root}\\{name}");
                    if !skip_path(&path) {
                        changed(Change { path, added: note.Action == FILE_ACTION_ADDED || note.Action == FILE_ACTION_RENAMED_NEW_NAME });
                    }
                    if note.NextEntryOffset == 0 {
                        break;
                    }
                    at = at.add(note.NextEntryOffset as usize);
                }
            }
            WATCHED.lock().unwrap().remove(&root);
            _ = CloseHandle(folder);
        });
    }
}

fn rescan() {
    let first = LISTED.load(Ordering::Relaxed) == 0;
    let file = {
        let mut drives = DRIVES.lock().unwrap();
        drives.during.clear();
        SCANNING.store(true, Ordering::Relaxed);
        drives.file.clone()
    };
    tell(WM_LISTED, 0, 0);
    let roots = roots();
    for root in &roots {
        if !external(root) {
            watch(root.clone());
        }
    }
    let fresh = format!("{file}.new");
    // the first time, people's own files can be found well before the programs are in the list
    for quick in [true, false] {
        if quick && !first {
            continue;
        }
        // later ones stay out of everybody's way. Only the reading: the list is swapped at normal speed, because a
        // search waits for that moment
        unsafe { _ = SetThreadPriority(GetCurrentThread(), if first { THREAD_PRIORITY_BELOW_NORMAL } else { THREAD_MODE_BACKGROUND_BEGIN }) }
        let made = DriveList::scan(&roots, &fresh, &FIND_ON, quick);
        unsafe { _ = SetThreadPriority(GetCurrentThread(), if first { THREAD_PRIORITY_NORMAL } else { THREAD_MODE_BACKGROUND_END }) }
        let late = {
            let mut drives = DRIVES.lock().unwrap();
            if made != 0 && FIND_ON.load(Ordering::Relaxed) {
                drives.close();
                let ok = std::fs::rename(&fresh, &file).is_ok() && drives.open();
                LISTED.store(if ok { made } else { 0 }, Ordering::Relaxed);
            }
            if !quick {
                SCANNING.store(false, Ordering::Relaxed);
            }
            let late = std::mem::take(&mut drives.during);
            if quick {
                drives.during = late.clone();
            }
            late
        };
        if made != 0 {
            for c in late {
                changed(c);
            }
        }
        tell(WM_LISTED, 1, 1);
    }
}

/// Turns our own search on or off. Off also removes the list from the disk.
pub fn switch(on: bool, folder: &str) {
    static STARTED: AtomicBool = AtomicBool::new(false);
    if on == FIND_ON.load(Ordering::Relaxed) {
        return;
    }
    FIND_ON.store(on, Ordering::Relaxed);
    if !on {
        for folder in WATCHED.lock().unwrap().values() {
            unsafe { _ = CancelIoEx(HANDLE(*folder as *mut _), None) }
        }
        let mut drives = DRIVES.lock().unwrap();
        drives.close();
        LISTED.store(0, Ordering::Relaxed);
        _ = std::fs::remove_file(&drives.file);
        return;
    }
    {
        let mut drives = DRIVES.lock().unwrap();
        drives.file = format!("{folder}\\drives.bin");
        if drives.open() {
            LISTED.store(drives.count() - 1, Ordering::Relaxed);
        }
    }
    SCAN_NOW.store(true, Ordering::Relaxed);
    if STARTED.swap(true, Ordering::Relaxed) {
        SCAN_WAIT.1.notify_all();
        return;
    }
    std::thread::spawn(|| {
        let (mut at, mut had) = (0u64, Vec::new());
        if LISTED.load(Ordering::Relaxed) != 0 {
            std::thread::sleep(std::time::Duration::from_secs(20)); // the list from last time answers while Windows is still starting
        }
        loop {
            {
                let wait = SCAN_WAIT.0.lock().unwrap();
                _ = SCAN_WAIT.1.wait_timeout_while(wait, std::time::Duration::from_secs(600), |_| !(SCAN_NOW.load(Ordering::Relaxed) && FIND_ON.load(Ordering::Relaxed)));
            }
            if !FIND_ON.load(Ordering::Relaxed) {
                continue;
            }
            let now = roots();
            let usb = now.iter().any(|r| external(r));
            let asked = SCAN_NOW.load(Ordering::Relaxed);
            let fresh_for: u64 = if asked { 30 } else if usb { 120 } else { 1440 } * 60000;
            if LISTED.load(Ordering::Relaxed) != 0 && at != 0 && now == had && ticks() - at < fresh_for {
                if asked {
                    std::thread::sleep(std::time::Duration::from_secs(60));
                }
                continue;
            }
            SCAN_NOW.store(false, Ordering::Relaxed);
            had = now;
            rescan();
            at = ticks();
        }
    });
}
