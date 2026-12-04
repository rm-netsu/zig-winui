//! Button (Win32 class "BUTTON", BS_PUSHBUTTON / BS_DEFPUSHBUTTON).

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");

pub const Button = struct {
    /// Must be the first field: the window works with `*Widget` and recovers
    /// the concrete type via `@fieldParentPtr("base", ...)`.
    base: widget.Widget,

    onClick: events.Handler(events.ClickEvent) = .none,

    pub const Options = struct {
        text: []const u8 = "",
        enabled: bool = true,
        visible: bool = true,
        /// Default button (responds to Enter; BS_DEFPUSHBUTTON).
        is_default: bool = false,
    };

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*Button {
        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.button,
                .style = if (opts.is_default)
                    win32.user32.BS.DEFPUSHBUTTON
                else
                    win32.user32.BS.PUSHBUTTON,
            },
            win32.user32.WS.TABSTOP,
        );

        const self = window.alloc.create(
            Button,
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

    /// Sets the button text (UTF-8).
    pub fn setText(self: *Button, text: []const u8) void {
        self.base.setText(text);
    }

    /// Programmatically trigger a click (BM_CLICK).
    pub fn click(self: *Button) void {
        _ = self.base.send(win32.user32.BM.CLICK, 0, 0);
    }

    fn dispatch(w: *widget.Widget, notification: win32.UINT) void {
        const self: *Button = @fieldParentPtr("base", w);
        switch (notification) {
            win32.user32.BN.CLICKED, win32.user32.BN.DOUBLECLICKED => {
                var ev = events.ClickEvent{ .source = w };
                // click position in client coordinates (GetMessagePos)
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
        const self: *Button = @fieldParentPtr("base", w);
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        // button: text + typical padding (height with margin for border)
        return w.measureCurrentText(24, 12);
    }

    const vtable = widget.Widget.VTable{
        .kind = .button,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
    };
};
