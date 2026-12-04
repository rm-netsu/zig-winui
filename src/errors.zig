//! Win32 error diagnostics: reading `GetLastError` and human-readable
//! error messages.
//!
//! High-level library APIs return narrow Zig error sets;
//! this module helps when working with the low-level layer.

const std = @import("std");
const win32 = @import("win32/win32.zig");

pub const Error = error{
    OutOfMemory,
    InvalidUnicode,
    /// Failed to register window class (usually already registered).
    ClassRegistrationFailed,
    /// CreateWindowExW returned NULL.
    WindowCreationFailed,
    /// CreateMenu/CreatePopupMenu returned NULL.
    MenuCreationFailed,
    /// General Win32 call failure; details in GetLastError().
    Win32CallFailed,
    /// System font is unavailable.
    NoSystemFont,
};

/// Last error code for the current thread.
pub fn lastCode() u32 {
    return win32.kernel32.GetLastError();
}

/// Returns the error code and resets it to ERROR_SUCCESS.
pub fn takeLastCode() u32 {
    const code = win32.kernel32.GetLastError();
    win32.kernel32.SetLastError(0);
    return code;
}

/// Formats the system error message text (localized)
/// for the given code. Never fails: if FormatMessage fails,
/// returns "error code <code>".
pub fn messageOf(code: u32, out: []u8) []const u8 {
    var wide: [512]u16 = undefined;
    const flags = win32.kernel32.FORMAT_MESSAGE_FROM_SYSTEM |
        win32.kernel32.FORMAT_MESSAGE_IGNORE_INSERTS;
    const len = win32.kernel32.FormatMessageW(
        flags,
        null,
        code,
        0, // default language
        &wide,
        wide.len,
        null,
    );
    if (len == 0) {
        // fallback: without localized text
        return std.fmt.bufPrint(
            out,
            "error code {d}",
            .{code},
        ) catch out[0..0];
    }
    // strip trailing newlines/spaces typical for FormatMessage
    var end: usize = len;
    while (end > 0 and
        (wide[end - 1] == '\r' or
            wide[end - 1] == '\n' or
            wide[end - 1] == ' '))
        end -= 1;
    const trimmed = wide[0..end];
    const src: []const u16 = trimmed;
    const len8 = @min(out.len, src.len * 3); // rough estimate
    var small: [3 * 512]u8 = undefined;
    const conv = @import("strings.zig").fromUtf16Buf(
        src,
        small[0..len8],
    ) orelse {
        return std.fmt.bufPrint(
            out,
            "error code {d}",
            .{code},
        ) catch out[0..0];
    };
    const n = @min(out.len, conv.len);
    @memcpy(out[0..n], conv[0..n]);
    return out[0..n];
}
