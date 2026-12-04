//! Window UI geometry: `Point`, `Size`, `Rect`, `Insets`.
//! This module does not depend on Win32 and is suitable for any UI backend.
//!
//! All coordinates are in pixels, signed `i32` (window client area coordinate
//! system: x goes right, y goes down).

const std = @import("std");

pub const Point = struct {
    x: i32 = 0,
    y: i32 = 0,

    pub fn add(self: Point, other: Point) Point {
        return .{ .x = self.x + other.x, .y = self.y + other.y };
    }

    pub fn sub(self: Point, other: Point) Point {
        return .{ .x = self.x - other.x, .y = self.y - other.y };
    }

    pub fn eq(self: Point, other: Point) bool {
        return self.x == other.x and self.y == other.y;
    }
};

pub const Size = struct {
    w: i32 = 0,
    h: i32 = 0,

    pub fn add(self: Size, other: Size) Size {
        return .{ .w = self.w + other.w, .h = self.h + other.h };
    }

    pub fn sub(self: Size, other: Size) Size {
        return .{ .w = self.w - other.w, .h = self.h - other.h };
    }

    pub fn isEmpty(self: Size) bool {
        return self.w <= 0 or self.h <= 0;
    }

    pub fn eq(self: Size, other: Size) bool {
        return self.w == other.w and self.h == other.h;
    }

    /// Clamps size from above (`avail` is the available area).
    pub fn clampTo(self: Size, avail: Size) Size {
        return .{
            .w = @min(self.w, avail.w),
            .h = @min(self.h, avail.h),
        };
    }
};

/// Rectangle as "position + size" (`x`, `y` is the top-left corner).
pub const Rect = struct {
    x: i32 = 0,
    y: i32 = 0,
    w: i32 = 0,
    h: i32 = 0,

    pub fn right(self: Rect) i32 {
        return self.x + self.w;
    }

    pub fn bottom(self: Rect) i32 {
        return self.y + self.h;
    }

    pub fn size(self: Rect) Size {
        return .{ .w = self.w, .h = self.h };
    }

    pub fn pos(self: Rect) Point {
        return .{ .x = self.x, .y = self.y };
    }

    pub fn contains(self: Rect, p: Point) bool {
        return p.x >= self.x and p.x < self.right() and
            p.y >= self.y and p.y < self.bottom();
    }

    pub fn offset(self: Rect, dx: i32, dy: i32) Rect {
        return .{
            .x = self.x + dx,
            .y = self.y + dy,
            .w = self.w,
            .h = self.h,
        };
    }

    /// Shrinks the rectangle on all sides by the insets.
    pub fn inset(self: Rect, i: Insets) Rect {
        return .{
            .x = self.x + i.left,
            .y = self.y + i.top,
            .w = self.w - i.left - i.right,
            .h = self.h - i.top - i.bottom,
        };
    }

    /// Intersection of two rectangles (may be "empty").
    pub fn intersect(self: Rect, other: Rect) Rect {
        const x = @max(self.x, other.x);
        const y = @max(self.y, other.y);
        const r = @min(self.right(), other.right());
        const b = @min(self.bottom(), other.bottom());
        return .{ .x = x, .y = y, .w = r - x, .h = b - y };
    }

    pub fn isEmpty(self: Rect) bool {
        return self.w <= 0 or self.h <= 0;
    }

    pub fn eq(self: Rect, other: Rect) bool {
        return self.x == other.x and
            self.y == other.y and
            self.w == other.w and
            self.h == other.h;
    }

    /// Converts from a Win32 RECT (`left`/`top`/`right`/`bottom`).
    pub fn fromWin32(r: anytype) Rect {
        return .{
            .x = r.left,
            .y = r.top,
            .w = r.right - r.left,
            .h = r.bottom - r.top,
        };
    }
};

/// Insets (padding/margin).
pub const Insets = struct {
    left: i32 = 0,
    top: i32 = 0,
    right: i32 = 0,
    bottom: i32 = 0,

    pub fn all(v: i32) Insets {
        return .{
            .left = v,
            .top = v,
            .right = v,
            .bottom = v,
        };
    }

    pub fn hv(horizontal: i32, vertical: i32) Insets {
        return .{
            .left = horizontal,
            .top = vertical,
            .right = horizontal,
            .bottom = vertical,
        };
    }

    pub fn horizontalSum(self: Insets) i32 {
        return self.left + self.right;
    }

    pub fn verticalSum(self: Insets) i32 {
        return self.top + self.bottom;
    }
};

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

test "Rect: basic operations" {
    const r = Rect{
        .x = 10,
        .y = 20,
        .w = 100,
        .h = 50,
    };
    try std.testing.expectEqual(@as(i32, 110), r.right());
    try std.testing.expectEqual(@as(i32, 70), r.bottom());
    try std.testing.expect(r.contains(.{ .x = 50, .y = 40 }));
    try std.testing.expect(!r.contains(.{ .x = 110, .y = 40 }));
    try std.testing.expect(!r.contains(.{ .x = -1, .y = 0 }));
}

test "Rect: inset and intersect" {
    const r = Rect{
        .x = 0,
        .y = 0,
        .w = 100,
        .h = 100,
    };
    const ins = r.inset(.all(10));
    try std.testing.expect(
        ins.eq(.{ .x = 10, .y = 10, .w = 80, .h = 80 }),
    );

    const a = Rect{
        .x = 0,
        .y = 0,
        .w = 50,
        .h = 50,
    };
    const b = Rect{
        .x = 25,
        .y = 25,
        .w = 50,
        .h = 50,
    };
    const c = a.intersect(b);
    try std.testing.expect(
        c.eq(.{ .x = 25, .y = 25, .w = 25, .h = 25 }),
    );

    const d = Rect{
        .x = 60,
        .y = 60,
        .w = 10,
        .h = 10,
    };
    try std.testing.expect(a.intersect(d).isEmpty());
}

test "Size: clamp and addition" {
    const s = Size{ .w = 300, .h = 50 };
    const avail = Size{ .w = 200, .h = 400 };
    try std.testing.expect(
        s.clampTo(avail).eq(.{ .w = 200, .h = 50 }),
    );
    try std.testing.expect(
        s.add(.{ .w = 10, .h = 5 })
            .eq(.{ .w = 310, .h = 55 }),
    );
}
