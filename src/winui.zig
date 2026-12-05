//! winui - a native Windows UI library in pure Zig (with no C dependencies).
//!
//! Two API levels:
//!
//! 1. **High-level, idiomatic Zig** - `App`, `Window`, controls
//!    (`Button`, `Edit`, `CheckBox`, ...), callback events with typed
//!    context, HBox/VBox layout, menus, dialogs, fonts, DPI, and dark
//!    mode. Strings are UTF-8 on the outside, UTF-16 on the inside.
//!    Designed as one of the backends for a universal UI library.
//!
//! 2. **Low-level `win32`** - thin, self-contained bindings to
//!    user32/kernel32/gdi32/comctl32/comdlg32/uxtheme/dwmapi/advapi32 with
//!    SDK-verified constants. For fine-grained, platform-specific
//!    control: subclassing, raw messages, custom styles.
//!
//! Example:
//! ```zig
//! const std = @import("std");
//! const winui = @import("winui");
//!
//! pub fn main(init: std.process.Init) !void {
//!     const alloc = init.arena.allocator();
//!     const app = try winui.App.init(alloc, .{});
//!     defer app.deinit();
//!
//!     const win = try app.createWindow(.{ .title = "Hello, winui!" });
//!     const btn = try win.addButton(.{ .text = "Click me" });
//!     btn.onClick = .init(win, onClick);
//!     app.run();
//! }
//!
//! fn onClick(win: *winui.Window, e: *winui.events.ClickEvent) void {
//!     _ = e;
//!     winui.MessageBox.alert(win, "Button clicked!", "winui");
//! }
//! ```

const std = @import("std");
const builtin = @import("builtin");

comptime {
    if (builtin.os.tag != .windows) {
        @compileError(
            "winui поддерживает только Windows-цели: " ++
                "собирайте с -Dtarget=x86_64-windows или aarch64-windows",
        );
    }
}

// --- Низкоуровневый слой ---------------------------------------------------

pub const win32 = @import("win32/win32.zig");

// --- Чистое ядро ------------------------------------------------------------

pub const geometry = @import("geometry.zig");
pub const strings = @import("strings.zig");
pub const errors = @import("errors.zig");
pub const events = @import("events.zig");
pub const layout = @import("layout.zig");

// --- Высокоуровневый слой ----------------------------------------------------

pub const app_mod = @import("app.zig");
pub const App = app_mod.App;
pub const InitOptions = app_mod.InitOptions;
pub const DpiMode = app_mod.DpiMode;

pub const window_mod = @import("window.zig");
pub const Window = window_mod.Window;
pub const WindowOptions = window_mod.WindowOptions;

pub const widget = @import("widget.zig");
pub const WidgetKind = widget.WidgetKind;

pub const font = @import("font.zig");
pub const dpi = @import("dpi.zig");
pub const theme = @import("theme.zig");
pub const menu = @import("menu.zig");
pub const dialogs = @import("dialogs.zig");

// --- Контролы ---------------------------------------------------------------

pub const Button = @import("controls/button.zig").Button;
pub const Label = @import("controls/label.zig").Label;
pub const Edit = @import("controls/edit.zig").Edit;
pub const CheckBox = @import("controls/checkbox.zig").CheckBox;
pub const RadioButton = @import("controls/radio.zig").RadioButton;
pub const ListBox = @import("controls/listbox.zig").ListBox;
pub const ComboBox = @import("controls/combobox.zig").ComboBox;
pub const ListView = @import("controls/listview.zig").ListView;
pub const TreeView = @import("controls/treeview.zig").TreeView;

// --- Удобные реэкспорты -------------------------------------------------------

pub const MessageBox = dialogs.MessageBox;
pub const FileDialog = dialogs.FileDialog;
pub const Menu = menu.Menu;
pub const MenuBar = menu.MenuBar;
pub const MenuItem = menu.MenuItem;
pub const MenuEvent = events.MenuEvent;

pub const Point = geometry.Point;
pub const Size = geometry.Size;
pub const Rect = geometry.Rect;
pub const Insets = geometry.Insets;
pub const Handler = events.Handler;

pub const version = "0.2.3";
