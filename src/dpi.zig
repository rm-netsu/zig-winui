//! DPI helpers: scaling between resolutions, window binding.
//!
//! Base resolution is 96 DPI (100%). A Per-Monitor V2-aware process
//! receives non-client area and WM_DPICHANGED messages per
//! monitor; control coordinates are scaled to the window's current DPI.

const std = @import("std");
const win32 = @import("win32/win32.zig");

pub const BASE_DPI: u32 = 96;

/// DPI of the given window (GetDpiForWindow; 96 for transparent cases).
pub fn ofWindow(hwnd: win32.HWND) u32 {
    return win32.user32.GetDpiForWindow(hwnd);
}

/// System DPI.
pub fn ofSystem() u32 {
    return win32.user32.GetDpiForSystem();
}

/// Scales a value from `from` to `to` (e.g., 96 -> 144).
/// Round-to-nearest arithmetic.
pub fn scaleValue(v: i32, from: u32, to: u32) i32 {
    if (from == 0) return v;
    const a: i64 = @as(i64, v) * @as(i64, to) + @divTrunc(@as(i64, from), 2);
    const r: i64 = @divTrunc(a, @as(i64, from));
    return @intCast(r);
}

/// Scales a value from base 96 DPI to `dpi`.
pub fn scaleFrom96(v: i32, dpi: u32) i32 {
    return scaleValue(v, BASE_DPI, dpi);
}

/// Scales a value from `dpi` back to 96.
pub fn scaleTo96(v: i32, dpi: u32) i32 {
    return scaleValue(v, dpi, BASE_DPI);
}

/// Points -> pixels at the given DPI (1 pt = 1/72 inch).
pub fn ptToPx(points: i32, dpi: u32) i32 {
    return scaleValue(points, 72, dpi);
}

test "scaling" {
    try std.testing.expectEqual(
        @as(i32, 150),
        scaleFrom96(100, 144),
    );
    try std.testing.expectEqual(
        @as(i32, 100),
        scaleTo96(150, 144),
    );
    try std.testing.expectEqual(
        @as(i32, 96),
        scaleFrom96(96, 96),
    );
    // round to nearest: 1 * 96->97 = 1.01 -> 1
    try std.testing.expectEqual(
        @as(i32, 1),
        scaleFrom96(1, 97),
    );
    try std.testing.expectEqual(
        @as(i32, 12),
        ptToPx(9, 96),
    ); // 9pt @ 96dpi = 12px
    try std.testing.expectEqual(
        @as(i32, 18),
        ptToPx(9, 144),
    ); // 9pt @ 144dpi = 18px
}
