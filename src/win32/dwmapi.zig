//! Bindings for dwmapi.dll: DWM attributes
//! (dark window title bar, border colors).
//!
//! `DWMWA_USE_IMMERSIVE_DARK_MODE` has the value 20 starting from Windows 10
//! build 19041 (19 in earlier builds); it is recommended to call with 20, and
//! fall back to 19 if it fails.

const base = @import("base.zig");

const HRESULT = base.HRESULT;
const DWORD = base.DWORD;
const HWND = base.HWND;

pub const DWMWA = struct {
    pub const NCRENDERING_ENABLED: DWORD = 1;
    pub const NCRENDERING_POLICY: DWORD = 2;
    pub const TRANSITIONS_FORCEDISABLED: DWORD = 3;
    pub const ALLOW_NCPAINT: DWORD = 4;
    pub const CAPTION_BUTTON_BOUNDS: DWORD = 5;
    pub const NONCLIENT_RTL_LAYOUT: DWORD = 6;
    pub const FORCE_ICONIC_REPRESENTATION: DWORD = 7;
    pub const FLIP3D_POLICY: DWORD = 8;
    pub const EXTENDED_FRAME_BOUNDS: DWORD = 9;
    pub const HAS_ICONIC_BITMAP: DWORD = 10;
    pub const DISALLOW_PEEK: DWORD = 11;
    pub const EXCLUDED_FROM_PEEK: DWORD = 12;
    pub const CLOAK: DWORD = 13;
    pub const CLOAKED: DWORD = 14;
    pub const FREEZE_REPRESENTATION: DWORD = 15;
    /// Title bar background color (COLORREF). Windows 11+.
    pub const CAPTION_COLOR: DWORD = 17;
    /// Title bar text color (COLORREF). Windows 11+.
    pub const TEXT_COLOR: DWORD = 19;
    /// Dark rendering for the title bar and border. Windows 10 19041+.
    pub const USE_IMMERSIVE_DARK_MODE: DWORD = 20;
    /// Window corner rounding. Windows 11+.
    pub const WINDOW_CORNER_PREFERENCE: DWORD = 33;
    /// Border color (COLORREF). Windows 11+.
    pub const BORDER_COLOR: DWORD = 34;
};

pub extern "dwmapi" fn DwmSetWindowAttribute(
    hwnd: HWND,
    dwAttribute: DWORD,
    pvAttribute: *const anyopaque,
    cbAttribute: DWORD,
) callconv(.winapi) HRESULT;

pub const S_OK: HRESULT = 0;
