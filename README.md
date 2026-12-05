# winui

Native Windows UI for **Zig 0.16** in pure Zig: no C includes, no third-party packages, only thin `extern` bindings to system DLLs.

The library is intentionally split into two layers:

1. **High-level idiomatic Zig API** — `App`, `Window`, controls, event callbacks with typed context, HBox/VBox layout, menus with accelerators, dialogs, fonts, DPI (Per-Monitor V2), and dark mode. Everything is UTF-8 externally and UTF-16 internally. This layer is designed as **one of the backends for a cross-platform/universal UI library**: geometry, events, and layout are platform-independent, while the platform-specific part is isolated in `win32`.
2. **Low-level `winui.win32` layer** — "raw" bindings to user32/kernel32/gdi32/comctl32/comdlg32/uxtheme/dwmapi/advapi32 with all necessary constants (verified against the Windows SDK 10.0.10240 headers). For precise platform-dependent control: raw messages, styles, subclassing, DPI contexts, and DWM—with zero wrappers.

## Quick Start

```sh
git clone ... && cd winui
zig build test                         # unit tests (run on any host)
zig build -Dtarget=x86_64-windows run  # demo (cross-compiled from Linux/macOS)

```

Requires Zig 0.16.0. Supported targets: `x86_64-windows`, `aarch64-windows` (verified via cross-compilation).

Minimal application:

```zig
const std = @import("std");
const winui = @import("winui");

pub fn main(init: std.process.Init) !void {
    const alloc = init.arena.allocator();

    const app = try winui.App.init(alloc, .{});
    defer app.deinit();

    const win = try app.createWindow(.{ .title = "Hello, winui!" });
    const btn = try win.addButton(.{ .text = "Click me" });
    btn.onClick = .init(win, onClick);

    app.run(); // message loop
}

fn onClick(win: *winui.Window, e: *winui.events.ClickEvent) void {
    _ = e;
    winui.MessageBox.alert(win, "Button clicked!", "winui");
}

```

Full example — `examples/demo.zig`: controls, layout, menus with hotkeys, context menu, file dialogs, timer, ListView table and TreeView hierarchy, dark mode, and window close confirmation.

## Architecture

```
src/
├── winui.zig          root: re-export of the public API
├── geometry.zig        Point/Size/Rect/Insets (pure, testable)
├── strings.zig         UTF-8 ⇄ UTF-16, buffered variants with safe
│                       surrogate pair truncation (pure, testable)
├── events.zig          Handler(E): typed callbacks + events
├── errors.zig          error sets, GetLastError/FormatMessage
├── layout.zig          HBox/VBox: pure arithmetic + measurer bridge
├── widget.zig          base Widget (vtable) + platform helpers
├── font.zig            system font from NONCLIENTMETRICS with DPI scaling
├── dpi.zig             96 ⇄ DPI scaling, GetDpiForWindow
├── theme.zig           dark mode: DWM + uxtheme + WM_CTLCOLOR
├── menu.zig            MenuBar/Menu: checkboxes, accelerators, TPM_RETURNCMD
├── dialogs.zig         MessageBox and open/save file dialogs
├── window.zig          window: wndProc, WM_COMMAND and WM_NOTIFY routing,
│                       WM_DPICHANGED, WM_CTLCOLOR*, layout, timers
├── app.zig             App: DPI awareness, window class, comctl6 via
│                       runtime activation context, message loop
├── controls/           Button, Label, Edit, CheckBox, RadioButton,
│                       ListBox, ComboBox, ListView, TreeView
│                       (first fields are `base: Widget`,
│                       polymorphism via @fieldParentPtr)
├── api_check.zig       compilation check of the entire public API
│                       (zig build -Dtarget=...-windows api-check)
├── tests.zig           aggregator for pure unit tests
└── win32/              LOW-LEVEL LAYER: base (types/macros),
    kernel32, user32 (all WM/WS/BS/ES/LB/CB/... constants), gdi32,
    comctl32 (common controls: initialization, subclassing,
    ListView/TreeView messages, notifications, and structures),
    comdlg32, uxtheme, dwmapi, advapi32

```

### Event Model

A handler is a `Handler(E)` value, with binding verified by the compiler:

```zig
const h = winui.Handler(winui.events.ClickEvent).init(self, myFn);
// myFn: fn (self: *MyApp, e: *ClickEvent) void

btn.onClick = .init(self, myFn); // shorthand form

```

Events are passed by pointer. **Mutable** events allow canceling platform actions: setting `CloseEvent.cancelled = true` keeps the window open; `SelectionEvent.text()` carries the text of the selected item without allocations (using the event's internal buffer).

### Item Views (ListView, TreeView)

Two comctl32 views are built on top of `WM_NOTIFY` routing in the parent window:

* **ListView** — table (report view) with columns, multi-selection,
  checkboxes, `lParam` user data, and column-header click events:

```zig
const list = try window.addListView(.{
    .columns = &.{
        .{ .text = "Name", .width = 140 },
        .{ .text = "Size", .width = 80, .alignment = .right },
    },
    .checkboxes = true,
});
const i = list.add("notes.txt");
list.setItemText(i, 1, "2 KB");
list.setChecked(i, true);
list.onItemActivate = .init(self, onOpen); // double-click/Enter
```

* **TreeView** — hierarchy with `+/-` buttons, connector lines,
  expansion control, checkboxes, and user data:

```zig
const tree = try window.addTreeView(.{});
const root = tree.insert(.{ .text = "Settings", .expanded = true });
_ = tree.insertChild(root, "Appearance");
tree.onSelection = .init(self, onTreeSelected); // e.text() - the item
```

Column widths are specified in 96-DPI pixels and scale with the monitor. Dark mode uses uxtheme (`DarkMode_Explorer`) plus the views' own color messages; in light mode the system colors are used.

### Layout

Vertical and horizontal boxes with nesting, `expand`, cross-axis alignment, and explicit `width`/`height`. The arithmetic (`layout.compute`) does not depend on Win32 and is covered by tests using a mock measurer; actual dimensions are measured via `DrawTextW(DT_CALCRECT)` using the window's current font:

```zig
const root = try winui.layout.Box.create(alloc, .vertical, 10, winui.Insets.all(12));
const row = try winui.layout.Box.create(alloc, .horizontal, 8, .{});
try row.add(name_label, .{ .alignment = .center });
try row.add(name_edit, .{ .width = 220 });
try root.add(row, .{});
try root.add(log_list, .{ .expand = true });
window.setRoot(root); // window owns the tree, WM_SIZE recalculates layout

```

### DPI and Dark Mode

`App.init` sets Per-Monitor V2 before creating any windows (with fallbacks to PMv1/System). The window listens for `WM_DPICHANGED`: it recreates the font for the new DPI, broadcasts `WM_SETFONT`, recalculates the layout, and scales min/max dimensions. Dark mode uses three mechanisms together: `DwmSetWindowAttribute(DWMWA_USE_IMMERSIVE_DARK_MODE=20, fallback 19)`, `SetWindowTheme("DarkMode_Explorer")`, and a `WM_CTLCOLOR*` palette.

Common Controls v6 visual styles are enabled either via an application manifest (as in `examples/demo.rc`) or **at runtime**—`App.init` writes a manifest to a temporary file and activates the context (`CreateActCtxW`)—for programs without an embedded manifest.

### Using the win32 Layer Directly

Everything visible to the high-level layer is available to you as well—with no wrappers:

```zig
const win32 = winui.win32;

// fine-grained message control
const res = btn.base.send(win32.user32.BM.SETSTYLE, ...);

// custom window style
_ = win32.user32.SetWindowLongPtrW(
    win.handle, win32.user32.GWL.STYLE,
    @bitCast(@as(isize, 0)) | new_style,
);

// system DPI of the window's monitor, per-thread context
const dpi = win32.user32.GetDpiForWindow(win.handle);
_ = win32.user32.SetThreadDpiAwarenessContext(
    win32.user32.DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2,
);

```

Constants are grouped by prefix: `win32.user32.WM.COMMAND`, `.BS.AUTOCHECKBOX`, `.CB.RESETCONTENT`, `win32.comdlg32.OFN.FILEMUSTEXIST`...

### Universal UI Library Backend

The layer is designed for backend-agnostic abstractions:

* **Lifecycle and message pump are decoupled**: `App.runOnce(wait)` integrates into an external loop (a render loop or integration with other event sources) instead of a blocking `App.run`.
* **Geometry, layout, and events** are platform-independent—they can be shared across backends (Win32/Linux/WebView...) by replacing only `widget.zig`/`window.zig`/`app.zig`.
* **UTF-8 strings at the boundary**—a unified convention across backends.
* **Ownership model**: the window owns its controls and layout tree, and the application owns its windows; everything is freed predictably in `deinit`.

## Building and Integration

Locally (Zig 0.16):

```zig
// consumer's build.zig
const winui_dep = b.dependency("winui", .{ .target = target, .optimize = optimize });
exe.root_module.addImport("winui", winui_dep.module("winui"));

```

The package depends on the system libraries `user32 gdi32 comctl32 comdlg32 uxtheme dwmapi advapi32`—the library module links them automatically, so the consumer doesn't need to specify anything (see `build.zig`).

Demo, static library, and API check:

```sh
zig build -Dtarget=x86_64-windows   # -> zig-out/{lib/winui.a, bin/winui-demo.exe}
zig build test                      # pure logic unit tests (any host)
zig build -Dtarget=x86_64-windows api-check  # the entire public API compiles

```

## Status and Limitations v0.2.3

Implemented: windows, message classes, `WM_COMMAND` and `WM_NOTIFY` routing, 9 standard controls (including the ListView table and TreeView hierarchy), layout, menus + accelerators, context menus, `MessageBox`, file dialogs, fonts, DPI (PMv2), dark mode, timers, binary macros, and complete bindings for 8 DLLs (incl. the ListView/TreeView message set). Keyboard: Enter activates the default button (`Button.Options.is_default`), Tab/arrows navigate controls.

### Changelog

* **v0.2.3** — fixed Enter not activating the default button (a v0.2.2 regression that left the mechanism in place but inert): the `DM_GETDEFID` answer marker `DC.HASDEFID` in `win32.user32` was `0x1234`, while the SDK value (WinUser.h `#define DC_HASDEFID 0x534B`, cross-checked against the Wine, ReactOS, and mingw-w64 headers) is `0x534B`. `IsDialogMessage` compares the answer's HIWORD against the marker exactly — with the wrong value it treated the window as having no default button and silently dropped Enter (the key then fell through to `WM_COMMAND` with the reserved `IDOK` id, which nothing consumed). The DM/DC protocol (message numbers, marker value, and the `MAKELRESULT` word order) is now pinned by a unit test, like the `LVM`/`TVM` message numbers in v0.2.2.
* **v0.2.2** — fixed three demo-visible defects from v0.2.1: (1) `ListView` items were silently not inserted — `LVM_INSERTITEMW` in `win32.comctl32` was mistyped as `LVM_FIRST + 51` (that number is `LVM_GETITEMSPACING`); the correct SDK value is `LVM_FIRST + 77` (0x104D, the A→W offset for the text messages is +70); message numbers are now pinned by a unit test. (2) The "natural" size of item controls (Edit, ListBox, ListView, TreeView, ComboBox) was measured via the control's window text, which is unrelated to their content and usually empty — an empty `ListBox` collapsed to an ~8px strip (the "squashed event log"); now measured from the font line height (`Widget.measureLineHeight`). (3) Enter in an edit did not trigger the default button: a plain window (not a real dialog) needs `IsDialogMessage` in the pump plus a `DM_GETDEFID` answer — both are now part of `App.run`/`App.runOnce` and the window procedure (applies only to keyboard messages of winui windows; system dialogs are unaffected). Also added: `WM.KEYFIRST`/`KEYLAST`, `DM`/`DC` constants, `IsDialogMessageW`, `MAKELRESULT` bindings.
* **v0.2.1** — fixed a startup crash (segfault at the first `TreeView.insert`): the `TVI_ROOT`/`TVI_LAST`/`TVI_SORT` sentinel constants in `win32.comctl32` were 32-bit patterns; correct are sign-extended SDK values `-0x10000`/`-0xFFFE`/`-0xFFFD` (`TVI_FIRST` was correct). On real Windows comctl32 the wrong values are dereferenced as item pointers and terminate the process. Also: clamped a potential out-of-bounds in `ComboBox` width measurement.

Current version limitations (intentional, documented):

* 64-bit targets only (`GetWindowLongPtrW` does not exist in the 32-bit user32 export);
* no image lists: ListView/TreeView items are text-only (checkboxes are supported; icons can be added later via the raw `win32.comctl32` layer);
* GDI rendering (custom `onDraw`) is not included—the `win32.gdi32` layer allows implementing it on top;
* no high-level subclassing (`win32.comctl32.SetWindowSubclass` is available directly underneath);
* multi-selection in file dialogs is not supported (in lists it is);
* dark mode for combo boxes is partial (a Windows limitation itself for classic control drop-down lists).
