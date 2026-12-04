//! Fonts: system UI font (Segoe UI / user-configured),
//! scaled to the DPI of a specific window.
//!
//! Uses `lfMessageFont` from NONCLIENTMETRICS - the same font used by
//! standard Windows dialogs. Height is normalized: metrics arrive at the
//! process's system DPI, and the font is created for the window's DPI.

const std = @import("std");
const win32 = @import("win32/win32.zig");
const dpi = @import("dpi.zig");
const errors = @import("errors.zig");

pub const Error = errors.Error;

/// Owning GDI font handle (null - default system font).
pub const Font = struct {
    handle: ?win32.HFONT,
    /// DPI for which it was created (for invalidation on WM_DPICHANGED).
    dpi: u32,
    /// Character height in pixels (|lfHeight|).
    height_px: i32,

    /// Fallback: default system font (non-owning).
    pub fn stock() Font {
        return .{
            .handle = null,
            .dpi = 96,
            .height_px = 0,
        };
    }

    /// System UI font (lfMessageFont), scaled to `dpi`.
    /// Returns an error only if GDI is fundamentally unavailable.
    pub fn system(dpi_value: u32) Error!Font {
        var ncm: win32.user32.NONCLIENTMETRICSW = undefined;
        ncm.cbSize = @sizeOf(win32.user32.NONCLIENTMETRICSW);
        const ok = win32.user32.SystemParametersInfoW(
            win32.user32.SPI.GETNONCLIENTMETRICS,
            ncm.cbSize,
            &ncm,
            0,
        );
        var lf: win32.gdi32.LOGFONTW = undefined;
        if (win32.boolOf(ok)) {
            lf = ncm.lfMessageFont;
            // normalize height to 96 and recalculate for the target DPI
            const sys_dpi = win32.user32.GetDpiForSystem();
            const h96: i32 = if (lf.lfHeight < 0)
                @divTrunc(
                    -lf.lfHeight * @as(i32, @intCast(dpi.BASE_DPI)),
                    @as(i32, @intCast(sys_dpi)),
                )
            else
                @divTrunc(
                    lf.lfHeight * @as(i32, @intCast(dpi.BASE_DPI)),
                    @as(i32, @intCast(sys_dpi)),
                );
            const target: i32 = @divTrunc(
                h96 * @as(i32, @intCast(dpi_value)),
                @as(i32, @intCast(dpi.BASE_DPI)),
            );
            lf.lfHeight = if (lf.lfHeight < 0) -target else target;
        } else {
            // fallback: Segoe UI 9pt
            lf = .{
                .lfHeight = -dpi.ptToPx(9, dpi_value),
                .lfWeight = win32.gdi32.FW.NORMAL,
                .lfCharSet = win32.gdi32.DEFAULT_CHARSET,
                .lfQuality = win32.gdi32.CLEARTYPE_QUALITY,
                .lfFaceName = undefined,
            };
            setFace(&lf, "Segoe UI") catch return error.NoSystemFont;
        }
        return fromLogfont(&lf, dpi_value);
    }

    /// Creates a font from a LOGFONTW; the handle becomes owned by
    /// the object and is freed in `deinit`.
    pub fn fromLogfont(
        lf: *const win32.gdi32.LOGFONTW,
        dpi_value: u32,
    ) Error!Font {
        const h = win32.gdi32.CreateFontIndirectW(lf) orelse
            return error.Win32CallFailed;
        return .{
            .handle = h,
            .dpi = dpi_value,
            .height_px = if (lf.lfHeight < 0)
                -lf.lfHeight
            else
                lf.lfHeight,
        };
    }

    /// Custom font by face name and size in points.
    pub fn custom(
        face: []const u8,
        points: i32,
        dpi_value: u32,
        weight: i32,
    ) Error!Font {
        var lf: win32.gdi32.LOGFONTW = .{
            .lfHeight = -dpi.ptToPx(points, dpi_value),
            .lfWeight = weight,
            .lfCharSet = win32.gdi32.DEFAULT_CHARSET,
            .lfQuality = win32.gdi32.CLEARTYPE_QUALITY,
            .lfFaceName = undefined,
        };
        setFace(&lf, face) catch return error.InvalidUnicode;
        return fromLogfont(&lf, dpi_value);
    }

    pub fn deinit(self: Font) void {
        if (self.handle) |h| _ = win32.gdi32.DeleteObject(
            @ptrCast(h),
        );
    }
};

/// Writes the typeface name into LOGFONTW.lfFaceName
/// (32 u16s including terminator).
fn setFace(lf: *win32.gdi32.LOGFONTW, face: []const u8) !void {
    const strings = @import("strings.zig");
    if (strings.toUtf16Buf(face, &lf.lfFaceName) == null)
        return error.InvalidUnicode;
}
