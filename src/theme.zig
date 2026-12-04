//! Themes: dark mode (DWM titlebar + uxtheme for controls +
//! CTLCOLOR palette), system colors, system theme detection.
//!
//! Dark mode combines three mechanisms:
//!  1. `DwmSetWindowAttribute(DWMWA_USE_IMMERSIVE_DARK_MODE)` - dark
//!     window titlebar (Windows 10 19041+, with fallback to attribute 19);
//!  2. `SetWindowTheme(hwnd, "DarkMode_Explorer")` - dark rendering
//!     of the controls themselves (undocumented, Windows 10 1809+);
//!  3. handling WM_CTLCOLORSTATIC/EDIT/LISTBOX - text and background
//!     colors for controls that do not support themes (labels, edits, lists).

const std = @import("std");
const win32 = @import("win32/win32.zig");
const widget = @import("widget.zig");
const window_mod = @import("window.zig");

pub const Mode = enum { light, dark };

/// Window color palette.
pub const Palette = struct {
    /// Client area background.
    window_bg: win32.COLORREF,
    /// Control background (edits, lists).
    control_bg: win32.COLORREF,
    text: win32.COLORREF,
    text_disabled: win32.COLORREF,

    pub const light: Palette = .{
        .window_bg = win32.RGB(0xFF, 0xFF, 0xFF),
        .control_bg = win32.RGB(0xFF, 0xFF, 0xFF),
        .text = win32.RGB(0x00, 0x00, 0x00),
        .text_disabled = win32.RGB(0x80, 0x80, 0x80),
    };

    pub const dark: Palette = .{
        .window_bg = win32.RGB(0x20, 0x20, 0x20),
        .control_bg = win32.RGB(0x2B, 0x2B, 0x2B),
        .text = win32.RGB(0xE0, 0xE0, 0xE0),
        .text_disabled = win32.RGB(0x88, 0x88, 0x88),
    };
};

/// System dark theme active? (HKCU ...\Themes\Personalize\AppsUseLightTheme == 0)
pub fn isSystemDark() bool {
    var value: u32 = 1;
    var size: u32 = @sizeOf(u32);
    const key = win32.advapi32.HKEY_CURRENT_USER;
    const subkey = std.unicode.utf8ToUtf16LeStringLiteral(
        "Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize",
    );
    const value_name = std.unicode.utf8ToUtf16LeStringLiteral(
        "AppsUseLightTheme",
    );
    const r = win32.advapi32.RegGetValueW(
        key,
        subkey,
        value_name,
        win32.advapi32.RRF.RT_REG_DWORD,
        null,
        &value,
        &size,
    );
    if (r != 0) return false; // key missing - assume light
    return value == 0;
}

/// Dark window titlebar (DWM). Not an error on older Windows - silently
/// return false.
pub fn applyDarkTitlebar(hwnd: win32.HWND, on: bool) bool {
    const value: win32.BOOL = win32.boolInt(on);
    // new attribute 20, on failure - legacy 19
    var hr = win32.dwmapi.DwmSetWindowAttribute(
        hwnd,
        win32.dwmapi.DWMWA.USE_IMMERSIVE_DARK_MODE,
        &value,
        @sizeOf(win32.BOOL),
    );
    if (hr != win32.dwmapi.S_OK) {
        hr = win32.dwmapi.DwmSetWindowAttribute(
            hwnd,
            19, // DWMWA_USE_IMMERSIVE_DARK_MODE prior to build 19041
            &value,
            @sizeOf(win32.BOOL),
        );
    }
    return hr == win32.dwmapi.S_OK;
}

/// Dark/light theme for a single widget.
pub fn applyToWidget(w: *widget.Widget, dark: bool) void {
    const dark_str = std.unicode.utf8ToUtf16LeStringLiteral(
        win32.uxtheme.THEME.dark_mode_explorer,
    );
    const res = win32.uxtheme.SetWindowTheme(
        w.handle,
        if (dark) dark_str else null,
        null,
    );
    _ = res;
}

/// Applies the theme to a window: titlebar, palette, all child controls.
/// Brushes and WM_CTLCOLOR handling are configured in window.zig.
pub fn applyToWindow(window: *window_mod.Window, dark: bool) void {
    window.applyTheme(dark);
}
