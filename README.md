# Typt

<img src="docs/banner.jpg" alt="Typt: apps, files, icons, logos, sums and hundreds of tools, one shortcut away">

**Press Shift+Space and type.** Typt opens your apps, finds your files on every drive, remembers what you copied, copies icons and logos, does sums, and opens any
[Kashkool](https://astonishing-rugelach-2c60c1.netlify.app) tool in a window of its own. Written in Rust. One small installer, no account.

[What it is](#what-typt-is-and-why-you-would-want-it) · [Get it](#get-it) · [What it does](#what-it-does) · [Shortcuts](#shortcuts) · [Updates](#updates) · [Privacy](#privacy) · [Build it](#build-it) · [More tools](#more-tools)

## What Typt is, and why you would want it

Typt is a launcher for Windows: one small bar that opens with Shift+Space, wherever you are. Type a few letters, press Enter, and you are there. It does the job of the search in the Start menu, only faster and with far more in it, and if you want it can also answer Win+S and Win+V in place of Windows. It is free and asks for no account.

**Apps, files and windows.** Typt opens your apps and finds files and folders on every drive. It keeps its own list of names, so nothing waits for Windows to index anything, and a few words such as "masheed logo" are enough. What you open most comes first. It also lists the windows that are open, so typing a name takes you straight to one.

**Your clipboard and your words.** Typt remembers what you copied: text, colours, pictures and files. Search the history and press Enter to paste into the window you came from. Save a reply, a link or a prompt under a short word and paste it the same way. Ctrl+K on a file copies it or its path, and resizes or converts a picture without opening anything. The history stays on your PC, and what looks like a password is skipped.

**Made for design work.** More than 130,000 icons and 8,600 brand logos are one search away, to copy as SVG or PNG or to drag straight into your program. Sums, units and colour codes are answered while you type. Every Kashkool tool opens in a window of its own, and Snipt's captures start from the same bar.

## Get it

1. Download **Typt-Setup.exe** from the [latest release](https://github.com/zBashar/Typt/releases/latest) and open it.
2. Windows may ask first, because the file is not signed: choose **More info**, then **Run anyway**, and say yes when it asks for permission to install.
3. Typt installs like any other app, with a shortcut in the Start menu. The installer file can be deleted afterwards. Press **Shift+Space**.

For Windows 10 and 11, 64-bit. It uses the WebView2 engine that comes with Windows 11, and offers Microsoft's download page if your PC does not have it.
To remove it: Settings > Apps > Installed apps. Prefer no installer? **Typt.exe** from the same release runs from any folder.

## What it does

| | |
| --- | --- |
| <img src="docs/search.jpg" alt="The bar with results for photo: apps, logos, a file and a tool"><br>**One search for everything.** Your apps first, then files, tools, icons, logos and emoji. | <img src="docs/files.jpg" alt="Two files found for the words masheed logo"><br>**Files on every drive.** A few words of the name are enough, and what you open most comes first. |
| <img src="docs/clipboard.jpg" alt="The clipboard history: a colour, a picture, a text, a file and a link"><br>**Clipboard history.** Text, colours, pictures and files you copied. Enter pastes one into the window you came from. | <img src="docs/actions.jpg" alt="The actions for a file: open, show in folder, copy path, copy file"><br>**Actions with Ctrl+K.** Copy a file or its path, and resize or convert a picture without opening anything. |
| <img src="docs/texts.jpg" alt="A text shortcut called thanks, ready to paste"><br>**Text shortcuts.** Save a reply, a link or a prompt under a short word, and paste it with Enter. | <img src="docs/start.jpg" alt="The bar before typing, with Snipt's commands and a list of tools"><br>**Tools in their own window.** Compress a picture, make a QR code, merge PDFs, and hundreds more from Kashkool. |
| <img src="docs/answers.jpg" alt="25 cm in inches, answered in the bar"><br>**Answers as you type.** Sums, percentages, lengths, weights, temperatures and file sizes. | <img src="docs/colour.jpg" alt="A colour code with its swatch, RGB and HSL values"><br>**Colours too.** Type a hex code to see it, then copy it as hex or RGB. |
| <img src="docs/arabic.jpg" alt="The bar in Arabic, laid out from right to left"><br>**English and Arabic,** laid out from right to left where it should be. | <img src="docs/dark.jpg" alt="The bar in dark mode without glass, black with green"><br>**Solid if you prefer.** Black with green, or light with orange, with nothing showing through. |
| <img src="docs/clear.jpg" alt="The bar as clear glass, the desktop showing through strongly"><br>**Glass, frosted or clear.** The desktop shows through the bar; clear glass tints it less. | <img src="docs/light.jpg" alt="The bar as light glass"><br>**Light glass too.** The same glass in the light look. |

- **Every drive:** Typt keeps its own list of your files and folders, so nothing has to be changed in Windows. Several words work too, such as `masheed logo`
- **The whole system:** type `'` first, such as `'hosts`, to search every file, folder and app, also inside Windows, programs and their settings. On an Arabic keyboard the same key types ط: press it twice.
- **Wrong keyboard?** Type with the keyboard still in Arabic, or in English, and Typt reads the same keys in the other one
- **It learns you:** what you open most, and what you type to get it, comes first
- **Clipboard history:** text, colours, pictures and files you copied, searchable. Enter pastes one into the window you came from
- **Text shortcuts:** save a reply, a link or a prompt under a short word, then type the word and press Enter to paste it. `{date}` becomes today's date
- **Actions on files:** Ctrl+K on a file copies it or its path. Pictures can be resized, converted or have their background removed. The result is saved beside the original
- **Open windows:** type a window's name to switch to it or close it
- **Windows' own keys, if you want:** Win+V opens your clipboard history in Typt, and Win+S opens Typt
- **Icons and logos** are copied as SVG or PNG, saved, or dragged straight into another program
- **Paste or drop a picture** to turn it into WebP or JPG, or make it half the size
- **Lock, sleep, restart or shut down** by typing it. Restarting and shutting down need a second Enter
- **Screenshots and screen video** through [Snipt](https://github.com/zBashar/Snipt), if you have it: an area, the full screen, a whole page, text or a colour

## Shortcuts

| | |
| --- | --- |
| Shift+Space | Open the bar, and close it again |
| Arrow keys, Enter | Choose a result and use it |
| Tab, Shift+Tab | Only apps, files, the clipboard, texts, icons, logos, emoji, tools or Snipt |
| Enter, Shift+Enter, Ctrl+S | On an icon or logo: copy SVG, copy PNG, save |
| Ctrl+K | Actions on a file, a copied item or a text shortcut |
| Ctrl+, | Settings |
| Esc | Clear the search, then close |

Shift+Space belongs to another program on your PC? Choose other keys in the settings.

## Updates

Once a day Typt asks GitHub whether there is a newer release. If there is, it downloads it, checks it against the fingerprint
published beside it and puts it in place. It restarts by itself once the bar has been closed for a while and no Typt window is open, or right away from the settings. **Check for updates** looks straight away, and **Automatic updates** turns the daily check off.

**Test versions** is off at first. Turn it on to get changes before everyone else, both in the program and in how the bar looks. They may have rough edges.

### Publishing one

- **To try it first:** raise the version in [Cargo.toml](Cargo.toml) and push to the `test` branch. GitHub builds it, tests it on Windows and
  replaces the test version. Every push makes a newer one. Only copies with **Test versions** on get it.
- **For everyone:** push the same version to `main`. GitHub publishes the release.

## Privacy

The bar's own page and its tools come from the Kashkool site, so it needs the internet the first time it opens, and the site counts visits anonymously.
Your apps and files are listed on your PC, and the search for them happens there. Choosing **Google** under Web sends what you typed to Google.
Updates come from GitHub, which sees the program's version and, like any visit to a website, your IP address. Settings are a small text file in `%LOCALAPPDATA%\Typt`.

**Clipboard history** stays on your PC, in a file only your Windows account can open. It keeps up to 300 items for 30 days, and you can switch it off or clear it in the settings.
Typt skips whatever password managers mark as private, and text that looks like a password, a key or a card number. That last part is a guess: a password that is a plain word can still be kept, and something harmless can be skipped.

Removing a background happens on your PC too. The first time, it downloads the 84 MB model that does it.

What the page may ask the program to do is a short list, in `message` in [src/bar.rs](src/bar.rs). It can only open apps and files that the program itself has listed,
read pictures among them, and save a new picture beside one. Tool windows cannot talk to the program at all.

## Known limits

- The first list of your drives can take a few minutes; your own files come first, programs after. Until it is ready, and when **Search every drive** is off, Typt uses the Windows Search index.
- Windows' own folders show up only when the whole system is searched, and that part of the list is refreshed once a day. Hidden system files, the recycle bin and Windows' spare copies (WinSxS) are not listed, nor are network drives. USB drives are read again every two hours rather than watched.
- Pictures copied inside Photoshop, Illustrator and similar programs are not kept, because asking for them can slow those programs down.
- Shift+Space can open the bar by accident while typing capitals, and Excel uses it to select a row.
- The exe is not code-signed, so SmartScreen may ask before the first run.

## Build it

Typt is written in Rust. On Linux, or in WSL, with [Rust](https://rustup.rs) and `g++-mingw-w64-x86-64-posix`:

```
rustup target add x86_64-pc-windows-gnu
./build.sh
./build.sh test
```

The second one also makes `build/tests.exe`, which runs on Windows and prints its results. `tools/try.ps1` tries the real window on Windows:
it opens the bar, searches, pastes from the history, and checks that a copy of the C++ version before it keeps its settings.

| File | |
| --- | --- |
| `src/bar.rs` | The bar: the shortcut, tray, windows, and what the page may ask for |
| `src/web.rs`, `src/webview.rs` | The WebView2 engine. Its interfaces are written by `tools/webview.py` |
| `src/drives.rs`, `src/files.rs` | The list of every drive, and the search in it |
| `src/clip.rs` | Clipboard history and pasting |
| `src/apps.rs`, `src/pictures.rs`, `src/snipt.rs` | Apps and their icons, pictures, Snipt |
| `src/update.rs`, `src/rename.rs` | Updates, and the move from the name Kashkool |
| `src/settings.rs`, `src/base.rs` | Settings and small helpers |
| `tests/tests.rs` | The tests |

This is the Windows program. The page it shows is part of the Kashkool site and is not in this repository. Typt was called Kashkool up to 1.0.1.

## More tools

- **[Kashkool](https://astonishing-rugelach-2c60c1.netlify.app)**: free tools for pictures, video, PDFs, text and more, in your browser. In Arabic and English.
- **[Snipt](https://github.com/zBashar/Snipt)**: screenshots and screen video for Windows, in one small file.

## Licence

[MIT](LICENSE). Microsoft's WebView2 loader has its own licence, see [THIRD_PARTY.md](THIRD_PARTY.md).

One part is not open: `res/kkai.dll`, the assistant that reads a sentence such as "find the logo and make it a PNG" and names the steps. It is free to use inside Typt, but its code is not published and the MIT licence does not cover it. It only reads the text you type and answers with steps; it never goes online. Typt asks it one thing only, in `asked` in [src/web.rs](src/web.rs).

## 🍵 Buy me a cup of tea

Typt is free. If it helps you, you can [buy me a cup of tea](https://github.com/sponsors/zBashar).
