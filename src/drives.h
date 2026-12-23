// ---------- every drive: a list of names of our own, so a search needs neither the Windows index nor administrator rights ----------
// The list is one file, used straight from the disk's memory: a record per file or folder, then all the names. A folder's children sit
// together and always after the folder itself, so one walk from start to end knows every parent before its children.
struct Node { UINT32 name, parent, time, first; }; // first: the first child of a folder, kEmpty for a folder without any, 0 for a file
struct ListHead { char magic[8]; UINT32 nodes, names; };
static std::atomic<UINT32> listed{ 0 }, seen{ 0 }; // in the list, and so far, while the drives are being read
static const UINT32 kEmpty = 0xFFFFFFFF; static const char kMagic[9] = "TYPTIX01";
struct Found { wstring path, name; bool dir; UINT32 time; };
struct Extra { wstring path; UINT32 time; bool dir; };
struct Change { wstring path; bool added; };

static string Utf8(const wstring &w) { int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0, nullptr, nullptr); string s(n, 0); WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), &s[0], n, nullptr, nullptr); return s; }
static UINT32 Seconds(const FILETIME &f) { ULONGLONG t = ((ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime) / 10000000; return t > 11644473600ULL ? (UINT32)(t - 11644473600ULL) : 0; }
static wstring Fold(const wstring &s) // the same letters the page treats as the same
{
    wstring o; for (wchar_t c : s) { if ((c >= 0x64B && c <= 0x652) || c == 0x640) continue; if (c == 0x623 || c == 0x625 || c == 0x622) c = 0x627; else if (c == 0x629) c = 0x647; else if (c == 0x649) c = 0x64A; else if (c >= 0x660 && c <= 0x669) c = c - 0x660 + L'0'; o += c; }
    if (!o.empty()) CharLowerBuffW(&o[0], (DWORD)o.size()); return o;
}
static bool Ends(const wstring &s, const wchar_t *e) { size_t n = wcslen(e); return s.size() >= n && !_wcsicmp(s.c_str() + s.size() - n, e); }
static bool Unlisted(const wstring &n) // never in the list: the bin, Windows' second copies of its own files, and what cannot be opened
{
    if (n.empty() || n[0] == L'$' || Starts(n, L"~$")) return true;
    for (auto x : { L"System Volume Information", L"WinSxS", L"desktop.ini", L"Thumbs.db", L"pagefile.sys", L"hiberfil.sys", L"swapfile.sys" }) if (!_wcsicmp(n.c_str(), x)) return true; return false;
}
// listed, but shown only when the whole system is searched: folders of Windows and of programs that nobody looks into every day
static const char *const kDeep[] = { "appdata", "node_modules", ".git", "__pycache__" }, *const kDeepTop[] = { "windows", "windows.old", "programdata", "recovery", "perflogs", "msocache", "config.msi" };
static bool Deep(const char *n, size_t len, bool top)
{
    if (len < 4 || len > 12) return false; auto is = [&](const char *x) { return (n[0] | 32) == (x[0] | 32) && strlen(x) == len && !_strnicmp(n, x, len); };
    for (auto x : kDeep) if (is(x)) return true; if (top) for (auto x : kDeepTop) if (is(x)) return true; return false;
}
static bool SkipName(const wstring &n, bool top) { string u = Utf8(n); return Unlisted(n) || Deep(u.data(), u.size(), top) || Ends(n, L".lnk") || Ends(n, L".tmp"); }
static bool SkipFound(DWORD attr, DWORD tag) { return (attr & (FILE_ATTRIBUTE_HIDDEN | FILE_ATTRIBUTE_SYSTEM)) == (FILE_ATTRIBUTE_HIDDEN | FILE_ATTRIBUTE_SYSTEM) || ((attr & FILE_ATTRIBUTE_REPARSE_POINT) && (tag == IO_REPARSE_TAG_SYMLINK || tag == IO_REPARSE_TAG_MOUNT_POINT)); } // links would list the same files twice, or for ever
static bool SkipPath(const wstring &p) { size_t a = 3; bool top = true; while (a < p.size()) { size_t b = p.find(L'\\', a); if (b == wstring::npos) b = p.size(); if (SkipName(p.substr(a, b - a), top)) return true; top = false; a = b + 1; } return false; }
static wstring Long(const wstring &p) { return L"\\\\?\\" + p; }

struct DriveList
{
    std::mutex m; HANDLE file = INVALID_HANDLE_VALUE, map = nullptr; const BYTE *view = nullptr; const Node *n = nullptr; const char *names = nullptr; UINT32 count = 0;
    std::set<UINT32> gone; std::map<wstring, Extra> extra; // what changed since the list was made
    wstring where;

    UINT32 NameEnd() const { return ((const ListHead *)view)->names; }
    string Name(UINT32 i) const { return names + n[i].name; }
    wstring Path(UINT32 i) const { wstring p = Wide(Name(i)); while ((i = n[i].parent)) p = Wide(Name(i)) + L"\\" + p; return p; }
    void Close() { if (view) UnmapViewOfFile(view); if (map) CloseHandle(map); if (file != INVALID_HANDLE_VALUE) CloseHandle(file); view = nullptr; n = nullptr; names = nullptr; map = nullptr; file = INVALID_HANDLE_VALUE; count = 0; gone.clear(); extra.clear(); }
    bool Open() // checks everything once, so a damaged file can never lead outside itself
    {
        Close(); file = CreateFileW(where.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr); LARGE_INTEGER z; if (file == INVALID_HANDLE_VALUE || !GetFileSizeEx(file, &z) || z.QuadPart < (LONGLONG)sizeof(ListHead)) { Close(); return false; }
        map = CreateFileMappingW(file, nullptr, PAGE_READONLY, 0, 0, nullptr); view = map ? (const BYTE *)MapViewOfFile(map, FILE_MAP_READ, 0, 0, 0) : nullptr; if (!view) { Close(); return false; }
        auto *h = (const ListHead *)view; if (memcmp(h->magic, kMagic, 8) || !h->nodes || !h->names || (ULONGLONG)z.QuadPart != sizeof(ListHead) + (ULONGLONG)h->nodes * sizeof(Node) + h->names) { Close(); return false; }
        n = (const Node *)(view + sizeof(ListHead)); names = (const char *)(n + h->nodes); count = h->nodes; bool ok = !names[h->names - 1] && !n[0].parent;
        for (UINT32 i = 1; ok && i < count; i++) ok = n[i].parent < i && n[i].name > n[i - 1].name && n[i].name < h->names && (n[i].first == kEmpty || n[i].first < count);
        if (!ok) Close(); return ok;
    }
    // reads the drives from the top down into a new file; returns how many it listed
    static UINT32 Scan(const std::vector<wstring> &roots, const wstring &to, const std::atomic<bool> &on, bool quick = false) // quick: only people's own files, without Windows and the programs
    {
        seen = 0; ULONGLONG told = 0; std::vector<Node> v(1, Node{ 0, 0, 0, kEmpty }); string s(1, 0); auto add = [&](const wstring &name, UINT32 parent, UINT32 time, bool dir) { v.push_back({ (UINT32)s.size(), parent, time, dir ? kEmpty : 0 }); s += Utf8(name); s += '\0'; };
        for (auto &r : roots) { if (v[0].first == kEmpty) v[0].first = 1; add(r, 0, 0, true); }
        struct Entry { wstring name; UINT32 time; bool dir; }; struct Job { UINT32 at; wstring path; bool top; std::vector<Entry> in; }; std::vector<Job> jobs; bool quiet = GetThreadPriority(GetCurrentThread()) < THREAD_PRIORITY_BELOW_NORMAL;
        for (UINT32 i = 1; i < v.size() && v.size() < 6000000;) // some folders at a time, read side by side and then added in order
        {
            jobs.clear(); for (; i < v.size() && jobs.size() < 1024; i++) if (v[i].first == kEmpty) { wstring p = Wide(s.c_str() + v[i].name); for (UINT32 k = i; (k = v[k].parent);) p = Wide(s.c_str() + v[k].name) + L"\\" + p; jobs.push_back({ i, p, !v[i].parent, {} }); }
            std::atomic<size_t> next{ 0 }; auto work = [&] {
                if (quiet) SetThreadPriority(GetCurrentThread(), THREAD_MODE_BACKGROUND_BEGIN);
                for (size_t k; on && (k = next++) < jobs.size();)
                {
                    Job &j = jobs[k]; WIN32_FIND_DATAW d; HANDLE h = FindFirstFileExW((Long(j.path) + L"\\*").c_str(), FindExInfoBasic, &d, FindExSearchNameMatch, nullptr, FIND_FIRST_EX_LARGE_FETCH); if (h == INVALID_HANDLE_VALUE) continue;
                    do if (wcscmp(d.cFileName, L".") && wcscmp(d.cFileName, L"..") && !(quick ? SkipName(d.cFileName, j.top) || (j.top && StrStrIW(d.cFileName, L"Program Files") == d.cFileName) : Unlisted(d.cFileName)) && !SkipFound(d.dwFileAttributes, d.dwReserved0)) j.in.push_back({ d.cFileName, Seconds(d.ftLastWriteTime), (d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0 }); while (FindNextFileW(h, &d)); FindClose(h);
                }
            };
            if (jobs.size() < 8) { bool q = quiet; quiet = false; work(); quiet = q; } else { std::vector<std::thread> t; for (int k = 0; k < (quiet ? 2 : 12); k++) t.emplace_back(work); for (auto &x : t) x.join(); } if (!on) return 0;
            for (auto &j : jobs) for (auto &e : j.in) { if (v[j.at].first == kEmpty) v[j.at].first = (UINT32)v.size(); add(e.name, j.at, e.time, e.dir); }
            seen = (UINT32)v.size(); if (!listed && GetTickCount64() - told > 1500) { told = GetTickCount64(); PostMessageW(bar, WM_LISTED, 0, 0); }
        }
        ListHead hd; memcpy(hd.magic, kMagic, 8); hd.nodes = (UINT32)v.size(); hd.names = (UINT32)s.size();
        HANDLE f = CreateFileW(to.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr); if (f == INVALID_HANDLE_VALUE) return 0; DWORD w; ULONGLONG nb = v.size() * sizeof(Node);
        bool ok = WriteFile(f, &hd, sizeof hd, &w, nullptr) && WriteFile(f, v.data(), (DWORD)nb, &w, nullptr) && w == nb && WriteFile(f, s.data(), (DWORD)s.size(), &w, nullptr) && w == s.size(); CloseHandle(f);
        if (!ok) DeleteFileW(to.c_str()); return ok ? (UINT32)v.size() - 1 : 0;
    }
    UINT32 Lookup(const wstring &p) const // 0 when it is not in the list
    {
        UINT32 at = 0; size_t a = 0; if (!count) return 0;
        while (a < p.size())
        {
            size_t b = p.find(L'\\', a); if (b == wstring::npos) b = p.size(); UINT32 c = n[at].first, hit = 0; if (c == kEmpty || !c) return 0;
            for (; c < count && n[c].parent == at; c++) { const char *x = names + n[c].name; size_t k = b - a; if (((unsigned char)*x < 128 && p[a] < 128 && (*x | 32) != (p[a] | 32))) continue; wstring w = Wide(x); if (w.size() == k && CompareStringOrdinal(w.c_str(), (int)k, p.c_str() + a, (int)k, TRUE) == CSTR_EQUAL) { hit = c; break; } }
            if (!hit || gone.count(hit)) return 0; at = hit; a = b + 1;
        }
        return at;
    }
    static wstring Key(wstring p) { if (!p.empty()) CharLowerBuffW(&p[0], (DWORD)p.size()); return p; }
    void Remove(const wstring &p) { if (UINT32 i = Lookup(p)) gone.insert(i); wstring k = Key(p); extra.erase(k); k += L'\\'; for (auto it = extra.lower_bound(k); it != extra.end() && !it->first.compare(0, k.size(), k);) it = extra.erase(it); }
    void Add(const Extra &e) { if (!Lookup(e.path)) extra[Key(e.path)] = e; }

    // which of the words are in a name; plain letters are compared byte by byte, anything else letter by letter
    static BYTE Has(const char *s, size_t len, const std::vector<string> &plain, const std::vector<wstring> &wide, bool ascii)
    {
        static BYTE low[256]; if (!low['a']) { for (int i = 0; i < 256; i++) low[i] = (BYTE)(i >= 'A' && i <= 'Z' ? i + 32 : i); }
        BYTE m = 0;
        if (!ascii) { bool other = false; for (size_t i = 0; i < len; i++) other |= (signed char)s[i] < 0; if (other) { wstring w = Fold(Wide(string(s, len))); for (size_t k = 0; k < wide.size(); k++) if (w.find(wide[k]) != wstring::npos) m |= 1 << k; return m; } }
        for (size_t k = 0; k < plain.size(); k++) { const string &q = plain[k]; if (q.size() > len) continue; BYTE c = (BYTE)q[0]; for (size_t i = 0, e = len - q.size(); i <= e; i++) if (low[(BYTE)s[i]] == c) { size_t j = 1; while (j < q.size() && low[(BYTE)s[i + j]] == (BYTE)q[j]) j++; if (j == q.size()) { m |= 1 << k; break; } } }
        return m;
    }
    static bool Kind(const wstring &name, std::initializer_list<const wchar_t *> list) { size_t d = name.rfind(L'.'); if (d == wstring::npos) return false; for (auto x : list) if (!_wcsicmp(name.c_str() + d + 1, x)) return true; return false; }
    static wstring Plain(wstring s) { for (auto &c : s) if (c == L'-' || c == L'_') c = L' '; return s; } // my_logo-final and "my logo final" are the same
    static int WordAt(const wstring &f, const wstring &w) { int r = 2; for (size_t at = f.find(w); at != wstring::npos; at = f.find(w, at + 1)) { if (!at) return 0; if (!iswalnum(f[at - 1])) r = 1; } return r; } // 0 at the start, 1 at the start of a word, 2 inside one
    // lower is better: how well the name fits, then what kind of file it is and how lately it changed
    static int Rank(const wstring &name, const wstring &q, const std::vector<wstring> &words, bool dir, bool all, const wstring &path, UINT32 time, UINT32 now, bool whole, bool deep)
    {
        wstring f = Plain(Fold(name)); int r = 40;
        if (f.find(q) != wstring::npos) { int w = WordAt(f, q); size_t dot = dir ? wstring::npos : f.rfind(L'.'); r = !w ? (f.size() == q.size() || dot == q.size() ? 0 : 10) : w == 1 ? 20 : 32; }
        else if (all) { r = 23; for (auto &w : words) if (WordAt(f, Plain(w)) == 2) r = 32; }
        if (dir) r -= 3; else if (Kind(name, { L"ai", L"psd", L"psb", L"indd", L"pdf", L"eps", L"svg", L"fig", L"png", L"jpg", L"jpeg", L"webp", L"tif", L"tiff", L"mp4", L"mov", L"prproj", L"aep", L"docx", L"doc", L"xlsx", L"pptx", L"ttf", L"otf", L"zip" })) r -= 2;
        else if (Kind(name, { L"dll", L"log", L"json", L"js", L"ts", L"map", L"xml", L"ini", L"dat", L"bin", L"cache", L"sys", L"mui", L"manifest", L"cat", L"pdb", L"h", L"hpp", L"cpp", L"cs", L"py", L"pyc", L"pyi", L"lib", L"obj", L"etl", L"db", L"yml", L"yaml", L"md" })) r += 9;
        if (time && now > time) r -= now - time < 7 * 86400 ? 3 : now - time < 60 * 86400 ? 1 : 0;
        if (deep) r += 12; else if (StrStrIW(path.c_str(), L"\\Program Files") || path.find(L"\\.") != wstring::npos) r += whole ? 6 : 15; return r;
    }
    // the pictures in your own folders, a batch at a time, for finding one by what is in it
    std::vector<std::pair<wstring, UINT32>> Pictures(UINT32 after, size_t most, UINT32 &next)
    {
        std::vector<std::pair<wstring, UINT32>> out; std::lock_guard<std::mutex> l(m); std::vector<BYTE> under(count); auto nx = gone.begin(); next = 0;
        for (UINT32 i = 1; i < count; i++)
        {
            UINT32 up0 = n[i].parent; BYTE up = under[up0]; if (nx != gone.end() && *nx == i) { up = 1; ++nx; } if (up) { under[i] = 1; continue; }
            const char *s = names + n[i].name; size_t len = (i + 1 < count ? n[i + 1].name : NameEnd()) - n[i].name - 1; bool dir = n[i].first != 0;
            if (dir) { if (up0 && (Deep(s, len, !n[up0].parent) || s[0] == '.')) under[i] = 1; continue; }
            if (i <= after || !up0 || len < 5) continue; bool pic = false; for (auto x : { ".jpg", ".jpeg", ".png", ".webp", ".bmp" }) { size_t k = strlen(x); if (len > k && !_strnicmp(s + len - k, x, k)) pic = true; }
            if (!pic) continue; if (out.size() == most) { next = out.empty() ? 0 : next; return out; } out.push_back({ Path(i), n[i].time }); next = i;
        }
        next = 0; return out;
    }
    std::vector<Found> Find(const wstring &query, size_t most, bool whole = false, size_t *total = nullptr) // whole: also what Deep names, shortcuts and leftovers
    {
        wstring q = Fold(query); std::vector<wstring> wide; std::vector<string> plain; size_t a = 0; while (a < q.size()) { size_t b = q.find(L' ', a); if (b == wstring::npos) b = q.size(); if (b > a && wide.size() < 6) wide.push_back(q.substr(a, b - a)); a = b + 1; }
        for (size_t i = 0; i < wide.size() && wide.size() < 6; i++) { size_t c = wide[i].find_first_of(L"-_", 1); if (c != wstring::npos && c + 1 < wide[i].size()) { wide.push_back(wide[i].substr(c + 1)); wide[i].resize(c); } }
        std::vector<Found> out; if (total) *total = 0; if (wide.empty()) return out; bool ascii = true; for (auto &w : wide) { plain.push_back(Utf8(w)); for (wchar_t c : w) ascii &= c < 128; }
        q = Plain(q); while (!q.empty() && q.back() == L' ') q.pop_back(); while (!q.empty() && q[0] == L' ') q.erase(0, 1); BYTE all = (BYTE)((1 << wide.size()) - 1); struct Hit { int rank; UINT32 time, i; const Extra *e; bool deep; }; std::vector<Hit> hits;
        FILETIME ft; GetSystemTimeAsFileTime(&ft); UINT32 now = Seconds(ft); std::lock_guard<std::mutex> l(m); std::vector<BYTE> under(count); auto nx = gone.begin(); // 128: gone, 64: deep
        for (UINT32 i = 1; i < count; i++)
        {
            UINT32 up0 = n[i].parent; BYTE up = under[up0]; if (nx != gone.end() && *nx == i) { up |= 128; ++nx; } if ((up & 128) || (!whole && (up & 64))) { under[i] = up & 192; continue; }
            const char *s = names + n[i].name; size_t len = (i + 1 < count ? n[i + 1].name : NameEnd()) - n[i].name - 1; bool dir = n[i].first != 0;
            if (dir && !(up & 64) && up0 && Deep(s, len, !n[up0].parent)) { up |= 64; if (!whole) { under[i] = 64; continue; } }
            BYTE has = Has(s, len, plain, wide, ascii); if (dir) under[i] = up | has; if (!has || ((up | has) & 63) != all || !up0) continue;
            bool left = !dir && len > 4 && (!_strnicmp(s + len - 4, ".lnk", 4) || !_strnicmp(s + len - 4, ".tmp", 4)); if (left && !whole) continue;
            hits.push_back({ has == all ? 0 : 1, n[i].time, i, nullptr, left || (up & 64) });
        }
        for (auto &x : extra)
        {
            const wstring &p = x.second.path; size_t c = p.rfind(L'\\'); string nm = Utf8(p.substr(c + 1)), dir = Utf8(p.substr(0, c)); BYTE has = Has(nm.data(), nm.size(), plain, wide, ascii);
            if (has && (has | Has(dir.data(), dir.size(), plain, wide, ascii)) == all) hits.push_back({ has == all ? 0 : 1, x.second.time, 0, &x.second, false });
        }
        // a very common word: rank only the newest ones
        if (total) *total = hits.size(); auto newer = [](const Hit &x, const Hit &y) { return x.rank != y.rank ? x.rank < y.rank : x.time > y.time; };
        auto pick = [](const Hit &x, const Hit &y) { return x.deep != y.deep ? y.deep : x.rank != y.rank ? x.rank < y.rank : x.time > y.time; }; if (hits.size() > 20000) { std::nth_element(hits.begin(), hits.begin() + 20000, hits.end(), pick); hits.resize(20000); }
        for (auto &h : hits) { wstring p = h.e ? h.e->path : Path(h.i); h.rank = Rank(p.substr(p.rfind(L'\\') + 1), q, wide, h.e ? h.e->dir : n[h.i].first != 0, !h.rank, p, h.time, now, whole, h.deep); }
        size_t k = std::min(most, hits.size()); std::partial_sort(hits.begin(), hits.begin() + k, hits.end(), newer);
        for (size_t i = 0; i < k; i++) { auto &h = hits[i]; wstring p = h.e ? h.e->path : Path(h.i); out.push_back({ p, p.substr(p.rfind(L'\\') + 1), h.e ? h.e->dir : n[h.i].first != 0, h.time }); }
        if (whole) out.erase(std::remove_if(out.begin(), out.end(), [](const Found &f) { return GetFileAttributesW(Long(f.path).c_str()) == INVALID_FILE_ATTRIBUTES && GetLastError() != ERROR_ACCESS_DENIED; }), out.end()); // changes in there are not followed, only listed once a day
        return out;
    }
};
static DriveList drives; static std::atomic<bool> findOn{ false }, scanning{ false }, scanNow{ false };
static std::mutex watchM; static std::map<wstring, HANDLE> watched; static std::vector<Change> during; // changes made while the drives are being read
static std::condition_variable scanCv; static std::mutex scanM;

static bool External(const wstring &root) // a USB drive is listed but not watched: an open handle would stop Windows from ejecting it
{
    HANDLE h = CreateFileW((L"\\\\.\\" + root).c_str(), 0, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING, 0, nullptr); if (h == INVALID_HANDLE_VALUE) return false;
    STORAGE_PROPERTY_QUERY q = {}; q.PropertyId = StorageDeviceProperty; BYTE b[1024]; DWORD g = 0; bool ok = DeviceIoControl(h, IOCTL_STORAGE_QUERY_PROPERTY, &q, sizeof q, b, sizeof b, &g, nullptr); CloseHandle(h);
    if (!ok || g < sizeof(STORAGE_DEVICE_DESCRIPTOR)) return false; auto *d = (STORAGE_DEVICE_DESCRIPTOR *)b; return d->BusType == BusTypeUsb || d->RemovableMedia;
}
#ifdef TYPT_TESTS
static std::vector<wstring> Roots() { return { L"T:" }; } // a small folder that plays a drive
#else
static std::vector<wstring> Roots() { std::vector<wstring> v; DWORD m = GetLogicalDrives(); for (int i = 0; i < 26; i++) if (m >> i & 1) { wstring r = wstring(1, (wchar_t)(L'A' + i)) + L":"; if (GetDriveTypeW((r + L"\\").c_str()) == DRIVE_FIXED) v.push_back(r); } return v; }
#endif
static void AskScan() { scanNow = true; scanCv.notify_all(); }
static void AddTree(const wstring &p, std::vector<Extra> &out) // a folder that appeared may already be full
{
    WIN32_FILE_ATTRIBUTE_DATA a; if (!GetFileAttributesExW(Long(p).c_str(), GetFileExInfoStandard, &a) || SkipFound(a.dwFileAttributes, 0)) return; bool dir = a.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY; size_t at = out.size(); out.push_back({ p, Seconds(a.ftLastWriteTime), dir }); if (!dir) return;
    if (a.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) { WIN32_FIND_DATAW d; HANDLE h = FindFirstFileW(Long(p).c_str(), &d); if (h != INVALID_HANDLE_VALUE) { FindClose(h); if (SkipFound(d.dwFileAttributes, d.dwReserved0)) { out.resize(at); return; } } }
    for (; at < out.size() && out.size() < 20000; at++) if (out[at].dir)
    {
        wstring q = out[at].path; WIN32_FIND_DATAW d; HANDLE h = FindFirstFileExW((Long(q) + L"\\*").c_str(), FindExInfoBasic, &d, FindExSearchNameMatch, nullptr, FIND_FIRST_EX_LARGE_FETCH); if (h == INVALID_HANDLE_VALUE) continue;
        do if (wcscmp(d.cFileName, L".") && wcscmp(d.cFileName, L"..") && !SkipName(d.cFileName, false) && !SkipFound(d.dwFileAttributes, d.dwReserved0)) out.push_back({ q + L"\\" + d.cFileName, Seconds(d.ftLastWriteTime), (d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0 }); while (FindNextFileW(h, &d)); FindClose(h);
    }
    if (out.size() >= 20000) AskScan();
}
static void Changed(const Change &c)
{
    std::vector<Extra> v; if (c.added) AddTree(c.path, v); std::lock_guard<std::mutex> l(drives.m); if (scanning) during.push_back(c);
    if (!c.added) drives.Remove(c.path); else for (auto &e : v) drives.Add(e); if (drives.extra.size() > 30000) AskScan();
}
static void Watch(wstring root)
{
    HANDLE h = CreateFileW((root + L"\\").c_str(), FILE_LIST_DIRECTORY, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, nullptr); if (h == INVALID_HANDLE_VALUE) return;
    { std::lock_guard<std::mutex> l(watchM); if (!watched.emplace(root, h).second) { CloseHandle(h); return; } }
    std::thread([root, h] {
        std::vector<DWORD> buf(16384); DWORD g;
        while (findOn && ReadDirectoryChangesW(h, buf.data(), (DWORD)buf.size() * 4, TRUE, FILE_NOTIFY_CHANGE_FILE_NAME | FILE_NOTIFY_CHANGE_DIR_NAME, &g, nullptr, nullptr))
        {
            if (!g) { AskScan(); continue; } // too much at once to be told about
            for (BYTE *p = (BYTE *)buf.data();;) { auto *i = (FILE_NOTIFY_INFORMATION *)p; wstring f = root + L"\\" + wstring(i->FileName, i->FileNameLength / 2); if (!SkipPath(f)) Changed({ f, i->Action == FILE_ACTION_ADDED || i->Action == FILE_ACTION_RENAMED_NEW_NAME }); if (!i->NextEntryOffset) break; p += i->NextEntryOffset; }
        }
        std::lock_guard<std::mutex> l(watchM); watched.erase(root); CloseHandle(h);
    }).detach();
}
static void Rescan()
{
    bool first = !listed; { std::lock_guard<std::mutex> l(drives.m); during.clear(); scanning = true; } PostMessageW(bar, WM_LISTED, 0, 0);
    auto roots = Roots(); for (auto &r : roots) if (!External(r)) Watch(r);
    if (first) SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); else SetThreadPriority(GetCurrentThread(), THREAD_MODE_BACKGROUND_BEGIN); // later ones stay out of everybody's way
    wstring nu = drives.where + L".new"; UINT32 k = 0;
    for (int quick = first; quick >= 0; quick--) // the first time, people's own files can be found well before the programs are in the list
    {
        k = DriveList::Scan(roots, nu, findOn, quick); std::vector<Change> late;
        { std::lock_guard<std::mutex> l(drives.m); if (k && findOn) { drives.Close(); if (MoveFileExW(nu.c_str(), drives.where.c_str(), MOVEFILE_REPLACE_EXISTING) && drives.Open()) listed = k; else listed = 0; } if (!quick) scanning = false; late.swap(during); if (quick) during = late; }
        if (k) for (auto &c : late) Changed(c); PostMessageW(bar, WM_LISTED, 1, 1);
    }
    SetThreadPriority(GetCurrentThread(), first ? THREAD_PRIORITY_NORMAL : THREAD_MODE_BACKGROUND_END);
}
static void FindSwitch(bool on)
{
    static bool started; if (on == findOn) return; findOn = on;
    if (!on) { { std::lock_guard<std::mutex> l(watchM); for (auto &w : watched) CancelIoEx(w.second, nullptr); } std::lock_guard<std::mutex> l(drives.m); drives.Close(); listed = 0; DeleteFileW(drives.where.c_str()); return; }
    { std::lock_guard<std::mutex> l(drives.m); drives.where = DataDir() + L"\\drives.bin"; if (drives.Open()) listed = drives.count - 1; } scanNow = true;
    if (started) { scanCv.notify_all(); return; } started = true;
    std::thread([] {
        ULONGLONG at = 0; std::vector<wstring> had; if (listed) Sleep(20000); // the list from last time answers while Windows is still starting
        for (;;)
        {
            { std::unique_lock<std::mutex> l(scanM); scanCv.wait_for(l, std::chrono::minutes(10), [] { return scanNow && findOn; }); } if (!findOn) continue;
            auto r = Roots(); ULONGLONG t = GetTickCount64(); bool usb = false; for (auto &x : r) usb |= External(x);
            if (listed && at && r == had && t - at < (scanNow ? 30 : usb ? 120 : 1440) * 60000ull) { if (scanNow) Sleep(60000); continue; }
            scanNow = false; had = r; Rescan(); at = GetTickCount64();
        }
    }).detach();
}
