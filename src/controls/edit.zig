//! Single-line/multi-line text editor (Win32 "EDIT").

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");
const strings = @import("../strings.zig");

pub const Edit = struct {
    base: widget.Widget,

    onChange: events.Handler(events.TextEvent) = .none,

    pub const Options = struct {
        text: []const u8 = "",
        /// Cue banner placeholder (EM_SETCUEBANNER), single-line only.
        placeholder: []const u8 = "",
        multiline: bool = false,
        /// Vertical scrollbar (for multiline).
        scroll: bool = true,
        password: bool = false,
        number: bool = false,
        read_only: bool = false,
        enabled: bool = true,
        visible: bool = true,
    };

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*Edit {
        var style: win32.DWORD = win32.user32.ES.LEFT;
        if (opts.multiline) {
            style |= win32.user32.ES.MULTILINE | win32.user32.ES.WANTRETURN |
                win32.user32.ES.AUTOVSCROLL;
            if (opts.scroll) style |= win32.user32.WS.VSCROLL;
        } else {
            style |= win32.user32.ES.AUTOHSCROLL;
        }
        if (opts.password) style |= win32.user32.ES.PASSWORD;
        if (opts.number) style |= win32.user32.ES.NUMBER;
        if (opts.read_only) style |= win32.user32.ES.READONLY;

        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.edit,
                .style = style,
                .ex_style = win32.user32.WS_EX.CLIENTEDGE,
            },
            win32.user32.WS.TABSTOP,
        );

        const self = window.alloc.create(
            Edit,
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

        if (opts.text.len > 0) self.base.setText(opts.text);
        if (opts.placeholder.len > 0) self.setPlaceholder(opts.placeholder);
        if (!opts.enabled) self.base.setEnabled(false);
        if (!opts.visible) self.base.setVisible(false);
        return self;
    }

    /// Text (allocated).
    pub fn text(self: *const Edit, alloc: std.mem.Allocator) errors.Error![]u8 {
        return self.base.textAlloc(alloc);
    }

    pub fn setText(self: *Edit, value: []const u8) void {
        self.base.setText(value);
    }

    /// Read-only mode on the fly (EM_SETREADONLY).
    pub fn setReadOnly(self: *const Edit, read_only: bool) void {
        _ = self.base.send(
            win32.user32.EM.SETREADONLY,
            @intFromBool(read_only),
            0,
        );
    }

    /// Cue banner placeholder (EM_SETCUEBANNER).
    pub fn setPlaceholder(self: *const Edit, hint: []const u8) void {
        var buf: [256]u16 = undefined;
        if (strings.toUtf16Buf(hint, &buf)) |w| {
            _ = self.base.send(
                win32.user32.EM.SETCUEBANNER,
                1, // show even when focused
                @bitCast(@intFromPtr(w.ptr)),
            );
        }
    }

    /// Text length limit (EM_LIMITTEXT).
    pub fn setLimit(self: *const Edit, max_chars: u32) void {
        _ = self.base.send(win32.user32.EM.LIMITTEXT, max_chars, 0);
    }

    /// Line count (for multiline).
    pub fn lineCount(self: *const Edit) u32 {
        const res = self.base.send(
            win32.user32.EM.GETLINECOUNT,
            0,
            0,
        );
        return if (res > 0) @intCast(res) else 0;
    }

    /// Appends text to the end (EM_REPLACESEL).
    pub fn appendText(self: *const Edit, extra: []const u8) void {
        var buf: [1024]u16 = undefined;
        if (strings.toUtf16Buf(extra, &buf)) |w| {
            _ = self.base.send(
                win32.user32.EM.REPLACESEL,
                1, // allow undo
                @bitCast(@intFromPtr(w.ptr)),
            );
        }
    }

    /// Selects all text.
    pub fn selectAll(self: *const Edit) void {
        _ = self.base.send(
            win32.user32.EM.SETSEL,
            0,
            @bitCast(@as(isize, -1)),
        );
    }

    /// Undoes the last action (EM_UNDO).
    pub fn undo(self: *const Edit) void {
        _ = self.base.send(win32.user32.EM.UNDO, 0, 0);
    }

    fn dispatch(w: *widget.Widget, notification: win32.UINT) void {
        const self: *Edit = @fieldParentPtr("base", w);
        switch (notification) {
            win32.user32.EN.CHANGE => {
                var ev = events.TextEvent{ .source = w };
                self.onChange.call(&ev);
            },
            else => {},
        }
    }

    fn deinitFn(w: *widget.Widget) void {
        const self: *Edit = @fieldParentPtr("base", w);
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        // font line height + EDIT border padding; the window text is
        // the (initially empty) content, so measure the font line itself
        return .{ .w = 120, .h = w.measureLineHeight() + 8 };
    }

    const vtable = widget.Widget.VTable{
        .kind = .edit,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
    };
};
