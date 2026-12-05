//! ComboBox (Win32 "COMBOBOX"): dropdown list (CBS_DROPDOWNLIST)
//! or list with an editable text field (CBS_DROPDOWN).

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");
const strings = @import("../strings.zig");

pub const ComboBox = struct {
    base: widget.Widget,

    onSelection: events.Handler(events.SelectionEvent) = .none,
    /// Text input in the field (editable variant only).
    onInput: events.Handler(events.TextEvent) = .none,

    pub const Options = struct {
        items: []const []const u8 = &.{},
        /// true - with an editable text field (CBS_DROPDOWN);
        /// false - selection only (CBS_DROPDOWNLIST).
        editable: bool = false,
        sorted: bool = false,
        selected: ?usize = null,
        enabled: bool = true,
        visible: bool = true,
    };

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*ComboBox {
        var style: win32.DWORD = if (opts.editable)
            win32.user32.CBS.DROPDOWN | win32.user32.CBS.AUTOHSCROLL
        else
            win32.user32.CBS.DROPDOWNLIST;
        style |= win32.user32.WS.VSCROLL;
        if (opts.sorted) style |= win32.user32.CBS.SORT;

        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.combobox,
                .style = style,
            },
            win32.user32.WS.TABSTOP,
        );

        const self = window.alloc.create(
            ComboBox,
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

    /// Adds an item; returns its index.
    pub fn add(self: *ComboBox, label: []const u8) i32 {
        var buf: [512]u16 = undefined;
        if (strings.toUtf16Buf(label, &buf)) |w| {
            const res = self.base.send(
                win32.user32.CB.ADDSTRING,
                0,
                @bitCast(@intFromPtr(w.ptr)),
            );
            return @intCast(res);
        }
        return -1;
    }

    pub fn removeAt(self: *ComboBox, index: i32) void {
        _ = self.base.send(
            win32.user32.CB.DELETESTRING,
            @as(usize, @bitCast(@as(isize, index))),
            0,
        );
    }

    pub fn clear(self: *ComboBox) void {
        _ = self.base.send(win32.user32.CB.RESETCONTENT, 0, 0);
    }

    pub fn count(self: *const ComboBox) u32 {
        const res = self.base.send(
            win32.user32.CB.GETCOUNT,
            0,
            0,
        );
        return if (res >= 0) @intCast(res) else 0;
    }

    /// Index of the selected item, or -1.
    pub fn selected(self: *const ComboBox) i32 {
        const res = self.base.send(
            win32.user32.CB.GETCURSEL,
            0,
            0,
        );
        return @intCast(res);
    }

    /// Selects an item by index.
    pub fn select(self: *ComboBox, index: i32) void {
        _ = self.base.send(
            win32.user32.CB.SETCURSEL,
            @as(usize, @bitCast(@as(isize, index))),
            0,
        );
    }

    /// Text of a list item (allocated).
    pub fn itemText(
        self: *const ComboBox,
        alloc: std.mem.Allocator,
        index: i32,
    ) errors.Error![]u8 {
        var wide: [512]u16 = undefined;
        const res = self.base.send(
            win32.user32.CB.GETLBTEXT,
            @as(usize, @bitCast(@as(isize, index))),
            @bitCast(@intFromPtr(&wide)),
        );
        if (res < 0) return alloc.alloc(u8, 0) catch error.OutOfMemory;
        const n: usize = @intCast(res);
        return strings.fromUtf16Alloc(alloc, wide[0..n]);
    }

    /// Text of the edit field (allocated; meaningful when editable).
    pub fn text(
        self: *const ComboBox,
        alloc: std.mem.Allocator,
    ) errors.Error![]u8 {
        return self.base.textAlloc(alloc);
    }

    /// Opens or closes the dropdown list.
    pub fn showDropdown(self: *ComboBox, open: bool) void {
        _ = self.base.send(
            win32.user32.CB.SHOWDROPDOWN,
            @intFromBool(open),
            0,
        );
    }

    fn dispatch(w: *widget.Widget, notification: win32.UINT) void {
        const self: *ComboBox = @fieldParentPtr(
            "base",
            w,
        );
        switch (notification) {
            win32.user32.CBN.SELCHANGE => {
                var ev = events.SelectionEvent{
                    .source = w,
                    .index = self.selected(),
                };
                if (ev.index >= 0) {
                    var wide: [256]u16 = undefined;
                    const res = w.send(
                        win32.user32.CB.GETLBTEXT,
                        @as(usize, @bitCast(@as(isize, ev.index))),
                        @bitCast(@intFromPtr(&wide)),
                    );
                    if (res > 0) {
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
                }
                self.onSelection.call(&ev);
            },
            win32.user32.CBN.EDITUPDATE, win32.user32.CBN.EDITCHANGE => {
                var ev2 = events.TextEvent{ .source = w };
                self.onInput.call(&ev2);
            },
            else => {},
        }
    }

    fn deinitFn(w: *widget.Widget) void {
        const self: *ComboBox = @fieldParentPtr(
            "base",
            w,
        );
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        // closed height = font line + padding; width = longest
        // item (within reasonable bounds)
        var width: i32 = 60;
        const n = w.send(win32.user32.CB.GETCOUNT, 0, 0);
        const cnt: usize = if (n > 0) @intCast(@min(n, 64)) else 0;
        var i: usize = 0;
        while (i < cnt) : (i += 1) {
            var wide: [128]u16 = undefined;
            const res = w.send(
                win32.user32.CB.GETLBTEXT,
                i,
                @bitCast(@intFromPtr(&wide)),
            );
            if (res <= 0) continue;
            // clamp to len-1: the slice takes the terminator from buf[len]
            const len: usize = @intCast(
                @min(res, @as(win32.LRESULT, @intCast(wide.len - 1))),
            );
            const s = w.measureWideText(wide[0..len :0]);
            if (s.w > width) width = s.w;
        }
        const line = w.measureCurrentText(0, 0);
        return .{ .w = width + 28, .h = line.h + 8 };
    }

    const vtable = widget.Widget.VTable{
        .kind = .combobox,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
    };
};
