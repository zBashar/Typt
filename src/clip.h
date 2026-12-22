// ---------- clipboard history: kept on this PC, locked with the Windows account, and never what looks like a password ----------
struct Clip { UINT64 id = 0; wchar_t kind = L't'; wstring text; ULONGLONG time = 0; string mark; }; // t: text, f: files (one path a line), i: picture (the text is its size)
static std::mutex clipM; static std::vector<Clip> clips; static UINT64 clipNext = 1; static bool clipLoaded, clipDirty; static DWORD ownClip; static int clipTries;
static Worker clipWork;
static const size_t kClips = 300, kPictures = 60, kLongest = 50000;

static wstring ClipDir() { wstring d = DataDir() + L"\\clipboard"; CreateDirectoryW(d.c_str(), nullptr); return d; }
static wstring PicturePath(UINT64 id) { return ClipDir() + L"\\" + std::to_wstring(id) + L".bin"; }
static ULONGLONG NowMs() { FILETIME f; GetSystemTimeAsFileTime(&f); return ((ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime) / 10000 - 11644473600000ull; }
static bool ReadAll(const wstring &p, string &o, ULONGLONG most = 256u << 20)
{
    HANDLE f = CreateFileW(p.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr); if (f == INVALID_HANDLE_VALUE) return false; LARGE_INTEGER z; DWORD g = 0; bool ok = GetFileSizeEx(f, &z) && (ULONGLONG)z.QuadPart <= most;
    if (ok) { o.resize((size_t)z.QuadPart); ok = o.empty() || (ReadFile(f, &o[0], (DWORD)o.size(), &g, nullptr) && g == o.size()); } CloseHandle(f); return ok;
}
static bool WriteAll(const wstring &p, const string &d) // all of it or none: a power cut leaves the old file
{
    wstring t = p + L".new"; HANDLE f = CreateFileW(t.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr); if (f == INVALID_HANDLE_VALUE) return false; DWORD w = 0; bool ok = d.empty() || (WriteFile(f, d.data(), (DWORD)d.size(), &w, nullptr) && w == d.size()); CloseHandle(f);
    if (ok && MoveFileExW(t.c_str(), p.c_str(), MOVEFILE_REPLACE_EXISTING)) return true; DeleteFileW(t.c_str()); return false;
}
static string Locked(const string &d, bool lock) // only this Windows account can read it back
{
    DATA_BLOB a = { (DWORD)d.size(), (BYTE *)d.data() }, b = {}; if (!(lock ? CryptProtectData(&a, L"Typt", nullptr, nullptr, nullptr, CRYPTPROTECT_UI_FORBIDDEN, &b) : CryptUnprotectData(&a, nullptr, nullptr, nullptr, nullptr, CRYPTPROTECT_UI_FORBIDDEN, &b))) return "";
    string o((char *)b.pbData, b.cbData); SecureZeroMemory(b.pbData, b.cbData); LocalFree(b.pbData); return o;
}
// A guess, on purpose a wide one: one word that mixes kinds of characters the way passwords and keys do, or a payment card number.
static bool LooksSecret(const wstring &s0)
{
    wstring s = s0; while (!s.empty() && iswspace(s.back())) s.pop_back(); size_t b = 0; while (b < s.size() && iswspace(s[b])) b++; s = s.substr(b);
    if (StrStrW(s.c_str(), L"PRIVATE KEY-----")) return true;
    if (s.size() >= 13 && s.size() <= 23) { int sum = 0, k = 0; bool only = true; for (size_t i = s.size(); i-- && only;) { if (s[i] == L' ' || s[i] == L'-') continue; if (s[i] < L'0' || s[i] > L'9') { only = false; break; } int d = s[i] - L'0'; if (k++ & 1) { d *= 2; if (d > 9) d -= 9; } sum += d; } if (only && k >= 13 && k <= 19 && sum % 10 == 0) return true; }
    if (s.size() < 8 || s.size() > 200) return false; int up = 0, lo = 0, di = 0, sy = 0, turns = 0, last = -1;
    for (wchar_t c : s) { int t; if (iswspace(c) || c > 126) return false; if (c >= L'A' && c <= L'Z') { up++; t = 0; } else if (c >= L'a' && c <= L'z') { lo++; t = 1; } else if (c >= L'0' && c <= L'9') { di++; t = 2; } else { sy++; t = 3; } turns += t != last; last = t; }
    if (s.find(L"://") != wstring::npos || Starts(s, L"www.") || Starts(s, L"\\\\") || (s.size() > 2 && s[1] == L':' && s[2] == L'\\') || s[0] == L'/' || s[0] == L'#') return false; // links, paths, colours
    size_t at = s.find(L'@'), dot = s.rfind(L'.'); if (at != wstring::npos && at && dot != wstring::npos && dot > at + 1 && s.size() - dot >= 3 && s.size() - dot <= 7 && s.find(L'@', at + 1) == wstring::npos) return false; // an address
    if (dot != wstring::npos && dot && s.size() - dot >= 3 && s.size() - dot <= 6) { bool ext = true; for (size_t i = dot + 1; i < s.size(); i++) ext &= iswalnum(s[i]) != 0; if (ext && sy <= 4) return false; } // a file name
    if (!di && !sy) return false; int kinds = !!up + !!lo + !!di + !!sy;
    return kinds >= 3 ? turns >= 3 : s.size() >= 20 && di && (lo || up) && turns >= 6; // the second: long keys and tokens
}
static wstring OwnerName(HWND w) { DWORD pid = 0; wchar_t b[1024]; DWORD n = ARRAYSIZE(b); wstring s; if (!w || !GetWindowThreadProcessId(w, &pid)) return s; if (HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid)) { if (QueryFullProcessImageNameW(p, 0, b, &n)) s = PathFindFileNameW(b); CloseHandle(p); } return s; }
static bool OneOf(const wstring &n, std::initializer_list<const wchar_t *> l) { for (auto x : l) if (StrStrIW(n.c_str(), x)) return true; return false; }

static void SaveClips() // from clipWork, or when closing
{
    string o; { std::lock_guard<std::mutex> l(clipM); if (!clipDirty) return; clipDirty = false; o = "1\n"; for (auto &c : clips) { string t = Utf8(c.text); o += std::to_string(c.id) + " " + (char)c.kind + " " + std::to_string(c.time) + " " + (c.mark.empty() ? "-" : c.mark) + " " + std::to_string(t.size()) + "\n" + t + "\n"; } }
    string k = Locked(o, true); if (!k.empty()) WriteAll(ClipDir() + L"\\list.bin", k);
}
static void ClipChanged() { clipDirty = true; SetTimer(bar, T_CLIPSAVE, 3000, nullptr); PostMessageW(bar, WM_LISTED, 0, 0); }
static void LoadClips()
{
    std::lock_guard<std::mutex> l(clipM); if (clipLoaded) return; clipLoaded = true; string k, d; if (!ReadAll(ClipDir() + L"\\list.bin", k) || k.empty()) return; d = Locked(k, false); size_t p = d.find('\n'); if (p == string::npos) return; p++;
    while (p < d.size() && clips.size() < kClips) { unsigned long long id, t, n; char kind, mark[80]; size_t e = d.find('\n', p); if (e == string::npos || sscanf(d.substr(p, e - p).c_str(), "%llu %c %llu %79s %llu", &id, &kind, &t, mark, &n) != 5 || n > d.size() || e + 1 + n > d.size()) break; Clip c; c.id = id; c.kind = (wchar_t)kind; c.time = t; if (strcmp(mark, "-")) c.mark = mark; c.text = Wide(d.substr(e + 1, (size_t)n)); clips.push_back(c); clipNext = std::max(clipNext, id + 1); p = e + 1 + (size_t)n + 1; }
}
static void Trim() // holding clipM
{
    size_t pics = 0, letters = 0; ULONGLONG old = NowMs() - 30ull * 86400000;
    for (size_t i = 0; i < clips.size();) { auto &c = clips[i]; letters += c.text.size(); bool drop = i >= kClips || letters > 4000000 || c.time < old || (c.kind == L'i' && ++pics > kPictures); if (drop) { if (c.kind == L'i') DeleteFileW(PicturePath(c.id).c_str()); clips.erase(clips.begin() + i); } else i++; }
}
static void AddClip(Clip c) { std::lock_guard<std::mutex> l(clipM); for (size_t i = 0; i < clips.size(); i++) if (clips[i].kind == c.kind && clips[i].text == c.text && clips[i].mark == c.mark) { c.id = clips[i].id; clips.erase(clips.begin() + i); break; } if (!c.id) c.id = clipNext++; c.time = NowMs(); clips.insert(clips.begin(), c); Trim(); ClipChanged(); }

// ---------- pictures ----------
struct Wic { IWICImagingFactory *f = nullptr; Wic() { CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&f)); } ~Wic() { if (f) f->Release(); } };
static IWICBitmapSource *OpenPicture(IWICImagingFactory *f, const string &d)
{
    IStream *s = SHCreateMemStream((const BYTE *)d.data(), (UINT)d.size()); IWICBitmapDecoder *k = nullptr; IWICBitmapFrameDecode *fr = nullptr; IWICFormatConverter *c = nullptr; if (!s) return nullptr;
    if (SUCCEEDED(f->CreateDecoderFromStream(s, nullptr, WICDecodeMetadataCacheOnLoad, &k)) && SUCCEEDED(k->GetFrame(0, &fr)) && SUCCEEDED(f->CreateFormatConverter(&c)) && FAILED(c->Initialize(fr, GUID_WICPixelFormat32bppBGRA, WICBitmapDitherTypeNone, nullptr, 0, WICBitmapPaletteTypeCustom))) { c->Release(); c = nullptr; }
    if (fr) fr->Release(); if (k) k->Release(); s->Release(); return c;
}
static std::vector<BYTE> PngFrom(IWICImagingFactory *f, IWICBitmapSource *b);
static string SmallPng(const string &png, UINT W, UINT H)
{
    Wic w; if (!w.f) return ""; IWICBitmapSource *b = OpenPicture(w.f, png); string o; if (!b) return o; UINT x = 1, y = 1; b->GetSize(&x, &y); double k = std::min({ 1.0, (double)W / x, (double)H / y }); IWICBitmapScaler *s = nullptr;
    if (SUCCEEDED(w.f->CreateBitmapScaler(&s)) && SUCCEEDED(s->Initialize(b, std::max(1u, (UINT)(x * k)), std::max(1u, (UINT)(y * k)), WICBitmapInterpolationModeFant))) o = Base64(PngFrom(w.f, s)); if (s) s->Release(); b->Release(); return o;
}
static string DibFile(const string &d) // what the clipboard holds, as a .bmp file
{
    if (d.size() < sizeof(BITMAPINFOHEADER)) return ""; auto *h = (const BITMAPINFOHEADER *)d.data(); if (h->biSize < sizeof(BITMAPINFOHEADER) || h->biSize > d.size() || h->biBitCount > 32) return ""; DWORD pal = h->biClrUsed ? h->biClrUsed : h->biBitCount <= 8 ? 1u << h->biBitCount : 0; if (pal > 256) pal = 0;
    DWORD off = h->biSize + pal * 4 + (h->biCompression == BI_BITFIELDS && h->biSize == sizeof(BITMAPINFOHEADER) ? 12 : 0); if (off >= d.size()) return ""; BITMAPFILEHEADER f = {}; f.bfType = 0x4D42; f.bfOffBits = (DWORD)sizeof f + off; f.bfSize = (DWORD)(sizeof f + d.size()); return string((char *)&f, sizeof f) + d;
}
static void AddPicture(string data, bool png)
{
    Wic w; if (!w.f) return; if (!png) data = DibFile(data); if (data.empty()) return; IWICBitmapSource *b = OpenPicture(w.f, data); if (!b) return; UINT x = 0, y = 0; b->GetSize(&x, &y);
    if (!png) { auto v = PngFrom(w.f, b); data.assign(v.begin(), v.end()); } b->Release(); if (data.empty() || !x) return;
    Clip c; c.kind = L'i'; c.text = std::to_wstring(x) + L" × " + std::to_wstring(y); c.mark = Sha256(data); { std::lock_guard<std::mutex> l(clipM); for (auto &o : clips) if (o.mark == c.mark) c.id = o.id; if (!c.id) c.id = clipNext++; }
    if (!Exists(PicturePath(c.id))) { string k = Locked(data, true); if (k.empty() || !WriteAll(PicturePath(c.id), k)) return; } AddClip(c);
}

// ---------- watching ----------
static string Grab(UINT f, size_t most) { HANDLE h = GetClipboardData(f); string o; if (!h) return o; size_t n = GlobalSize(h); if (!n || n > most) return o; if (void *p = GlobalLock(h)) { o.assign((char *)p, n); GlobalUnlock(h); } return o; }
static void ClipSeen()
{
    if (!S.clip || GetClipboardSequenceNumber() == ownClip) return;
    static const UINT no1 = RegisterClipboardFormatW(L"ExcludeClipboardContentFromMonitorProcessing"), no2 = RegisterClipboardFormatW(L"Clipboard Viewer Ignore"), may = RegisterClipboardFormatW(L"CanIncludeInClipboardHistory"), pngF = RegisterClipboardFormatW(L"PNG");
    if (IsClipboardFormatAvailable(no1) || IsClipboardFormatAvailable(no2)) return; wstring who = OwnerName(GetClipboardOwner());
    if (OneOf(who, { L"1password", L"bitwarden", L"keepass", L"dashlane", L"lastpass", L"nordpass", L"protonpass", L"proton pass", L"enpass", L"roboform", L"keeper", L"authenticator" })) return;
    if (!OpenClipboard(bar)) { if (clipTries++ < 6) SetTimer(bar, T_CLIP, 80, nullptr); return; } clipTries = 0; Clip c; string pic; bool png = false;
    if (IsClipboardFormatAvailable(may)) { string v = Grab(may, 64); if (v.size() >= 4 && !*(const DWORD *)v.data()) { CloseClipboard(); return; } }
    if (IsClipboardFormatAvailable(CF_HDROP)) { if (HDROP d = (HDROP)GetClipboardData(CF_HDROP)) { UINT n = DragQueryFileW(d, 0xFFFFFFFF, nullptr, 0); wchar_t b[2048]; for (UINT i = 0; i < n && i < 200; i++) if (DragQueryFileW(d, i, b, ARRAYSIZE(b))) c.text += (i ? L"\n" : L"") + wstring(b); c.kind = L'f'; } }
    else if (IsClipboardFormatAvailable(CF_UNICODETEXT)) { string v = Grab(CF_UNICODETEXT, kLongest * 2 + 2); c.text.assign((const wchar_t *)v.data(), v.size() / 2); c.text.resize(wcsnlen(c.text.c_str(), c.text.size())); }
    // design programs only draw their picture when somebody asks, which can hang them on a big artwork, so theirs are left alone
    else if (!OneOf(who, { L"illustrator", L"photoshop", L"indesign", L"afterfx", L"premiere", L"coreldrw", L"affinity", L"designer.exe", L"acrobat", L"blender" }))
    { if (IsClipboardFormatAvailable(pngF)) { pic = Grab(pngF, 64u << 20); png = !pic.empty(); } if (pic.empty() && IsClipboardFormatAvailable(CF_DIB)) pic = Grab(CF_DIB, 140u << 20); }
    CloseClipboard(); if (!pic.empty()) { clipWork.Add([pic, png] { AddPicture(pic, png); }); return; }
    bool blank = true; for (wchar_t x : c.text) blank &= iswspace(x) != 0; if (blank || (c.kind == L't' && LooksSecret(c.text))) return; AddClip(c);
}
static HGLOBAL Block(const void *d, size_t n) { HGLOBAL h = GlobalAlloc(GMEM_MOVEABLE, n); if (h) { memcpy(GlobalLock(h), d, n); GlobalUnlock(h); } return h; }
static bool PutClip(const std::vector<std::pair<UINT, string>> &v)
{
    for (int i = 0; !OpenClipboard(bar); i++) { if (i > 8) return false; Sleep(20); } EmptyClipboard(); bool ok = false;
    for (auto &x : v) if (HGLOBAL h = Block(x.second.data(), x.second.size())) { if (SetClipboardData(x.first, h)) ok = true; else GlobalFree(h); } CloseClipboard(); ownClip = GetClipboardSequenceNumber(); return ok;
}
static string TextBlock(const wstring &t) { return string((const char *)t.c_str(), (t.size() + 1) * 2); }
static bool PutFiles(const std::vector<wstring> &f)
{
    DROPFILES d = {}; d.pFiles = sizeof d; d.fWide = TRUE; string o((char *)&d, sizeof d); for (auto &p : f) o += TextBlock(p); o += string(2, 0); DWORD copy = DROPEFFECT_COPY;
    return PutClip({ { CF_HDROP, o }, { RegisterClipboardFormatW(CFSTR_PREFERREDDROPEFFECT), string((char *)&copy, 4) } });
}
static bool PutPicture(const string &png)
{
    Wic w; if (!w.f) return false; IWICBitmapSource *b = OpenPicture(w.f, png); if (!b) return false; UINT x = 0, y = 0; b->GetSize(&x, &y); size_t n = (size_t)x * y * 4; if (!n || n > (512u << 20)) { b->Release(); return false; } std::vector<BYTE> px(n); bool ok = SUCCEEDED(b->CopyPixels(nullptr, x * 4, (UINT)n, px.data())); b->Release(); if (!ok) return false;
    for (size_t i = 0; i < n; i += 4) { int a = px[i + 3]; for (int k = 0; k < 3; k++) px[i + k] = (BYTE)((px[i + k] * a + 255 * (255 - a)) / 255); px[i + 3] = 255; } // programs that cannot read PNG get it on white
    BITMAPINFOHEADER h = { sizeof h, (LONG)x, (LONG)y, 1, 32, BI_RGB, (DWORD)n }; string d((char *)&h, sizeof h); d.reserve(d.size() + n); for (UINT r = y; r--;) d.append((char *)px.data() + (size_t)r * x * 4, x * 4);
    return PutClip({ { RegisterClipboardFormatW(L"PNG"), png }, { CF_DIB, d } });
}
static void PasteSoon() { HideBar(); if (front && IsWindow(front) && GetForegroundWindow() != front) SetForegroundWindow(front); SetTimer(bar, T_PASTE, 90, nullptr); } // a moment for the other window to be ready
static void PasteNow()
{
    HWND f = GetForegroundWindow(); if (!f || f == bar) return; std::vector<INPUT> v; auto key = [&](WORD k, bool up) { INPUT i = {}; i.type = INPUT_KEYBOARD; i.ki.wVk = k; i.ki.dwFlags = up ? KEYEVENTF_KEYUP : 0; v.push_back(i); };
    for (WORD k : { VK_SHIFT, VK_MENU, VK_LWIN, VK_RWIN }) if (GetAsyncKeyState(k) < 0) key(k, true); key(VK_CONTROL, false); key('V', false); key('V', true); key(VK_CONTROL, true); SendInput((UINT)v.size(), v.data(), sizeof(INPUT));
}
static void SendClips(const wstring &seq, const wstring &q, size_t most)
{
    wstring w = Fold(q), js = L"{\"type\":\"clips\",\"seq\":" + std::to_wstring(_wtoi(seq.c_str())) + L",\"list\":["; size_t k = 0; std::lock_guard<std::mutex> l(clipM);
    for (auto &c : clips) { if (k >= most) break; if (!w.empty() && Fold(c.text).find(w) == wstring::npos) continue; js += (k++ ? L",[" : L"[") + std::to_wstring(c.id) + L",\"" + c.kind + L"\"," + Json(c.text.substr(0, 300)) + L"," + std::to_wstring(c.time) + L"]"; } ToPage(js + L"]}");
}
static bool ClipById(UINT64 id, Clip &o) { std::lock_guard<std::mutex> l(clipM); for (auto &c : clips) if (c.id == id) { o = c; return true; } return false; }
static void ForgetClip(UINT64 id) { std::lock_guard<std::mutex> l(clipM); for (size_t i = 0; i < clips.size(); i++) if (!id || clips[i].id == id) { if (clips[i].kind == L'i') DeleteFileW(PicturePath(clips[i].id).c_str()); clips.erase(clips.begin() + i--); } ClipChanged(); }
static bool UseClip(UINT64 id)
{
    Clip c; if (!ClipById(id, c)) return false; bool ok;
    if (c.kind == L'i') { string k; ok = ReadAll(PicturePath(id), k) && PutPicture(Locked(k, false)); }
    else if (c.kind == L'f') { std::vector<wstring> f; size_t a = 0; while (a <= c.text.size()) { size_t b = c.text.find(L'\n', a); if (b == wstring::npos) b = c.text.size(); if (b > a) f.push_back(c.text.substr(a, b - a)); a = b + 1; } ok = PutFiles(f); }
    else ok = PutClip({ { CF_UNICODETEXT, TextBlock(c.text) } }); if (ok) AddClip(c); return ok;
}
