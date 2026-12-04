//! UTF-8 <-> UTF-16LE string conversions for bridging Zig code (UTF-8)
//! and Win32 W-functions (UTF-16).
//!
//! Allocating variants are for full text; `*Buf` buffer variants are for stack
//! buffers with safe truncation (no dangling surrogate halves at the end).
//!
//! The module is pure (does not pull in Win32) and covered by tests for ASCII,
//! Cyrillic, and astral characters (surrogate pairs).

const std = @import("std");
const unicode = std.unicode;

pub const Error = error{ InvalidUnicode, OutOfMemory };

/// Converts UTF-8 to null-terminated UTF-16LE (allocating).
pub fn toUtf16Alloc(alloc: std.mem.Allocator, text: []const u8) Error![:0]u16 {
    return unicode.utf8ToUtf16LeAllocZ(
        alloc,
        text,
    ) catch |err| switch (err) {
        error.InvalidUtf8 => error.InvalidUnicode,
        else => error.OutOfMemory,
    };
}

/// Converts UTF-16LE (without terminator) to UTF-8 (allocating).
/// Broken surrogate pairs and other input defects -> `error.InvalidUnicode`.
pub fn fromUtf16Alloc(alloc: std.mem.Allocator, text: []const u16) Error![]u8 {
    return unicode.utf16LeToUtf8Alloc(
        alloc,
        text,
    ) catch |err| {
        return if (err == error.OutOfMemory) error.OutOfMemory else error.InvalidUnicode;
    };
}

/// Converts null-terminated UTF-16LE to UTF-8 (allocating).
pub fn fromUtf16ZAlloc(
    alloc: std.mem.Allocator,
    text: [:0]const u16,
) Error![]u8 {
    return fromUtf16Alloc(alloc, text);
}

/// Converts UTF-8 to null-terminated UTF-16LE into a preallocated buffer.
/// Returns a slice with the terminator or `null` if the text does not fit
/// (the buffer must leave room for the terminator: needs len >= 2 for non-empty
/// text). Does not leave a dangling high surrogate half when truncated.
pub fn toUtf16Buf(text: []const u8, buf: []u16) ?[:0]u16 {
    if (buf.len == 0) return null;
    var it = (unicode.Utf8View.init(text) catch return null)
        .iterator();
    var i: usize = 0;
    while (it.nextCodepoint()) |cp| {
        if (cp < 0x10000) {
            if (i + 1 > buf.len - 1) break; // space for terminator
            buf[i] = @intCast(cp);
            i += 1;
        } else {
            if (i + 2 > buf.len - 1) break;
            const v: u32 = cp - 0x10000;
            buf[i] = @intCast(0xD800 + (v >> 10));
            buf[i + 1] = @intCast(0xDC00 + (v & 0x3FF));
            i += 2;
        }
    }
    buf[i] = 0;
    return buf[0..i :0];
}

/// Converts UTF-16LE (without terminator) to UTF-8 into a preallocated buffer.
/// Returns a slice or `null` on insufficient space / broken surrogate pair.
pub fn fromUtf16Buf(text: []const u16, buf: []u8) ?[]u8 {
    var i: usize = 0; // index into buf
    var j: usize = 0; // index into text
    while (j < text.len) {
        const u = text[j];
        var cp: u32 = undefined;
        if (u < 0xD800 or u > 0xDFFF) {
            cp = u;
            j += 1;
        } else if (u >= 0xD800 and u <= 0xDBFF) {
            // high half of pair
            if (j + 1 >= text.len) return null; // broken pair at end
            const lo = text[j + 1];
            if (lo < 0xDC00 or lo > 0xDFFF) return null;
            cp = 0x10000 + (@as(u32, u - 0xD800) << 10) + (lo - 0xDC00);
            j += 2;
        } else {
            return null; // lone low half
        }
        const need = unicode.utf8CodepointSequenceLength(@intCast(cp)) catch
            return null;
        if (i + need > buf.len) return null;
        _ = unicode.utf8Encode(@intCast(cp), buf[i..]) catch return null;
        i += need;
    }
    return buf[0..i];
}

/// Required number of u16 code units for UTF-8 text (without terminator).
pub fn utf16Len(text: []const u8) usize {
    var it = unicode.Utf8View.initUnchecked(text).iterator();
    var n: usize = 0;
    while (it.nextCodepoint()) |cp| {
        n += if (cp >= 0x10000) @as(usize, 2) else 1;
    }
    return n;
}

/// Required number of u8 bytes for UTF-16LE text (without terminator).
pub fn utf8Len(text: []const u16) usize {
    var n: usize = 0;
    var j: usize = 0;
    while (j < text.len) {
        const u = text[j];
        var width: usize = undefined;
        if (u < 0xD800 or u > 0xDFFF) {
            width = 1;
            j += 1;
        } else {
            width = 2;
            j += 2;
        }
        n += if (width == 1 and u < 0x80) 1 else switch (width) {
            1 => if (u < 0x800) @as(usize, 2) else 3,
            else => 4,
        };
    }
    return n;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

const testing = std.testing;

test "roundtrip: ascii, cyrillic, surrogate pairs" {
    const alloc = testing.allocator;
    const samples = [_][]const u8{
        "plain text",
        "mixed ASCII + Русский",
        "emoji: 😀😼",
        "",
        "special \"quotes\" \t and \n newlines",
    };
    for (samples) |s| {
        const w = try toUtf16Alloc(alloc, s);
        defer alloc.free(w);
        const back = try fromUtf16Alloc(alloc, w);
        defer alloc.free(back);
        try testing.expectEqualStrings(s, back);
    }
}

test "toUtf16Buf: exact fit and truncation" {
    var buf: [8]u16 = undefined;

    // fits completely (7 code units + terminator = 8)
    const w = toUtf16Buf("Привет!", &buf);
    try testing.expect(w != null);
    const back = try fromUtf16Alloc(testing.allocator, w.?);
    defer testing.allocator.free(back);
    try testing.expectEqualStrings("Привет!", back);
    try testing.expectEqual(@as(usize, 7), w.?.len);
    try testing.expectEqual(@as(u16, 0), buf[7]);

    // truncation: text is longer than buffer
    const long = "ТООООООООООООООООООООООООЙ";
    const w2 = toUtf16Buf(long, &buf);
    try testing.expect(w2 != null);
    try testing.expect(w2.?.len < long.len);

    // empty string
    var buf0: [2]u16 = undefined;
    const w3 = toUtf16Buf("", &buf0);
    try testing.expect(w3 != null and w3.?.len == 0);
}

test "toUtf16Buf: surrogate does not dangle after truncation" {
    var buf: [3]u16 = undefined; // 2 units for text + terminator
    const w = toUtf16Buf("a😀", &buf); // a = 1 unit, 😀 = 2 units -> does not fit
    try testing.expect(w != null);
    try testing.expectEqual(@as(usize, 1), w.?.len); // only 'a' remains
    // 0xD800... must not remain as the last unit
    if (w.?.len > 0) {
        try testing.expect(
            w.?[w.?.len - 1] < 0xD800 or w.?[w.?.len - 1] > 0xDFFF,
        );
    }
}

test "fromUtf16Buf: regular text and buffer overflow" {
    var out: [64]u8 = undefined;
    const w = [_]u16{ 0x0417, 0x0438, 0x0433 }; // "Зиг"
    const s = fromUtf16Buf(&w, &out);
    try testing.expect(s != null);
    try testing.expectEqualStrings("Зиг", s.?);

    // buffer too small
    var small: [1]u8 = undefined;
    try testing.expect(fromUtf16Buf(&w, &small) == null);

    // broken pair -> null
    const broken = [_]u16{0xD800};
    try testing.expect(fromUtf16Buf(&broken, &out) == null);
}

test "length calculation" {
    try testing.expectEqual(
        @as(usize, 7),
        utf16Len("Привет!"),
    );
    try testing.expectEqual(@as(usize, 2), utf16Len("😀")); // 2 code units
    try testing.expectEqual(
        @as(usize, 4),
        utf8Len(&[_]u16{ 0xD83D, 0xDE00 }),
    ); // 4 bytes for 😀
    try testing.expectEqual(
        @as(usize, 4),
        utf8Len(&[_]u16{ 0x0417, 0x0438 }),
    ); // 2 bytes per Cyrillic char
}
