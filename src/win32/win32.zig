//! Low-level winui layer hub: thin bindings to system DLLs.
//!
//! This module is a raw interface for fine-grained, platform-specific
//! control. Everything declared here matches Win32 signatures
//! (W variants, callconv(.winapi)) without any wrappers or checks.
//!
//! Import as follows:
//! ```zig
//! const winui = @import("winui");
//! const win32 = winui.win32;
//! _ = win32.user32.GetDpiForWindow(hwnd);
//! ```
//!
//! Function names match the Win32 API; constants are grouped into
//! namespaces (`win32.user32.WM.COMMAND`, `win32.user32.BS.AUTOCHECKBOX`).

pub const base = @import("base.zig");
pub const kernel32 = @import("kernel32.zig");
pub const user32 = @import("user32.zig");
pub const gdi32 = @import("gdi32.zig");
pub const comctl32 = @import("comctl32.zig");
pub const comdlg32 = @import("comdlg32.zig");
pub const uxtheme = @import("uxtheme.zig");
pub const dwmapi = @import("dwmapi.zig");
pub const advapi32 = @import("advapi32.zig");

// Convenient re-exports of the most commonly used types.
pub const BOOL = base.BOOL;
pub const DWORD = base.DWORD;
pub const UINT = base.UINT;
pub const INT = base.INT;
pub const LONG = base.LONG;
pub const WCHAR = base.WCHAR;

pub const HWND = base.HWND;
pub const HINSTANCE = base.HINSTANCE;
pub const HMODULE = base.HMODULE;
pub const HMENU = base.HMENU;
pub const HICON = base.HICON;
pub const HBRUSH = base.HBRUSH;
pub const HFONT = base.HFONT;
pub const HDC = base.HDC;
pub const HACCEL = base.HACCEL;
pub const HGDIOBJ = base.HGDIOBJ;
pub const HACTCTX = base.HACTCTX;
pub const HKEY = base.HKEY;

pub const LRESULT = base.LRESULT;
pub const WPARAM = base.WPARAM;
pub const LPARAM = base.LPARAM;
pub const COLORREF = base.COLORREF;
pub const HRESULT = base.HRESULT;

pub const LPCWSTR = base.LPCWSTR;
pub const LPWSTR = base.LPWSTR;
pub const RECT = base.RECT;
pub const POINT = base.POINT;
pub const SIZE = base.SIZE;
pub const MSG = base.MSG;

pub const TRUE = base.TRUE;
pub const FALSE = base.FALSE;
pub const boolOf = base.boolOf;
pub const boolInt = base.boolInt;
pub const RGB = gdi32.RGB;
