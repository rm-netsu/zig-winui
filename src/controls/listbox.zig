//! Item selection list (Win32 "LISTBOX").

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");
const strings = @import("../strings.zig");

pub const ListBox = struct {
    base: widget.Widget,

    onSelection: events.Handler(events.SelectionEvent) = .none,
    onActivate: events.Handler(events.ItemActivateEvent) = .none,

    pub const Options = struct {
        items: []const []const u8 = &.{},
        sorted: bool = false,
        /// Select item on creation (index).
        selected: ?usize = null,
        enabled: bool = true,
        visible: bool = true,
    };

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*ListBox {
        var style: win32.DWORD = win32.user32.LBS.NOTIFY |
            win32.user32.LBS.NOINTEGRALHEIGHT |
            win32.user32.WS.VSCROLL | win32.user32.WS.BORDER;
        if (opts.sorted) style |= win32.user32.LBS.SORT;

        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.listbox,
                .style = style,
            },
            0,
        );

        const self = window.alloc.create(
            ListBox,
        ) catch return error.OutOfMemory;
        errdefer window.alloc.destroy(self);
        self.* = .{
            .base = .{
                .vtable = &vtable,
                .handle = created.handle,
                .window = window,
                .id = created.id,
            },
        };
        try window.registerWidget(&self.base);

        for (opts.items) |item| _ = self.add(item);
        if (opts.selected) |i| self.select(@intCast(i));
        if (!opts.enabled) self.base.setEnabled(false);
        if (!opts.visible) self.base.setVisible(false);
        return self;
    }

    /// Appends an item; returns its index or -1.
    pub fn add(self: *ListBox, text: []const u8) i32 {
        var buf: [512]u16 = undefined;
        if (strings.toUtf16Buf(text, &buf)) |w| {
            const res = self.base.send(
                win32.user32.LB.ADDSTRING,
                0,
                @bitCast(@intFromPtr(w.ptr)),
            );
            return @intCast(res);
        }
        return -1;
    }

    /// Inserts an item at index.
    pub fn insert(self: *ListBox, index: i32, text: []const u8) void {
        var buf: [512]u16 = undefined;
        if (strings.toUtf16Buf(text, &buf)) |w| {
            _ = self.base.send(
                win32.user32.LB.INSERTSTRING,
                @as(usize, @bitCast(@as(isize, index))),
                @bitCast(@intFromPtr(w.ptr)),
            );
        }
    }

    /// Removes the item at index.
    pub fn removeAt(self: *ListBox, index: i32) void {
        _ = self.base.send(
            win32.user32.LB.DELETESTRING,
            @as(usize, @bitCast(@as(isize, index))),
            0,
        );
    }

    /// Removes all items.
    pub fn clear(self: *ListBox) void {
        _ = self.base.send(win32.user32.LB.RESETCONTENT, 0, 0);
    }

    /// Number of items.
    pub fn count(self: *const ListBox) u32 {
        const res = self.base.send(
            win32.user32.LB.GETCOUNT,
            0,
            0,
        );
        return if (res > 0) @intCast(res) else 0;
    }

    /// Index of the selected item, or -1.
    pub fn selected(self: *const ListBox) i32 {
        const res = self.base.send(
            win32.user32.LB.GETCURSEL,
            0,
            0,
        );
        return @intCast(res);
    }

    /// Selects the item at index.
    pub fn select(self: *ListBox, index: i32) void {
        _ = self.base.send(
            win32.user32.LB.SETCURSEL,
            @as(usize, @bitCast(@as(isize, index))),
            0,
        );
    }

    /// Item text (allocated).
    pub fn itemText(
        self: *const ListBox,
        alloc: std.mem.Allocator,
        index: i32,
    ) errors.Error![]u8 {
        var wide: [512]u16 = undefined;
        const res = self.base.send(
            win32.user32.LB.GETTEXT,
            @as(usize, @bitCast(@as(isize, index))),
            @bitCast(@intFromPtr(&wide)),
        );
        if (res < 0) return alloc.alloc(u8, 0) catch error.OutOfMemory;
        const n: usize = @intCast(res);
        return strings.fromUtf16Alloc(alloc, wide[0..n]);
    }

    fn dispatch(w: *widget.Widget, notification: win32.UINT) void {
        const self: *ListBox = @fieldParentPtr("base", w);
        switch (notification) {
            win32.user32.LBN.SELCHANGE => {
                var ev = events.SelectionEvent{
                    .source = w,
                    .index = self.selected(),
                };
                fillEventText(w, ev.index, &ev);
                self.onSelection.call(&ev);
            },
            win32.user32.LBN.DBLCLK => {
                var ev2 = events.ItemActivateEvent{
                    .source = w,
                    .index = self.selected(),
                };
                self.onActivate.call(&ev2);
            },
            else => {},
        }
    }

    /// Populates event text with the text of item `index`.
    fn fillEventText(
        w: *widget.Widget,
        index: i32,
        ev: *events.SelectionEvent,
    ) void {
        if (index < 0) return;
        var wide: [256]u16 = undefined;
        const res = w.send(
            win32.user32.LB.GETTEXT,
            @as(usize, @bitCast(@as(isize, index))),
            @bitCast(@intFromPtr(&wide)),
        );
        if (res <= 0) return;
        const n: usize = @intCast(
            @min(res, @as(win32.LRESULT, @intCast(wide.len))),
        );
        if (strings.fromUtf16Buf(
            wide[0..n],
            &ev.text_buf,
        )) |utf8| {
            ev.text_len = utf8.len;
        }
    }

    fn deinitFn(w: *widget.Widget) void {
        const self: *ListBox = @fieldParentPtr("base", w);
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        // "natural" height ~ 6 font lines (a list box has no window
        // text of its own - measure a sample line of the font)
        return .{ .w = 140, .h = w.measureLineHeight() * 6 + 8 };
    }

    const vtable = widget.Widget.VTable{
        .kind = .listbox,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
    };
};
