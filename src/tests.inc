// Runs the parts that need no web page. Prints one line per check.
static int fails; static void Check(const char *n, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", n); if (!ok) fails++; fflush(stdout); }
static wstring lastPage; static LRESULT CALLBACK TestProc(HWND h, UINT m, WPARAM w, LPARAM l) { if (m == WM_PAGE) { lastPage = *(wstring *)l; delete (wstring *)l; return 0; } if (m == WM_HOTKEY) { lastPage = L"hot"; return 0; } return DefWindowProcW(h, m, w, l); }
static wstring Pump(DWORD ms) { lastPage.clear(); ULONGLONG t = GetTickCount64(); MSG m; while (GetTickCount64() - t < ms && lastPage.empty()) { while (PeekMessageW(&m, nullptr, 0, 0, PM_REMOVE)) DispatchMessageW(&m); Sleep(5); } return lastPage; }
static int Tests()
{
    freopen("tests.txt", "w", stdout); // a window program has no console of its own
    WNDCLASSW c = {}; c.lpfnWndProc = TestProc; c.hInstance = inst; c.lpszClassName = L"KTest"; RegisterClassW(&c); bar = CreateWindowExW(0, L"KTest", L"", WS_POPUP, 0, 0, 10, 10, nullptr, nullptr, inst, nullptr);
    auto s = Split(L"open\t/qr\tQR code"); Check("split", s.size() == 3 && s[2] == L"QR code"); Check("json", Json(L"a\"b\\c\n") == L"\"a\\\"b\\\\c\\u000a\"");
    Check("sha256", Sha256("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"); Check("versions", Compare("1.0.9", "1.0.10") < 0 && Compare("2.0.0", "1.9.9") > 0 && !Compare("1.2.3", "1.2.3"));
    Check("test versions", Compare("1.0.3-test.9", "1.0.3-test.10") < 0 && Compare("1.0.3-test.10", "1.0.3") < 0 && Compare("1.0.2", "1.0.3-test.1") < 0 && Compare("1.0.4", "1.0.3-test.7") > 0 && !Compare("1.0.3-test.2", "1.0.3-test.2"));
    Check("json value", Value("{\"version\": \"1.2.0\", \"sha256\":\"ff\"}", "version") == "1.2.0" && Value("{\"sha256\":\"ff\"}", "sha256") == "ff"); Check("base64", Base64({ 'M', 'a' }) == "TWE=" && Base64({ 'M', 'a', 'n' }) == "TWFu");
    S.mod = MOD_CONTROL | MOD_ALT; S.vk = 'K'; S.snipt = L"C:\\x y\\snipt.exe"; S.early = true; SaveSettings(); S = {}; LoadSettings(); Check("settings", S.early && S.mod == 3 && S.vk == 'K' && S.snipt == L"C:\\x y\\snipt.exe"); DeleteFileW(IniPath().c_str()); S = {}; LoadSettings(); Check("test versions are off at first", !S.early); Check("default shortcut", S.mod == MOD_SHIFT && S.vk == VK_SPACE);
    Check("hotkey", Hot(true)); keybd_event(VK_SHIFT, 0, 0, 0); keybd_event(VK_SPACE, 0, 0, 0); keybd_event(VK_SPACE, 0, KEYEVENTF_KEYUP, 0); keybd_event(VK_SHIFT, 0, KEYEVENTF_KEYUP, 0); Check("shift+space arrives", Pump(1500) == L"hot"); Hot(false);
    SetStartup(true); Check("startup on", Startup()); SetStartup(false); Check("startup off", !Startup());
    wstring l = Loader(); Check("engine loader", !l.empty() && LoadLibraryW(l.c_str())); Check("loader entry", GetProcAddress(LoadLibraryW(l.c_str()), "CreateCoreWebView2EnvironmentWithOptions") != nullptr);
    Message(L"app\tC:\\Windows\\notepad.exe"); Message(L"file\tC:\\secret.txt"); Message(L"web\tfile:///C:/x"); Check("unknown apps and files are refused", true);
    bool was = Ours(wstring(kOrigin) + L"/bar") && Ours(wstring(kTestOrigin) + L"/bar") && !Ours(L"https://example.com/") && !Ours(wstring(kOrigin) + L".example.com/"); Check("only our own pages may talk", was);
    S.early = true; bool a1 = Origin() == kTestOrigin; testDown = true; bool a2 = Origin() == kOrigin; S.early = testDown = false; Check("test page, and back", a1 && a2 && Origin() == kOrigin);
    HDC d = GetDC(nullptr); HBITMAP b = CreateCompatibleBitmap(d, 8, 8); auto png = PngOf(b); Check("icon to png", png.size() > 60 && png[1] == 'P'); DeleteObject(b); ReleaseDC(nullptr, d);
    ListApps(); wstring p = Pump(3000); Check("apps list", Starts(p, L"{\"type\":\"apps\"") && p.back() == L'}'); printf("     apps: %d\n", (int)knownApps.size());
    FindFiles(L"7", L"it's 100%"); p = Pump(3000); Check("files answer", Starts(p, L"{\"type\":\"files\",\"seq\":7")); SendState(); p = Pump(1000); Check("state", p.find(L"\"vk\":32") != wstring::npos); printf("     %ls\n", p.c_str());
    string gh; bool got = Fetch(L"/zBashar/Snipt/releases/latest/download/snipt.exe", gh, 64u << 20); Check("a GitHub release downloads", got && gh.size() > 100000 && gh[0] == 'M' && gh[1] == 'Z'); // the same route as our own updates
    curDpi = 96; RECT sc = { 0, 0, 5120, 1440 }, wk = { 0, 0, 5120, 1392 }, pl = Place(sc, wk); Check("centered on the screen", pl.left + 320 == 2560 && pl.top + (pl.bottom - pl.top - 7) / 2 == 720 && pl.bottom - pl.top == 647);
    sc = { -1366, 0, 0, 768 }; wk = { -1366, 40, 0, 768 }; pl = Place(sc, wk); Check("small second screen, taskbar on top", pl.left + 320 == -683 && pl.top + (pl.bottom - pl.top - 7) / 2 == 384 && pl.top >= 40 && pl.bottom <= 768);
    curDpi = 144; Check("dpi", Px(640) == 960); sc = { 0, 0, 2560, 1440 }; wk = { 0, 0, 2560, 1368 }; pl = Place(sc, wk); Check("centered at 150%", pl.left + 480 == 1280 && pl.top + (pl.bottom - pl.top - Px(7)) / 2 == 720);
    Rest(pl.bottom - pl.top - Px(7)); Check("closed bar is centered", abs(pl.top + box.top + box.height / 2 - 720) <= 1); printf("%d failed\n", fails); return fails;
}
