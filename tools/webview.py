"""Writes src/webview.rs: the few interfaces of Microsoft's WebView2 that Typt talks to, with every method in Microsoft's
order and with Microsoft's ids. The source is the file bindings.rs of the package webview2-com-sys (crates.io), which is
generated from Microsoft's own description:   python3 tools/webview.py path/to/bindings.rs"""
import re, sys

WANT = ['ICoreWebView2', 'ICoreWebView2_2', 'ICoreWebView2_3', 'ICoreWebView2Environment', 'ICoreWebView2Controller', 'ICoreWebView2Controller2',
        'ICoreWebView2Settings', 'ICoreWebView2Settings2', 'ICoreWebView2Settings3',
        'ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler', 'ICoreWebView2CreateCoreWebView2ControllerCompletedHandler',
        'ICoreWebView2WebMessageReceivedEventHandler', 'ICoreWebView2WebMessageReceivedEventArgs',
        'ICoreWebView2NavigationStartingEventHandler', 'ICoreWebView2NavigationStartingEventArgs',
        'ICoreWebView2NavigationCompletedEventHandler', 'ICoreWebView2NavigationCompletedEventArgs',
        'ICoreWebView2NewWindowRequestedEventHandler', 'ICoreWebView2NewWindowRequestedEventArgs',
        'ICoreWebView2PermissionRequestedEventHandler', 'ICoreWebView2PermissionRequestedEventArgs',
        'ICoreWebView2ProcessFailedEventHandler', 'ICoreWebView2TrySuspendCompletedHandler']
PLAIN = {'windows_core::PCWSTR': 'PCWSTR', 'windows_core::PWSTR': 'PWSTR', 'windows_core::BOOL': 'BOOL', 'windows_core::HRESULT': 'HRESULT',
         'windows::Win32::Foundation::RECT': 'RECT', 'windows::Win32::Foundation::HWND': 'HWND', 'COREWEBVIEW2_COLOR': 'Color',
         'f64': 'f64', 'i32': 'i32', 'u32': 'u32', 'i64': 'i64', 'u64': 'u64'}


def kind(t):
    t = t.strip()
    if t.startswith('*mut ') or t.startswith('*const '):
        inner = t.split(' ', 1)[1].strip()
        if inner in PLAIN or inner.startswith('COREWEBVIEW2_'):
            return '*mut ' + kind(inner)
        return '*mut c_void'
    if t in PLAIN:
        return PLAIN[t]
    if t.startswith('COREWEBVIEW2_'):
        return 'i32'  # a choice from a list
    raise Exception('a type this script does not know: ' + t)


def split(arguments):
    out, depth, now = [], 0, ''
    for ch in arguments:
        depth += ch in '<('
        depth -= ch in '>)'
        if ch == ',' and depth == 0:
            out.append(now)
            now = ''
        else:
            now += ch
    out.append(now)
    return [x for x in out if x.strip()]


source = open(sys.argv[1]).read()
out = ['//! The interfaces of Microsoft\'s WebView2 that Typt uses. Written by tools/webview.py: do not edit by hand.',
       '//! Every method is there, in Microsoft\'s order, because that order is how the web engine finds them.',
       '#![allow(non_snake_case, non_camel_case_types, clippy::missing_safety_doc, clippy::too_many_arguments)]',
       'use std::ffi::c_void;', 'use windows::Win32::Foundation::{HWND, RECT};', 'use windows_core::{BOOL, HRESULT, IUnknown, PCWSTR, PWSTR, interface};', '',
       '#[repr(C)]', '#[derive(Clone, Copy, Default)]', 'pub struct Color {', '    pub a: u8,', '    pub r: u8,', '    pub g: u8,', '    pub b: u8,', '}']
for name in WANT:
    found = re.search(r'define_interface!\(\s*' + name + r',\s*' + name + r'_Vtbl,\s*0x([0-9a-f_]+)', source)
    table = re.search(r'pub struct ' + name + r'_Vtbl \{(.*?)\n\}', source, re.S).group(1)
    base = re.search(r'pub base__:\s*([\w:]+?)_Vtbl', table).group(1).split('::')[-1]
    assert base == 'IUnknown' or base in WANT, (name, base)
    body = table[table.index('base__'):]
    body = body[body.index(',') + 1:]
    out += ['', f'#[interface("{found.group(1).replace("_", "-")}")]', f'pub unsafe trait {name}: {base} {{']
    count = 0
    for method in re.finditer(r'pub (\w+):\s*unsafe extern "system" fn\((.*?)\)\s*->\s*windows_core::HRESULT', body, re.S):
        count += 1
        arguments = [kind(x) for x in split(method.group(2))][1:]
        out.append(f'    pub unsafe fn {method.group(1)}(&self' + ''.join(f', {"abcdefgh"[i]}: {t}' for i, t in enumerate(arguments)) + ') -> HRESULT;')
    assert count == len(re.findall(r'^\s*pub \w+:', body, re.M)), (name, count)
    out.append('}')
open('src/webview.rs', 'w').write('\n'.join(out) + '\n')
