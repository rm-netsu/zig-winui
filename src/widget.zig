//! Base widget: "header" fields for concrete controls + vtable for
//! polymorphic dispatch.
//!
//! Each control (Button, Edit, ...) declares `base: Widget` as the FIRST field
//! of its struct and obtains a pointer to the concrete type
//! via `@fieldParentPtr`.
//! The window stores `*Widget` and dispatches messages through the vtable.
//!
//! Also includes platform helpers shared across all controls:
//! text, visibility, size/position, font, and text measurement.

const std = @import("std");
const win32 = @import("win32/win32.zig");
const geometry = @import("geometry.zig");
const strings = @import("strings.zig");
const errors = @import("errors.zig");
const window_mod = @import("window.zig");

pub const WidgetKind = enum {
    button,
    label,
    edit,
    checkbox,
    radio,
    listbox,
    combobox,
    listview,
    treeview,
};

pub const Widget = struct {
    vtable: *const VTable,
    handle: win32.HWND,
    window: *window_mod.Window,
    /// Child window identifier (HMENU on creation) - for
    /// routing WM_COMMAND messages.
    id: u32,

    pub const VTable = struct {
        kind: WidgetKind,

        /// Delivers a WM_COMMAND notification (HIWORD(wParam)) to the control.
        dispatch: *const fn (widget: *Widget, notification: win32.UINT) void,

        /// Frees the concrete type (widget = @fieldParentPtr("base", w)).
        deinit: *const fn (widget: *Widget) void,

        /// "Natural" size at the current font/DPI - for layout.
        measure: *const fn (widget: *Widget) geometry.Size,

        /// Delivers a WM_NOTIFY notification (comctl32 controls:
        /// ListView, TreeView, ...). Returns the LRESULT for the message;
        /// `null` - the control does not use WM_NOTIFY (the message is
        /// handled by DefWindowProc).
        notify: ?*const fn (
            widget: *Widget,
            hdr: *const win32.comctl32.NMHDR,
        ) win32.LRESULT = null,

        /// Additional theme handling after the general uxtheme
        /// (SetWindowTheme) - for example, the control's own color
        /// messages; `null` - nothing extra is required.
        applyTheme: ?*const fn (widget: *Widget, dark: bool) void = null,
    };

    /// Control kind.
    pub fn kind(self: *const Widget) WidgetKind {
        return self.vtable.kind;
    }

    // --- Text ------------------------------------------------------------

    /// Sets text (UTF-8 → UTF-16, 512-code-unit stack buffer).
    pub fn setText(self: *Widget, text: []const u8) void {
        var buf: [512]u16 = undefined;
        if (strings.toUtf16Buf(text, &buf)) |w| {
            _ = win32.user32.SetWindowTextW(self.handle, w.ptr);
        }
    }

    /// Reads text (UTF-16 → UTF-8, allocated).
    pub fn textAlloc(
        self: *const Widget,
        alloc: std.mem.Allocator,
    ) errors.Error![]u8 {
        const len = win32.user32.GetWindowTextLengthW(self.handle);
        if (len <= 0) return alloc.alloc(u8, 0) catch error.OutOfMemory;
        const wide = alloc.alloc(u16, @intCast(len)) catch
            return error.OutOfMemory;
        defer alloc.free(wide);
        const got = win32.user32.GetWindowTextW(
            self.handle,
            wide.ptr,
            len + 1,
        );
        const n: usize = if (got > 0) @intCast(@min(got, len)) else 0;
        return strings.fromUtf16Alloc(alloc, wide[0..n]);
    }

    // --- Visibility / enabled state --------------------------------------

    pub fn setVisible(self: *Widget, visible: bool) void {
        _ = win32.user32.ShowWindow(
            self.handle,
            if (visible)
                win32.user32.SW.SHOW
            else
                win32.user32.SW.HIDE,
        );
    }

    pub fn isVisible(self: *const Widget) bool {
        return win32.boolOf(win32.user32.IsWindowVisible(self.handle));
    }

    pub fn setEnabled(self: *Widget, enabled: bool) void {
        _ = win32.user32.EnableWindow(
            self.handle,
            win32.boolInt(enabled),
        );
    }

    pub fn isEnabled(self: *const Widget) bool {
        return win32.boolOf(win32.user32.IsWindowEnabled(self.handle));
    }

    /// Sets input focus.
    pub fn focus(self: *Widget) void {
        _ = win32.user32.SetFocus(self.handle);
    }

    // --- Geometry --------------------------------------------------------

    /// Widget rectangle in parent window coordinates.
    pub fn bounds(self: *const Widget) geometry.Rect {
        var r: win32.RECT = undefined;
        if (!win32.boolOf(
            win32.user32.GetWindowRect(self.handle, &r),
        )) return .{};
        var pt = win32.POINT{ .x = r.left, .y = r.top };
        _ = win32.user32.ScreenToClient(self.window.handle, &pt);
        return .{
            .x = pt.x,
            .y = pt.y,
            .w = r.right - r.left,
            .h = r.bottom - r.top,
        };
    }

    /// Client area size of the widget.
    pub fn clientSize(self: *const Widget) geometry.Size {
        var r: win32.RECT = undefined;
        if (!win32.boolOf(
            win32.user32.GetClientRect(self.handle, &r),
        )) return .{};
        return .{ .w = r.right, .h = r.bottom };
    }

    /// Sets the bounding rectangle (in parent window coordinates).
    pub fn setBounds(self: *Widget, rect: geometry.Rect) void {
        _ = win32.user32.SetWindowPos(
            self.handle,
            null,
            rect.x,
            rect.y,
            rect.w,
            rect.h,
            win32.user32.SWP.NOZORDER | win32.user32.SWP.NOACTIVATE,
        );
    }

    pub fn move(self: *Widget, x: i32, y: i32) void {
        _ = win32.user32.SetWindowPos(
            self.handle,
            null,
            x,
            y,
            0,
            0,
            win32.user32.SWP.NOZORDER |
                win32.user32.SWP.NOACTIVATE |
                win32.user32.SWP.NOSIZE,
        );
    }

    pub fn resize(self: *Widget, w: i32, h: i32) void {
        _ = win32.user32.SetWindowPos(
            self.handle,
            null,
            0,
            0,
            w,
            h,
            win32.user32.SWP.NOZORDER |
                win32.user32.SWP.NOACTIVATE |
                win32.user32.SWP.NOMOVE,
        );
    }

    /// Redraws the widget.
    pub fn invalidate(self: *Widget) void {
        _ = win32.user32.InvalidateRect(
            self.handle,
            null,
            win32.TRUE,
        );
    }

    // --- Font ------------------------------------------------------------

    /// Current style (GWL_STYLE, lower 32 bits).
    pub fn style(self: *const Widget) win32.DWORD {
        const res = win32.user32.GetWindowLongPtrW(
            self.handle,
            win32.user32.GWL.STYLE,
        );
        return @truncate(@as(usize, @bitCast(res)));
    }

    /// Sets the font (WM_SETFONT).
    pub fn setFont(self: *Widget, hfont: win32.HFONT) void {
        _ = win32.user32.SendMessageW(
            self.handle,
            win32.user32.WM.SETFONT,
            @intFromPtr(hfont),
            win32.base.MAKELPARAM(1, 0), // redraw
        );
    }

    /// Current font (WM_GETFONT); null if no font is set.
    pub fn fontHandle(self: *const Widget) ?win32.HFONT {
        const res = win32.user32.SendMessageW(
            self.handle,
            win32.user32.WM.GETFONT,
            0,
            0,
        );
        if (res == 0) return null;
        return @ptrFromInt(@as(usize, @bitCast(res)));
    }

    // --- Messages --------------------------------------------------------

    /// SendMessageW for fine-grained platform-specific control.
    pub fn send(
        self: *const Widget,
        msg: win32.UINT,
        wp: win32.WPARAM,
        lp: win32.LPARAM,
    ) win32.LRESULT {
        return win32.user32.SendMessageW(
            self.handle,
            msg,
            wp,
            lp,
        );
    }

    // --- Measurement -----------------------------------------------------

    /// "Natural" size of the widget (delegated to vtable).
    pub fn measure(self: *const Widget) geometry.Size {
        // vtable.measure takes *Widget; constness inside is up to
        // implementations (measuring does not mutate).
        const mut_self: *Widget = @constCast(self);
        return self.vtable.measure(mut_self);
    }

    /// Measures arbitrary UTF-8 text using the control's current font
    /// (DrawTextW, DT_CALCRECT). Also useful for user code.
    pub fn measureText(self: *const Widget, text: []const u8) geometry.Size {
        var buf: [512]u16 = undefined;
        const wide = strings.toUtf16Buf(text, &buf) orelse
            return .{ .w = 0, .h = 0 };
        return measureWide(self, wide);
    }

    /// Measures the control's current text (+ padding) - typical vtable.measure.
    pub fn measureCurrentText(
        self: *const Widget,
        pad_x: i32,
        pad_y: i32,
    ) geometry.Size {
        var buf: [256]u16 = undefined;
        const n = win32.user32.GetWindowTextW(
            self.handle,
            &buf,
            @intCast(buf.len - 1),
        );
        const cnt: usize = if (n > 0) @intCast(@min(n, buf.len - 1)) else 0;
        if (cnt == 0) return .{ .w = pad_x, .h = pad_y };
        const s = measureWide(self, buf[0..cnt :0]);
        return .{ .w = s.w + pad_x, .h = s.h + pad_y };
    }

    /// Height of a single line of the control's current font (with a
    /// conservative lower bound). The "natural" size basis for controls
    /// whose content is NOT the window text - Edit, ListBox, ListView,
    /// TreeView, ComboBox: `measureCurrentText` would measure an empty
    /// string there (their window text is unrelated to the content).
    pub fn measureLineHeight(self: *const Widget) i32 {
        const s = self.measureText("Ag");
        return @max(s.h, 8);
    }

    /// Measures UTF-16 text using the control's current font - for measuring
    /// list items without converting to UTF-8.
    pub fn measureWideText(
        self: *const Widget,
        wide: [:0]const u16,
    ) geometry.Size {
        return measureWide(self, wide);
    }

    fn measureWide(self: *const Widget, wide: [:0]const u16) geometry.Size {
        const hdc = win32.user32.GetDC(self.handle) orelse
            return .{};
        defer _ = win32.user32.ReleaseDC(self.handle, hdc);

        const obj: win32.HGDIOBJ = if (self.fontHandle()) |f|
            @ptrCast(f)
        else
            (win32.gdi32.GetStockObject(win32.gdi32.DEFAULT_GUI_FONT) orelse
                return .{});
        const old = win32.gdi32.SelectObject(
            hdc,
            obj,
        );
        // DT_CALCRECT ignores the terminator when length is explicit
        var r: win32.RECT = .{
            .left = 0,
            .top = 0,
            .right = 4096,
            .bottom = 4096,
        };
        _ = win32.user32.DrawTextW(
            hdc,
            wide.ptr,
            @intCast(wide.len),
            &r,
            win32.user32.DT.CALCRECT | win32.user32.DT.SINGLELINE,
        );
        if (old) |o| _ = win32.gdi32.SelectObject(
            hdc,
            o,
        );
        return .{ .w = r.right, .h = r.bottom };
    }
};

// ---------------------------------------------------------------------------
// Shared control initialization
// ---------------------------------------------------------------------------

/// Arguments for creating a child control window.
pub const ControlClass = struct {
    /// Win32 class name ("BUTTON", "EDIT", "STATIC", "LISTBOX", "COMBOBOX").
    class: [:0]const u16,
    style: win32.DWORD,
    ex_style: win32.DWORD = 0,
};

/// Creates a child control, registers it with the window, assigns a font, and
/// applies the dark theme if the window is dark.
/// Returns the HWND and assigned id.
pub fn createControl(
    window: *window_mod.Window,
    cc: ControlClass,
    style_extra: win32.DWORD,
) errors.Error!struct { handle: win32.HWND, id: u32 } {
    const id = window.nextChildId();
    const style = win32.user32.WS.CHILD | win32.user32.WS.VISIBLE |
        win32.user32.WS.CLIPSIBLINGS | cc.style | style_extra;
    const handle = win32.user32.CreateWindowExW(
        cc.ex_style,
        cc.class,
        null, // text is set later (UTF-8)
        style,
        0,
        0,
        120,
        32, // actual sizes will be set by layout
        window.handle,
        @ptrFromInt(@as(usize, id)), // HMENU = control id
        window.app.instance,
        null,
    ) orelse return error.WindowCreationFailed;
    if (window.is_dark) {
        _ = win32.uxtheme.SetWindowTheme(
            handle,
            darkThemeClass(cc.class),
            null,
        );
    }
    return .{ .handle = handle, .id = id };
}

/// Theme substring name for a control class (dark mode).
pub fn darkThemeClass(class: []const u16) ?[*:0]const u16 {
    const dark = std.unicode.utf8ToUtf16LeStringLiteral(
        win32.uxtheme.THEME.dark_mode_explorer,
    );
    const names = [_][]const u16{
        std.unicode.utf8ToUtf16LeStringLiteral("BUTTON"),
        std.unicode.utf8ToUtf16LeStringLiteral("EDIT"),
        std.unicode.utf8ToUtf16LeStringLiteral("LISTBOX"),
        std.unicode.utf8ToUtf16LeStringLiteral("COMBOBOX"),
        std.unicode.utf8ToUtf16LeStringLiteral("STATIC"),
        std.unicode.utf8ToUtf16LeStringLiteral("SysListView32"),
        std.unicode.utf8ToUtf16LeStringLiteral("SysTreeView32"),
    };
    for (names) |n| {
        if (std.mem.eql(u16, n, class)) return dark;
    }
    return null;
}

/// Wide names of standard control classes.
pub const classes = struct {
    pub const button = std.unicode.utf8ToUtf16LeStringLiteral(
        "BUTTON",
    );
    pub const edit = std.unicode.utf8ToUtf16LeStringLiteral(
        "EDIT",
    );
    pub const label = std.unicode.utf8ToUtf16LeStringLiteral(
        "STATIC",
    );
    pub const listbox = std.unicode.utf8ToUtf16LeStringLiteral(
        "LISTBOX",
    );
    pub const combobox = std.unicode.utf8ToUtf16LeStringLiteral(
        "COMBOBOX",
    );
    /// Common Controls v6 (comctl32): item views.
    pub const listview = std.unicode.utf8ToUtf16LeStringLiteral(
        "SysListView32",
    );
    pub const treeview = std.unicode.utf8ToUtf16LeStringLiteral(
        "SysTreeView32",
    );
};
