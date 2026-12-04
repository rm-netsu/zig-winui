//! Layout system: horizontal and vertical boxes (HBox/VBox equivalent).
//!
//! Layout arithmetic (`compute`) is completely decoupled from measurement:
//! widget sizes are supplied by the `Measurer` callback, so the core is a pure
//! function covered by unit tests. Nested boxes are laid out recursively;
//! assigned coordinates are absolute (in window client space).
//!
//! Algorithm: items receive their "natural" size; items with `expand = true`
//! share free space along the main axis; cross-axis behavior is controlled by
//! `align`. An explicit `size` fixes both axes
//! (no stretching for such an item).
//! When space is insufficient, items keep their natural size
//! (overflow is clipped by the window).
//!
//! Ownership: `Box.deinit` recursively frees nested boxes and item lists;
//! widget memory is freed by the window (children).

const std = @import("std");
const geometry = @import("geometry.zig");
const widget_mod = @import("widget.zig");
const errors = @import("errors.zig");

pub const Direction = enum { horizontal, vertical };

/// Cross-axis behavior.
pub const Align = enum {
    /// Stretch across the full cross axis.
    fill,
    /// Align to the start (left/top).
    start,
    /// Center along the cross axis.
    center,
    /// Align to the end (right/bottom).
    end,
};

pub const ItemOpts = struct {
    /// Participate in main-axis expansion (no effect when size/height is explicit).
    expand: bool = false,
    /// Cross-axis behavior (defaults to fill; no effect when cross-axis
    /// dimension is explicitly set).
    alignment: Align = .fill,
    /// Explicit exact size on both axes.
    size: ?geometry.Size = null,
    /// Explicit width (fixes cross axis in vertical boxes).
    width: ?i32 = null,
    /// Explicit height (fixes main axis in vertical boxes).
    height: ?i32 = null,
};

pub const Item = struct {
    content: Content,
    opts: ItemOpts = .{},

    pub const Content = union(enum) {
        widget: *widget_mod.Widget,
        box: *Box,
    };
};

pub const Box = struct {
    alloc: std.mem.Allocator,
    dir: Direction = .vertical,
    spacing: i32 = 8,
    padding: geometry.Insets = .{},
    items: std.ArrayList(Item) = .empty,

    pub fn create(
        alloc: std.mem.Allocator,
        dir: Direction,
        spacing: i32,
        padding: geometry.Insets,
    ) errors.Error!*Box {
        const box = alloc.create(Box) catch return error.OutOfMemory;
        box.* = .{
            .alloc = alloc,
            .dir = dir,
            .spacing = spacing,
            .padding = padding,
        };
        return box;
    }

    /// Adds a widget (a control with a `base` field, `*Widget`) or a nested
    /// `*Box`. The signature is checked at compile time.
    pub fn add(self: *Box, thing: anytype, opts: ItemOpts) errors.Error!void {
        const T = @TypeOf(thing);
        const child = switch (@typeInfo(T)) {
            .pointer => |p| p.child,
            else => @compileError(
                "winui: Box.add accepts pointers (*Widget, *Button, *Box...)",
            ),
        };
        if (child == Box) {
            self.items.append(
                self.alloc,
                .{
                    .content = .{ .box = thing },
                    .opts = opts,
                },
            ) catch
                return error.OutOfMemory;
            return;
        }
        if (child == widget_mod.Widget) {
            self.items.append(
                self.alloc,
                .{
                    .content = .{ .widget = thing },
                    .opts = opts,
                },
            ) catch
                return error.OutOfMemory;
            return;
        }
        if (@hasField(child, "base")) {
            self.items.append(
                self.alloc,
                .{
                    .content = .{ .widget = &thing.base },
                    .opts = opts,
                },
            ) catch
                return error.OutOfMemory;
            return;
        }
        @compileError(
            "winui: Box.add accepts *Widget, a control with a base: Widget field, or *Box",
        );
    }

    /// Recursively frees the box tree (widgets are freed by the window).
    pub fn deinit(self: *Box) void {
        for (self.items.items) |item| {
            if (item.content == .box) item.content.box.deinit();
        }
        self.items.deinit(self.alloc);
        self.alloc.destroy(self);
    }

    /// Minimum content size (for measurement by a parent box).
    fn contentSize(self: *const Box, m: ?*const Measurer) geometry.Size {
        var main: i32 = 0;
        var cross: i32 = 0;
        var n: usize = 0;
        for (self.items.items) |item| {
            const s = itemSize(item, m);
            main += mainOf(self.dir, s);
            if (crossOf(self.dir, s) > cross)
                cross = crossOf(self.dir, s);
            n += 1;
        }
        if (n > 1) main += self.spacing * @as(i32, @intCast(n - 1));
        const pad_h = self.padding.horizontalSum();
        const pad_v = self.padding.verticalSum();
        if (self.dir == .vertical) {
            return .{ .w = cross + pad_h, .h = main + pad_v };
        } else {
            return .{ .w = main + pad_h, .h = cross + pad_v };
        }
    }
};

fn itemSize(item: Item, m: ?*const Measurer) geometry.Size {
    const s: geometry.Size = if (item.opts.size) |sz|
        sz
    else switch (item.content) {
        .widget => |w| {
            if (m) |mm| return override(
                item,
                mm.sizeOf(mm.ctx, w),
            );
            return .{};
        },
        .box => |b| return override(item, b.contentSize(m)),
    };
    return override(item, s);
}

fn override(item: Item, s: geometry.Size) geometry.Size {
    var out = s;
    if (item.opts.width) |w| out.w = w;
    if (item.opts.height) |h| out.h = h;
    return out;
}

inline fn mainOf(dir: Direction, s: geometry.Size) i32 {
    return if (dir == .vertical) s.h else s.w;
}

inline fn crossOf(dir: Direction, s: geometry.Size) i32 {
    return if (dir == .vertical) s.w else s.h;
}

inline fn mainFixed(box: *const Box, item: Item) bool {
    if (item.opts.size != null) return true;
    return switch (box.dir) {
        .vertical => item.opts.height != null,
        .horizontal => item.opts.width != null,
    };
}

inline fn crossFixed(box: *const Box, item: Item) bool {
    if (item.opts.size != null) return true;
    return switch (box.dir) {
        .vertical => item.opts.width != null,
        .horizontal => item.opts.height != null,
    };
}

/// Measures "natural" widget sizes (bridge to vtable.measure).
pub const Measurer = struct {
    ctx: *anyopaque,
    sizeOf: *const fn (ctx: *anyopaque, w: *widget_mod.Widget) geometry.Size,
};

/// Rectangle assignment for a widget.
pub const Assignment = struct {
    widget: *widget_mod.Widget,
    rect: geometry.Rect,
};

/// Lays out `box` within `avail` (coordinates starting from zero);
/// assignments are appended to `out` (using `box.alloc`).
pub fn compute(
    box: *Box,
    avail: geometry.Size,
    m: ?*const Measurer,
    out: *std.ArrayList(Assignment),
) errors.Error!void {
    return computeAt(
        box,
        avail,
        .{ .x = 0, .y = 0 },
        m,
        out,
    );
}

fn computeAt(
    box: *Box,
    avail: geometry.Size,
    origin: geometry.Point,
    m: ?*const Measurer,
    out: *std.ArrayList(Assignment),
) errors.Error!void {
    if (box.items.items.len == 0) return;

    const pad = box.padding;
    const inner_w = avail.w - pad.horizontalSum();
    const inner_h = avail.h - pad.verticalSum();
    const inner_main = if (box.dir == .vertical) inner_h else inner_w;
    const inner_cross = if (box.dir == .vertical) inner_w else inner_h;

    // 1. measure everything
    const n = box.items.items.len;
    const sizes = box.alloc.alloc(geometry.Size, n) catch
        return error.OutOfMemory;
    defer box.alloc.free(sizes);
    for (box.items.items, 0..) |item, i| {
        sizes[i] = itemSize(item, m);
    }

    // 2. distribute free space among expand items
    var used: i32 = 0;
    var k: usize = 0;
    for (sizes, 0..) |s, i| {
        used += mainOf(box.dir, s);
        if (box.items.items[i].opts.expand and !mainFixed(
            box,
            box.items.items[i],
        )) k += 1;
    }
    if (n > 1) used += box.spacing * @as(i32, @intCast(n - 1));

    const extra = inner_main - used;
    if (extra > 0 and k > 0) {
        const per = @divTrunc(extra, @as(i32, @intCast(k)));
        var rem: i32 = extra - per * @as(i32, @intCast(k));
        for (sizes, 0..) |*s, i| {
            const item = box.items.items[i];
            if (item.opts.expand and !mainFixed(box, item)) {
                const add: i32 = per + @intFromBool(rem > 0);
                rem -= @intFromBool(rem > 0);
                if (box.dir == .vertical) s.h += add else s.w += add;
            }
        }
    }

    // 3. assign positions
    var pos_main = if (box.dir == .vertical) pad.top else pad.left;
    for (box.items.items, 0..) |item, i| {
        const s = sizes[i];
        const main_len = @max(mainOf(box.dir, s), 0);
        const cross_len = @max(crossOf(box.dir, s), 0);
        const cross_avail = @max(inner_cross, 0);
        const cross_fill = !crossFixed(box, item) and
            item.opts.alignment == .fill;

        // cross-axis size and offset
        const cross_size: i32 = if (cross_fill) cross_avail else cross_len;
        const cross_off: i32 = if (cross_fill)
            0
        else switch (item.opts.alignment) {
            .start, .fill => 0,
            .center => @divTrunc(cross_avail - cross_len, 2),
            .end => cross_avail - cross_len,
        };

        const local: geometry.Rect = if (box.dir == .vertical)
            .{
                .x = pad.left + cross_off,
                .y = pos_main,
                .w = cross_size,
                .h = main_len,
            }
        else
            .{
                .x = pos_main,
                .y = pad.top + cross_off,
                .w = main_len,
                .h = cross_size,
            };

        switch (item.content) {
            .widget => |w| {
                out.append(box.alloc, .{
                    .widget = w,
                    .rect = local.offset(origin.x, origin.y),
                }) catch return error.OutOfMemory;
            },
            .box => |b| {
                try computeAt(
                    b,
                    local.size(),
                    .{
                        .x = origin.x + local.x,
                        .y = origin.y + local.y,
                    },
                    m,
                    out,
                );
            },
        }
        pos_main += main_len + box.spacing;
    }
}

// ---------------------------------------------------------------------------
// Tests (pure arithmetic)
// ---------------------------------------------------------------------------

const testing = std.testing;

const TestVTable = widget_mod.Widget.VTable{
    .kind = .button,
    .dispatch = undefined,
    .deinit = undefined,
    .measure = undefined,
};

fn makeWidget(alloc: std.mem.Allocator, id: u32) !*widget_mod.Widget {
    const w = try alloc.create(widget_mod.Widget);
    w.* = .{
        .vtable = &TestVTable,
        .handle = undefined,
        .window = undefined,
        .id = id,
    };
    return w;
}

const FakeMeasurer = struct {
    sizes: []const geometry.Size,
    fn sizeOf(ctx: *anyopaque, w: *widget_mod.Widget) geometry.Size {
        const self: *FakeMeasurer = @ptrCast(@alignCast(ctx));
        return self.sizes[w.id];
    }
};

test "vbox: basic vertical layout" {
    const alloc = testing.allocator;
    var box = try Box.create(
        alloc,
        .vertical,
        10,
        geometry.Insets.all(6),
    );
    defer box.deinit();

    const w1 = try makeWidget(alloc, 0);
    const w2 = try makeWidget(alloc, 1);
    defer alloc.destroy(w1);
    defer alloc.destroy(w2);
    try box.add(w1, .{});
    try box.add(w2, .{});

    var fm = FakeMeasurer{ .sizes = &.{
        .{ .w = 100, .h = 30 },
        .{ .w = 80, .h = 20 },
    } };
    const m = Measurer{
        .ctx = &fm,
        .sizeOf = FakeMeasurer.sizeOf,
    };

    var out: std.ArrayList(Assignment) = .empty;
    defer out.deinit(alloc);
    try compute(
        box,
        .{ .w = 200, .h = 150 },
        &m,
        &out,
    );

    try testing.expectEqual(@as(usize, 2), out.items.len);
    // w1: (6,6), stretched across cross axis: w = 200 - 12 = 188, h = 30
    try testing.expect(
        out.items[0].rect.eq(
            .{ .x = 6, .y = 6, .w = 188, .h = 30 },
        ),
    );
    // w2: y = 6 + 30 + spacing 10 = 46
    try testing.expect(
        out.items[1].rect.eq(
            .{ .x = 6, .y = 46, .w = 188, .h = 20 },
        ),
    );
}

test "vbox: expand distributes free space with remainder" {
    const alloc = testing.allocator;
    var box = try Box.create(
        alloc,
        .vertical,
        8,
        .{},
    );
    defer box.deinit();

    const a = try makeWidget(alloc, 0);
    const b = try makeWidget(alloc, 1);
    const c = try makeWidget(alloc, 2);
    defer alloc.destroy(a);
    defer alloc.destroy(b);
    defer alloc.destroy(c);
    try box.add(a, .{});
    try box.add(b, .{ .expand = true });
    try box.add(c, .{ .expand = true });

    var fm = FakeMeasurer{ .sizes = &.{
        .{ .w = 50, .h = 30 },
        .{ .w = 50, .h = 100 },
        .{ .w = 50, .h = 100 },
    } };
    const m = Measurer{
        .ctx = &fm,
        .sizeOf = FakeMeasurer.sizeOf,
    };

    var out: std.ArrayList(Assignment) = .empty;
    defer out.deinit(alloc);
    try compute(
        box,
        .{ .w = 200, .h = 542 },
        &m,
        &out,
    );

    // free space: 542 - (30 + 100 + 100 + 2*8) = 296 -> 148 each
    try testing.expectEqual(@as(i32, 30), out.items[0].rect.h);
    try testing.expectEqual(
        @as(i32, 248),
        out.items[1].rect.h,
    );
    try testing.expectEqual(
        @as(i32, 248),
        out.items[2].rect.h,
    );
    // vertical order accounting for spacing
    try testing.expectEqual(@as(i32, 0), out.items[0].rect.y);
    try testing.expectEqual(
        @as(i32, 30 + 8),
        out.items[1].rect.y,
    );
    try testing.expectEqual(
        @as(i32, 30 + 8 + 248 + 8),
        out.items[2].rect.y,
    );
}

test "hbox: nested box, explicit size, and centering" {
    const alloc = testing.allocator;
    var root = try Box.create(
        alloc,
        .horizontal,
        6,
        .{},
    );
    defer root.deinit();

    const inner = try Box.create(
        alloc,
        .vertical,
        4,
        .{},
    );
    // inner is freed recursively by root.deinit()

    const a = try makeWidget(alloc, 0);
    const b = try makeWidget(alloc, 1);
    defer alloc.destroy(a);
    defer alloc.destroy(b);

    try root.add(
        a,
        .{ .size = .{ .w = 40, .h = 40 } },
    );
    try inner.add(b, .{ .alignment = .center });
    try root.add(
        inner,
        .{ .size = .{ .w = 100, .h = 100 } },
    );

    var fm = FakeMeasurer{
        .sizes = &.{
            .{ .w = 10, .h = 10 },
            .{ .w = 10, .h = 20 },
        },
    };
    const m = Measurer{
        .ctx = &fm,
        .sizeOf = FakeMeasurer.sizeOf,
    };

    var out: std.ArrayList(Assignment) = .empty;
    defer out.deinit(alloc);
    try compute(
        root,
        .{ .w = 300, .h = 100 },
        &m,
        &out,
    );

    try testing.expectEqual(@as(usize, 2), out.items.len);
    // a - fixed 40x40 at the start
    try testing.expect(
        out.items[0].rect.eq(
            .{ .x = 0, .y = 0, .w = 40, .h = 40 },
        ),
    );
    // b - inside inner (starting at x=0+40+6=46), centered by width:
    // off = (100-10)/2 = 45 -> x = 46+45 = 91; y = 0 (first vertically)
    const rb = out.items[1].rect;
    try testing.expectEqual(@as(i32, 91), rb.x);
    try testing.expectEqual(@as(i32, 0), rb.y);
    try testing.expectEqual(@as(i32, 10), rb.w);
    try testing.expectEqual(@as(i32, 20), rb.h);
}

test "hbox: overflow on tight space does not break order" {
    const alloc = testing.allocator;
    var box = try Box.create(
        alloc,
        .horizontal,
        4,
        .{},
    );
    defer box.deinit();

    const a = try makeWidget(alloc, 0);
    const b = try makeWidget(alloc, 1);
    defer alloc.destroy(a);
    defer alloc.destroy(b);
    try box.add(
        a,
        .{ .size = .{ .w = 120, .h = 20 } },
    );
    try box.add(
        b,
        .{ .size = .{ .w = 120, .h = 20 } },
    );

    var out: std.ArrayList(Assignment) = .empty;
    defer out.deinit(alloc);
    try compute(
        box,
        .{ .w = 100, .h = 40 },
        null,
        &out,
    );

    // items keep their sizes; the second overflows past the bounds
    try testing.expect(
        out.items[0].rect.eq(
            .{ .x = 0, .y = 0, .w = 120, .h = 20 },
        ),
    );
    try testing.expectEqual(
        @as(i32, 124),
        out.items[1].rect.x,
    );
}
