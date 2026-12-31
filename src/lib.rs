//! Typt for Windows: one bar on a shortcut. The bar itself is a page on the Kashkool site, shown with the web engine that
//! comes with Windows. This program is the part only a program can do: the shortcut, the tray, starting apps, finding
//! files, the clipboard history, telling Snipt what to do, and keeping itself up to date. The README says what each file does.
#![allow(clippy::too_many_arguments, clippy::type_complexity, clippy::missing_safety_doc)]

pub mod apps;
pub mod backup;
pub mod bar;
pub mod base;
pub mod clip;
pub mod drives;
pub mod files;
pub mod glass;
pub mod colour;
pub mod kit;
pub mod lens;
pub mod little;
pub mod pictures;
pub mod rename;
pub mod settings;
pub mod snipt;
pub mod style;
pub mod tongue;
pub mod update;
pub mod wear;
pub mod web;
pub mod webview;
pub mod wins;

pub const NAME: &str = "Typt";
pub const VERSION: &str = env!("CARGO_PKG_VERSION");
