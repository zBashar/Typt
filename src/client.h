// ---------- clients: a folder each, the latest design files in it, and the brand's colours ----------
struct Colour { int rgb; wstring name; };
static std::mutex clientM; static wstring clientRoot; static std::vector<wstring> clientOwn; static std::set<wstring> knownClients; static bool clientAuto;
static wstring ClientFile() { return DataDir() + L"\\clients.txt"; }
static std::vector<wstring> Lines(const wstring &s) { std::vector<wstring> o(1); for (wchar_t c : s) if (c == L'\n') o.emplace_back(); else if (c != L'\r') o.back() += c; return o; }
static void LoadClients() { string d; if (!ReadAll(ClientFile(), d, 1 << 20)) return; auto l = Lines(Wide(d)); std::lock_guard<std::mutex> g(clientM); clientRoot = l[0]; clientOwn.clear(); for (size_t i = 1; i < l.size(); i++) if (!l[i].empty()) clientOwn.push_back(l[i]); }
static void SaveClients() { std::lock_guard<std::mutex> g(clientM); wstring o = clientAuto ? L"" : clientRoot; for (auto &c : clientOwn) o += L"\n" + c; WriteAll(ClientFile(), Utf8(o)); }
static bool IsFolder(const wstring &p) { DWORD a = GetFileAttributesW(p.c_str()); return a != INVALID_FILE_ATTRIBUTES && (a & FILE_ATTRIBUTE_DIRECTORY); }
static void SendClients()
{
    wstring root; std::vector<wstring> own; bool guess; { std::lock_guard<std::mutex> g(clientM); root = clientRoot; own = clientOwn; guess = root.empty() || clientAuto; }
    if (guess) // nobody chose one yet: a folder that is simply called Clients, the one closest to its drive
    {
        root.clear(); size_t best = 99; for (auto q : { L"clients", L"العملاء", L"عملاء" }) for (auto &f : drives.Find(q, 40)) if (f.dir && Fold(f.name) == Fold(q)) { size_t deep = std::count(f.path.begin(), f.path.end(), L'\\'); if (deep < best && deep <= 5) { best = deep; root = f.path; } }
        std::lock_guard<std::mutex> g(clientM); clientRoot = root; clientAuto = !root.empty();
    }
    std::vector<wstring> all; if (!root.empty()) { WIN32_FIND_DATAW d; HANDLE h = FindFirstFileW((Long(root) + L"\\*").c_str(), &d); if (h != INVALID_HANDLE_VALUE) { do if ((d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) && !(d.dwFileAttributes & FILE_ATTRIBUTE_HIDDEN) && d.cFileName[0] != L'.' && d.cFileName[0] != L'$' && all.size() < 2000) all.push_back(root + L"\\" + d.cFileName); while (FindNextFileW(h, &d)); FindClose(h); } }
    for (auto &o : own) if (IsFolder(o) && std::find(all.begin(), all.end(), o) == all.end()) all.push_back(o);
    wstring js = L"{\"type\":\"clients\",\"list\":["; for (size_t i = 0; i < all.size(); i++) js += (i ? L",[" : L"[") + Json(all[i]) + L"," + Json(PathFindFileNameW(all[i].c_str())) + L"]";
    { std::lock_guard<std::mutex> l(known); knownFiles.insert(all.begin(), all.end()); knownClients = std::set<wstring>(all.begin(), all.end()); } ToPage(js + L"]}"); PostMessageW(bar, WM_LISTED, 0, 0);
}

static int Clamp(double v) { return v < 0 ? 0 : v > 255 ? 255 : (int)(v + .5); }
static int Rgb(double r, double g, double b) { return Clamp(r) << 16 | Clamp(g) << 8 | Clamp(b); }
static int FromCmyk(double c, double m, double y, double k) // close to how design programs show print colours; the plain formula comes out far too bright. The numbers are the ones pdf.js uses
{
    return Rgb(255 + c * (-4.387332384609988 * c + 54.48615194189176 * m + 18.82290502165302 * y + 212.25662451639585 * k - 285.2331026137004) + m * (1.7149763477362134 * m - 5.6096736904047315 * y - 17.873870861415444 * k - 5.497006427196366) + y * (-2.5217340131683033 * y - 21.248923337353073 * k + 17.5119270841813) + k * (-21.86122147463605 * k - 189.48180835922747),
        255 + c * (8.841041422036149 * c + 60.118027045597366 * m + 6.871425592049007 * y + 31.159100130055922 * k - 79.2970844816548) + m * (-15.310361306967817 * m + 17.575251261109482 * y + 131.35250912493976 * k - 190.9453302588951) + y * (4.444339102852739 * y + 9.8632861493405 * k - 24.86741582555878) + k * (-20.737325471181034 * k - 187.80453709719578),
        255 + c * (0.8842522430003296 * c + 8.078677503112928 * m + 30.89978309703729 * y - 0.23883238689178934 * k - 14.183576799673286) + m * (10.49593273432072 * m + 63.02378494754052 * y + 50.606957656360734 * k - 112.23884253719248) + y * (0.03296041114873217 * y + 115.60384449646641 * k - 193.58209356861505) + k * (-22.33816807309886 * k - 180.12613974708367));
}
static int FromLab(double L, double a, double b)
{
    double y = (L + 16) / 116, x = y + a / 500, z = y - b / 200; auto f = [](double t) { return t > 6. / 29 ? t * t * t : (t - 4. / 29) * 108 / 841; }; x = .9643 * f(x); y = f(y); z = .8251 * f(z); // D50
    auto g = [](double v) { return 255 * (v <= .0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - .055); }; return Rgb(g(3.1339 * x - 1.6169 * y - .4906 * z), g(-.9788 * x + 1.9161 * y + .0335 * z), g(.0719 * x - .229 * y + 1.4052 * z));
}
// The swatches every new Illustrator document starts with say nothing about a brand.
static bool Stock(const std::vector<int> &v)
{
    static const int cmyk[][4] = { {0,0,0,0},{0,0,0,100},{0,100,100,0},{0,0,100,0},{100,0,100,0},{100,0,0,0},{100,100,0,0},{0,100,0,0},{15,100,90,10},{0,90,85,0},{0,80,95,0},{0,50,100,0},{0,35,85,0},{5,0,90,0},{20,0,100,0},{50,0,100,0},{75,0,100,0},{85,10,100,10},{90,30,95,30},{75,0,75,0},{80,10,45,0},{70,15,0,0},{85,50,0,0},{100,95,5,0},{100,100,25,25},{75,100,0,0},{50,100,0,0},{35,100,35,10},{10,100,50,0},{0,95,20,0},{25,25,40,0},{40,45,50,5},{50,50,60,25},{55,60,65,40},{25,40,65,0},{30,50,75,10},{35,60,80,25},{40,65,90,35},{40,70,100,50},{50,70,80,70},{0,75,100,0},{0,10,95,0},{85,10,100,0},{100,90,0,0},{60,90,0,0} };
    static const int rgb[] = { 0xFFFFFF,0x000000,0xFF0000,0xFFFF00,0x00FF00,0x00FFFF,0x0000FF,0xFF00FF,0xC1272D,0xED1C24,0xF15A24,0xF7931E,0xFBB03B,0xFCEE21,0xD9E021,0x8CC63F,0x39B54A,0x009245,0x006837,0x22B573,0x00A99D,0x29ABE2,0x0071BC,0x2E3192,0x1B1464,0x662D91,0x93278F,0x9E005D,0xD4145A,0xED1E79,0xC7B299,0x998675,0x736357,0x534741,0xC69C6D,0xA67C52,0x8C6239,0x754C24,0x603813,0x42210B,0x3FA9F5,0x7AC943,0xFF1D25,0xFF7BAC,0xBDCCD4 };
    if (v.size() == 4) { if (!v[0] && !v[1] && !v[2]) return true; for (auto &c : cmyk) if (abs(c[0] - v[0]) + abs(c[1] - v[1]) + abs(c[2] - v[2]) + abs(c[3] - v[3]) <= 1) return true; return false; }
    if (v[0] == v[1] && v[1] == v[2]) return true; int k = v[0] << 16 | v[1] << 8 | v[2]; for (int c : rgb) if (c == k) return true; return false;
}
static void AddColour(std::vector<Colour> &o, int rgb, const wstring &name) { for (auto &c : o) if (c.rgb == rgb) return; if (o.size() < 20) o.push_back({ rgb, name }); }
static wstring Plain(string s) { for (auto &x : { std::pair<const char *, const char *>("&lt;", "<"), { "&gt;", ">" }, { "&quot;", "\"" }, { "&apos;", "'" }, { "&amp;", "&" } }) for (size_t p = 0; (p = s.find(x.first, p)) != string::npos; p++) s.replace(p, strlen(x.first), x.second); return Wide(s.substr(0, 80)); }
static std::vector<Colour> Swatches(const string &d) // Illustrator writes a document's swatches into its description, in either of two spellings
{
    std::vector<Colour> o; const char *key = "xmpG:swatchName"; size_t p = d.find(key);
    while (p != string::npos)
    {
        size_t v = p + strlen(key); if (v >= d.size()) break; char sep = d[v]; if (sep != '>' && sep != '=') { p = d.find(key, v); continue; } if (sep == '=') v++; v++; size_t e = d.find(sep == '>' ? '<' : '"', v); if (e == string::npos) break; string name = d.substr(v, e - v);
        size_t next = d.find(key, e + (sep == '>' ? strlen(key) + 3 : 0)), stop = std::min(next == string::npos ? d.size() : next, e + 1500); string s = d.substr(e, stop - e);
        auto num = [&](const char *k, double &x) { string kk = string("xmpG:") + k; size_t a = s.find(kk); if (a == string::npos) return false; a += kk.size(); while (a < s.size() && strchr("=\"> ", s[a])) a++; if (a >= s.size() || !strchr("-.0123456789", s[a])) return false; x = atof(s.c_str() + a); return true; };
        double a, b, c, k; int rgb = -1; std::vector<int> raw; wstring n = Plain(name);
        if (num("cyan", a) && num("magenta", b) && num("yellow", c) && num("black", k)) { raw = { (int)(a + .5), (int)(b + .5), (int)(c + .5), (int)(k + .5) }; rgb = FromCmyk(a / 100, b / 100, c / 100, k / 100); }
        else if (num("red", a) && num("green", b) && num("blue", c)) { raw = { (int)(a + .5), (int)(b + .5), (int)(c + .5) }; rgb = Rgb(a, b, c); }
        else if (num("L", a) && num("A", b) && num("B", c)) { rgb = FromLab(a, b, c); }
        if (rgb >= 0 && (raw.empty() || !Stock(raw))) AddColour(o, rgb, n); p = next;
    }
    return o;
}
static std::vector<Colour> SwatchFile(const string &d) // .ase, the format design programs exchange
{
    std::vector<Colour> o; if (d.size() < 12 || d.compare(0, 4, "ASEF")) return o; auto u16 = [&](size_t p) { return (BYTE)d[p] << 8 | (BYTE)d[p + 1]; }; auto u32 = [&](size_t p) { return (UINT32)u16(p) << 16 | u16(p + 2); }; auto fl = [&](size_t p) { UINT32 v = u32(p); float f; memcpy(&f, &v, 4); return (double)f; };
    for (size_t p = 12; p + 6 <= d.size();)
    {
        int t = u16(p); size_t n = u32(p + 2), b = p + 6; if (n > d.size() - b) break; p = b + n; if (t != 1 || n < 8) continue; size_t len = u16(b), m = b + 2 + len * 2; if (m + 8 > p) continue; wstring name; for (size_t i = 0; i + 1 < len; i++) name += (wchar_t)u16(b + 2 + i * 2); string k = d.substr(m, 4); m += 4;
        if (k == "RGB " && m + 12 <= p) AddColour(o, Rgb(fl(m) * 255, fl(m + 4) * 255, fl(m + 8) * 255), name); else if (k == "CMYK" && m + 16 <= p) AddColour(o, FromCmyk(fl(m), fl(m + 4), fl(m + 8), fl(m + 12)), name); else if (k == "LAB " && m + 12 <= p) AddColour(o, FromLab(fl(m) * 100, fl(m + 4), fl(m + 8)), name); else if (k == "Gray") AddColour(o, Rgb(fl(m) * 255, fl(m) * 255, fl(m) * 255), name);
    }
    return o;
}
static std::vector<Colour> Codes(const string &d, bool skipPlain) // #RRGGBB in any text, the most used first
{
    std::map<int, std::pair<int, int>> n; for (size_t p = 0; (p = d.find('#', p)) != string::npos;) { size_t k = ++p; while (k < d.size() && k - p < 9 && isxdigit((BYTE)d[k])) k++; if (k - p != 6 || (k < d.size() && isalnum((BYTE)d[k]))) continue; int v = (int)strtol(d.substr(p, 6).c_str(), nullptr, 16); if (skipPlain && (v == 0 || v == 0xFFFFFF)) continue; auto &e = n[v]; if (!e.first++) e.second = (int)p; }
    std::vector<std::pair<int, std::pair<int, int>>> v(n.begin(), n.end()); std::sort(v.begin(), v.end(), [](auto &a, auto &b) { return a.second.first != b.second.first ? a.second.first > b.second.first : a.second.second < b.second.second; }); std::vector<Colour> o; for (auto &x : v) AddColour(o, x.first, L""); return o;
}
static string Head(const wstring &p, size_t most) // never fetches a file that is only in the cloud
{
    DWORD a = GetFileAttributesW(Long(p).c_str()); string o; if (a == INVALID_FILE_ATTRIBUTES || (a & (FILE_ATTRIBUTE_OFFLINE | 0x400000 | 0x40000))) return o; HANDLE f = CreateFileW(Long(p).c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr); if (f == INVALID_HANDLE_VALUE) return o;
    o.resize(most); DWORD g = 0; if (!ReadFile(f, &o[0], (DWORD)most, &g, nullptr)) g = 0; o.resize(g); CloseHandle(f); return o;
}
static void SendClient(const wstring &folder)
{
    { std::lock_guard<std::mutex> l(known); if (!knownClients.count(folder)) return; }
    static const wchar_t *const kinds[] = { L".ai", L".psd", L".indd", L".fig", L".afdesign", L".xd", L".cdr", L".eps", L".aep", L".prproj", L".blend", L".pdf" }; struct F { wstring path; UINT32 time; int kind; }; std::vector<F> f, colour;
    auto look = [&](const wstring &name, const std::function<wstring()> &path, UINT32 time) {
        for (int i = 0; i < (int)ARRAYSIZE(kinds); i++) if (Ends(name, kinds[i])) { f.push_back({ path(), time, i }); return; }
        bool named = OneOf(name, { L"colo", L"palette", L"brand", L"swatch", L"الوان", L"ألوان" }); if (Ends(name, L".ase")) colour.push_back({ path(), time, 0 }); else if (named && (Ends(name, L".txt") || Ends(name, L".css") || Ends(name, L".json") || Ends(name, L".md"))) colour.push_back({ path(), time, 1 }); else if (Ends(name, L".svg") && OneOf(name, { L"logo", L"شعار", L"brand" })) colour.push_back({ path(), time, 3 }); };
    bool listedToo; { std::lock_guard<std::mutex> l(drives.m); listedToo = drives.Lookup(folder) != 0; }
    if (listedToo) drives.Under(folder, [&](const string &n, auto path, UINT32 t) { size_t d = n.rfind('.'); if (d != string::npos && n.size() - d <= 9) look(Wide(n), path, t); });
    else { std::vector<Extra> v; AddTree(folder, v); for (auto &e : v) if (!e.dir) look(e.path.substr(e.path.rfind(L'\\') + 1), [&] { return e.path; }, e.time); }
    auto newer = [](const F &a, const F &b) { return a.time > b.time; }; std::sort(f.begin(), f.end(), newer); if (f.size() > 400) f.resize(400);
    for (auto &x : f) { WIN32_FILE_ATTRIBUTE_DATA a; x.time = GetFileAttributesExW(Long(x.path).c_str(), GetFileExInfoStandard, &a) ? Seconds(a.ftLastWriteTime) : 0; } std::sort(f.begin(), f.end(), newer); // saving over a file does not tell us, so ask
    std::vector<F> show; for (int pass = 0; pass < 2; pass++) for (auto &x : f) if (x.time && show.size() < 3 && (pass ? x.kind : !x.kind)) { bool had = false; for (auto &s : show) had |= s.kind == x.kind; if (!had) show.push_back(x); }
    std::vector<Colour> c; std::sort(colour.begin(), colour.end(), [](const F &a, const F &b) { return a.kind != b.kind ? a.kind < b.kind : a.time > b.time; });
    for (auto &x : colour) if (x.kind < 2 && c.empty()) { string d = Head(x.path, 1 << 20); c = x.kind ? Codes(d, false) : SwatchFile(d); }
    if (c.empty()) { std::vector<F> ai; for (int pass = 0; pass < 2; pass++) for (auto &x : f) if (!x.kind && x.time && ai.size() < 6 && (OneOf(x.path, { L"brand", L"guide", L"identity", L"logo", L"شعار", L"هوية" }) ? !pass : pass)) ai.push_back(x); for (auto &x : ai) if (c.empty()) c = Swatches(Head(x.path, 4 << 20)); }
    for (auto &x : colour) if (x.kind == 3 && c.empty()) c = Codes(Head(x.path, 1 << 20), true);
    wstring js = L"{\"type\":\"client\",\"path\":" + Json(folder) + L",\"files\":["; for (size_t i = 0; i < show.size(); i++) js += (i ? L",[" : L"[") + Json(show[i].path) + L"," + Json(PathFindFileNameW(show[i].path.c_str())) + L",0," + std::to_wstring(show[i].time * 1000ull) + L"]"; js += L"],\"colors\":[";
    for (size_t i = 0; i < c.size() && i < 10; i++) { wchar_t h[8]; swprintf(h, 8, L"#%06X", c[i].rgb); js += (i ? L",[\"" : L"[\"") + wstring(h) + L"\"," + Json(c[i].name.empty() ? h : c[i].name) + L"]"; }
    { std::lock_guard<std::mutex> l(known); for (auto &s : show) knownFiles.insert(s.path); } ToPage(js + L"]}");
}
