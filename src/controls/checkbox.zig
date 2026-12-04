//! Auto-toggle checkbox (Win32 "BUTTON", BS_AUTOCHECKBOX).

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");

pub const CheckBox = struct {
    base: widget.Widget,

    onToggle: events.Handler(events.ToggleEvent) = .none,

    pub const Options = struct {
        text: []const u8 = "",
        checked: bool = false,
        enabled: bool = true,
        visible: bool = true,
    };

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*CheckBox {
        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.button,
                .style = win32.user32.BS.AUTOCHECKBOX,
            },
            win32.user32.WS.TABSTOP,
        );

        const self = window.alloc.create(
            CheckBox,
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
        if (opts.checked) self.setChecked(true);
        if (!opts.enabled) self.base.setEnabled(false);
        if (!opts.visible) self.base.setVisible(false);
        return self;
    }

    /// Sets the checkbox text (UTF-8).
    pub fn setText(self: *CheckBox, text: []const u8) void {
        self.base.setText(text);
    }

    /// Current checked state (BST_CHECKED).
    pub fn checked(self: *const CheckBox) bool {
        const res = self.base.send(
            win32.user32.BM.GETCHECK,
            0,
            0,
        );
        return res == win32.user32.BST.CHECKED;
    }

    /// Sets the state programmatically (without firing onToggle).
    pub fn setChecked(self: *CheckBox, value: bool) void {
        const st: isize = if (value)
            win32.user32.BST.CHECKED
        else
            win32.user32.BST.UNCHECKED;
        _ = self.base.send(
            win32.user32.BM.SETCHECK,
            @as(usize, @bitCast(st)),
            0,
        );
    }

    /// Toggles the state (without firing onToggle).
    pub fn toggle(self: *CheckBox) void {
        self.setChecked(!self.checked());
    }

    fn dispatch(w: *widget.Widget, notification: win32.UINT) void {
        const self: *CheckBox = @fieldParentPtr(
            "base",
            w,
        );
        switch (notification) {
            win32.user32.BN.CLICKED => {
                var ev = events.ToggleEvent{
                    .source = w,
                    .checked = self.checked(),
                };
                self.onToggle.call(&ev);
            },
            else => {},
        }
    }

    fn deinitFn(w: *widget.Widget) void {
        const self: *CheckBox = @fieldParentPtr(
            "base",
            w,
        );
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        // text + check box ~16px + padding
        return w.measureCurrentText(22, 6);
    }

    const vtable = widget.Widget.VTable{
        .kind = .checkbox,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
    };
};
