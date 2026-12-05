//! Application: process initialization (DPI-awareness, shared window class,
//! Common Controls, visual styles via runtime activation context),
//! message loop, and window registry.
//!
//! The message loop integrates window accelerators; `runOnce` allows
//! embedding the message pump into an external loop (useful for future
//! multi-backend applications of a universal UI library).

const std = @import("std");
const win32 = @import("win32/win32.zig");
const errors = @import("errors.zig");
const theme = @import("theme.zig");
const window_mod = @import("window.zig");

pub const DpiMode = enum {
    /// Per-Monitor V2 (recommended; Windows 10 1703+).
    per_monitor_v2,
    /// Per-Monitor V1.
    per_monitor,
    /// System DPI (Vista+).
    system,
    /// No scaling (blurry on HiDPI).
    unaware,
};

pub const InitOptions = struct {
    dpi: DpiMode = .per_monitor_v2,
    /// Enable Common Controls v6 visual styles at runtime - for applications
    /// WITHOUT a manifest (activation context from a temporary manifest file).
    /// Redundant and harmless if a manifest is already present.
    visual_styles: bool = true,
    /// Initialize the set of standard controls.
    common_controls: bool = true,
    /// Explicit theme; null - system theme (dark/light from registry).
    dark: ?bool = null,
};

/// winui window class name (registered once per process).
pub const window_class_name = "winui.Window";
pub const window_class_w =
    std.unicode.utf8ToUtf16LeStringLiteral(window_class_name);

/// Common Controls v6 manifest for runtime style activation.
const manifest_xml =
    \\<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    \\<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
    \\  <dependency>
    \\    <dependentAssembly>
    \\      <assemblyIdentity
    \\        type="win32"
    \\        name="Microsoft.Windows.Common-Controls"
    \\        version="6.0.0.0"
    \\        processorArchitecture="*"
    \\        publicKeyToken="6595b64144ccf1df"
    \\        language="*"
    \\       />
    \\    </dependentAssembly>
    \\  </dependency>
    \\</assembly>
;

/// Registered class atom (the class is process-global).
var class_atom: u16 = 0;

fn registerClassIfNeeded(instance: win32.HINSTANCE) errors.Error!void {
    if (class_atom != 0) return;
    const wc: win32.user32.WNDCLASSEXW = .{
        .cbSize = @sizeOf(win32.user32.WNDCLASSEXW),
        .style = win32.user32.CS.HREDRAW | win32.user32.CS.VREDRAW,
        .lpfnWndProc = window_mod.Window.wndProc,
        .hInstance = instance,
        .hCursor = win32.user32.LoadCursorW(
            null,
            win32.base.MAKEINTRESOURCEW(win32.user32.IDC.ARROW),
        ),
        .hIcon = win32.user32.LoadIconW(
            null,
            win32.base.MAKEINTRESOURCEW(
                win32.user32.IDI.APPLICATION,
            ),
        ),
        .lpszClassName = window_class_w,
    };
    const atom = win32.user32.RegisterClassExW(&wc);
    if (atom == 0) return error.ClassRegistrationFailed;
    class_atom = atom;
}

pub const App = struct {
    alloc: std.mem.Allocator,
    instance: win32.HINSTANCE,
    windows: std.ArrayList(*window_mod.Window) = .empty,
    /// Application theme (system theme at init time or explicitly set).
    system_dark: bool,

    // runtime activation context (visual styles)
    actctx: ?win32.HACTCTX = null,
    actctx_cookie: usize = 0,
    manifest_path: ?[:0]u16 = null,

    /// Initializes the application. Call once before creating windows and
    /// ANY Win32 calls that depend on process DPI-awareness.
    pub fn init(alloc: std.mem.Allocator, opts: InitOptions) errors.Error!*App {
        const instance = win32.kernel32.GetModuleHandleW(
            null,
        ) orelse
            return error.Win32CallFailed;

        // 1. DPI-awareness - before creating windows
        switch (opts.dpi) {
            .per_monitor_v2 => {
                if (!win32.boolOf(win32.user32.SetProcessDpiAwarenessContext(
                    win32.user32.DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2,
                ))) {
                    _ = win32.user32.SetProcessDPIAware();
                }
            },
            .per_monitor => {
                if (!win32.boolOf(win32.user32.SetProcessDpiAwarenessContext(
                    win32.user32.DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE,
                ))) {
                    _ = win32.user32.SetProcessDPIAware();
                }
            },
            .system => _ = win32.user32.SetProcessDPIAware(),
            .unaware => {},
        }

        // 2. window class
        try registerClassIfNeeded(instance);

        // 3. common controls
        if (opts.common_controls) {
            const icc: win32.comctl32.INITCOMMONCONTROLS = .{
                .dwSize = @sizeOf(win32.comctl32.INITCOMMONCONTROLS),
                .dwICC = win32.comctl32.ICC.WIN95_CLASSES |
                    win32.comctl32.ICC.STANDARD_CLASSES |
                    win32.comctl32.ICC.LISTVIEW_CLASSES |
                    win32.comctl32.ICC.TREEVIEW_CLASSES,
            };
            _ = win32.comctl32.InitCommonControlsEx(&icc);
        }

        const self = alloc.create(App) catch return error.OutOfMemory;
        errdefer alloc.destroy(self);
        self.* = .{
            .alloc = alloc,
            .instance = instance,
            .system_dark = opts.dark orelse theme.isSystemDark(),
        };

        // 4. visual styles (runtime activation context)
        if (opts.visual_styles) self.enableVisualStyles();
        return self;
    }

    pub fn deinit(self: *App) void {
        // windows remove themselves from the list on deinit - iterate from the end
        while (self.windows.items.len > 0) {
            self.windows.items[self.windows.items.len - 1].deinit();
        }
        self.windows.deinit(self.alloc);
        if (self.actctx) |h| {
            _ = win32.kernel32.DeactivateActCtx(
                0,
                self.actctx_cookie,
            );
            win32.kernel32.ReleaseActCtx(h);
            if (self.manifest_path) |p| {
                _ = win32.kernel32.DeleteFileW(p.ptr);
                self.alloc.free(p);
            }
        }
        self.alloc.destroy(self);
    }

    /// Creates a window (see WindowOptions).
    pub fn createWindow(
        self: *App,
        opts: window_mod.WindowOptions,
    ) errors.Error!*window_mod.Window {
        return window_mod.Window.create(self, opts);
    }

    // -----------------------------------------------------------------------
    // Message loop
    // -----------------------------------------------------------------------

    /// Classic message loop until PostQuitMessage.
    pub fn run(self: *App) void {
        while (true) {
            var msg: win32.MSG = undefined;
            const r = win32.user32.GetMessageW(
                &msg,
                null,
                0,
                0,
            );
            if (r <= 0) break; // WM_QUIT or error
            if (self.translateAcceleratorFor(&msg)) continue;
            if (self.dialogKeysFor(&msg)) continue;
            _ = win32.user32.TranslateMessage(&msg);
            _ = win32.user32.DispatchMessageW(&msg);
        }
    }

    /// Single iteration of the message pump. `wait` - block until a message
    /// arrives (GetMessage) or pull an existing one (PeekMessage).
    /// Returns false on WM_QUIT (time to exit).
    pub fn runOnce(self: *App, wait: bool) bool {
        var msg: win32.MSG = undefined;
        if (wait) {
            const r = win32.user32.GetMessageW(
                &msg,
                null,
                0,
                0,
            );
            if (r <= 0) return false;
        } else {
            const has = win32.user32.PeekMessageW(
                &msg,
                null,
                0,
                0,
                win32.user32.PM.REMOVE,
            );
            if (!win32.boolOf(has)) return true;
        }
        if (msg.message == win32.user32.WM.QUIT) return false;
        if (self.translateAcceleratorFor(&msg)) return true;
        if (self.dialogKeysFor(&msg)) return true;
        _ = win32.user32.TranslateMessage(&msg);
        _ = win32.user32.DispatchMessageW(&msg);
        return true;
    }

    /// Exits the `run` loop.
    pub fn quit(self: *App) void {
        _ = self;
        win32.user32.PostQuitMessage(0);
    }

    /// Translates accelerators for the window owning the message.
    fn translateAcceleratorFor(self: *App, msg: *const win32.MSG) bool {
        const hwnd = msg.hwnd orelse return false;
        var top = hwnd;
        while (win32.user32.GetParent(top)) |parent| top = parent;
        for (self.windows.items) |w| {
            if (w.handle == top) {
                if (w.accel_table) |table| {
                    return win32.user32.TranslateAcceleratorW(
                        top,
                        table,
                        msg,
                    ) != 0;
                }
                return false;
            }
        }
        return false;
    }

    /// Dialog-like keyboard processing for winui windows: Enter activates
    /// the default button (DM_GETDEFID is answered by the window),
    /// Tab/arrows navigate between controls. Only keyboard messages and
    /// only for our own top-level windows: system dialogs (MessageBox,
    /// FileDialog...) keep their own loop untouched.
    fn dialogKeysFor(self: *App, msg: *win32.MSG) bool {
        if (msg.message < win32.user32.WM.KEYFIRST or
            msg.message > win32.user32.WM.KEYLAST) return false;
        const hwnd = msg.hwnd orelse return false;
        var top = hwnd;
        while (win32.user32.GetParent(top)) |parent| top = parent;
        for (self.windows.items) |w| {
            if (w.handle == top) {
                return win32.boolOf(
                    win32.user32.IsDialogMessageW(top, msg),
                );
            }
        }
        return false;
    }

    // -----------------------------------------------------------------------
    // Theme
    // -----------------------------------------------------------------------

    /// Current system theme (is it dark?).
    pub fn isSystemDark(self: *App) bool {
        _ = self;
        return theme.isSystemDark();
    }

    /// Applies the theme to all windows in the application.
    pub fn applyTheme(self: *App, dark: bool) void {
        for (self.windows.items) |w| {
            w.applyTheme(dark);
        }
    }

    /// Runtime enabling of comctl6 visual styles: the manifest is written to
    /// a temporary file and activated via context. Failure is silent (styles
    /// will remain classic).
    fn enableVisualStyles(self: *App) void {
        // path in the temporary directory
        var tmp: [280]u16 = undefined;
        const n = win32.kernel32.GetTempPathW(
            @intCast(tmp.len),
            &tmp,
        );
        if (n == 0 or n >= tmp.len) return;
        const suffix = std.unicode.utf8ToUtf16LeStringLiteral(
            "winui-comctl6.manifest",
        );
        const total: usize = n + suffix.len;
        if (total >= 512) return;
        var path_buf: [512]u16 = undefined;
        @memcpy(path_buf[0..n], tmp[0..n]);
        @memcpy(path_buf[n..total], suffix);
        path_buf[total] = 0;
        const path: [:0]u16 = path_buf[0..total :0];

        // writing the manifest
        const file = win32.kernel32.CreateFileW(
            path.ptr,
            win32.kernel32.GENERIC_WRITE,
            0,
            null,
            win32.kernel32.CREATE_ALWAYS,
            win32.kernel32.FILE_ATTRIBUTE_NORMAL,
            null,
        );
        if (@intFromPtr(file) == @intFromPtr(
            win32.kernel32.INVALID_FILE_HANDLE,
        )) return;
        defer _ = win32.kernel32.CloseHandle(file);
        var written: u32 = 0;
        const ok = win32.boolOf(win32.kernel32.WriteFile(
            file,
            manifest_xml.ptr,
            @intCast(manifest_xml.len),
            &written,
            null,
        ));
        if (!ok or written != manifest_xml.len) return;

        // activation context
        const actx: win32.kernel32.ACTCTXW = .{
            .cbSize = @sizeOf(win32.kernel32.ACTCTXW),
            .lpSource = path.ptr,
        };
        const h = win32.kernel32.CreateActCtxW(&actx);
        if (@intFromPtr(h) == @intFromPtr(win32.base.INVALID_HANDLE_VALUE))
            return;
        var cookie: usize = 0;
        if (!win32.boolOf(win32.kernel32.ActivateActCtx(
            h,
            &cookie,
        ))) {
            win32.kernel32.ReleaseActCtx(h);
            return;
        }
        self.actctx = h;
        self.actctx_cookie = cookie;
        self.manifest_path = self.alloc.dupeZ(u16, path) catch null;
    }
};
