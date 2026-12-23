// Typt for Windows: one bar on a shortcut. The bar itself is a page on the Kashkool site, shown with the web engine
// that comes with Windows. This file is the part only a program can do: the shortcut, the tray, starting apps, finding files,
// telling Snipt what to do, and keeping itself up to date.
#define NOMINMAX
#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <shlwapi.h>
#include <wincodec.h>
#include <winhttp.h>
#include <bcrypt.h>
#include <dwmapi.h>
#include <tlhelp32.h>
#include <wincrypt.h>
#include <winioctl.h>
#include <math.h>
#include <powrprof.h>
#include <string>
#include <vector>
#include <set>
#include <map>
#include <deque>
#include <mutex>
#include <thread>
#include <condition_variable>
#include <functional>
#include <atomic>
#include <algorithm>
#include "webview2.h"
#include "version.h"
using std::wstring; using std::string;

static const wchar_t *const kOrigin = L"https://astonishing-rugelach-2c60c1.netlify.app", *const kTestOrigin = L"https://test--astonishing-rugelach-2c60c1.netlify.app", *const kReleases = L"/zBashar/Typt/releases"; // on github.com
// Typt was called Kashkool up to 1.0.1. The first start of a newer copy moves the program file, its settings and its start-up entry to the new name (DataDir and TakeNewName).
// Only names that nobody sees keep the old word (the window classes and the mutex), so that an old copy and a new one never run side by side.
static const wchar_t *const kClass = L"KashkoolBar", *const kToolClass = L"KashkoolTool";
enum { WM_TRAY = WM_APP + 1, WM_OPEN, WM_PAGE, WM_BALLOON, WM_CMD, WM_UPDATED, WM_LISTED };
enum { T_SUSPEND = 1, T_UPDATE, T_SNIPT, T_RETRY, T_UNVEIL, T_RESTART, T_FRONT, T_CLIP, T_CLIPSAVE, T_PASTE };
enum { M_OPEN = 1, M_SETTINGS, M_QUIT };

static HINSTANCE inst; static HWND bar; static UINT taskbarCreated;
static ICoreWebView2Environment *env; static ICoreWebView2Controller *ctl; static ICoreWebView2 *web;
static bool ready, loaded, shown, suspended, updateReady; static bool darkTheme; static wstring sniptCommand; static ULONGLONG hiddenAt;
static HICON icon;
static HWND front;       // the window the bar opened over: where a paste goes
static bool busy; // the page is working on a picture

// ---------- small helpers ----------
static wstring Env(const wchar_t *n) { wchar_t b[MAX_PATH * 2]; DWORD k = GetEnvironmentVariableW(n, b, ARRAYSIZE(b)); return wstring(b, k < ARRAYSIZE(b) ? k : 0); }
static wstring SelfPath() { wchar_t b[2048]; return wstring(b, GetModuleFileNameW(nullptr, b, ARRAYSIZE(b))); }
static wstring FindData()
{
    wstring d = Env(L"LOCALAPPDATA") + L"\\Typt", old = Env(L"LOCALAPPDATA") + L"\\Kashkool";
    if (!PathFileExistsW(d.c_str()) && PathFileExistsW(old.c_str()))
    {
        for (int i = 0; i < 50; i++) { if (MoveFileW(old.c_str(), d.c_str())) return d; Sleep(100); } // the web engine of the copy that just closed may still hold it
        return old; // next time
    }
    CreateDirectoryW(d.c_str(), nullptr); return d;
}
static wstring DataDir() { static const wstring d = FindData(); return d; }
static wstring Json(const wstring &s) { wstring o = L"\""; for (wchar_t c : s) { if (c == L'"' || c == L'\\') { o += L'\\'; o += c; } else if (c < 32) { wchar_t b[8]; swprintf(b, 8, L"\\u%04x", c); o += b; } else o += c; } return o + L"\""; }
static std::vector<wstring> Split(const wstring &s) { std::vector<wstring> o(1); for (wchar_t c : s) if (c == L'\t') o.emplace_back(); else o.back() += c; return o; }
static bool Starts(const wstring &s, const wchar_t *p) { return !s.compare(0, wcslen(p), p); }
static wstring Wide(const string &s) { int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0); wstring w(n, 0); MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), &w[0], n); return w; }
static void ToPage(const wstring &json) { PostMessageW(bar, WM_PAGE, 0, (LPARAM) new wstring(json)); } // from any thread
static void OpenOutside(const wstring &u) { if (Starts(u, L"https://") || Starts(u, L"http://")) ShellExecuteW(nullptr, L"open", u.c_str(), nullptr, nullptr, SW_SHOWNORMAL); }

// ---------- settings: a small text file ----------
static struct { int mod = MOD_SHIFT, vk = VK_SPACE; bool autoUpdate = true, early = false, clip = true, find = true; wstring snipt; } S;
static bool testDown; static const wchar_t *Origin() { return S.early && !testDown ? kTestOrigin : kOrigin; } // where the bar's page comes from
static wstring IniPath() { return DataDir() + L"\\settings.ini"; }
static void LoadSettings()
{
    wstring f = IniPath(); wchar_t b[1024];
    S.mod = GetPrivateProfileIntW(L"bar", L"mod", S.mod, f.c_str()); S.vk = GetPrivateProfileIntW(L"bar", L"key", S.vk, f.c_str());
    S.autoUpdate = GetPrivateProfileIntW(L"bar", L"updates", 1, f.c_str()); S.early = GetPrivateProfileIntW(L"bar", L"early", 0, f.c_str()); S.clip = GetPrivateProfileIntW(L"bar", L"clipboard", 1, f.c_str()); S.find = GetPrivateProfileIntW(L"bar", L"drives", 1, f.c_str());
    GetPrivateProfileStringW(L"bar", L"snipt", L"", b, ARRAYSIZE(b), f.c_str()); S.snipt = b;
}
static void SaveSettings()
{
    wstring f = IniPath();
    WritePrivateProfileStringW(L"bar", L"mod", std::to_wstring(S.mod).c_str(), f.c_str()); WritePrivateProfileStringW(L"bar", L"key", std::to_wstring(S.vk).c_str(), f.c_str());
    WritePrivateProfileStringW(L"bar", L"updates", S.autoUpdate ? L"1" : L"0", f.c_str()); WritePrivateProfileStringW(L"bar", L"early", S.early ? L"1" : L"0", f.c_str()); WritePrivateProfileStringW(L"bar", L"clipboard", S.clip ? L"1" : L"0", f.c_str()); WritePrivateProfileStringW(L"bar", L"drives", S.find ? L"1" : L"0", f.c_str()); WritePrivateProfileStringW(L"bar", L"snipt", S.snipt.c_str(), f.c_str());
}
static const wchar_t *const kRun = L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
static bool Startup() { DWORD n = 0; return RegGetValueW(HKEY_CURRENT_USER, kRun, L"Typt", RRF_RT_REG_SZ, nullptr, nullptr, &n) == ERROR_SUCCESS; }
static void SetStartup(bool on, const wstring &exe = SelfPath())
{
    wstring v = L"\"" + exe + L"\" hidden";
    if (on) RegSetKeyValueW(HKEY_CURRENT_USER, kRun, L"Typt", REG_SZ, v.c_str(), (DWORD)(v.size() + 1) * 2); else RegDeleteKeyValueW(HKEY_CURRENT_USER, kRun, L"Typt");
}

// ---------- from Kashkool to Typt, once ----------
static void MoveStartup(const wstring &exe)
{
    DWORD n = 0; if (RegGetValueW(HKEY_CURRENT_USER, kRun, L"Kashkool", RRF_RT_REG_SZ, nullptr, nullptr, &n)) return;
    SetStartup(true, exe); RegDeleteKeyValueW(HKEY_CURRENT_USER, kRun, L"Kashkool");
    const wchar_t *k = L"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\StartupApproved\\Run"; BYTE b[64]; n = sizeof b; // on or off in Task Manager
    if (!RegGetValueW(HKEY_CURRENT_USER, k, L"Kashkool", RRF_RT_REG_BINARY, nullptr, b, &n)) { RegSetKeyValueW(HKEY_CURRENT_USER, k, L"Typt", REG_BINARY, b, n); RegDeleteKeyValueW(HKEY_CURRENT_USER, k, L"Kashkool"); }
}
static void MoveShortcuts(const wstring &from, const wstring &to) // the ones on the desktop, in Start and on the taskbar
{
    const wchar_t *sub[] = { L"", L"", L"\\Microsoft\\Internet Explorer\\Quick Launch\\User Pinned\\TaskBar" }; const KNOWNFOLDERID *id[] = { &FOLDERID_Desktop, &FOLDERID_Programs, &FOLDERID_RoamingAppData };
    for (int i = 0; i < 3; i++)
    {
        PWSTR p = nullptr; if (FAILED(SHGetKnownFolderPath(*id[i], 0, nullptr, &p))) { CoTaskMemFree(p); continue; }
        wstring dir = wstring(p) + sub[i] + L"\\"; CoTaskMemFree(p); std::vector<wstring> names; WIN32_FIND_DATAW d; HANDLE f = FindFirstFileW((dir + L"*.lnk").c_str(), &d);
        if (f != INVALID_HANDLE_VALUE) { do names.push_back(d.cFileName); while (FindNextFileW(f, &d)); FindClose(f); }
        for (auto &n : names)
        {
            IShellLinkW *l = nullptr; IPersistFile *pf = nullptr; wchar_t t[2048] = L""; bool ours = false; wstring file = dir + n;
            if (SUCCEEDED(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&l))) && SUCCEEDED(l->QueryInterface(IID_PPV_ARGS(&pf))) && SUCCEEDED(pf->Load(file.c_str(), STGM_READWRITE)) && SUCCEEDED(l->GetPath(t, ARRAYSIZE(t), nullptr, 0)))
                ours = !_wcsicmp(t, from.c_str()) && SUCCEEDED(l->SetPath(to.c_str())) && SUCCEEDED(pf->Save(file.c_str(), TRUE));
            if (pf) pf->Release();
            if (l) l->Release();
            if (ours && i < 2 && StrStrIW(n.c_str(), L"kashkool")) MoveFileW(file.c_str(), (dir + L"Typt.lnk").c_str()); // a pin on the taskbar is tied to its file name
        }
    }
}
static bool OlderTypt(const wstring &f) // another copy of this program, not newer than this one
{
    DWORD z, n = GetFileVersionInfoSizeW(f.c_str(), &z); if (!n) return false;
    std::vector<BYTE> b(n); wchar_t *name; VS_FIXEDFILEINFO *a; UINT k; const WORD me[] = { TYPT_NUMBERS };
    if (!GetFileVersionInfoW(f.c_str(), 0, n, b.data()) || !VerQueryValueW(b.data(), L"\\StringFileInfo\\040904b0\\ProductName", (void **)&name, &k) || !k || wcscmp(name, L"Typt") || !VerQueryValueW(b.data(), L"\\", (void **)&a, &k)) return false;
    ULONGLONG theirs = (ULONGLONG)a->dwFileVersionMS << 32 | a->dwFileVersionLS, mine = (ULONGLONG)me[0] << 48 | (ULONGLONG)me[1] << 32 | (ULONGLONG)me[2] << 16 | me[3]; return theirs <= mine;
}
static bool TakeNewName(bool hidden) // Kashkool.exe becomes Typt.exe and starts again under that name. True: this copy is done
{
    wstring me = SelfPath(); size_t cut = me.rfind(L'\\') + 1; wstring to = me.substr(0, cut) + L"Typt.exe"; MoveStartup(me);
    if (!StrStrIW(me.c_str() + cut, L"kashkool")) return false;
    for (int i = 0; i < 30 && !DeleteFileW((me + L".old").c_str()) && GetLastError() != ERROR_FILE_NOT_FOUND; i++) Sleep(100); // the copy before the update may still be closing
    if (!MoveFileExW(me.c_str(), to.c_str(), OlderTypt(to) ? MOVEFILE_REPLACE_EXISTING : 0)) return false;
    if ((INT_PTR)ShellExecuteW(nullptr, L"open", to.c_str(), hidden ? L"restarted hidden" : L"restarted", nullptr, SW_SHOWNORMAL) <= 32) { MoveFileW(to.c_str(), me.c_str()); return false; }
    if (Startup()) SetStartup(true, to);
    MoveShortcuts(me, to); return true;
}

// ---------- background work, one thread per kind so a slow file search never holds up app icons ----------
struct Worker
{
    std::mutex m; std::condition_variable cv; std::deque<std::function<void()>> q;
    void Start() { std::thread([this] { CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED); for (;;) { std::function<void()> f; { std::unique_lock<std::mutex> l(m); cv.wait(l, [this] { return !q.empty(); }); f = std::move(q.front()); q.pop_front(); } f(); } }).detach(); }
    void Add(std::function<void()> f, bool only = false) { { std::lock_guard<std::mutex> l(m); if (only) q.clear(); q.push_back(std::move(f)); } cv.notify_one(); }
};
static Worker appWork, fileWork, netWork, seeWork;

// ---------- apps: everything in the Start menu, Store apps included ----------
static std::mutex known; static std::set<wstring> knownApps, knownFiles; static ULONGLONG appsAt;
static void ListApps()
{
    IShellItem *folder = nullptr; if (FAILED(SHCreateItemFromParsingName(L"shell:AppsFolder", nullptr, IID_PPV_ARGS(&folder)))) return;
    IEnumShellItems *en = nullptr; std::set<wstring> ids; wstring js = L"{\"type\":\"apps\",\"list\":["; bool first = true;
    if (SUCCEEDED(folder->BindToHandler(nullptr, BHID_EnumItems, IID_PPV_ARGS(&en))))
    {
        IShellItem *it; while (en->Next(1, &it, nullptr) == S_OK)
        {
            LPWSTR n = nullptr, id = nullptr;
            if (SUCCEEDED(it->GetDisplayName(SIGDN_NORMALDISPLAY, &n)) && SUCCEEDED(it->GetDisplayName(SIGDN_PARENTRELATIVEPARSING, &id)))
            {
                wstring N = n, I = id; size_t dot = I.rfind(L'.'); wstring ext = dot == wstring::npos ? L"" : I.substr(dot);
                bool doc = false; for (auto x : { L".txt", L".html", L".htm", L".url", L".chm", L".pdf", L".rtf" }) doc |= !_wcsicmp(ext.c_str(), x);
                if (!doc && !StrStrIW(N.c_str(), L"uninstall") && !Starts(I, L"http") && ids.insert(I).second) { js += (first ? L"[" : L",[") + Json(I) + L"," + Json(N) + L"]"; first = false; }
            }
            CoTaskMemFree(n); CoTaskMemFree(id); it->Release();
        }
        en->Release();
    }
    folder->Release(); { std::lock_guard<std::mutex> l(known); knownApps = ids; }
    ToPage(js + L"]}");
}
static string Base64(const std::vector<BYTE> &d)
{
    static const char t[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; string o; size_t i = 0;
    for (; i + 2 < d.size(); i += 3) { unsigned v = d[i] << 16 | d[i + 1] << 8 | d[i + 2]; o += t[v >> 18]; o += t[v >> 12 & 63]; o += t[v >> 6 & 63]; o += t[v & 63]; }
    if (i < d.size()) { unsigned v = d[i] << 16 | (i + 1 < d.size() ? d[i + 1] << 8 : 0); o += t[v >> 18]; o += t[v >> 12 & 63]; o += i + 1 < d.size() ? t[v >> 6 & 63] : '='; o += '='; }
    return o;
}
static std::vector<BYTE> PngFrom(IWICImagingFactory *f, IWICBitmapSource *b)
{
    std::vector<BYTE> out; IStream *s = nullptr; IWICBitmapEncoder *e = nullptr; IWICBitmapFrameEncode *fr = nullptr;
    if (SUCCEEDED(CreateStreamOnHGlobal(nullptr, TRUE, &s)) && SUCCEEDED(f->CreateEncoder(GUID_ContainerFormatPng, nullptr, &e))
        && SUCCEEDED(e->Initialize(s, WICBitmapEncoderNoCache)) && SUCCEEDED(e->CreateNewFrame(&fr, nullptr)) && SUCCEEDED(fr->Initialize(nullptr)) && SUCCEEDED(fr->WriteSource(b, nullptr)) && SUCCEEDED(fr->Commit()) && SUCCEEDED(e->Commit()))
    {
        STATSTG st; s->Stat(&st, STATFLAG_NONAME); LARGE_INTEGER z = {}; s->Seek(z, STREAM_SEEK_SET, nullptr); out.resize((size_t)st.cbSize.QuadPart); ULONG got; s->Read(out.data(), (ULONG)out.size(), &got);
    }
    if (fr) fr->Release(); if (e) e->Release(); if (s) s->Release(); return out;
}
static std::vector<BYTE> PngOf(HBITMAP h)
{
    std::vector<BYTE> out; IWICImagingFactory *f = nullptr; if (FAILED(CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&f)))) return out;
    IWICBitmap *b = nullptr; if (SUCCEEDED(f->CreateBitmapFromHBITMAP(h, nullptr, WICBitmapUsePremultipliedAlpha, &b))) { out = PngFrom(f, b); b->Release(); } f->Release(); return out;
}
static void SendIcon(const wstring &id, bool app)
{
    wstring p = app ? L"shell:AppsFolder\\" + id : id; IShellItemImageFactory *f = nullptr; HBITMAP h = nullptr; string b;
    if (SUCCEEDED(SHCreateItemFromParsingName(p.c_str(), nullptr, IID_PPV_ARGS(&f)))) { SIZE z = { 48, 48 }; if (SUCCEEDED(f->GetImage(z, SIIGBF_ICONONLY, &h))) { b = Base64(PngOf(h)); DeleteObject(h); } f->Release(); }
    if (!b.empty()) ToPage(L"{\"type\":\"icon\",\"id\":" + Json(id) + L",\"png\":\"" + wstring(b.begin(), b.end()) + L"\"}");
}

#include "drives.h"

// ---------- files: our own list of every drive; while that is off or not made yet, the search index Windows keeps ----------
static HRESULT Call(IDispatch *d, const wchar_t *name, WORD kind, std::vector<VARIANT> args, VARIANT *res)
{
    DISPID id, put = DISPID_PROPERTYPUT; LPOLESTR n = (LPOLESTR)name; if (!d) return E_POINTER; HRESULT r = d->GetIDsOfNames(IID_NULL, &n, 1, LOCALE_INVARIANT, &id); if (FAILED(r)) return r;
    std::vector<VARIANT> rev(args.rbegin(), args.rend()); DISPPARAMS p = { rev.data(), nullptr, (UINT)rev.size(), 0 }; if (kind == DISPATCH_PROPERTYPUT) { p.rgdispidNamedArgs = &put; p.cNamedArgs = 1; }
    return d->Invoke(id, IID_NULL, LOCALE_INVARIANT, kind, &p, res, nullptr, nullptr);
}
static VARIANT VStr(const wstring &s) { VARIANT v; VariantInit(&v); v.vt = VT_BSTR; v.bstrVal = SysAllocString(s.c_str()); return v; }
static VARIANT VInt(int i) { VARIANT v; VariantInit(&v); v.vt = VT_I4; v.lVal = i; return v; }
static wstring Field(IDispatch *rs, int i)
{
    VARIANT f, item, val; VariantInit(&f); VariantInit(&item); VariantInit(&val); wstring o;
    if (SUCCEEDED(Call(rs, L"Fields", DISPATCH_PROPERTYGET, {}, &f)) && f.vt == VT_DISPATCH && SUCCEEDED(Call(f.pdispVal, L"Item", DISPATCH_PROPERTYGET, { VInt(i) }, &item)) && item.vt == VT_DISPATCH && SUCCEEDED(Call(item.pdispVal, L"Value", DISPATCH_PROPERTYGET, {}, &val)) && val.vt == VT_BSTR && val.bstrVal) o = val.bstrVal;
    VariantClear(&val); VariantClear(&item); VariantClear(&f); return o;
}
static void FindFiles(const wstring &seq, wstring q, size_t most = 8, bool whole = false)
{
    if (findOn && listed)
    {
        size_t total; auto r = drives.Find(q, std::min<size_t>(most, 1000), whole, &total); wstring js = L"{\"type\":\"files\",\"seq\":" + std::to_wstring(_wtoi(seq.c_str())) + L",\"total\":" + std::to_wstring(total) + L",\"list\":[";
        for (size_t i = 0; i < r.size(); i++) js += (i ? L",[" : L"[") + Json(r[i].path) + L"," + Json(r[i].name) + (r[i].dir ? L",1," : L",0,") + std::to_wstring(r[i].time * 1000ull) + L"]";
        { std::lock_guard<std::mutex> l(known); if (knownFiles.size() > 5000) knownFiles.clear(); for (auto &x : r) knownFiles.insert(x.path); } ToPage(js + L"]}"); return;
    }
    wstring js = L"{\"type\":\"files\",\"seq\":" + std::to_wstring(_wtoi(seq.c_str())) + L",\"list\":["; bool first = true; std::set<wstring> found;
    wstring like; for (wchar_t c : q) { if (c == L'\'') like += L"''"; else if (c == L'%' || c == L'_' || c == L'[') { like += L'['; like += c; like += L']'; } else like += c; }
    CLSID c1, c2; IDispatch *con = nullptr, *rs = nullptr;
    if (SUCCEEDED(CLSIDFromProgID(L"ADODB.Connection", &c1)) && SUCCEEDED(CLSIDFromProgID(L"ADODB.Recordset", &c2)) && SUCCEEDED(CoCreateInstance(c1, nullptr, CLSCTX_INPROC_SERVER, IID_IDispatch, (void **)&con)) && SUCCEEDED(CoCreateInstance(c2, nullptr, CLSCTX_INPROC_SERVER, IID_IDispatch, (void **)&rs)))
    {
        VARIANT cs = VStr(L"Provider=Search.CollatorDSO;Extended Properties='Application=Windows';"), vc; VariantInit(&vc); vc.vt = VT_DISPATCH; vc.pdispVal = con;
        VARIANT sql = VStr(L"SELECT TOP 40 System.ItemPathDisplay, System.ItemNameDisplay FROM SystemIndex WHERE SCOPE='file:' AND System.FileName LIKE '%" + like + L"%' ORDER BY System.DateModified DESC");
        if (SUCCEEDED(Call(con, L"Open", DISPATCH_METHOD, { cs }, nullptr)) && SUCCEEDED(Call(rs, L"Open", DISPATCH_METHOD, { sql, vc }, nullptr)))
            for (int n = 0; n < 40 && found.size() < 8; n++)
            {
                VARIANT eof; VariantInit(&eof); if (FAILED(Call(rs, L"EOF", DISPATCH_PROPERTYGET, {}, &eof)) || eof.boolVal) break;
                wstring p = Field(rs, 0), nm = Field(rs, 1); size_t dot = p.rfind(L'.');
                if (!p.empty() && !StrStrIW(p.c_str(), L"\\AppData\\") && !StrStrIW(p.c_str(), L"\\node_modules\\") && !(dot != wstring::npos && !_wcsicmp(p.c_str() + dot, L".lnk")) && found.insert(p).second)
                { js += (first ? L"[" : L",[") + Json(p) + L"," + Json(nm.empty() ? PathFindFileNameW(p.c_str()) : nm) + L"]"; first = false; }
                if (FAILED(Call(rs, L"MoveNext", DISPATCH_METHOD, {}, nullptr))) break;
            }
        Call(rs, L"Close", DISPATCH_METHOD, {}, nullptr); Call(con, L"Close", DISPATCH_METHOD, {}, nullptr); VariantClear(&cs); VariantClear(&sql);
    }
    if (rs) rs->Release(); if (con) con->Release();
    { std::lock_guard<std::mutex> l(known); if (knownFiles.size() > 2000) knownFiles.clear(); knownFiles.insert(found.begin(), found.end()); }
    ToPage(js + L"]}");
}

// ---------- Snipt: a separate program; it takes orders on its command line ----------
static bool Exists(const wstring &p) { DWORD a = GetFileAttributesW(p.c_str()); return a != INVALID_FILE_ATTRIBUTES && !(a & FILE_ATTRIBUTE_DIRECTORY); }
static wstring FindSnipt()
{
    if (HWND w = FindWindowW(L"SniptMain", nullptr)) // running: ask Windows where it lives
    {
        DWORD pid; GetWindowThreadProcessId(w, &pid); if (HANDLE p = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid)) { wchar_t b[2048]; DWORD n = ARRAYSIZE(b); wstring s; if (QueryFullProcessImageNameW(p, 0, b, &n)) s.assign(b, n); CloseHandle(p); if (!s.empty()) { if (s != S.snipt) { S.snipt = s; SaveSettings(); } return s; } }
    }
    if (!S.snipt.empty() && Exists(S.snipt)) return S.snipt;
    wstring lnk = Env(L"APPDATA") + L"\\Microsoft\\Windows\\Start Menu\\Programs\\Snipt.lnk"; IShellLinkW *l = nullptr; IPersistFile *f = nullptr; wchar_t t[2048] = L"";
    if (Exists(lnk) && SUCCEEDED(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&l)))) { if (SUCCEEDED(l->QueryInterface(IID_PPV_ARGS(&f)))) { if (SUCCEEDED(f->Load(lnk.c_str(), STGM_READ))) l->GetPath(t, ARRAYSIZE(t), nullptr, 0); f->Release(); } l->Release(); }
    return *t && Exists(t) ? wstring(t) : L"";
}
static void RunSnipt(const wstring &cmd)
{
    wstring p = FindSnipt(); if (p.empty()) return;
    wstring line = L"\"" + p + L"\" " + cmd; STARTUPINFOW si = { sizeof si }; PROCESS_INFORMATION pi; AllowSetForegroundWindow(ASFW_ANY);
    if (CreateProcessW(p.c_str(), &line[0], nullptr, nullptr, FALSE, 0, nullptr, nullptr, &si, &pi)) { CloseHandle(pi.hThread); CloseHandle(pi.hProcess); }
}

// ---------- updates: a small file in each GitHub release says which version it is ----------
// Everyone gets the latest full release. With "Test versions" on, the rolling release called "test" counts too, whichever is newer.
static bool Fetch(const wstring &path, string &out, size_t most)
{
    bool ok = false; HINTERNET s = WinHttpOpen(L"Typt/" TYPT_VERSION_W, WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, nullptr, nullptr, 0), c = s ? WinHttpConnect(s, L"github.com", INTERNET_DEFAULT_HTTPS_PORT, 0) : nullptr, r = c ? WinHttpOpenRequest(c, L"GET", path.c_str(), nullptr, nullptr, nullptr, WINHTTP_FLAG_SECURE | WINHTTP_FLAG_REFRESH) : nullptr;
    if (r && WinHttpSendRequest(r, nullptr, 0, nullptr, 0, 0, 0) && WinHttpReceiveResponse(r, nullptr))
    {
        DWORD st = 0, n = sizeof st; WinHttpQueryHeaders(r, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, nullptr, &st, &n, nullptr);
        if (st == 200) { ok = true; char b[16384]; DWORD g; while ((ok = WinHttpReadData(r, b, sizeof b, &g)) && g) { out.append(b, g); if (out.size() > most) { ok = false; break; } } }
    }
    if (r) WinHttpCloseHandle(r); if (c) WinHttpCloseHandle(c); if (s) WinHttpCloseHandle(s); return ok;
}
static string Sha256(const string &d)
{
    BCRYPT_ALG_HANDLE a; BYTE h[32] = {}; if (BCryptOpenAlgorithmProvider(&a, BCRYPT_SHA256_ALGORITHM, nullptr, 0)) return ""; BCRYPT_HASH_HANDLE k; string o;
    if (!BCryptCreateHash(a, &k, nullptr, 0, nullptr, 0, 0)) { BCryptHashData(k, (PUCHAR)d.data(), (ULONG)d.size(), 0); BCryptFinishHash(k, h, 32, 0); BCryptDestroyHash(k); for (BYTE b : h) { char t[3]; sprintf(t, "%02x", b); o += t; } }
    BCryptCloseAlgorithmProvider(a, 0); return o;
}
static string Value(const string &j, const char *k) { size_t p = j.find("\"" + string(k) + "\""); if (p == string::npos) return ""; p = j.find('"', j.find(':', p)); size_t e = j.find('"', p + 1); return p == string::npos || e == string::npos ? "" : j.substr(p + 1, e - p - 1); }
static int Compare(const string &a, const string &b) // 1.0.3-test.2 comes after 1.0.3-test.1 and before 1.0.3
{
    int x[4] = { 0, 0, 0, INT_MAX }, y[4] = { 0, 0, 0, INT_MAX }; sscanf(a.c_str(), "%d.%d.%d-test.%d", x, x + 1, x + 2, x + 3); sscanf(b.c_str(), "%d.%d.%d-test.%d", y, y + 1, y + 2, y + 3);
    for (int i = 0; i < 4; i++) if (x[i] != y[i]) return x[i] < y[i] ? -1 : 1; return 0;
}
static void State(const wchar_t *st, const string &v = "") { ToPage(wstring(L"{\"type\":\"update\",\"state\":\"") + st + L"\",\"v\":" + Json(Wide(v)) + L"}"); }
static void CheckUpdate()
{
    State(L"checking"); string v, sha; wstring from; bool reached = false;
    for (auto way : { L"/latest/download/", L"/download/test/" })
    {
        if (way[1] == L'd' && !S.early) break;
        string j; wstring dir = wstring(kReleases) + way; if (!Fetch(dir + L"typt.json", j, 65536)) continue; // there may be no test version right now
        reached = true; string n = Value(j, "version"); if (!n.empty() && (v.empty() || Compare(v, n) < 0)) { v = n; sha = Value(j, "sha256"); from = dir; }
    }
    if (!reached) { State(L"failed"); return; }
    if (v.empty() || Compare(TYPT_VERSION, v) >= 0) { State(L"newest", TYPT_VERSION); return; }
    string exe; State(L"loading", v); if (sha.size() != 64 || !Fetch(from + L"Typt.exe", exe, 64u << 20) || _stricmp(Sha256(exe).c_str(), sha.c_str())) { State(L"failed"); return; }
    wstring me = SelfPath(), nu = me + L".new", old = me + L".old"; HANDLE f = CreateFileW(nu.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr); DWORD w = 0; bool ok = false;
    if (f != INVALID_HANDLE_VALUE) { ok = WriteFile(f, exe.data(), (DWORD)exe.size(), &w, nullptr) && w == exe.size(); CloseHandle(f); }
    DeleteFileW(old.c_str()); // a running program can be renamed but not overwritten
    if (ok && MoveFileW(me.c_str(), old.c_str())) { if (!MoveFileW(nu.c_str(), me.c_str())) { MoveFileW(old.c_str(), me.c_str()); ok = false; } } else ok = false;
    if (!ok) { DeleteFileW(nu.c_str()); State(L"failed"); return; }
    updateReady = true; State(L"ready", v); PostMessageW(bar, WM_UPDATED, 0, 0);
}

// ---------- shortcut and tray ----------
static bool hotOk;
static bool Hot(bool on) { UnregisterHotKey(bar, 1); return hotOk = on && RegisterHotKey(bar, 1, S.mod | MOD_NOREPEAT, S.vk); }
static void Tray(DWORD what, const wchar_t *msg = nullptr)
{
    NOTIFYICONDATAW n = { sizeof n }; n.hWnd = bar; n.uID = 1; n.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP; n.uCallbackMessage = WM_TRAY; n.hIcon = icon; wcscpy(n.szTip, L"Typt");
    if (msg) { n.uFlags |= NIF_INFO; wcscpy(n.szInfoTitle, L"Typt"); wcsncpy(n.szInfo, msg, ARRAYSIZE(n.szInfo) - 1); n.dwInfoFlags = NIIF_USER; } Shell_NotifyIconW(what, &n);
}
static size_t Clips();
static void SendState()
{
    ToPage(L"{\"type\":\"state\",\"mod\":" + std::to_wstring(S.mod) + L",\"vk\":" + std::to_wstring(S.vk) + L",\"ok\":" + (hotOk ? L"true" : L"false") + L",\"startup\":" + (Startup() ? L"true" : L"false") + L",\"auto\":" + (S.autoUpdate ? L"true" : L"false") + L",\"early\":" + (S.early ? L"true" : L"false") + L",\"version\":\"" TYPT_VERSION_W L"\",\"snipt\":" + (FindSnipt().empty() ? L"false" : L"true") + L",\"ready\":" + (updateReady ? L"true" : L"false")
        + L",\"can\":6,\"clip\":" + (S.clip ? L"true" : L"false") + L",\"clips\":" + std::to_wstring(Clips()) + L",\"find\":" + (S.find ? L"true" : L"false") + L",\"count\":" + std::to_wstring(listed.load()) + L",\"seen\":" + std::to_wstring(seen.load()) + L",\"scan\":" + (scanning ? L"true" : L"false") + L"}");
}

// ---------- the bar's window ----------
static UINT Dpi(HMONITOR m) { typedef HRESULT(WINAPI * F)(HMONITOR, int, UINT *, UINT *); static F f = (F)(void *)GetProcAddress(LoadLibraryW(L"shcore.dll"), "GetDpiForMonitor"); UINT x = 96, y; if (f) f(m, 0, &x, &y); return x ? x : 96; }
static UINT curDpi = 96;
static int Px(double v) { return (int)(v * curDpi / 96 + .5); }
// Where the bar sits in its window, in real pixels. The window is always as big as the bar can get, so results never resize the page.
static struct { int top = 0, height = 0, width = 0, shadow = 0; } box;
static bool glass;  // the page is ours and drawn over nothing, so the bar can grow and shrink inside the window
static bool veiled; // shown, but still cut down to nothing until the page has drawn itself closed: otherwise the last results flash by
static void Shape() // only the bar and its hard shadow are cut out of the window; clicks beside them reach whatever is behind
{
    if (veiled) { SetWindowRgn(bar, CreateRectRgn(0, 0, 0, 0), TRUE); return; }
    HRGN a = CreateRectRgn(0, box.top, box.width, box.top + box.height), b = CreateRectRgn(box.shadow, box.top + box.shadow, box.width + box.shadow, box.top + box.height + box.shadow); CombineRgn(a, a, b, RGN_OR); DeleteObject(b); SetWindowRgn(bar, a, TRUE);
}
static void Rest(int room) { box = { (room - Px(58)) / 2, Px(58), Px(640), Px(6) }; }
// The middle of the closed bar and of the open one is the middle of the screen. The taskbar takes room at one end only, so the bar gets the same amount less at both.
static RECT Place(const RECT &screen, const RECT &work)
{
    int cx = (screen.left + screen.right) / 2, cy = (screen.top + screen.bottom) / 2, half = std::min({ (int)(cy - work.top - Px(16)), (int)(work.bottom - cy - Px(16)), Px(320) });
    RECT r = { cx - Px(640) / 2, cy - half, 0, 0 }; r.right = r.left + Px(647); r.bottom = cy + half + Px(7); return r;
}
static void Glass() // nothing behind the page: what it leaves empty shows the desktop
{
    if (glass || !ctl) return; ICoreWebView2Controller2 *c2 = nullptr; if (FAILED(ctl->QueryInterface(__uuidof(ICoreWebView2Controller2), (void **)&c2))) return;
    glass = SUCCEEDED(c2->SetDefaultBackgroundColor({ 0, 0, 0, 0 })); c2->Release(); if (!glass) return;
    DWM_BLURBEHIND b = {}; b.dwFlags = DWM_BB_ENABLE | DWM_BB_BLURREGION; b.fEnable = TRUE; b.hRgnBlur = CreateRectRgn(0, 0, -1, -1); DwmEnableBlurBehindWindow(bar, &b); DeleteObject(b.hRgnBlur);
    if (HDC d = GetDCEx(bar, nullptr, DCX_CACHE)) { RECT r; GetClientRect(bar, &r); FillRect(d, &r, (HBRUSH)GetStockObject(BLACK_BRUSH)); ReleaseDC(bar, d); } // the loading colour is still there under the page; black counts as see-through
}
static void Fit() { if (ctl) { RECT r; GetClientRect(bar, &r); ctl->SetBounds(r); } }
// Windows does not always let the bar take the keyboard, and then it never says that the bar lost it. So while the bar is open, every mouse press on the screen is looked at too.
static void WatchMouse(bool on) { RAWINPUTDEVICE d = { 1, 2, on ? (DWORD)RIDEV_INPUTSINK : (DWORD)RIDEV_REMOVE, on ? bar : nullptr }; RegisterRawInputDevices(&d, 1, sizeof d); }
static bool Pressed(LPARAM l) { RAWINPUT i; UINT n = sizeof i; return GetRawInputData((HRAWINPUT)l, RID_INPUT, &i, &n, sizeof(RAWINPUTHEADER)) != (UINT)-1 && i.header.dwType == RIM_TYPEMOUSE && (i.data.mouse.usButtonFlags & (RI_MOUSE_LEFT_BUTTON_DOWN | RI_MOUSE_RIGHT_BUTTON_DOWN | RI_MOUSE_MIDDLE_BUTTON_DOWN)); }
static bool Outside() // the pointer is not on the bar as it is cut out right now
{
    POINT p; RECT r; if (!GetCursorPos(&p) || !GetWindowRect(bar, &r)) return false;
    HRGN g = CreateRectRgn(0, 0, 0, 0); bool in = GetWindowRgn(bar, g) != ERROR && PtInRegion(g, p.x - r.left, p.y - r.top); DeleteObject(g); return !in;
}
static bool ToFront() // Windows gives the keyboard to the program that had the last key press, so press nothing and ask again
{
    if (SetForegroundWindow(bar) && GetForegroundWindow() == bar) return true;
    INPUT i = {}; i.type = INPUT_MOUSE; SendInput(1, &i, sizeof i); SetForegroundWindow(bar); return GetForegroundWindow() == bar;
}
static bool inFront; // the bar has had the keyboard since it opened
static void HideBar() { if (!shown) return; shown = veiled = inFront = false; WatchMouse(false); KillTimer(bar, T_FRONT); KillTimer(bar, T_UNVEIL); ShowWindow(bar, SW_HIDE); ToPage(L"{\"type\":\"hid\"}"); hiddenAt = GetTickCount64(); SetTimer(bar, T_SUSPEND, 1500, nullptr); }
static void ShowBar(const wchar_t *view = L"")
{
    if (HWND f = GetForegroundWindow(); f && f != bar) front = f;
    KillTimer(bar, T_SUSPEND); POINT p; GetCursorPos(&p); HMONITOR m = MonitorFromPoint(p, MONITOR_DEFAULTTONEAREST); MONITORINFO mi = { sizeof mi }; GetMonitorInfoW(m, &mi); curDpi = Dpi(m);
    RECT r = Place(mi.rcMonitor, mi.rcWork); int H = r.bottom - r.top, room = H - Px(7); static int lastH; static UINT lastDpi;
    if (H != lastH || curDpi != lastDpi) { Rest(room); lastH = H; lastDpi = curDpi; }
    if (glass && loaded && !shown) { veiled = true; SetTimer(bar, T_UNVEIL, 150, nullptr); }
    SetWindowPos(bar, HWND_TOPMOST, r.left, r.top, r.right - r.left, H, SWP_NOACTIVATE); Shape(); Fit();
    if (ctl) ctl->SetIsVisible(TRUE); suspended = false; // showing it also wakes a sleeping page
    if (!loaded && web) web->Navigate((wstring(Origin()) + L"/bar?app").c_str());
    shown = true; ShowWindow(bar, SW_SHOW); WatchMouse(true); inFront = ToFront(); SetTimer(bar, T_FRONT, 300, nullptr); SetFocus(bar); if (ctl) ctl->MoveFocus(0);
    ToPage(wstring(L"{\"type\":\"show\",\"view\":\"") + view + L"\",\"max\":" + std::to_wstring((int)(room * 96.0 / curDpi)) + L"}");
    if (GetTickCount64() - appsAt > 300000 || !appsAt) { appsAt = GetTickCount64(); appWork.Add(ListApps); }
    SendState();
}

#include "clip.h"
static size_t Clips() { std::lock_guard<std::mutex> l(clipM); return clips.size(); }

// ---------- what the page asks to keep, and the files opened from it: those may be opened again without searching first ----------
static std::vector<wstring> opened; // guarded by known
static wstring KeepPath(const wstring &n) { return DataDir() + L"\\" + n + L".json"; }
static void SaveOpened() { wstring o; { std::lock_guard<std::mutex> l(known); for (auto &p : opened) o += p + L"\n"; } WriteAll(DataDir() + L"\\opened.txt", Utf8(o)); }
static void Opened(const wstring &p) { { std::lock_guard<std::mutex> l(known); opened.erase(std::remove(opened.begin(), opened.end(), p), opened.end()); opened.insert(opened.begin(), p); if (opened.size() > 200) opened.resize(200); } fileWork.Add(SaveOpened); }
static std::vector<wstring> Lines(const wstring &s) { std::vector<wstring> o(1); for (wchar_t c : s) if (c == L'\n') o.emplace_back(); else if (c != L'\r') o.back() += c; return o; }
static void SendKept()
{
    string d; if (opened.empty() && ReadAll(DataDir() + L"\\opened.txt", d, 1 << 20)) for (auto &p : Lines(Wide(d))) if (p.size() > 3 && p[1] == L':' && GetFileAttributesW(Long(p).c_str()) != INVALID_FILE_ATTRIBUTES) { std::lock_guard<std::mutex> l(known); opened.push_back(p); }
    string a, b; ReadAll(KeepPath(L"learn"), a, 4 << 20); ReadAll(KeepPath(L"texts"), b, 4 << 20); wstring js = L"{\"type\":\"kept\",\"learn\":" + Json(Wide(a)) + L",\"texts\":" + Json(Wide(b)) + L",\"mine\":["; std::lock_guard<std::mutex> l(known); for (size_t i = 0; i < opened.size(); i++) js += (i ? L"," : L"") + Json(opened[i]); ToPage(js + L"]}");
}
static wstring Unescape(const wstring &s) { string o; for (size_t i = 0; i < s.size(); i++) if (s[i] == L'%' && i + 2 < s.size()) { o += (char)wcstol(s.substr(i + 1, 2).c_str(), nullptr, 16); i += 2; } else o += (char)s[i]; return Wide(o); }

// ---------- pictures: the page does the drawing, this reads the original and saves the result beside it ----------
static bool Picture(const wstring &p) { for (auto x : { L".png", L".jpg", L".jpeg", L".webp", L".bmp", L".gif", L".avif", L".svg", L".pdf", L".ai" }) if (Ends(p, x)) return true; return false; }
// Finding a picture by what is in it: the page asks for your pictures a batch at a time and for a small copy of each.
// The small copies only go to the page in this window; nothing leaves the PC.
static std::set<wstring> seePics;
static void SendPics(UINT32 after)
{
    UINT32 next = 0; std::vector<std::pair<wstring, UINT32>> r; if (findOn && listed) r = drives.Pictures(after, 200, next);
    wstring js = L"{\"type\":\"pics\",\"ok\":" + wstring(findOn && listed ? L"true" : L"false") + L",\"next\":" + std::to_wstring(next) + L",\"list\":[";
    for (size_t i = 0; i < r.size(); i++) js += (i ? L",[" : L"[") + Json(r[i].first) + L"," + std::to_wstring(r[i].second) + L"]";
    { std::lock_guard<std::mutex> l(known); seePics.clear(); for (auto &x : r) seePics.insert(x.first); } ToPage(js + L"]}");
}
static void SendSmall(const wstring &p)
{
    string d, b; if (ReadAll(Long(p), d, 40u << 20) && !d.empty()) b = SmallPng(d, 256, 256);
    ToPage(L"{\"type\":\"small\",\"path\":" + Json(p) + L",\"b64\":\"" + wstring(b.begin(), b.end()) + L"\"}");
}
static void SendPicture(const wstring &p) { string d; bool ok = ReadAll(Long(p), d, 60u << 20) && !d.empty(); string b = ok ? Base64(std::vector<BYTE>(d.begin(), d.end())) : ""; ToPage(L"{\"type\":\"data\",\"path\":" + Json(p) + L",\"b64\":\"" + wstring(b.begin(), b.end()) + L"\"}"); }
static void SavePicture(const wstring &p, const wstring &tail, const wstring &ext, const wstring &b64)
{
    wstring to; DWORD n = 0; string d; if (CryptStringToBinaryW(b64.c_str(), (DWORD)b64.size(), CRYPT_STRING_BASE64, nullptr, &n, nullptr, nullptr) && n) { d.resize(n); if (!CryptStringToBinaryW(b64.c_str(), (DWORD)b64.size(), CRYPT_STRING_BASE64, (BYTE *)&d[0], &n, nullptr, nullptr)) n = 0; }
    wstring stem = p.substr(0, p.rfind(L'.')) + tail; HANDLE f = INVALID_HANDLE_VALUE; for (int i = 1; n && i < 1000; i++) { to = stem + (i > 1 ? L" (" + std::to_wstring(i) + L")" : L"") + L"." + ext; f = CreateFileW(Long(to).c_str(), GENERIC_WRITE, 0, nullptr, CREATE_NEW, 0, nullptr); if (f != INVALID_HANDLE_VALUE || GetLastError() != ERROR_FILE_EXISTS) break; } // never over a file that is there
    bool ok = f != INVALID_HANDLE_VALUE; if (ok) { DWORD w = 0; ok = WriteFile(f, d.data(), n, &w, nullptr) && w == n; CloseHandle(f); if (!ok) DeleteFileW(Long(to).c_str()); }
    if (ok) { std::lock_guard<std::mutex> l(known); knownFiles.insert(to); } ToPage(L"{\"type\":\"made\",\"path\":" + Json(p) + L",\"to\":" + (ok ? Json(to) : L"\"\"") + L",\"name\":" + (ok ? Json(PathFindFileNameW(to.c_str())) : L"\"\"") + L"}");
}

// ---------- web view plumbing ----------
template <class I, class F> struct Handler : I // one small object that turns a COM callback into a lambda
{
    LONG refs = 1; F fn; Handler(F f) : fn(f) {} virtual ~Handler() {}
    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID id, void **o) override { if (id == __uuidof(I) || id == IID_IUnknown) { *o = (I *)this; this->AddRef(); return S_OK; } *o = nullptr; return E_NOINTERFACE; }
    ULONG STDMETHODCALLTYPE AddRef() override { return InterlockedIncrement(&refs); } ULONG STDMETHODCALLTYPE Release() override { LONG r = InterlockedDecrement(&refs); if (!r) delete this; return r; }
};
template <class I, class F> struct Args2 : Handler<I, F> { using Handler<I, F>::Handler; HRESULT STDMETHODCALLTYPE Invoke(void *a, void *b) override { this->fn(a, b); return S_OK; } };
template <class I, class F> struct ArgsH : Handler<I, F> { using Handler<I, F>::Handler; HRESULT STDMETHODCALLTYPE Invoke(HRESULT a, void *b) override { this->fn(a, b); return S_OK; } };
template <class I, class F> struct ArgsHB : Handler<I, F> { using Handler<I, F>::Handler; HRESULT STDMETHODCALLTYPE Invoke(HRESULT a, BOOL b) override { this->fn(a, b); return S_OK; } };
template <class I, class F> static I *On2(F f) { return new Args2<I, F>(f); }
template <class I, class F> static I *OnH(F f) { return new ArgsH<I, F>(f); }
static wstring Take(LPWSTR s) { wstring o = s ? s : L""; CoTaskMemFree(s); return o; }
static bool Ours(const wstring &u) { return Starts(u, (wstring(kOrigin) + L"/").c_str()) || Starts(u, (wstring(kTestOrigin) + L"/").c_str()); }
static void Tame(ICoreWebView2 *w, bool isBar)
{
    void *p = nullptr; if (FAILED(w->Settings(&p)) || !p) return; auto *s = (ICoreWebView2Settings *)p; s->SetIsStatusBarEnabled(FALSE); s->SetAreDevToolsEnabled(FALSE);
    if (isBar) w->AddScriptToExecuteOnDocumentCreated(L"window.KKMID=1", nullptr); // tells the page it may draw the bar in the middle of its window and move inside it
    if (isBar) { s->SetAreDefaultContextMenusEnabled(FALSE); s->SetIsZoomControlEnabled(FALSE); ICoreWebView2Settings3 *s3 = nullptr; if (SUCCEEDED(s->QueryInterface(__uuidof(ICoreWebView2Settings3), (void **)&s3))) { s3->SetAreBrowserAcceleratorKeysEnabled(FALSE); s3->Release(); } }
    else s->SetIsWebMessageEnabled(FALSE); // tools are ordinary pages: they cannot talk to this program
    s->Release(); __int64 tok;
    // links that want a new window go to the person's own browser
    w->add_NewWindowRequested(On2<ICoreWebView2NewWindowRequestedEventHandler>([](void *, void *a) { auto *e = (ICoreWebView2NewWindowRequestedEventArgs *)a; LPWSTR u = nullptr; e->Uri(&u); wstring s = Take(u); if (Starts(s, L"http")) { e->SetHandled(TRUE); OpenOutside(s); } }), &tok);
    w->add_PermissionRequested(On2<ICoreWebView2PermissionRequestedEventHandler>([](void *, void *a) { auto *e = (ICoreWebView2PermissionRequestedEventArgs *)a; LPWSTR u = nullptr; int k = 0; e->Uri(&u); e->PermissionKind(&k); if (Ours(Take(u) + L"/") && (k == 6 /* clipboard */ || (k == 1 && shown) /* the microphone, only while the bar is open: the page listens and writes the words itself */)) e->SetState(1); }), &tok);
}

// ---------- a tool in its own window ----------
struct Tool { ICoreWebView2Controller *c = nullptr; ICoreWebView2 *w = nullptr; };
static LRESULT CALLBACK ToolProc(HWND h, UINT m, WPARAM w, LPARAM l)
{
    Tool *t = (Tool *)GetWindowLongPtrW(h, GWLP_USERDATA);
    switch (m)
    {
    case WM_SIZE: if (t && t->c) { RECT r; GetClientRect(h, &r); t->c->SetBounds(r); t->c->SetIsVisible(w != SIZE_MINIMIZED); } return 0;
    case WM_SETFOCUS: if (t && t->c) t->c->MoveFocus(0); return 0;
    case WM_MOVE: if (t && t->c) t->c->NotifyParentWindowPositionChanged(); break;
    case WM_DPICHANGED: { RECT *r = (RECT *)l; SetWindowPos(h, nullptr, r->left, r->top, r->right - r->left, r->bottom - r->top, SWP_NOZORDER | SWP_NOACTIVATE); return 0; }
    case WM_DESTROY: if (t) { SetWindowLongPtrW(h, GWLP_USERDATA, 0); if (t->c) { t->c->Close(); t->c->Release(); } if (t->w) t->w->Release(); delete t; } return 0;
    }
    return DefWindowProcW(h, m, w, l);
}
static void OpenTool(const wstring &path, const wstring &name)
{
    if (!env || path.empty() || path[0] != L'/' || Starts(path, L"//")) return;
    POINT p; GetCursorPos(&p); HMONITOR m = MonitorFromPoint(p, MONITOR_DEFAULTTONEAREST); MONITORINFO mi = { sizeof mi }; GetMonitorInfoW(m, &mi); UINT d = Dpi(m); RECT r = mi.rcWork; int W = std::min((int)(r.right - r.left) - 40, (int)(1180 * d / 96)), H = std::min((int)(r.bottom - r.top) - 40, (int)(800 * d / 96));
    HWND h = CreateWindowExW(0, kToolClass, (name + L" · Typt").c_str(), WS_OVERLAPPEDWINDOW, r.left + (r.right - r.left - W) / 2, r.top + (r.bottom - r.top - H) / 2, W, H, nullptr, nullptr, inst, nullptr); if (!h) return;
    BOOL dk = darkTheme; DwmSetWindowAttribute(h, 20, &dk, sizeof dk); Tool *t = new Tool; SetWindowLongPtrW(h, GWLP_USERDATA, (LONG_PTR)t); ShowWindow(h, SW_SHOW); SetForegroundWindow(h);
    wstring url = Origin() + path;
    env->CreateCoreWebView2Controller(h, OnH<ICoreWebView2CreateCoreWebView2ControllerCompletedHandler>([h, url](HRESULT hr, void *c) {
        Tool *t = IsWindow(h) ? (Tool *)GetWindowLongPtrW(h, GWLP_USERDATA) : nullptr; if (FAILED(hr) || !c) { if (t) DestroyWindow(h); return; } auto *k = (ICoreWebView2Controller *)c; if (!t) { k->Close(); return; }
        k->AddRef(); t->c = k; void *w = nullptr; k->CoreWebView2(&w); t->w = (ICoreWebView2 *)w; Tame(t->w, false); RECT r; GetClientRect(h, &r); k->SetBounds(r); k->SetIsVisible(TRUE);
        t->w->AddScriptToExecuteOnDocumentCreated(L"window.KKWIN=1", nullptr); t->w->Navigate(url.c_str()); k->MoveFocus(0);
    }));
}

// ---------- starting again as the new version ----------
static void Restart(bool quiet) // quiet: the new copy waits for its shortcut instead of opening the bar
{
    if (!updateReady) return; wstring p = SelfPath(); size_t n = p.size(); if (n > 4 && p.substr(n - 4) == L".old") p.resize(n - 4);
    Tray(NIM_DELETE); if ((INT_PTR)ShellExecuteW(nullptr, L"open", p.c_str(), quiet ? L"restarted hidden" : L"restarted", nullptr, SW_SHOWNORMAL) > 32) ExitProcess(0);
    Tray(NIM_ADD); // the new copy did not start: carry on as this one
}
static bool Idle() { return !shown && GetTickCount64() - hiddenAt > 20000 && !FindWindowExW(nullptr, nullptr, kToolClass, nullptr) && !busy && !clipDirty; } // the bar has been closed for a while, and no tool window holds someone's work

// ---------- what the page may ask for ----------
static wstring Asked(const wstring &text);
static std::atomic<int> fileNow{ 0 }; // the newest search: older ones still waiting are skipped
static void Message(const wstring &msg)
{
    auto a = Split(msg); const wstring &c = a[0]; auto arg = [&](size_t i) { return i < a.size() ? a[i] : wstring(); };
    auto knows = [&](std::set<wstring> &s, const wstring &v) { std::lock_guard<std::mutex> l(known); return s.count(v) > 0; };
    auto file = [&](const wstring &v) { std::lock_guard<std::mutex> l(known); return knownFiles.count(v) || std::find(opened.begin(), opened.end(), v) != opened.end(); };
    if (c == L"ready") { ready = true; loaded = true; SendState(); if (shown) ToPage(L"{\"type\":\"show\",\"view\":\"\",\"max\":0}"); appsAt = GetTickCount64(); appWork.Add(ListApps); busy = false; fileWork.Add(SendKept); }
    else if (c == L"box") // top, height, width and shadow, in real pixels
    {
        int v[4]; for (int i = 0; i < 4; i++) v[i] = _wtoi(arg(i + 1).c_str()); if (v[0] < 0 || v[1] < 40 || v[1] > 8000 || v[2] < 40 || v[2] > 8000 || v[3] < 0 || v[3] > 100) return;
        Glass(); bool same = !veiled && box.top == v[0] && box.height == v[1] && box.width == v[2] && box.shadow == v[3]; box = { v[0], v[1], v[2], v[3] }; veiled = false; KillTimer(bar, T_UNVEIL); if (shown && !same) Shape();
    }
    else if (c == L"size") { int h = _wtoi(arg(1).c_str()); if (h > 40 && h < 2000) { box = { 0, Px(h), Px(640), Px(6) }; if (shown) Shape(); } } // a page from before the bar was centered
    else if (c == L"hide") HideBar();
    else if (c == L"ask") { wstring j = Asked(arg(2)); ToPage(L"{\"type\":\"asked\",\"seq\":" + std::to_wstring(_wtoi(arg(1).c_str())) + L",\"steps\":" + (j.empty() ? L"null" : j) + L"}"); }
    else if (c == L"app") { if (knows(knownApps, arg(1))) { HideBar(); AllowSetForegroundWindow(ASFW_ANY); ShellExecuteW(nullptr, L"open", (L"shell:AppsFolder\\" + arg(1)).c_str(), nullptr, nullptr, SW_SHOWNORMAL); } }
    else if (c == L"icon") { wstring id = arg(1); bool ap = knows(knownApps, id); if (ap || file(id)) appWork.Add([id, ap] { SendIcon(id, ap); }); }
    else if (c == L"files") { wstring s = arg(1), q = arg(2); int k = _wtoi(arg(3).c_str()); bool whole = arg(4) == L"1"; fileNow = _wtoi(s.c_str()); fileWork.Add([s, q, k, whole] { if (fileNow == _wtoi(s.c_str())) FindFiles(s, q, k > 0 ? k : 8, whole); }); }
    else if (c == L"file") { if (file(arg(1))) { Opened(arg(1)); HideBar(); AllowSetForegroundWindow(ASFW_ANY); ShellExecuteW(nullptr, nullptr, arg(1).c_str(), nullptr, nullptr, SW_SHOWNORMAL); } }
    else if (c == L"reveal") { if (file(arg(1))) { HideBar(); if (LPITEMIDLIST i = ILCreateFromPathW(arg(1).c_str())) { SHOpenFolderAndSelectItems(i, 0, nullptr, 0); ILFree(i); } } }
    else if (c == L"snipt") { for (auto x : { L"area", L"screen", L"video", L"page", L"text", L"colour", L"again", L"recent", L"folder" }) if (arg(1) == x) { if (FindSnipt().empty()) { SendState(); ToPage(L"{\"type\":\"nosnipt\"}"); return; } HideBar(); sniptCommand = x; SetTimer(bar, T_SNIPT, 90, nullptr); } } // a moment for the bar to leave the screen
    else if (c == L"open") { HideBar(); OpenTool(arg(1), arg(2)); }
    else if (c == L"web") { HideBar(); OpenOutside(arg(1)); }
    else if (c == L"theme") { darkTheme = arg(1) == L"dark"; for (HWND t = nullptr; (t = FindWindowExW(nullptr, t, kToolClass, nullptr));) { BOOL d = darkTheme; DwmSetWindowAttribute(t, 20, &d, sizeof d); } }
    else if (c == L"hotkeyoff") Hot(false);
    else if (c == L"hotkeyon") { Hot(true); SendState(); }
    else if (c == L"hotkey") { int m = _wtoi(arg(1).c_str()) & 15, k = _wtoi(arg(2).c_str()); int om = S.mod, ok = S.vk; if (k > 0 && k < 255 && (m || (k >= VK_F1 && k <= VK_F24))) { S.mod = m; S.vk = k; if (Hot(true)) SaveSettings(); else { S.mod = om; S.vk = ok; Hot(true); ToPage(L"{\"type\":\"taken\"}"); } } SendState(); }
    else if (c == L"startup") { SetStartup(arg(1) == L"1"); SendState(); }
    else if (c == L"auto") { S.autoUpdate = arg(1) == L"1"; SaveSettings(); SendState(); }
    else if (c == L"early") { S.early = arg(1) == L"1"; testDown = false; SaveSettings(); if (web) web->Navigate((wstring(Origin()) + L"/bar?app").c_str()); if (S.early && !updateReady) netWork.Add(CheckUpdate, true); }
    else if (c == L"check") netWork.Add(CheckUpdate, true);
    else if (c == L"restart") { SaveClips(); Restart(false); }
    else if (c == L"keep") { wstring n = arg(1), v = arg(2); if ((n == L"learn" || n == L"texts") && v.size() < (2u << 20)) clipWork.Add([n, v] { WriteAll(KeepPath(n), Utf8(v)); }); }
    else if (c == L"forget") { { std::lock_guard<std::mutex> l(known); opened.clear(); } fileWork.Add(SaveOpened); }
    else if (c == L"find") { S.find = arg(1) == L"1"; SaveSettings(); FindSwitch(S.find); SendState(); }
    else if (c == L"clip") { S.clip = arg(1) == L"1"; SaveSettings(); SendState(); }
    else if (c == L"clips") SendClips(arg(1), arg(2), std::min(300, std::max(1, _wtoi(arg(3).c_str()))));
    else if (c == L"clipuse") { bool ok = UseClip(_wcstoui64(arg(1).c_str(), nullptr, 10)); if (arg(2) == L"1" && shown) { if (ok) PasteSoon(); else HideBar(); } }
    else if (c == L"cliptext") { Clip k; if (ClipById(_wcstoui64(arg(1).c_str(), nullptr, 10), k)) ToPage(L"{\"type\":\"cliptext\",\"text\":" + Json(k.text) + L"}"); }
    else if (c == L"clipdel") { if (UINT64 k = _wcstoui64(arg(1).c_str(), nullptr, 10)) ForgetClip(k); }
    else if (c == L"clipclear") ForgetClip(0);
    else if (c == L"thumb") { UINT64 k = _wcstoui64(arg(1).c_str(), nullptr, 10); clipWork.Add([k] { Clip o; string d; if (!ClipById(k, o) || o.kind != L'i' || !ReadAll(PicturePath(k), d)) return; string b = SmallPng(Locked(d, false), 144, 100); if (!b.empty()) ToPage(L"{\"type\":\"thumb\",\"id\":" + std::to_wstring(k) + L",\"png\":\"" + wstring(b.begin(), b.end()) + L"\"}"); }); }
    else if (c == L"paste") { if (shown && PutClip({ { CF_UNICODETEXT, TextBlock(Unescape(arg(1))) } })) PasteSoon(); }
    else if (c == L"copyfile") { if (file(arg(1))) PutFiles({ arg(1) }); }
    else if (c == L"busy") busy = arg(1) == L"1";
    else if (c == L"pics") { UINT32 a = (UINT32)wcstoul(arg(1).c_str(), nullptr, 10); fileWork.Add([a] { SendPics(a); }); }
    else if (c == L"seen") // a picture the page remembers: is it still there?
    {
        wstring p = arg(1); bool ok = false; for (auto x : { L".jpg", L".jpeg", L".png", L".webp", L".bmp" }) if (Ends(p, x)) ok = true;
        DWORD at = ok ? GetFileAttributesW(Long(p).c_str()) : INVALID_FILE_ATTRIBUTES; ok = at != INVALID_FILE_ATTRIBUTES && !(at & FILE_ATTRIBUTE_DIRECTORY);
        if (ok) { std::lock_guard<std::mutex> l(known); knownFiles.insert(p); } ToPage(L"{\"type\":\"seen\",\"path\":" + Json(p) + L",\"ok\":" + (ok ? L"true" : L"false") + L"}");
    }
    else if (c == L"small") { wstring p = arg(1); bool ok; { std::lock_guard<std::mutex> l(known); ok = seePics.count(p) > 0; } if (ok) seeWork.Add([p] { SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_LOWEST); SendSmall(p); }); }
    else if (c == L"data") { wstring p = arg(1); if (file(p) && Picture(p)) clipWork.Add([p] { SendPicture(p); }); }
    else if (c == L"make") { wstring p = arg(1), t = arg(2), e = arg(3), d = arg(4); bool ok = file(p) && Picture(p) && t.size() < 12 && (e == L"png" || e == L"jpg" || e == L"webp"); for (wchar_t x : t) ok &= x == L'-' || (x < 128 && iswalnum(x)); if (ok) clipWork.Add([p, t, e, d] { SavePicture(p, t, e, d); }); }
    else if (c == L"quit") DestroyWindow(bar);
    else if (c == L"sys")
    {
        HideBar(); if (arg(1) == L"lock") LockWorkStation(); else if (arg(1) == L"sleep") SetSuspendState(FALSE, FALSE, FALSE);
        else if (arg(1) == L"restart" || arg(1) == L"shutdown") ShellExecuteW(nullptr, L"open", L"shutdown.exe", arg(1) == L"restart" ? L"/r /t 0" : L"/s /t 0", nullptr, SW_HIDE);
    }
}

static wstring Unpack(const wchar_t *res, const wchar_t *name) // a file that travels inside the exe, put beside the settings
{
    HRSRC r = FindResourceW(nullptr, res, (LPCWSTR)RT_RCDATA); if (!r) return L""; DWORD n = SizeofResource(nullptr, r); void *d = LockResource(LoadResource(nullptr, r)); wstring p = DataDir() + L"\\" + name;
    WIN32_FILE_ATTRIBUTE_DATA a; if (GetFileAttributesExW(p.c_str(), GetFileExInfoStandard, &a) && a.nFileSizeLow == n) { HANDLE f = CreateFileW(p.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr); std::vector<BYTE> b(n); DWORD g = 0; bool same = f != INVALID_HANDLE_VALUE && ReadFile(f, b.data(), n, &g, nullptr) && g == n && !memcmp(b.data(), d, n); if (f != INVALID_HANDLE_VALUE) CloseHandle(f); if (same) return p; }
    HANDLE f = CreateFileW(p.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr); DWORD w = 0; if (f == INVALID_HANDLE_VALUE) return L""; WriteFile(f, d, n, &w, nullptr); CloseHandle(f); return w == n ? p : L"";
}
static wstring Loader() { return Unpack(L"WV2LOADER", L"WebView2Loader.dll"); } // Microsoft's own small loader
// The assistant: a sentence in, the steps it means out, as JSON. It is a closed part (res/kkai.dll, see the README) and only reads text:
// it opens nothing and runs nothing. The page shows the steps, and they run when the person presses Enter.
static wstring Asked(const wstring &text)
{
    typedef int (*Ask)(const wchar_t *, wchar_t *, int); static Ask ask; static std::once_flag once;
    std::call_once(once, [] { wstring p = Unpack(L"KKAI", L"kkai.dll"); HMODULE d = p.empty() ? nullptr : LoadLibraryExW(p.c_str(), nullptr, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32); if (d) ask = (Ask)(void *)GetProcAddress(d, "kk_ask"); });
    if (!ask || text.empty() || text.size() > 200) return L""; std::vector<wchar_t> o(4096); int n = ask(text.c_str(), o.data(), (int)o.size()); return n > 0 ? wstring(o.data(), n) : L"";
}
static void NoEngine(HRESULT hr)
{
    if (MessageBoxW(nullptr, (L"Typt needs the Microsoft WebView2 engine, which this PC does not have or could not start.\n\nOpen Microsoft's download page?\n\n(" + std::to_wstring((unsigned)hr) + L")").c_str(), L"Typt", MB_YESNO | MB_ICONINFORMATION) == IDYES) OpenOutside(L"https://developer.microsoft.com/microsoft-edge/webview2/");
    DestroyWindow(bar);
}
static void MakeBarView()
{
    env->CreateCoreWebView2Controller(bar, OnH<ICoreWebView2CreateCoreWebView2ControllerCompletedHandler>([](HRESULT hr, void *c) {
        if (FAILED(hr) || !c) { NoEngine(hr); return; }
        ctl = (ICoreWebView2Controller *)c; ctl->AddRef(); void *w = nullptr; ctl->CoreWebView2(&w); web = (ICoreWebView2 *)w; Tame(web, true); Fit(); ctl->SetIsVisible(shown); __int64 tok;
        web->add_WebMessageReceived(On2<ICoreWebView2WebMessageReceivedEventHandler>([](void *, void *a) { auto *e = (ICoreWebView2WebMessageReceivedEventArgs *)a; LPWSTR s = nullptr, m = nullptr; e->Source(&s); if (!Ours(Take(s))) return; if (SUCCEEDED(e->TryGetWebMessageAsString(&m))) Message(Take(m)); }), &tok);
        // the bar's page never leaves Kashkool
        web->add_NavigationStarting(On2<ICoreWebView2NavigationStartingEventHandler>([](void *, void *a) { auto *e = (ICoreWebView2NavigationStartingEventArgs *)a; LPWSTR u = nullptr; e->Uri(&u); if (!Ours(Take(u))) e->SetCancel(TRUE); }), &tok);
        web->add_NavigationCompleted(On2<ICoreWebView2NavigationCompletedEventHandler>([](void *, void *a) { auto *e = (ICoreWebView2NavigationCompletedEventArgs *)a; BOOL ok = FALSE; e->IsSuccess(&ok); if (!ok) { loaded = false; if (S.early && !testDown) { testDown = true; web->Navigate((wstring(Origin()) + L"/bar?app").c_str()); return; } /* no test page: use the real one */ SetTimer(bar, T_RETRY, 15000, nullptr); if (shown) { HideBar(); Tray(NIM_MODIFY, L"No connection. Typt needs the internet the first time it opens."); } } }), &tok);
        web->add_ProcessFailed(On2<ICoreWebView2ProcessFailedEventHandler>([](void *, void *) { loaded = false; SetTimer(bar, T_RETRY, 1000, nullptr); }), &tok);
        web->Navigate((wstring(Origin()) + L"/bar?app").c_str()); if (shown) ctl->MoveFocus(0);
    }));
}
static void StartEngine()
{
    typedef HRESULT(STDAPICALLTYPE * Create)(PCWSTR, PCWSTR, void *, void *); wstring p = Loader(); HMODULE d = p.empty() ? nullptr : LoadLibraryExW(p.c_str(), nullptr, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
    Create f = d ? (Create)(void *)GetProcAddress(d, "CreateCoreWebView2EnvironmentWithOptions") : nullptr; if (!f) { NoEngine(HRESULT_FROM_WIN32(GetLastError())); return; }
    SetEnvironmentVariableW(L"WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS", L"--autoplay-policy=no-user-gesture-required"); // the listener may start with the shortcut alone, before any click on the page
    HRESULT hr = f(nullptr, (DataDir() + L"\\web").c_str(), nullptr, OnH<ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler>([](HRESULT hr, void *e) { if (FAILED(hr) || !e) { NoEngine(hr); return; } env = (ICoreWebView2Environment *)e; env->AddRef(); MakeBarView(); }));
    if (FAILED(hr)) NoEngine(hr);
}

static LRESULT CALLBACK BarProc(HWND h, UINT m, WPARAM w, LPARAM l)
{
    if (m == taskbarCreated && taskbarCreated) { Tray(NIM_ADD); return 0; }
    switch (m)
    {
    case WM_HOTKEY: if (shown && GetForegroundWindow() == h) HideBar(); else ShowBar(); return 0;
    case WM_CLIPBOARDUPDATE: ClipSeen(); return 0;
    case WM_LISTED: if (shown) SendState(); return 0;
    case WM_ENDSESSION: if (w) SaveClips(); return 0;
    case WM_UPDATED: SetTimer(h, T_RESTART, 5000, nullptr); return 0;
    case WM_INPUT: if (shown && Pressed(l) && Outside()) HideBar(); break; // the default handler has to clean up after it
    case WM_OPEN: ShowBar(w ? L"settings" : L""); return 0;
    case WM_ACTIVATE: if (LOWORD(w) == WA_INACTIVE && shown) HideBar(); return 0;
    case WM_SETFOCUS: if (ctl) ctl->MoveFocus(0); return 0;
    case WM_PAGE: { wstring *s = (wstring *)l; if (web && ready) web->PostWebMessageAsJson(s->c_str()); delete s; return 0; }
    case WM_ERASEBKGND: { RECT r; GetClientRect(h, &r); HBRUSH b = CreateSolidBrush(darkTheme ? RGB(20, 20, 20) : RGB(230, 230, 225)); FillRect((HDC)w, &r, glass ? (HBRUSH)GetStockObject(BLACK_BRUSH) : b); DeleteObject(b); return 1; }
    case WM_TIMER:
        KillTimer(h, w);
        if (w == T_SUSPEND && busy) SetTimer(h, T_SUSPEND, 20000, nullptr);
        else if (w == T_SUSPEND && !shown && ctl)
        {
            ctl->SetIsVisible(FALSE);
            if (GetTickCount64() - hiddenAt < 60000) SetTimer(h, T_SUSPEND, 60000, nullptr); // still fresh: it may be needed again in a moment
            else { ICoreWebView2_3 *w3 = nullptr; if (web && SUCCEEDED(web->QueryInterface(__uuidof(ICoreWebView2_3), (void **)&w3))) { auto f = [](HRESULT, BOOL) {}; w3->TrySuspend(new ArgsHB<ICoreWebView2TrySuspendCompletedHandler, decltype(f)>(f)); w3->Release(); suspended = true; } }
        }
        else if (w == T_CLIP) ClipSeen();
        else if (w == T_CLIPSAVE) clipWork.Add(SaveClips, false);
        else if (w == T_PASTE) PasteNow();
        else if (w == T_SNIPT) RunSnipt(sniptCommand);
        else if (w == T_RESTART) { if (Idle()) Restart(true); SetTimer(h, T_RESTART, 15000, nullptr); }
        else if (w == T_FRONT && shown) // another program came to the front without a click, or never let go of it
        {
            HWND f = GetForegroundWindow(); if (f == h) inFront = true; else if (f && inFront) { HideBar(); return 0; } else if (!f || !inFront) { inFront = ToFront(); if (inFront && ctl) ctl->MoveFocus(0); }
            SetTimer(h, T_FRONT, 300, nullptr);
        }
        else if (w == T_UNVEIL) { if (veiled) { veiled = false; if (shown) Shape(); } }
        else if (w == T_RETRY) { testDown = false; if (!loaded && web) web->Navigate((wstring(Origin()) + L"/bar?app").c_str()); }
        else if (w == T_UPDATE) { if (S.autoUpdate && !updateReady) netWork.Add(CheckUpdate, true); SetTimer(h, T_UPDATE, (S.early ? 1 : 24) * 3600 * 1000, nullptr); }
        return 0;
    case WM_TRAY:
        if (LOWORD(l) == WM_LBUTTONUP) ShowBar();
        else if (LOWORD(l) == WM_RBUTTONUP)
        {
            HMENU k = CreatePopupMenu(); AppendMenuW(k, 0, M_OPEN, L"Typt"); AppendMenuW(k, 0, M_SETTINGS, L"Settings"); AppendMenuW(k, MF_SEPARATOR, 0, nullptr); AppendMenuW(k, 0, M_QUIT, L"Quit"); SetMenuDefaultItem(k, M_OPEN, FALSE);
            POINT p; GetCursorPos(&p); SetForegroundWindow(h); int c = TrackPopupMenu(k, TPM_RETURNCMD | TPM_RIGHTBUTTON, p.x, p.y, 0, h, nullptr); DestroyMenu(k); if (c == M_OPEN) ShowBar(); else if (c == M_SETTINGS) ShowBar(L"settings"); else if (c == M_QUIT) DestroyWindow(h);
        }
        return 0;
    case WM_DESTROY: SaveClips(); Tray(NIM_DELETE); if (ctl) ctl->Close(); PostQuitMessage(0); return 0;
    }
    return DefWindowProcW(h, m, w, l);
}

#ifdef TYPT_TESTS
#include "tests.inc"
#endif

int WINAPI wWinMain(HINSTANCE hi, HINSTANCE, LPWSTR, int)
{
    inst = hi; int argc; LPWSTR *argv = CommandLineToArgvW(GetCommandLineW(), &argc); wstring first = argc > 1 ? argv[1] : L"", second = argc > 2 ? argv[2] : L"";
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
#ifdef TYPT_TESTS
    return Tests();
#endif
    HANDLE one = CreateMutexW(nullptr, TRUE, L"Kashkool.OneInstance");
    if (GetLastError() == ERROR_ALREADY_EXISTS)
    {
        if (first == L"restarted") WaitForSingleObject(one, 10000);
        else { if (HWND o = FindWindowW(kClass, nullptr)) { DWORD pid; GetWindowThreadProcessId(o, &pid); AllowSetForegroundWindow(pid); PostMessageW(o, WM_OPEN, first == L"settings", 0); } return 0; }
    }
    if (TakeNewName(first == L"hidden" || second == L"hidden")) return 0;
    DeleteFileW((SelfPath() + L".old").c_str()); SetCurrentProcessExplicitAppUserModelID(L"Typt"); LoadSettings(); taskbarCreated = RegisterWindowMessageW(L"TaskbarCreated"); icon = LoadIconW(hi, MAKEINTRESOURCEW(1));
    WNDCLASSEXW c = { sizeof c }; c.hInstance = hi; c.lpfnWndProc = BarProc; c.lpszClassName = kClass; c.hIcon = icon; c.hCursor = LoadCursorW(nullptr, (LPCWSTR)IDC_ARROW); RegisterClassExW(&c);
    c.lpfnWndProc = ToolProc; c.lpszClassName = kToolClass; c.hbrBackground = (HBRUSH)(COLOR_WINDOW + 1); RegisterClassExW(&c);
    bar = CreateWindowExW(WS_EX_TOOLWINDOW | WS_EX_TOPMOST, kClass, L"Typt", WS_POPUP | WS_CLIPCHILDREN, 0, 0, 647, 640, nullptr, nullptr, hi, nullptr); if (!bar) return 1;
    appWork.Start(); fileWork.Start(); seeWork.Start(); netWork.Start(); clipWork.Start(); LoadClips(); DeleteFileW((DataDir() + L"\\clients.txt").c_str()); /* from the test versions that had client folders */ FindSwitch(S.find); AddClipboardFormatListener(bar); Tray(NIM_ADD);
    if (!Hot(true)) Tray(NIM_MODIFY, L"Another program is using this shortcut. Close it, or pick another one in Settings.");
    StartEngine(); SetTimer(bar, T_UPDATE, 60000, nullptr); if (first != L"hidden" && second != L"hidden") ShowBar();
    MSG m; while (GetMessageW(&m, nullptr, 0, 0) > 0) { TranslateMessage(&m); DispatchMessageW(&m); }
    return 0;
}
