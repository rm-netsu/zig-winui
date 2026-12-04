//! Bindings for gdi32.dll: logical fonts, brushes, colors.
//! Minimal set required for fonts and background painting.

const base = @import("base.zig");

const BOOL = base.BOOL;
const DWORD = base.DWORD;
const INT = base.INT;
const LONG = base.LONG;

/// LOGFONTW (wingdi.h, verified against SDK 10.0.10240).
pub const LOGFONTW = extern struct {
    /// Positive - cell height; negative - character height;
    /// negative is recommended.
    lfHeight: LONG = 0,
    lfWidth: LONG = 0,
    lfEscapement: LONG = 0,
    lfOrientation: LONG = 0,
    lfWeight: LONG = 400,
    lfItalic: base.BYTE = 0,
    lfUnderline: base.BYTE = 0,
    lfStrikeOut: base.BYTE = 0,
    lfCharSet: base.BYTE = 1, // DEFAULT_CHARSET
    lfOutPrecision: base.BYTE = 0, // OUT_DEFAULT_PRECIS
    lfClipPrecision: base.BYTE = 0, // CLIP_DEFAULT_PRECIS
    lfQuality: base.BYTE = 0, // DEFAULT_QUALITY
    lfPitchAndFamily: base.BYTE = 0, // DEFAULT_PITCH | FF_DONTCARE
    lfFaceName: [32]base.WCHAR = undefined,
};

pub const LF_FACESIZE = 32;

pub const FW = struct {
    pub const THIN: LONG = 100;
    pub const NORMAL: LONG = 400;
    pub const MEDIUM: LONG = 500;
    pub const SEMIBOLD: LONG = 600;
    pub const BOLD: LONG = 700;
    pub const HEAVY: LONG = 900;
};

pub const DEFAULT_CHARSET: base.BYTE = 1;
pub const DEFAULT_PITCH: base.BYTE = 0;
pub const FF_DONTCARE: base.BYTE = 0;
pub const CLEARTYPE_QUALITY: base.BYTE = 5;
pub const CLEARTYPE_NATURAL_QUALITY: base.BYTE = 6;

// --- Transparent/opaque text background --------------------------------------

pub const TRANSPARENT: INT = 1;
pub const OPAQUE: INT = 2;

// --- Device metrics ----------------------------------------------------------

pub const LOGPIXELSX: INT = 88;
pub const LOGPIXELSY: INT = 90;

// --- Functions ---------------------------------------------------------------

pub extern "gdi32" fn CreateFontIndirectW(
    lplf: *const LOGFONTW,
) callconv(.winapi) ?base.HFONT;
pub extern "gdi32" fn CreateSolidBrush(
    color: base.COLORREF,
) callconv(.winapi) ?base.HBRUSH;
pub extern "gdi32" fn DeleteObject(
    hObject: base.HGDIOBJ,
) callconv(.winapi) BOOL;
pub extern "gdi32" fn SelectObject(
    hdc: base.HDC,
    hgdiobj: base.HGDIOBJ,
) callconv(.winapi) ?base.HGDIOBJ;
pub extern "gdi32" fn SetTextColor(
    hdc: base.HDC,
    color: base.COLORREF,
) callconv(.winapi) base.COLORREF;
pub extern "gdi32" fn SetBkColor(
    hdc: base.HDC,
    color: base.COLORREF,
) callconv(.winapi) base.COLORREF;
pub extern "gdi32" fn SetBkMode(hdc: base.HDC, mode: INT) callconv(.winapi) INT;
pub extern "gdi32" fn GetStockObject(
    index: INT,
) callconv(.winapi) ?base.HGDIOBJ;
pub extern "gdi32" fn GetDeviceCaps(
    hdc: base.HDC,
    index: INT,
) callconv(.winapi) INT;

pub const DEFAULT_GUI_FONT: INT = 17;

/// Classic RGB macro: 0x00BBGGRR.
pub inline fn RGB(red: u8, green: u8, blue: u8) base.COLORREF {
    return @as(base.COLORREF, red) |
        (@as(base.COLORREF, green) << 8) |
        (@as(base.COLORREF, blue) << 16);
}
