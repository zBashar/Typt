# Typt - a launcher for Windows

<img src="docs/banner.png" alt="Typt: apps, files, icons, logos, sums and hundreds of tools, one shortcut away">

**Press Shift+Space and type.** Typt opens your apps, finds your files, copies icons and logos, does sums, and opens any
[Kashkool](https://astonishing-rugelach-2c60c1.netlify.app) tool in a window of its own. One 0.5 MB file. No installer, no account.

[Get it](#get-it) · [What it does](#what-it-does) · [Shortcuts](#shortcuts) · [Updates](#updates) · [Privacy](#privacy) · [Build it](#build-it) · [More tools](#more-tools)

## Get it

1. Download **Typt.exe** from the [latest release](https://github.com/zBashar/Typt/releases/latest) and put it in a folder you will keep.
2. Open it. Windows may ask first, because the file is not signed: choose **More info**, then **Run anyway**.
3. Press **Shift+Space**.

For Windows 10 and 11, 64-bit. It uses the WebView2 engine that comes with Windows 11, and offers Microsoft's download page if your PC does not have it.

## What it does

| | |
| --- | --- |
| <img src="docs/search.png" alt="The bar with results for photo: an app, logos, tools and icons"><br>**One search for everything.** Your apps first, then files, tools, icons, logos and emoji. | <img src="docs/start.png" alt="The bar before typing, with Snipt's commands and a list of tools"><br>**Tools in their own window.** Compress an image, merge PDFs, make a QR code. Every Kashkool tool is here. |
| <img src="docs/answers.png" alt="25 cm in inches, answered in the bar"><br>**Answers as you type.** Sums, percentages, lengths, weights, temperatures and file sizes. | <img src="docs/colour.png" alt="A colour code with its swatch, RGB and HSL values"><br>**Colours too.** Type a hex code to see it, then copy it as hex or RGB. |
| <img src="docs/arabic.png" alt="The bar in Arabic, laid out from right to left"><br>**English and Arabic,** laid out from right to left where it should be. | <img src="docs/dark.png" alt="The bar in dark mode, black with green"><br>**Light with orange, or black with green.** |

- **Icons and logos** are copied as SVG or PNG, saved, or dragged straight into another program
- **Paste or drop a picture** to turn it into WebP or JPG, or make it half the size
- **Lock, sleep, restart or shut down** by typing it. Restarting and shutting down need a second Enter
- **Screenshots and screen video** through [Snipt](https://github.com/zBashar/Snipt), if you have it: an area, the full screen, a whole page, text or a colour

## Shortcuts

| | |
| --- | --- |
| Shift+Space | Open the bar, and close it again |
| Arrow keys, Enter | Choose a result and use it |
| Tab, Shift+Tab | Only apps, icons, logos, emoji, tools or Snipt |
| Enter, Shift+Enter, Ctrl+S | On an icon or logo: copy SVG, copy PNG, save |
| Ctrl+, | Settings |
| Esc | Clear the search, then close |

Shift+Space belongs to another program on your PC? Choose other keys in the settings.

## Updates

Once a day Typt asks GitHub whether there is a newer release. If there is, it downloads it, checks it against the fingerprint
published beside it and puts it in place. Restart when it suits you. **Check for updates** looks straight away, and **Automatic updates** turns the daily check off.

**Test versions** is off at first. Turn it on to get changes before everyone else, both in the program and in how the bar looks. They may have rough edges.

### Publishing one

- **To try it first:** raise the version in [src/version.h](src/version.h) (all three lines) and push to the `test` branch. GitHub builds it, tests it on Windows and
  replaces the test version. Every push makes a newer one. Only copies with **Test versions** on get it.
- **For everyone:** push the same version to `main`. GitHub publishes the release.

## Privacy

The bar's own page and its tools come from the Kashkool site, so it needs the internet the first time it opens, and the site counts visits anonymously.
Your apps and files are listed by Windows on your PC, and the search for them happens there. Choosing **Google** under Web sends what you typed to Google.
Updates come from GitHub, which sees the program's version and, like any visit to a website, your IP address. Settings are a small text file in `%LOCALAPPDATA%\Kashkool`.

What the page may ask the program to do is a short list, in `Message` in [src/main.cpp](src/main.cpp). It can only open apps and files that the program itself has listed, and
tool windows cannot talk to the program at all.

## Known limits

- File search uses the Windows Search index, so it finds what Windows has indexed.
- Shift+Space can open the bar by accident while typing capitals, and Excel uses it to select a row.
- The exe is not code-signed, so SmartScreen may ask before the first run.

## Build it

On Linux, or in WSL, with `g++-mingw-w64-x86-64-posix`:

```
./build.sh
./build.sh test
```

The second one also makes `build/tests.exe`, which runs on Windows and writes its results to `tests.txt`. `build.cmd` is meant for the free
[Build Tools for Visual Studio](https://visualstudio.microsoft.com/downloads/), but has not been tried yet.

| File | |
| --- | --- |
| `src/main.cpp` | The whole program: the shortcut, tray, apps, files, Snipt, windows, updates |
| `src/version.h` | The version |
| `src/webview2.h` | Microsoft's WebView2 interfaces, written by `gen.py` |
| `src/tests.inc` | The tests |

This is the Windows program. The page it shows is part of the Kashkool site and is not in this repository. Typt was called Kashkool up to 1.0.1, and its settings folder still is.

## More tools

- **[Kashkool](https://astonishing-rugelach-2c60c1.netlify.app)**: free tools for pictures, video, PDFs, text and more, in your browser. In Arabic and English.
- **[Snipt](https://github.com/zBashar/Snipt)**: screenshots and screen video for Windows, in one small file.

## Licence

[MIT](LICENSE). Microsoft's WebView2 loader has its own licence, see [THIRD_PARTY.md](THIRD_PARTY.md).

## Donate

Typt is free and open source. If it helps you, you can [support it on GitHub Sponsors](https://github.com/sponsors/zBashar).
