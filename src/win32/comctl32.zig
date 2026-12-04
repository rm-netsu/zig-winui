//! Bindings for comctl32.dll: Common Controls initialization and window
//! subclassing.
//!
//! Subclassing via `SetWindowSubclass` is the preferred way to intercept
//! messages from system controls.

const base = @import("base.zig");

const BOOL = base.BOOL;
const DWORD = base.DWORD;
const UINT = base.UINT;
const LRESULT = base.LRESULT;
const WPARAM = base.WPARAM;
const LPARAM = base.LPARAM;
const HWND = base.HWND;

pub const INITCOMMONCONTROLS = extern struct {
    dwSize: DWORD,
    dwICC: DWORD,
};

pub const ICC = struct {
    pub const LISTVIEW_CLASSES: DWORD = 0x00000001;
    pub const TREEVIEW_CLASSES: DWORD = 0x00000002;
    pub const BAR_CLASSES: DWORD = 0x00000004;
    pub const TAB_CLASSES: DWORD = 0x00000008;
    pub const UPDOWN_CLASS: DWORD = 0x00000010;
    pub const PROGRESS_CLASS: DWORD = 0x00000020;
    pub const HOTKEY_CLASS: DWORD = 0x00000040;
    pub const ANIMATE_CLASS: DWORD = 0x00000080;
    /// Full set of "Win95" classes: buttons, edit controls, list boxes,
    /// static controls...
    pub const WIN95_CLASSES: DWORD = 0x000000FF;
    pub const DATE_CLASSES: DWORD = 0x00000100;
    pub const USEREX_CLASSES: DWORD = 0x00000200;
    pub const COOL_CLASSES: DWORD = 0x00000400;
    pub const INTERNET_CLASSES: DWORD = 0x00000800;
    pub const PAGESCROLLER_CLASS: DWORD = 0x00001000;
    pub const NATIVEFNTCTL_CLASS: DWORD = 0x00002000;
    pub const STANDARD_CLASSES: DWORD = 0x00004000;
    pub const LINK_CLASS: DWORD = 0x00008000;
};

/// Subclass procedure (comctl32).
pub const SUBCLASSPROC = *const fn (
    hWnd: HWND,
    uMsg: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
    uIdSubclass: base.UINT_PTR,
    dwRefData: base.UINT_PTR,
) callconv(.winapi) LRESULT;

pub extern "comctl32" fn InitCommonControls() callconv(.winapi) void;
pub extern "comctl32" fn InitCommonControlsEx(
    picce: *const INITCOMMONCONTROLS,
) callconv(.winapi) BOOL;
pub extern "comctl32" fn SetWindowSubclass(
    hWnd: HWND,
    pfnSubclass: SUBCLASSPROC,
    uIdSubclass: base.UINT_PTR,
    dwRefData: base.UINT_PTR,
) callconv(.winapi) BOOL;
pub extern "comctl32" fn RemoveWindowSubclass(
    hWnd: HWND,
    pfnSubclass: SUBCLASSPROC,
    uIdSubclass: base.UINT_PTR,
) callconv(.winapi) BOOL;
pub extern "comctl32" fn DefSubclassProc(
    hWnd: HWND,
    uMsg: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
) callconv(.winapi) LRESULT;
