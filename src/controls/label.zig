//! Label (Win32 "STATIC" class).
//!
//! SS_NOTIFY enables sending STN_CLICKED in WM_COMMAND - are clicks on a label
//! also delivered to onLabelClick? No: clicks arrive through the label's
//! regular ClickEvent handler.

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");

pub const Align = enum {
    left,
    center,
    right,

    fn style(self: Align) win32.DWORD {
        return switch (self) {
            .left => win32.user32.SS.LEFT,
            .center => win32.user32.SS.CENTER,
            .right => win32.user32.SS.RIGHT,
        };
    }
};

pub const Label = struct {
    base: widget.Widget,

    onClick: events.Handler(events.ClickEvent) = .none,

    pub const Options = struct {
        text: []const u8 = "",
        alignment: Align = .left,
        /// Truncate long text with an ellipsis (SS_ENDELLIPSIS).
        ellipsis: bool = false,
        enabled: bool = true,
        visible: bool = true,
    };

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*Label {
        var style = opts.alignment.style() | win32.user32.SS.NOTIFY;
        if (opts.ellipsis) style |= win32.user32.SS.ENDELLIPSIS;
        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.label,
                .style = style,
            },
            0,
        );

        const self = window.alloc.create(
            Label,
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
        if (!opts.enabled) self.base.setEnabled(false);
        if (!opts.visible) self.base.setVisible(false);
        return self;
    }

    /// Sets the label text (UTF-8).
    pub fn setText(self: *Label, value: []const u8) void {
        self.base.setText(value);
    }

    /// Label text (allocated).
    pub fn text(
        self: *const Label,
        alloc: std.mem.Allocator,
    ) errors.Error![]u8 {
        return self.base.textAlloc(alloc);
    }

    /// Changes alignment on the fly (style update + redraw).
    pub fn setAlign(self: *Label, value: Align) void {
        const style = self.base.style();
        const cleared = style & ~@as(
            win32.DWORD,
            win32.user32.SS.CENTER | win32.user32.SS.RIGHT,
        );
        _ = win32.user32.SetWindowLongPtrW(
            self.base.handle,
            win32.user32.GWL.STYLE,
            @as(isize, @as(i32, @bitCast(cleared | value.style()))),
        );
        _ = win32.user32.SetWindowPos(
            self.base.handle,
            null,
            0,
            0,
            0,
            0,
            win32.user32.SWP.NOMOVE | win32.user32.SWP.NOSIZE |
                win32.user32.SWP.NOZORDER | win32.user32.SWP.FRAMECHANGED,
        );
    }

    fn dispatch(w: *widget.Widget, notification: win32.UINT) void {
        const self: *Label = @fieldParentPtr("base", w);
        switch (notification) {
            win32.user32.STN.CLICKED, win32.user32.STN.DBLCLK => {
                var ev = events.ClickEvent{ .source = w };
                const pos = win32.user32.GetMessagePos();
                var pt = win32.POINT{
                    .x = win32.base.GET_X_LPARAM(pos),
                    .y = win32.base.GET_Y_LPARAM(pos),
                };
                if (win32.boolOf(
                    win32.user32.ScreenToClient(
                        w.window.handle,
                        &pt,
                    ),
                )) {
                    ev.mouse = .{ .x = pt.x, .y = pt.y };
                }
                self.onClick.call(&ev);
            },
            else => {},
        }
    }

    fn deinitFn(w: *widget.Widget) void {
        const self: *Label = @fieldParentPtr("base", w);
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        return w.measureCurrentText(4, 2);
    }

    const vtable = widget.Widget.VTable{
        .kind = .label,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
    };
};
