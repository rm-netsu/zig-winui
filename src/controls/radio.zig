//! Radio button (Win32 "BUTTON", BS_AUTORADIOBUTTON).
//!
//! Groups: Windows unchecks other radio buttons automatically on click, but
//! group boundaries are defined by the WS_GROUP style on the FIRST button in
//! the group. The `Options.group_first` parameter controls this;
//! `setChecked(true)` programmatically unchecks the other buttons in the
//! same group.

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");

pub const RadioButton = struct {
    base: widget.Widget,

    onSelect: events.Handler(events.SelectEvent) = .none,

    pub const Options = struct {
        text: []const u8 = "",
        checked: bool = false,
        /// FIRST button in the group (receives WS_GROUP). false for the rest.
        group_first: bool = true,
        enabled: bool = true,
        visible: bool = true,
    };

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*RadioButton {
        // Set WS_GROUP on the first button in the group rather than in the
        // shared createControl call (otherwise every button would start a
        // new group).
        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.button,
                .style = win32.user32.BS.AUTORADIOBUTTON,
            },
            win32.user32.WS.TABSTOP,
        );
        if (opts.group_first) {
            const cur = win32.user32.GetWindowLongPtrW(
                created.handle,
                win32.user32.GWL.STYLE,
            );
            _ = win32.user32.SetWindowLongPtrW(
                created.handle,
                win32.user32.GWL.STYLE,
                cur | @as(isize, win32.user32.WS.GROUP),
            );
        }

        const self = window.alloc.create(
            RadioButton,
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

    /// Sets the button text (UTF-8).
    pub fn setText(self: *RadioButton, text: []const u8) void {
        self.base.setText(text);
    }

    /// Current checked state.
    pub fn checked(self: *const RadioButton) bool {
        const res = self.base.send(
            win32.user32.BM.GETCHECK,
            0,
            0,
        );
        return res == win32.user32.BST.CHECKED;
    }

    /// Checks the button and unchecks the other buttons in the same group
    /// (group: a sequence of radio buttons starting with WS_GROUP).
    pub fn setChecked(self: *RadioButton, value: bool) void {
        if (value) self.uncheckGroupSiblings();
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

    /// Unchecks the other buttons in the same group (a group is the radio
    /// buttons from a WS_GROUP marker up to the next marker; all of them if
    /// there are no markers).
    fn uncheckGroupSiblings(self: *RadioButton) void {
        const children = self.base.window.children.items;

        // own index
        var my_idx: usize = children.len;
        for (children, 0..) |w, i| {
            if (w.handle == self.base.handle) {
                my_idx = i;
                break;
            }
        }
        if (my_idx == children.len) return;

        // group start: this marker itself or the nearest marker above
        var group_start: usize = 0;
        if (hasGroupStyle(&self.base)) {
            group_start = my_idx;
        } else {
            var i: usize = my_idx;
            while (i > 0) {
                i -= 1;
                const w = children[i];
                if (w.kind() != .radio) continue;
                if (hasGroupStyle(w)) {
                    group_start = i;
                    break;
                }
            }
        }

        // uncheck all radio buttons in the group except self
        var i: usize = group_start;
        while (i < children.len) : (i += 1) {
            const w = children[i];
            if (w.kind() != .radio) continue;
            if (i > group_start and hasGroupStyle(w)) break; // a new group started
            if (w.handle != self.base.handle) {
                _ = w.send(
                    win32.user32.BM.SETCHECK,
                    @as(usize, win32.user32.BST.UNCHECKED),
                    0,
                );
            }
        }
    }

    fn hasGroupStyle(w: *widget.Widget) bool {
        return w.style() & win32.user32.WS.GROUP != 0;
    }

    fn dispatch(w: *widget.Widget, notification: win32.UINT) void {
        const self: *RadioButton = @fieldParentPtr(
            "base",
            w,
        );
        switch (notification) {
            win32.user32.BN.CLICKED => {
                var ev = events.SelectEvent{
                    .source = w,
                };
                self.onSelect.call(&ev);
            },
            else => {},
        }
    }

    fn deinitFn(w: *widget.Widget) void {
        const self: *RadioButton = @fieldParentPtr(
            "base",
            w,
        );
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        // text + circle ~14px + padding
        return w.measureCurrentText(20, 6);
    }

    const vtable = widget.Widget.VTable{
        .kind = .radio,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
    };
};
