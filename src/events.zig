//! Event system: Zig-style typed callback handlers.
//!
//! A handler is a `{ ctx, func }` struct where `func` is a thin wrapper
//! around a user function with a typed context:
//!
//! ```zig
//! button.onClick = .init(self, onOkClicked);
//! ...
//! fn onOkClicked(self: *MainApp, e: *winui.events.ClickEvent) void { ... }
//! ```
//!
//! The user function takes its context (any pointer type)
//! and a pointer to the event — the signature is checked at compile time.
//!
//! Events are passed by pointer: mutable events (`CloseEvent`)
//! allow cancelling the default action (by setting `cancelled`).

const std = @import("std");
const geometry = @import("geometry.zig");
const widget_mod = @import("widget.zig");
const window_mod = @import("window.zig");
const win32 = @import("win32/win32.zig");

const Widget = widget_mod.Widget;
const Window = window_mod.Window;
const HTREEITEM = win32.comctl32.HTREEITEM;

/// Handler for events of type E.
pub fn Handler(comptime E: type) type {
    return struct {
        const Self = @This();

        ctx: ?*anyopaque = null,
        func: ?*const fn (ctx: ?*anyopaque, event: *E) void = null,

        /// No-op / empty handler.
        pub const none: Self = .{};

        /// Creates a handler with a typed context and function
        /// `func(ctx: P, event: *E) void`. `P = @TypeOf(ctx)` must be
        /// a pointer (or null-like value passed as
        /// `?*anyopaque`); the signature is checked by the compiler.
        pub fn init(ctx: anytype, comptime func: anytype) Self {
            const P = @TypeOf(ctx);
            const Impl = struct {
                fn call(opaque_ctx: ?*anyopaque, event: *E) void {
                    const typed: P = @ptrCast(@alignCast(opaque_ctx orelse {
                        @panic("winui: handler called without context");
                    }));
                    func(typed, event);
                }
            };
            return .{ .ctx = ctx, .func = Impl.call };
        }

        /// Invokes the handler if one is set.
        pub fn call(self: Self, event: *E) void {
            if (self.func) |f| f(self.ctx, event);
        }

        /// Returns whether a handler is set.
        pub fn isActive(self: Self) bool {
            return self.func != null;
        }
    };
}

// ---------------------------------------------------------------------------
// Event types
// ---------------------------------------------------------------------------

/// Click on a button, label, etc.
pub const ClickEvent = struct {
    source: *Widget,
    /// Cursor position in client coordinates (if available).
    mouse: ?geometry.Point = null,
};

/// CheckBox toggle.
pub const ToggleEvent = struct {
    source: *Widget,
    checked: bool,
};

/// RadioButton selection.
pub const SelectEvent = struct {
    source: *Widget,
};

/// Edit/ComboBox text change (EN_CHANGE, etc.).
/// Query the current text from the source: `source.textAlloc(alloc)`.
pub const TextEvent = struct {
    source: *Widget,
};

/// List/combo box item selection.
pub const SelectionEvent = struct {
    source: *Widget,
    /// Index of the selected item; -1 means no selection.
    index: i32 = -1,
    text_len: usize = 0,
    text_buf: [256]u8 = undefined,

    /// Text of the selected item (valid inside the handler).
    pub fn text(self: *const SelectionEvent) []const u8 {
        return self.text_buf[0..self.text_len];
    }
};

/// Double-click on a list item.
pub const ItemActivateEvent = struct {
    source: *Widget,
    index: i32 = -1,
};

/// Toggle of a ListView checkbox.
pub const ItemCheckEvent = struct {
    source: *Widget,
    index: i32 = -1,
    checked: bool,
};

/// Click on a ListView column header.
pub const ColumnClickEvent = struct {
    source: *Widget,
    column: i32,
};

/// TreeView item selection (TVN_SELCHANGED).
pub const TreeSelectionEvent = struct {
    source: *Widget,
    old: ?HTREEITEM,
    new: ?HTREEITEM,
    text_len: usize = 0,
    text_buf: [256]u8 = undefined,

    /// Text of the newly selected item (valid inside the handler).
    pub fn text(self: *const TreeSelectionEvent) []const u8 {
        return self.text_buf[0..self.text_len];
    }
};

/// Activation (double-click/Enter) of a TreeView item.
pub const TreeItemEvent = struct {
    source: *Widget,
    item: ?HTREEITEM,
};

/// Expansion/collapse of a TreeView item (TVN_ITEMEXPANDED).
pub const TreeExpandEvent = struct {
    source: *Widget,
    item: ?HTREEITEM,
    /// true - expanded, false - collapsed.
    expanded: bool,
};

/// Window close request — can be cancelled.
pub const CloseEvent = struct {
    source: *Window,
    /// Set to `true` in the handler to cancel closing.
    cancelled: bool = false,
};

/// Client area resize.
pub const ResizeEvent = struct {
    source: *Window,
    new_size: geometry.Size,
};

/// Window DPI change (moving across monitors).
pub const DpiEvent = struct {
    source: *Window,
    old: u32,
    new: u32,
};

/// Menu item selection (command or accelerator).
pub const MenuEvent = struct {
    source: *Window,
    id: u32,
};

/// Window timer tick.
pub const TimerEvent = struct {
    source: *Window,
    id: usize,
};

// ---------------------------------------------------------------------------
// Tests (pure: no Win32 dependency)
// ---------------------------------------------------------------------------

const testing = std.testing;

test "Handler: init/call with typed context" {
    const Counter = struct {
        hits: usize = 0,
        last_id: u32 = 0,

        fn onMenu(self: *@This(), e: *MenuEvent) void {
            self.hits += 1;
            self.last_id = e.id;
        }
    };

    var c = Counter{};
    const h = Handler(MenuEvent).init(&c, Counter.onMenu);

    try testing.expect(h.isActive());
    try testing.expectEqual(@as(usize, 0), c.hits);

    var ev = MenuEvent{ .source = undefined, .id = 42 };
    h.call(&ev);
    try testing.expectEqual(@as(usize, 1), c.hits);
    try testing.expectEqual(@as(u32, 42), c.last_id);

    // empty handler — silently does nothing
    var ev2 = MenuEvent{ .source = undefined, .id = 7 };
    Handler(MenuEvent).none.call(&ev2);
    try testing.expectEqual(@as(usize, 1), c.hits);
}

test "Handler: empty handler is a no-op" {
    const h = Handler(ClickEvent).none;
    try testing.expect(!h.isActive());
    // calling a missing handler — safe no-op
    var ev = ClickEvent{ .source = undefined };
    h.call(&ev);
}
