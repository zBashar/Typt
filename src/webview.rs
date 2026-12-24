//! The interfaces of Microsoft's WebView2 that Typt uses. Written by tools/webview.py: do not edit by hand.
//! Every method is there, in Microsoft's order, because that order is how the web engine finds them.
#![allow(non_snake_case, non_camel_case_types, clippy::missing_safety_doc, clippy::too_many_arguments)]
use std::ffi::c_void;
use windows::Win32::Foundation::{HWND, RECT};
use windows_core::{BOOL, HRESULT, IUnknown, PCWSTR, PWSTR, interface};

#[repr(C)]
#[derive(Clone, Copy, Default)]
pub struct Color {
    pub a: u8,
    pub r: u8,
    pub g: u8,
    pub b: u8,
}

#[interface("76eceacb-0462-4d94-ac83-423a6793775e")]
pub unsafe trait ICoreWebView2: IUnknown {
    pub unsafe fn Settings(&self, a: *mut c_void) -> HRESULT;
    pub unsafe fn Source(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn Navigate(&self, a: PCWSTR) -> HRESULT;
    pub unsafe fn NavigateToString(&self, a: PCWSTR) -> HRESULT;
    pub unsafe fn add_NavigationStarting(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_NavigationStarting(&self, a: i64) -> HRESULT;
    pub unsafe fn add_ContentLoading(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_ContentLoading(&self, a: i64) -> HRESULT;
    pub unsafe fn add_SourceChanged(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_SourceChanged(&self, a: i64) -> HRESULT;
    pub unsafe fn add_HistoryChanged(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_HistoryChanged(&self, a: i64) -> HRESULT;
    pub unsafe fn add_NavigationCompleted(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_NavigationCompleted(&self, a: i64) -> HRESULT;
    pub unsafe fn add_FrameNavigationStarting(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_FrameNavigationStarting(&self, a: i64) -> HRESULT;
    pub unsafe fn add_FrameNavigationCompleted(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_FrameNavigationCompleted(&self, a: i64) -> HRESULT;
    pub unsafe fn add_ScriptDialogOpening(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_ScriptDialogOpening(&self, a: i64) -> HRESULT;
    pub unsafe fn add_PermissionRequested(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_PermissionRequested(&self, a: i64) -> HRESULT;
    pub unsafe fn add_ProcessFailed(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_ProcessFailed(&self, a: i64) -> HRESULT;
    pub unsafe fn AddScriptToExecuteOnDocumentCreated(&self, a: PCWSTR, b: *mut c_void) -> HRESULT;
    pub unsafe fn RemoveScriptToExecuteOnDocumentCreated(&self, a: PCWSTR) -> HRESULT;
    pub unsafe fn ExecuteScript(&self, a: PCWSTR, b: *mut c_void) -> HRESULT;
    pub unsafe fn CapturePreview(&self, a: i32, b: *mut c_void, c: *mut c_void) -> HRESULT;
    pub unsafe fn Reload(&self) -> HRESULT;
    pub unsafe fn PostWebMessageAsJson(&self, a: PCWSTR) -> HRESULT;
    pub unsafe fn PostWebMessageAsString(&self, a: PCWSTR) -> HRESULT;
    pub unsafe fn add_WebMessageReceived(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_WebMessageReceived(&self, a: i64) -> HRESULT;
    pub unsafe fn CallDevToolsProtocolMethod(&self, a: PCWSTR, b: PCWSTR, c: *mut c_void) -> HRESULT;
    pub unsafe fn BrowserProcessId(&self, a: *mut u32) -> HRESULT;
    pub unsafe fn CanGoBack(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn CanGoForward(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn GoBack(&self) -> HRESULT;
    pub unsafe fn GoForward(&self) -> HRESULT;
    pub unsafe fn GetDevToolsProtocolEventReceiver(&self, a: PCWSTR, b: *mut c_void) -> HRESULT;
    pub unsafe fn Stop(&self) -> HRESULT;
    pub unsafe fn add_NewWindowRequested(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_NewWindowRequested(&self, a: i64) -> HRESULT;
    pub unsafe fn add_DocumentTitleChanged(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_DocumentTitleChanged(&self, a: i64) -> HRESULT;
    pub unsafe fn DocumentTitle(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn AddHostObjectToScript(&self, a: PCWSTR, b: *mut c_void) -> HRESULT;
    pub unsafe fn RemoveHostObjectFromScript(&self, a: PCWSTR) -> HRESULT;
    pub unsafe fn OpenDevToolsWindow(&self) -> HRESULT;
    pub unsafe fn add_ContainsFullScreenElementChanged(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_ContainsFullScreenElementChanged(&self, a: i64) -> HRESULT;
    pub unsafe fn ContainsFullScreenElement(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn add_WebResourceRequested(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_WebResourceRequested(&self, a: i64) -> HRESULT;
    pub unsafe fn AddWebResourceRequestedFilter(&self, a: PCWSTR, b: i32) -> HRESULT;
    pub unsafe fn RemoveWebResourceRequestedFilter(&self, a: PCWSTR, b: i32) -> HRESULT;
    pub unsafe fn add_WindowCloseRequested(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_WindowCloseRequested(&self, a: i64) -> HRESULT;
}

#[interface("9e8f0cf8-e670-4b5e-b2bc-73e061e3184c")]
pub unsafe trait ICoreWebView2_2: ICoreWebView2 {
    pub unsafe fn add_WebResourceResponseReceived(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_WebResourceResponseReceived(&self, a: i64) -> HRESULT;
    pub unsafe fn NavigateWithWebResourceRequest(&self, a: *mut c_void) -> HRESULT;
    pub unsafe fn add_DOMContentLoaded(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_DOMContentLoaded(&self, a: i64) -> HRESULT;
    pub unsafe fn CookieManager(&self, a: *mut c_void) -> HRESULT;
    pub unsafe fn Environment(&self, a: *mut c_void) -> HRESULT;
}

#[interface("a0d6df20-3b92-416d-aa0c-437a9c727857")]
pub unsafe trait ICoreWebView2_3: ICoreWebView2_2 {
    pub unsafe fn TrySuspend(&self, a: *mut c_void) -> HRESULT;
    pub unsafe fn Resume(&self) -> HRESULT;
    pub unsafe fn IsSuspended(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetVirtualHostNameToFolderMapping(&self, a: PCWSTR, b: PCWSTR, c: i32) -> HRESULT;
    pub unsafe fn ClearVirtualHostNameToFolderMapping(&self, a: PCWSTR) -> HRESULT;
}

#[interface("b96d755e-0319-4e92-a296-23436f46a1fc")]
pub unsafe trait ICoreWebView2Environment: IUnknown {
    pub unsafe fn CreateCoreWebView2Controller(&self, a: HWND, b: *mut c_void) -> HRESULT;
    pub unsafe fn CreateWebResourceResponse(&self, a: *mut c_void, b: i32, c: PCWSTR, d: PCWSTR, e: *mut c_void) -> HRESULT;
    pub unsafe fn BrowserVersionString(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn add_NewBrowserVersionAvailable(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_NewBrowserVersionAvailable(&self, a: i64) -> HRESULT;
}

#[interface("4d00c0d1-9434-4eb6-8078-8697a560334f")]
pub unsafe trait ICoreWebView2Controller: IUnknown {
    pub unsafe fn IsVisible(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetIsVisible(&self, a: BOOL) -> HRESULT;
    pub unsafe fn Bounds(&self, a: *mut RECT) -> HRESULT;
    pub unsafe fn SetBounds(&self, a: RECT) -> HRESULT;
    pub unsafe fn ZoomFactor(&self, a: *mut f64) -> HRESULT;
    pub unsafe fn SetZoomFactor(&self, a: f64) -> HRESULT;
    pub unsafe fn add_ZoomFactorChanged(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_ZoomFactorChanged(&self, a: i64) -> HRESULT;
    pub unsafe fn SetBoundsAndZoomFactor(&self, a: RECT, b: f64) -> HRESULT;
    pub unsafe fn MoveFocus(&self, a: i32) -> HRESULT;
    pub unsafe fn add_MoveFocusRequested(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_MoveFocusRequested(&self, a: i64) -> HRESULT;
    pub unsafe fn add_GotFocus(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_GotFocus(&self, a: i64) -> HRESULT;
    pub unsafe fn add_LostFocus(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_LostFocus(&self, a: i64) -> HRESULT;
    pub unsafe fn add_AcceleratorKeyPressed(&self, a: *mut c_void, b: *mut i64) -> HRESULT;
    pub unsafe fn remove_AcceleratorKeyPressed(&self, a: i64) -> HRESULT;
    pub unsafe fn ParentWindow(&self, a: *mut HWND) -> HRESULT;
    pub unsafe fn SetParentWindow(&self, a: HWND) -> HRESULT;
    pub unsafe fn NotifyParentWindowPositionChanged(&self) -> HRESULT;
    pub unsafe fn Close(&self) -> HRESULT;
    pub unsafe fn CoreWebView2(&self, a: *mut c_void) -> HRESULT;
}

#[interface("c979903e-d4ca-4228-92eb-47ee3fa96eab")]
pub unsafe trait ICoreWebView2Controller2: ICoreWebView2Controller {
    pub unsafe fn DefaultBackgroundColor(&self, a: *mut Color) -> HRESULT;
    pub unsafe fn SetDefaultBackgroundColor(&self, a: Color) -> HRESULT;
}

#[interface("e562e4f0-d7fa-43ac-8d71-c05150499f00")]
pub unsafe trait ICoreWebView2Settings: IUnknown {
    pub unsafe fn IsScriptEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetIsScriptEnabled(&self, a: BOOL) -> HRESULT;
    pub unsafe fn IsWebMessageEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetIsWebMessageEnabled(&self, a: BOOL) -> HRESULT;
    pub unsafe fn AreDefaultScriptDialogsEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetAreDefaultScriptDialogsEnabled(&self, a: BOOL) -> HRESULT;
    pub unsafe fn IsStatusBarEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetIsStatusBarEnabled(&self, a: BOOL) -> HRESULT;
    pub unsafe fn AreDevToolsEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetAreDevToolsEnabled(&self, a: BOOL) -> HRESULT;
    pub unsafe fn AreDefaultContextMenusEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetAreDefaultContextMenusEnabled(&self, a: BOOL) -> HRESULT;
    pub unsafe fn AreHostObjectsAllowed(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetAreHostObjectsAllowed(&self, a: BOOL) -> HRESULT;
    pub unsafe fn IsZoomControlEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetIsZoomControlEnabled(&self, a: BOOL) -> HRESULT;
    pub unsafe fn IsBuiltInErrorPageEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetIsBuiltInErrorPageEnabled(&self, a: BOOL) -> HRESULT;
}

#[interface("ee9a0f68-f46c-4e32-ac23-ef8cac224d2a")]
pub unsafe trait ICoreWebView2Settings2: ICoreWebView2Settings {
    pub unsafe fn UserAgent(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn SetUserAgent(&self, a: PCWSTR) -> HRESULT;
}

#[interface("fdb5ab74-af33-4854-84f0-0a631deb5eba")]
pub unsafe trait ICoreWebView2Settings3: ICoreWebView2Settings2 {
    pub unsafe fn AreBrowserAcceleratorKeysEnabled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetAreBrowserAcceleratorKeysEnabled(&self, a: BOOL) -> HRESULT;
}

#[interface("4e8a3389-c9d8-4bd2-b6b5-124fee6cc14d")]
pub unsafe trait ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: HRESULT, b: *mut c_void) -> HRESULT;
}

#[interface("6c4819f3-c9b7-4260-8127-c9f5bde7f68c")]
pub unsafe trait ICoreWebView2CreateCoreWebView2ControllerCompletedHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: HRESULT, b: *mut c_void) -> HRESULT;
}

#[interface("57213f19-00e6-49fa-8e07-898ea01ecbd2")]
pub unsafe trait ICoreWebView2WebMessageReceivedEventHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: *mut c_void, b: *mut c_void) -> HRESULT;
}

#[interface("0f99a40c-e962-4207-9e92-e3d542eff849")]
pub unsafe trait ICoreWebView2WebMessageReceivedEventArgs: IUnknown {
    pub unsafe fn Source(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn WebMessageAsJson(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn TryGetWebMessageAsString(&self, a: *mut PWSTR) -> HRESULT;
}

#[interface("9adbe429-f36d-432b-9ddc-f8881fbd76e3")]
pub unsafe trait ICoreWebView2NavigationStartingEventHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: *mut c_void, b: *mut c_void) -> HRESULT;
}

#[interface("5b495469-e119-438a-9b18-7604f25f2e49")]
pub unsafe trait ICoreWebView2NavigationStartingEventArgs: IUnknown {
    pub unsafe fn Uri(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn IsUserInitiated(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn IsRedirected(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn RequestHeaders(&self, a: *mut c_void) -> HRESULT;
    pub unsafe fn Cancel(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn SetCancel(&self, a: BOOL) -> HRESULT;
    pub unsafe fn NavigationId(&self, a: *mut u64) -> HRESULT;
}

#[interface("d33a35bf-1c49-4f98-93ab-006e0533fe1c")]
pub unsafe trait ICoreWebView2NavigationCompletedEventHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: *mut c_void, b: *mut c_void) -> HRESULT;
}

#[interface("30d68b7d-20d9-4752-a9ca-ec8448fbb5c1")]
pub unsafe trait ICoreWebView2NavigationCompletedEventArgs: IUnknown {
    pub unsafe fn IsSuccess(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn WebErrorStatus(&self, a: *mut i32) -> HRESULT;
    pub unsafe fn NavigationId(&self, a: *mut u64) -> HRESULT;
}

#[interface("d4c185fe-c81c-4989-97af-2d3fa7ab5651")]
pub unsafe trait ICoreWebView2NewWindowRequestedEventHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: *mut c_void, b: *mut c_void) -> HRESULT;
}

#[interface("34acb11c-fc37-4418-9132-f9c21d1eafb9")]
pub unsafe trait ICoreWebView2NewWindowRequestedEventArgs: IUnknown {
    pub unsafe fn Uri(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn SetNewWindow(&self, a: *mut c_void) -> HRESULT;
    pub unsafe fn NewWindow(&self, a: *mut c_void) -> HRESULT;
    pub unsafe fn SetHandled(&self, a: BOOL) -> HRESULT;
    pub unsafe fn Handled(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn IsUserInitiated(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn GetDeferral(&self, a: *mut c_void) -> HRESULT;
    pub unsafe fn WindowFeatures(&self, a: *mut c_void) -> HRESULT;
}

#[interface("15e1c6a3-c72a-4df3-91d7-d097fbec6bfd")]
pub unsafe trait ICoreWebView2PermissionRequestedEventHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: *mut c_void, b: *mut c_void) -> HRESULT;
}

#[interface("973ae2ef-ff18-4894-8fb2-3c758f046810")]
pub unsafe trait ICoreWebView2PermissionRequestedEventArgs: IUnknown {
    pub unsafe fn Uri(&self, a: *mut PWSTR) -> HRESULT;
    pub unsafe fn PermissionKind(&self, a: *mut i32) -> HRESULT;
    pub unsafe fn IsUserInitiated(&self, a: *mut BOOL) -> HRESULT;
    pub unsafe fn State(&self, a: *mut i32) -> HRESULT;
    pub unsafe fn SetState(&self, a: i32) -> HRESULT;
    pub unsafe fn GetDeferral(&self, a: *mut c_void) -> HRESULT;
}

#[interface("79e0aea4-990b-42d9-aa1d-0fcc2e5bc7f1")]
pub unsafe trait ICoreWebView2ProcessFailedEventHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: *mut c_void, b: *mut c_void) -> HRESULT;
}

#[interface("00f206a7-9d17-4605-91f6-4e8e4de192e3")]
pub unsafe trait ICoreWebView2TrySuspendCompletedHandler: IUnknown {
    pub unsafe fn Invoke(&self, a: HRESULT, b: BOOL) -> HRESULT;
}
