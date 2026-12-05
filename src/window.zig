//! Top-level window: creation, message routing, DPI, layout, menus,
//! timers, themes.
//!
//! A `Window` instance corresponds to an HWND of class "winui.Window".
//! A pointer to the instance is passed to wndProc via GWLP_USERDATA (set on
//! WM_NCCREATE from CreateWindowExW's lpParam).
//!
//! Child controls register with the window (`registerWidget`), receive
//! sequential IDs (for WM_COMMAND) and the window's font, and are freed
//! in `Window.deinit`.

const std = @import("std");
const win32 = @import("win32/win32.zig");
const geometry = @import("geometry.zig");
const strings = @import("strings.zig");
const errors = @import("errors.zig");
const events = @import("events.zig");
const widget = @import("widget.zig");
const layout = @import("layout.zig");
const font = @import("font.zig");
const menu = @import("menu.zig");
const theme = @import("theme.zig");
const dpi_mod = @import("dpi.zig");
const app_mod = @import("app.zig");

const Button = @import("controls/button.zig").Button;
const Label = @import("controls/label.zig").Label;
const Edit = @import("controls/edit.zig").Edit;
const CheckBox = @import("controls/checkbox.zig").CheckBox;
const RadioButton = @import("controls/radio.zig").RadioButton;
const ListBox = @import("controls/listbox.zig").ListBox;
const ComboBox = @import("controls/combobox.zig").ComboBox;
const ListView = @import("controls/listview.zig").ListView;
const TreeView = @import("controls/treeview.zig").TreeView;

pub const WindowOptions = struct {
    title: []const u8 = "winui",
    /// CLIENT area size.
    size: geometry.Size = .{ .w = 800, .h = 600 },
    /// Minimum size (in 96-DPI coordinates; scaled).
    min_size: ?geometry.Size = null,
    /// Maximum size (in 96-DPI coordinates; scaled).
    max_size: ?geometry.Size = null,
    resizable: bool = true,
    visible: bool = true,
    centered: bool = true,
    /// Dark theme; null uses the app theme.
    dark: ?bool = null,
    menu_bar: ?*menu.MenuBar = null,
    context_menu: ?*menu.Menu = null,
    /// Closing this window exits the app loop; null means only the first
    /// app window.
    quit_when_closed: ?bool = null,
};

pub const Window = struct {
    app: *app_mod.App,
    alloc: std.mem.Allocator,
    handle: win32.HWND,
    dpi: u32,
    font: font.Font,

    children: std.ArrayList(*widget.Widget) = .empty,
    root: ?*layout.Box = null,
    menu_bar: ?*menu.MenuBar = null,
    context_menu: ?*menu.Menu = null,
    accel_table: ?win32.HACCEL = null,

    is_dark: bool = false,
    palette: theme.Palette = theme.Palette.light,
    bg_brush: ?win32.HBRUSH = null,
    control_brush: ?win32.HBRUSH = null,

    min_size: ?geometry.Size = null, // in 96-DPI basis
    max_size: ?geometry.Size = null,
    quit_on_destroy: bool = false,
    destroyed: bool = false,
    child_id_seq: u32 = 0,

    // Window event handlers.
    on_close: events.Handler(events.CloseEvent) = .none,
    on_resize: events.Handler(events.ResizeEvent) = .none,
    on_dpi_changed: events.Handler(events.DpiEvent) = .none,
    on_menu: events.Handler(events.MenuEvent) = .none,
    on_timer: events.Handler(events.TimerEvent) = .none,

    // -----------------------------------------------------------------------
    // Creation / destruction
    // -----------------------------------------------------------------------

    pub fn create(app: *app_mod.App, opts: WindowOptions) errors.Error!*Window {
        const self = app.alloc.create(Window) catch return error.OutOfMemory;
        errdefer app.alloc.destroy(self);
        self.* = .{
            .app = app,
            .alloc = app.alloc,
            .handle = undefined,
            .dpi = 96,
            .font = undefined,
            .min_size = opts.min_size,
            .max_size = opts.max_size,
        };

        // style and outer rect from client size
        var style: win32.DWORD = win32.user32.WS.OVERLAPPEDWINDOW;
        if (!opts.resizable) {
            style &= ~@as(win32.DWORD, win32.user32.WS.THICKFRAME | win32.user32.WS.MAXIMIZEBOX);
        }
        var rect = win32.RECT{ .left = 0, .top = 0, .right = opts.size.w, .bottom = opts.size.h };
        _ = win32.user32.AdjustWindowRectEx(&rect, style, win32.boolInt(opts.menu_bar != null), 0);
        const outer_w = rect.right - rect.left;
        const outer_h = rect.bottom - rect.top;

        var x: win32.INT = win32.user32.CW.USEDEFAULT;
        var y: win32.INT = win32.user32.CW.USEDEFAULT;
        if (opts.centered) {
            const sw = win32.user32.GetSystemMetrics(win32.user32.SM.CXSCREEN);
            const sh = win32.user32.GetSystemMetrics(win32.user32.SM.CYSCREEN);
            x = @max(@divTrunc(sw - outer_w, 2), 0);
            y = @max(@divTrunc(sh - outer_h, 2), 0);
        }

        var title_buf: [256]u16 = undefined;
        const title_w = strings.toUtf16Buf(opts.title, &title_buf) orelse return error.InvalidUnicode;

        self.quit_on_destroy = opts.quit_when_closed orelse (app.windows.items.len == 0);

        self.handle = win32.user32.CreateWindowExW(
            0,
            app_mod.window_class_w,
            title_w.ptr,
            style,
            x,
            y,
            outer_w,
            outer_h,
            null,
            null,
            app.instance,
            self,
        ) orelse return error.WindowCreationFailed;

        // window DPI and font
        self.dpi = win32.user32.GetDpiForWindow(self.handle);
        if (self.dpi == 0) self.dpi = 96;
        self.font = font.Font.system(self.dpi) catch font.Font.stock();

        // theme: explicit or app default
        self.applyTheme(opts.dark orelse app.system_dark);

        app.windows.append(app.alloc, self) catch {
            _ = win32.user32.DestroyWindow(self.handle);
            self.font.deinit();
            return error.OutOfMemory;
        };

        if (opts.menu_bar) |bar| self.setMenuBar(bar);
        if (opts.context_menu) |ctx| self.setContextMenu(ctx);

        if (opts.visible) {
            _ = win32.user32.ShowWindow(self.handle, win32.user32.SW.SHOWNORMAL);
            _ = win32.user32.UpdateWindow(self.handle);
        }
        return self;
    }

    /// Destroys the window and all child controls, and frees resources.
    /// Handlers are invoked out-of-band: no WM_CLOSE events are emitted.
    pub fn deinit(self: *Window) void {
        // HWND (child HWNDs are destroyed by Windows with the parent)
        if (!self.destroyed) {
            _ = win32.user32.DestroyWindow(self.handle);
            self.destroyed = true;
        }
        // control structs
        for (self.children.items) |w| {
            w.vtable.deinit(w);
        }
        self.children.deinit(self.alloc);
        // layout, menus, accelerators
        if (self.root) |r| r.deinit();
        if (self.menu_bar) |bar| bar.deinit();
        if (self.context_menu) |ctx| ctx.deinit(true);
        if (self.accel_table) |t| _ = win32.user32.DestroyAcceleratorTable(t);
        // brushes and font
        if (self.bg_brush) |b| _ = win32.gdi32.DeleteObject(@ptrCast(b));
        if (self.control_brush) |b| _ = win32.gdi32.DeleteObject(@ptrCast(b));
        self.font.deinit();
        // remove from app
        for (self.app.windows.items, 0..) |w, i| {
            if (w == self) {
                _ = self.app.windows.orderedRemove(i);
                break;
            }
        }
        self.alloc.destroy(self);
    }

    // -----------------------------------------------------------------------
    // Control registration (called by controls on creation)
    // -----------------------------------------------------------------------

    /// Returns the next child control ID.
    pub fn nextChildId(self: *Window) u32 {
        self.child_id_seq += 1;
        return self.child_id_seq;
    }

    /// Registers a control: applies window font and appends to child list.
    pub fn registerWidget(self: *Window, w: *widget.Widget) errors.Error!void {
        if (self.font.handle) |h| w.setFont(h);
        self.children.append(self.alloc, w) catch return error.OutOfMemory;
    }

    fn findChildByHandle(self: *Window, hwnd: win32.HWND) ?*widget.Widget {
        for (self.children.items) |w| {
            if (w.handle == hwnd) return w;
        }
        return null;
    }

    fn findChildById(self: *Window, id: u32) ?*widget.Widget {
        for (self.children.items) |w| {
            if (w.id == id) return w;
        }
        return null;
    }

    // -----------------------------------------------------------------------
    // Control factories
    // -----------------------------------------------------------------------

    pub fn addButton(self: *Window, opts: Button.Options) errors.Error!*Button {
        return Button.create(self, opts);
    }
    pub fn addLabel(self: *Window, opts: Label.Options) errors.Error!*Label {
        return Label.create(self, opts);
    }
    pub fn addEdit(self: *Window, opts: Edit.Options) errors.Error!*Edit {
        return Edit.create(self, opts);
    }
    pub fn addCheckBox(self: *Window, opts: CheckBox.Options) errors.Error!*CheckBox {
        return CheckBox.create(self, opts);
    }
    pub fn addRadio(self: *Window, opts: RadioButton.Options) errors.Error!*RadioButton {
        return RadioButton.create(self, opts);
    }
    pub fn addListBox(self: *Window, opts: ListBox.Options) errors.Error!*ListBox {
        return ListBox.create(self, opts);
    }
    pub fn addComboBox(self: *Window, opts: ComboBox.Options) errors.Error!*ComboBox {
        return ComboBox.create(self, opts);
    }
    pub fn addListView(self: *Window, opts: ListView.Options) errors.Error!*ListView {
        return ListView.create(self, opts);
    }
    pub fn addTreeView(self: *Window, opts: TreeView.Options) errors.Error!*TreeView {
        return TreeView.create(self, opts);
    }

    // -----------------------------------------------------------------------
    // Layout
    // -----------------------------------------------------------------------

    /// Sets the root layout box (the window takes ownership and frees it in
    /// deinit) and runs layout immediately.
    pub fn setRoot(self: *Window, box: *layout.Box) void {
        self.root = box;
        self.relayout();
    }

    /// Recomputes and applies layout to child controls.
    pub fn relayout(self: *Window) void {
        const root = self.root orelse return;
        var measurer = layout.Measurer{ .ctx = self, .sizeOf = measureWidget };
        var assigns: std.ArrayList(layout.Assignment) = .empty;
        defer assigns.deinit(self.alloc);
        layout.compute(root, self.clientSize(), &measurer, &assigns) catch return;
        for (assigns.items) |a| {
            a.widget.setBounds(a.rect);
        }
    }

    fn measureWidget(ctx: *anyopaque, w: *widget.Widget) geometry.Size {
        const self: *Window = @ptrCast(@alignCast(ctx));
        if (!w.isVisible()) return .{};
        _ = self;
        return w.measure();
    }

    // -----------------------------------------------------------------------
    // Menus
    // -----------------------------------------------------------------------

    /// Sets the menu bar (the window takes ownership) and builds the
    /// accelerator table.
    pub fn setMenuBar(self: *Window, bar: *menu.MenuBar) void {
        self.menu_bar = bar;
        if (self.accel_table) |t| _ = win32.user32.DestroyAcceleratorTable(t);
        self.accel_table = bar.buildAccelTable();
        _ = win32.user32.SetMenu(self.handle, bar.menu.hmenu);
        _ = win32.user32.DrawMenuBar(self.handle);
    }

    /// Sets the context menu (the window takes ownership), shown on right-click
    /// in the client area.
    pub fn setContextMenu(self: *Window, ctx: *menu.Menu) void {
        self.context_menu = ctx;
    }

    /// Dispatches a menu or accelerator command by ID.
    pub fn dispatchMenuCommand(self: *Window, id: u32) void {
        if (self.menu_bar) |bar| {
            if (bar.menu.find(id)) |it| {
                if (it.onClick.isActive()) {
                    var ev = events.MenuEvent{ .source = self, .id = id };
                    it.onClick.call(&ev);
                    return;
                }
            }
        }
        if (self.context_menu) |ctx| {
            if (ctx.find(id)) |it| {
                if (it.onClick.isActive()) {
                    var ev = events.MenuEvent{ .source = self, .id = id };
                    it.onClick.call(&ev);
                    return;
                }
            }
        }
        var fallback = events.MenuEvent{ .source = self, .id = id };
        self.on_menu.call(&fallback);
    }

    // -----------------------------------------------------------------------
    // Timers
    // -----------------------------------------------------------------------

    /// Starts a timer with the given ID (events arrive in onTimer).
    pub fn addTimer(self: *Window, id: usize, ms: u32) void {
        _ = win32.user32.SetTimer(self.handle, id, ms, null);
    }

    /// Stops a timer.
    pub fn removeTimer(self: *Window, id: usize) void {
        _ = win32.user32.KillTimer(self.handle, id);
    }

    // -----------------------------------------------------------------------
    // Theme
    // -----------------------------------------------------------------------

    /// Applies the light or dark theme to the window and all controls.
    pub fn applyTheme(self: *Window, dark: bool) void {
        self.is_dark = dark;
        self.palette = if (dark) theme.Palette.dark else theme.Palette.light;

        if (self.bg_brush) |b| _ = win32.gdi32.DeleteObject(@ptrCast(b));
        if (self.control_brush) |b| _ = win32.gdi32.DeleteObject(@ptrCast(b));
        self.bg_brush = win32.gdi32.CreateSolidBrush(self.palette.window_bg);
        self.control_brush = win32.gdi32.CreateSolidBrush(self.palette.control_bg);

        _ = theme.applyDarkTitlebar(self.handle, dark);
        for (self.children.items) |w| {
            theme.applyToWidget(w, dark);
            if (w.vtable.applyTheme) |f| f(w, dark);
        }
        _ = win32.user32.InvalidateRect(self.handle, null, win32.TRUE);
    }

    /// System control palette (for WM_CTLCOLOR*).
    pub fn currentPalette(self: *const Window) theme.Palette {
        return self.palette;
    }

    // -----------------------------------------------------------------------
    // Window properties
    // -----------------------------------------------------------------------

    pub fn clientSize(self: *const Window) geometry.Size {
        var r: win32.RECT = undefined;
        if (!win32.boolOf(win32.user32.GetClientRect(self.handle, &r))) return .{};
        return .{ .w = r.right, .h = r.bottom };
    }

    /// Window bounding rectangle on screen.
    pub fn outerRect(self: *const Window) geometry.Rect {
        var r: win32.RECT = undefined;
        if (!win32.boolOf(win32.user32.GetWindowRect(self.handle, &r))) return .{};
        return geometry.Rect.fromWin32(r);
    }

    pub fn setTitle(self: *Window, text: []const u8) void {
        var buf: [256]u16 = undefined;
        if (strings.toUtf16Buf(text, &buf)) |w| {
            _ = win32.user32.SetWindowTextW(self.handle, w.ptr);
        }
    }

    pub fn title(self: *const Window, alloc: std.mem.Allocator) errors.Error![]u8 {
        const len = win32.user32.GetWindowTextLengthW(self.handle);
        if (len <= 0) return alloc.alloc(u8, 0) catch error.OutOfMemory;
        const wide = alloc.alloc(u16, @intCast(len)) catch return error.OutOfMemory;
        defer alloc.free(wide);
        const got = win32.user32.GetWindowTextW(self.handle, wide.ptr, len + 1);
        const n: usize = if (got > 0) @intCast(@min(got, len)) else 0;
        return strings.fromUtf16Alloc(alloc, wide[0..n]);
    }

    pub fn show(self: *Window) void {
        _ = win32.user32.ShowWindow(self.handle, win32.user32.SW.SHOW);
    }
    pub fn hide(self: *Window) void {
        _ = win32.user32.ShowWindow(self.handle, win32.user32.SW.HIDE);
    }
    pub fn activate(self: *Window) void {
        _ = win32.user32.SetForegroundWindow(self.handle);
    }

    /// Programmatic close (WM_CLOSE; on_close handlers can cancel).
    pub fn close(self: *Window) void {
        _ = win32.user32.SendMessageW(self.handle, win32.user32.WM.CLOSE, 0, 0);
    }

    pub fn invalidateAll(self: *Window) void {
        _ = win32.user32.InvalidateRect(self.handle, null, win32.TRUE);
        for (self.children.items) |w| {
            _ = win32.user32.InvalidateRect(w.handle, null, win32.TRUE);
        }
    }

    // -----------------------------------------------------------------------
    // Window procedure and dispatch
    // -----------------------------------------------------------------------

    pub fn wndProc(
        hwnd: win32.HWND,
        msg: win32.UINT,
        wp: win32.WPARAM,
        lp: win32.LPARAM,
    ) callconv(.winapi) win32.LRESULT {
        if (msg == win32.user32.WM.NCCREATE) {
            const p: *anyopaque = @ptrFromInt(@as(usize, @bitCast(lp)));
            const cs: *const win32.user32.CREATESTRUCTW = @ptrCast(@alignCast(p));
            if (cs.lpCreateParams) |params| {
                _ = win32.user32.SetWindowLongPtrW(
                    hwnd,
                    win32.user32.GWLP.USERDATA,
                    @as(isize, @bitCast(@intFromPtr(params))),
                );
            }
            return win32.user32.DefWindowProcW(hwnd, msg, wp, lp);
        }

        const ud = win32.user32.GetWindowLongPtrW(hwnd, win32.user32.GWLP.USERDATA);
        const self: ?*Window = if (ud != 0)
            @ptrFromInt(@as(usize, @bitCast(ud)))
        else
            null;
        if (self) |s| return s.handleMessage(hwnd, msg, wp, lp);
        return win32.user32.DefWindowProcW(hwnd, msg, wp, lp);
    }

    fn handleMessage(
        self: *Window,
        hwnd: win32.HWND,
        msg: win32.UINT,
        wp: win32.WPARAM,
        lp: win32.LPARAM,
    ) win32.LRESULT {
        switch (msg) {
            win32.user32.WM.DESTROY => {
                self.destroyed = true;
                _ = win32.user32.SetWindowLongPtrW(hwnd, win32.user32.GWLP.USERDATA, 0);
                if (self.quit_on_destroy) {
                    win32.user32.PostQuitMessage(0);
                }
                return 0;
            },

            win32.user32.WM.CLOSE => {
                var ev = events.CloseEvent{ .source = self };
                self.on_close.call(&ev);
                if (!ev.cancelled) {
                    _ = win32.user32.DestroyWindow(hwnd);
                }
                return 0;
            },

            win32.user32.WM.SIZE => {
                self.relayout();
                if (self.on_resize.isActive()) {
                    var ev = events.ResizeEvent{ .source = self, .new_size = self.clientSize() };
                    self.on_resize.call(&ev);
                }
                return 0;
            },

            win32.user32.WM.COMMAND => {
                const notification: win32.UINT = win32.base.HIWORD(wp);
                const id: u32 = win32.base.LOWORD(wp);
                if (lp == 0) {
                    // menu or accelerator command
                    if (notification == 0 or notification == 1) {
                        self.dispatchMenuCommand(id);
                        return 0;
                    }
                } else {
                    // child control notification
                    const child_hwnd: win32.HWND = @ptrFromInt(@as(usize, @bitCast(lp)));
                    if (self.findChildByHandle(child_hwnd)) |w| {
                        w.vtable.dispatch(w, notification);
                    }
                    return 0;
                }
                return 0;
            },

            win32.user32.WM.NOTIFY => {
                // comctl32 control notifications (ListView, TreeView, ...):
                // delivered to the control by hwndFrom/idFrom
                if (lp != 0) {
                    const hdr: *const win32.comctl32.NMHDR =
                        @ptrFromInt(@as(usize, @bitCast(lp)));
                    const child = self.findChildByHandle(hdr.hwndFrom) orelse
                        self.findChildById(@truncate(hdr.idFrom));
                    if (child) |w| {
                        if (w.vtable.notify) |notify_fn| {
                            return notify_fn(w, hdr);
                        }
                    }
                }
                return win32.user32.DefWindowProcW(hwnd, msg, wp, lp);
            },

            win32.user32.WM.CONTEXTMENU => {
                if (self.context_menu != null) {
                    var x = win32.base.GET_X_LPARAM(lp);
                    var y = win32.base.GET_Y_LPARAM(lp);
                    if (x == -1 and y == -1) {
                        // invoked via keyboard - show at center of window
                        var r: win32.RECT = undefined;
                        if (win32.boolOf(win32.user32.GetClientRect(hwnd, &r))) {
                            var pt = win32.POINT{
                                .x = @divTrunc(r.right, 2),
                                .y = @divTrunc(r.bottom, 2),
                            };
                            _ = win32.user32.ClientToScreen(hwnd, &pt);
                            x = pt.x;
                            y = pt.y;
                        }
                    }
                    if (self.context_menu) |ctx| ctx.showAt(self, x, y);
                    return 0;
                }
                return win32.user32.DefWindowProcW(hwnd, msg, wp, lp);
            },

            win32.user32.WM.ERASEBKGND => {
                const hdc: win32.HDC = @ptrFromInt(wp);
                var r: win32.RECT = undefined;
                if (win32.boolOf(win32.user32.GetClientRect(hwnd, &r))) {
                    const brush: ?win32.HBRUSH = if (self.is_dark) self.bg_brush else null;
                    if (brush) |b| {
                        _ = win32.user32.FillRect(hdc, &r, b);
                    } else {
                        // light theme - system window background brush
                        const sys_brush = win32.user32.GetSysColorBrush(win32.user32.COLOR.WINDOW);
                        if (sys_brush) |sb| {
                            _ = win32.user32.FillRect(hdc, &r, sb);
                        }
                    }
                }
                return 1; // background erased
            },

            win32.user32.WM.CTLCOLORSTATIC => {
                if (self.is_dark) {
                    const hdc: win32.HDC = @ptrFromInt(wp);
                    _ = win32.gdi32.SetTextColor(hdc, self.palette.text);
                    _ = win32.gdi32.SetBkMode(hdc, win32.gdi32.TRANSPARENT);
                    if (self.control_brush) |b| return @bitCast(@intFromPtr(b));
                }
                return win32.user32.DefWindowProcW(hwnd, msg, wp, lp);
            },

            win32.user32.WM.CTLCOLORBTN => {
                // buttons paint their own background (via uxtheme in dark mode)
                return win32.user32.DefWindowProcW(hwnd, msg, wp, lp);
            },

            win32.user32.WM.CTLCOLOREDIT, win32.user32.WM.CTLCOLORLISTBOX => {
                if (self.is_dark) {
                    const hdc: win32.HDC = @ptrFromInt(wp);
                    _ = win32.gdi32.SetTextColor(hdc, self.palette.text);
                    _ = win32.gdi32.SetBkColor(hdc, self.palette.control_bg);
                    if (self.control_brush) |b| return @bitCast(@intFromPtr(b));
                }
                return win32.user32.DefWindowProcW(hwnd, msg, wp, lp);
            },

            win32.user32.WM.DPICHANGED => {
                const new_dpi: u32 = win32.base.LOWORD(wp);
                const p: *anyopaque = @ptrFromInt(@as(usize, @bitCast(lp)));
                const suggested: *const win32.RECT = @ptrCast(@alignCast(p));
                _ = win32.user32.SetWindowPos(
                    hwnd,
                    null,
                    suggested.left,
                    suggested.top,
                    suggested.right - suggested.left,
                    suggested.bottom - suggested.top,
                    win32.user32.SWP.NOZORDER | win32.user32.SWP.NOACTIVATE,
                );
                if (new_dpi != self.dpi) {
                    const old_dpi = self.dpi;
                    self.dpi = new_dpi;
                    var have_new = false;
                    var new_font: font.Font = undefined;
                    if (font.Font.system(new_dpi)) |f| {
                        new_font = f;
                        have_new = true;
                    } else |_| {}
                    if (have_new) {
                        const old_font = self.font;
                        self.font = new_font;
                        old_font.deinit();
                        for (self.children.items) |w| {
                            if (self.font.handle) |h| w.setFont(h);
                        }
                    }
                    self.relayout();
                    var dEv = events.DpiEvent{ .source = self, .old = old_dpi, .new = new_dpi };
                    self.on_dpi_changed.call(&dEv);
                }
                return 0;
            },

            win32.user32.WM.GETMINMAXINFO => {
                const p: *anyopaque = @ptrFromInt(@as(usize, @bitCast(lp)));
                const mmi: *win32.user32.MINMAXINFO = @ptrCast(@alignCast(p));
                if (self.min_size) |m| {
                    mmi.ptMinTrackSize = .{
                        .x = dpi_mod.scaleFrom96(m.w, self.dpi),
                        .y = dpi_mod.scaleFrom96(m.h, self.dpi),
                    };
                }
                if (self.max_size) |m| {
                    mmi.ptMaxTrackSize = .{
                        .x = dpi_mod.scaleFrom96(m.w, self.dpi),
                        .y = dpi_mod.scaleFrom96(m.h, self.dpi),
                    };
                }
                return 0;
            },

            win32.user32.WM.TIMER => {
                var tEv = events.TimerEvent{ .source = self, .id = wp };
                self.on_timer.call(&tEv);
                return 0;
            },

            // IsDialogMessage (app message loop) uses this to find the
            // default button on Enter: the first child button with
            // BS_DEFPUSHBUTTON (`Button.Options.is_default`).
            win32.user32.DM.GETDEFID => {
                for (self.children.items) |w| {
                    if ((w.style() & win32.user32.BS.TYPEMASK) ==
                        win32.user32.BS.DEFPUSHBUTTON)
                    {
                        return win32.base.MAKELRESULT(
                            @truncate(w.id),
                            @truncate(win32.user32.DC.HASDEFID),
                        );
                    }
                }
                return 0; // no default button
            },

            win32.user32.WM.THEMECHANGED => {
                // recreate brushes (DWM attribute may have been reset)
                _ = theme.applyDarkTitlebar(self.handle, self.is_dark);
                return 0;
            },

            else => return win32.user32.DefWindowProcW(hwnd, msg, wp, lp),
        }
    }
};
