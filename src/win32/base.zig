//! Base Win32 scalar types, handles, common structs, and bit macros
//! independent of any specific DLL.
//!
//! All handle types are distinct `opaque` pointers so the compiler prevents
//! accidentally passing, for example, an `HMENU` where an `HWND` is expected.
//! Nullable handles in signatures are declared as `?H...`.

pub const BOOL = i32;
pub const BOOLEAN = u8;
pub const BSTR = ?[*:0]u16;

pub const BYTE = u8;
pub const WORD = u16;
pub const DWORD = u32;
pub const UINT = u32;
pub const INT = i32;
pub const LONG = i32;
pub const ULONG = u32;
pub const SHORT = i16;
pub const USHORT = u16;
pub const CHAR = u8;
pub const WCHAR = u16;

pub const SIZE_T = usize;
pub const SSIZE_T = isize;
pub const ULONG_PTR = usize;
pub const LONG_PTR = isize;
pub const DWORD_PTR = usize;
pub const UINT_PTR = usize;

/// Window procedure return value.
pub const LRESULT = LONG_PTR;
/// Message parameters.
pub const WPARAM = UINT_PTR;
pub const LPARAM = LONG_PTR;
/// Registered window class identifier.
pub const ATOM = u16;
/// HRESULT error/success code.
pub const HRESULT = LONG;
/// COLORREF color in 0x00BBGGRR format.
pub const COLORREF = DWORD;
/// Language identifier.
pub const LANGID = u16;

pub const TRUE: BOOL = 1;
pub const FALSE: BOOL = 0;

pub inline fn boolOf(v: BOOL) bool {
    return v != 0;
}

pub inline fn boolInt(b: bool) BOOL {
    return if (b) TRUE else FALSE;
}

// ---------------------------------------------------------------------------
// Handles
// ---------------------------------------------------------------------------

pub const HANDLE = *opaque {};
pub const HMODULE = *opaque {};
pub const HINSTANCE = HMODULE;
pub const HWND = *opaque {};
pub const HMENU = *opaque {};
pub const HICON = *opaque {};
pub const HCURSOR = HICON;
pub const HBRUSH = *opaque {};
pub const HFONT = *opaque {};
pub const HDC = *opaque {};
pub const HGDIOBJ = *opaque {};
pub const HBITMAP = *opaque {};
pub const HPEN = *opaque {};
pub const HACCEL = *opaque {};
pub const HKEY = *opaque {};
pub const HACTCTX = *opaque {};
pub const HMONITOR = *opaque {};
pub const HHOOK = *opaque {};

/// Invalid handle sentinel value (used, in particular, when `CreateActCtxW`
/// fails).
pub const INVALID_HANDLE_VALUE: HANDLE = @ptrFromInt(~@as(usize, 0));

// ---------------------------------------------------------------------------
// Strings
// ---------------------------------------------------------------------------

pub const LPCSTR = [*:0]const u8;
pub const PCSTR = LPCSTR;
pub const LPCWSTR = [*:0]const u16;
pub const PCWSTR = LPCWSTR;
pub const LPWSTR = [*:0]u16;
pub const PWSTR = LPWSTR;
pub const LPVOID = ?*anyopaque;
pub const LPCVOID = ?*const anyopaque;

// ---------------------------------------------------------------------------
// Common structs
// ---------------------------------------------------------------------------

pub const POINT = extern struct {
    x: LONG = 0,
    y: LONG = 0,
};

pub const SIZE = extern struct {
    cx: LONG = 0,
    cy: LONG = 0,
};

pub const RECT = extern struct {
    left: LONG = 0,
    top: LONG = 0,
    right: LONG = 0,
    bottom: LONG = 0,
};

pub const MSG = extern struct {
    hwnd: ?HWND = null,
    message: UINT = 0,
    wParam: WPARAM = 0,
    lParam: LPARAM = 0,
    time: DWORD = 0,
    pt: POINT = .{},
};

// ---------------------------------------------------------------------------
// Bit macros
// ---------------------------------------------------------------------------

pub inline fn LOWORD(v: anytype) WORD {
    return @truncate(@as(usize, @bitCast(v)));
}

pub inline fn HIWORD(v: anytype) WORD {
    return @truncate(@as(usize, @bitCast(v)) >> 16);
}

pub inline fn LOBYTE(v: anytype) BYTE {
    return @truncate(@as(usize, @bitCast(v)));
}

pub inline fn HIBYTE(v: anytype) BYTE {
    return @truncate(@as(usize, @bitCast(v)) >> 8);
}

/// Signed components of an LPARAM with packed coordinates (for example,
/// the result of `GetMessagePos` or coordinates in mouse messages).
pub inline fn GET_X_LPARAM(lp: anytype) LONG {
    const v: usize = toUsize(lp);
    const low: u16 = @truncate(v);
    return @as(i16, @bitCast(low));
}

pub inline fn GET_Y_LPARAM(lp: anytype) LONG {
    const v: usize = toUsize(lp);
    const high: u16 = @truncate(v >> 16);
    return @as(i16, @bitCast(high));
}

inline fn toUsize(v: anytype) usize {
    const T = @TypeOf(v);
    if (T == isize) return @bitCast(v);
    if (T == i32) return @as(u32, @bitCast(v));
    return @intCast(v);
}

pub inline fn MAKELPARAM(lo: WORD, hi: WORD) LPARAM {
    return @bitCast((@as(usize, hi) << 16) | @as(usize, lo));
}

/// Packs a WORD pair into an LRESULT (e.g. the DM_GETDEFID answer:
/// MAKELRESULT(id, DC_HASDEFID)).
pub inline fn MAKELRESULT(lo: WORD, hi: WORD) LRESULT {
    return @bitCast((@as(usize, hi) << 16) | @as(usize, lo));
}

pub inline fn MAKEWPARAM(lo: WORD, hi: WORD) WPARAM {
    return (@as(usize, hi) << 16) | @as(usize, lo);
}

/// Classic MAKEINTRESOURCE macro: an integer reinterpreted as a resource
/// name.
pub inline fn MAKEINTRESOURCEW(id: WORD) LPCWSTR {
    return @ptrFromInt(@as(usize, id));
}

// ---------------------------------------------------------------------------
// Well-known error codes (subset useful for diagnostics)
// ---------------------------------------------------------------------------

pub const ERROR_SUCCESS: DWORD = 0;
pub const ERROR_FILE_NOT_FOUND: DWORD = 2;
pub const ERROR_ACCESS_DENIED: DWORD = 5;
pub const ERROR_INVALID_HANDLE: DWORD = 6;
pub const ERROR_NOT_ENOUGH_MEMORY: DWORD = 8;
pub const ERROR_INVALID_PARAMETER: DWORD = 87;
pub const ERROR_CLASS_ALREADY_EXISTS: DWORD = 1410;
pub const ERROR_ALREADY_EXISTS: DWORD = 183;

// ---------------------------------------------------------------------------
// Compile-time macro tests (run on any host - pure math)
// ---------------------------------------------------------------------------

test "bit macros" {
    const std = @import("std");
    try std.testing.expectEqual(
        @as(WORD, 0x1234),
        LOWORD(@as(usize, 0xABCD1234)),
    );
    try std.testing.expectEqual(
        @as(WORD, 0xABCD),
        HIWORD(@as(usize, 0xABCD1234)),
    );
    try std.testing.expectEqual(
        @as(LPARAM, 0x0002_0003),
        MAKELPARAM(3, 2),
    );
    const packed_pos: LPARAM = MAKELPARAM(0xFFFF, 0x0000); // x = -1, y = 0
    try std.testing.expectEqual(
        @as(LONG, -1),
        GET_X_LPARAM(packed_pos),
    );
    try std.testing.expectEqual(
        @as(LONG, 0),
        GET_Y_LPARAM(packed_pos),
    );
}
