//! Demo winui application.
//!
//! Shows: a window with a client size and minimum size,
//! a menu with accelerators and checkboxes, a context menu,
//! controls (labels, an edit box with a placeholder, a checkbox,
//! a radio button group, a combo box, a list box),
//! a ListView table (columns, checkboxes, multi-selection) and a
//! TreeView hierarchy,
//! VBox/HBox layout with alignment and explicit sizes, file dialogs,
//! MessageBox, a timer, dark theme (DWM title bar + controls + CTLCOLOR),
//! window close confirmation (cancellable event), and DPI change handling.

const std = @import("std");
const winui = @import("winui");

const App = winui.App;
const Window = winui.Window;
const ClickEvent = winui.events.ClickEvent;
const ToggleEvent = winui.events.ToggleEvent;
const SelectionEvent = winui.events.SelectionEvent;
const SelectEvent = winui.events.SelectEvent;
const TextEvent = winui.events.TextEvent;
const CloseEvent = winui.events.CloseEvent;
const ResizeEvent = winui.events.ResizeEvent;
const TimerEvent = winui.events.TimerEvent;
const MenuEvent = winui.events.MenuEvent;
const ItemActivateEvent = winui.events.ItemActivateEvent;
const ItemCheckEvent = winui.events.ItemCheckEvent;
const ColumnClickEvent = winui.events.ColumnClickEvent;
const TreeSelectionEvent = winui.events.TreeSelectionEvent;
const TreeItemEvent = winui.events.TreeItemEvent;
const TreeExpandEvent = winui.events.TreeExpandEvent;

/// Menu item identifiers (passed in events).
const MenuId = struct {
    const open: u32 = 101;
    const save: u32 = 102;
    const exit: u32 = 103;
    const dark: u32 = 104;
    const about: u32 = 105;
    const clear: u32 = 106;
    const relayout: u32 = 107;
};

const Demo = struct {
    app: *App,
    window: *Window,
    name_edit: *winui.Edit,
    style_combo: *winui.ComboBox,
    events_list: *winui.ListBox,
    files_list: *winui.ListView,
    settings_tree: *winui.TreeView,
    status: *winui.Label,
    dark_check: *winui.CheckBox,
    timer_button: *winui.Button,
    view_menu: *winui.Menu,
    timer_on: bool = false,
    ticks: u32 = 0,
};

pub fn main(init: std.process.Init) !void {
    // Arena lives until the process exits - an ideal allocator for a GUI app
    const alloc = init.arena.allocator();

    const app = try App.init(alloc, .{});
    defer app.deinit();

    const window = try app.createWindow(.{
        .title = "winui - demo",
        .size = .{ .w = 760, .h = 520 },
        .min_size = .{ .w = 560, .h = 400 },
    });

    const d = try alloc.create(Demo);

    // -----------------------------------------------------------------
    // Controls
    // -----------------------------------------------------------------
    const lbl_name = try window.addLabel(
        .{ .text = "Name:" },
    );
    const name_edit = try window.addEdit(
        .{ .placeholder = "What is your name?" },
    );
    const greet_btn = try window.addButton(
        .{ .text = "Greet", .is_default = true },
    );

    const dark_check = try window.addCheckBox(.{
        .text = "Dark theme",
        .checked = window.is_dark,
    });
    const radio_m = try window.addRadio(
        .{
            .text = "M",
            .group_first = true,
            .checked = true,
        },
    );
    const radio_f = try window.addRadio(
        .{ .text = "F", .group_first = false },
    );

    const style_combo = try window.addComboBox(.{
        .items = &.{
            "Hi",
            "Hey",
            "Hello",
            "Greetings",
            "Guten Tag",
        },
        .selected = 0,
    });

    const events_lbl = try window.addLabel(
        .{ .text = "Event log:" },
    );
    const events_list = try window.addListBox(.{});

    // -----------------------------------------------------------------
    // Item views: TreeView + ListView
    // -----------------------------------------------------------------
    const settings_tree = try window.addTreeView(.{});
    const cat_general = settings_tree.insert(.{ .text = "General", .expanded = true });
    _ = settings_tree.insertChild(cat_general, "Startup");
    _ = settings_tree.insertChild(cat_general, "Notifications");
    const cat_appearance = settings_tree.insert(.{ .text = "Appearance", .expanded = true });
    _ = settings_tree.insertChild(cat_appearance, "Theme");
    _ = settings_tree.insertChild(cat_appearance, "Fonts");
    _ = settings_tree.insertChild(cat_appearance, "Colors");
    const cat_advanced = settings_tree.insert(.{ .text = "Advanced" });
    _ = settings_tree.insertChild(cat_advanced, "Hotkeys");

    const files_list = try window.addListView(.{
        .columns = &.{
            .{ .text = "Name", .width = 140 },
            .{ .text = "Type", .width = 90 },
            .{ .text = "Size", .width = 80, .alignment = .right },
        },
        .checkboxes = true,
    });
    const files = [_][3][]const u8{
        .{ "notes.txt", "Text", "2 KB" },
        .{ "report.docx", "Document", "148 KB" },
        .{ "photo.png", "Image", "3.1 MB" },
        .{ "archive.zip", "Archive", "402 KB" },
        .{ "source.zig", "Source", "17 KB" },
        .{ "music.mp3", "Audio", "5.4 MB" },
        .{ "table.xlsx", "Table", "89 KB" },
    };
    for (files) |row| {
        const idx = files_list.add(row[0]);
        if (idx >= 0) {
            files_list.setItemText(idx, 1, row[1]);
            files_list.setItemText(idx, 2, row[2]);
        }
    }
    if (files_list.itemCount() > 0) files_list.setChecked(0, true);

    const clear_btn = try window.addButton(
        .{ .text = "Clear log" },
    );
    const open_btn = try window.addButton(
        .{ .text = "Open file..." },
    );
    const timer_btn = try window.addButton(
        .{ .text = "Timer: off" },
    );

    const status = try window.addLabel(
        .{ .text = "Ready.", .ellipsis = true },
    );

    // -----------------------------------------------------------------
    // Layout
    // -----------------------------------------------------------------
    const root = try winui.layout.Box.create(
        alloc,
        .vertical,
        10,
        winui.Insets.all(12),
    );
    const row1 = try winui.layout.Box.create(
        alloc,
        .horizontal,
        8,
        .{},
    );
    const row2 = try winui.layout.Box.create(
        alloc,
        .horizontal,
        16,
        .{},
    );
    const explorer = try winui.layout.Box.create(
        alloc,
        .horizontal,
        10,
        .{},
    );
    const row3 = try winui.layout.Box.create(
        alloc,
        .horizontal,
        8,
        .{},
    );

    try row1.add(lbl_name, .{ .alignment = .center });
    try row1.add(name_edit, .{ .width = 220 });
    try row1.add(greet_btn, .{ .alignment = .center });

    try row2.add(dark_check, .{ .alignment = .center });
    try row2.add(radio_m, .{ .alignment = .center });
    try row2.add(radio_f, .{ .alignment = .center });
    try row2.add(
        style_combo,
        .{ .alignment = .center, .width = 170 },
    );

    // tree of settings + file table
    try explorer.add(settings_tree, .{ .width = 230 });
    try explorer.add(files_list, .{ .expand = true });

    try row3.add(clear_btn, .{ .alignment = .center });
    try row3.add(open_btn, .{ .alignment = .center });
    try row3.add(timer_btn, .{ .alignment = .center });

    try root.add(row1, .{});
    try root.add(row2, .{});
    try root.add(explorer, .{ .expand = true });
    try root.add(events_lbl, .{});
    try root.add(events_list, .{});
    try root.add(row3, .{});
    try root.add(status, .{});
    window.setRoot(root);

    // -----------------------------------------------------------------
    // Menu
    // -----------------------------------------------------------------
    const bar = try winui.MenuBar.create(alloc);
    const file_menu = try bar.dropdown("File");
    _ = try file_menu.item(.{
        .id = MenuId.open,
        .text = "Open...",
        .accel = .{ .ctrl = true, .key = 'O' },
        .onClick = .init(d, onOpen),
    });
    _ = try file_menu.item(.{
        .id = MenuId.save,
        .text = "Save as...",
        .accel = .{ .ctrl = true, .key = 'S' },
        .onClick = .init(d, onSave),
    });
    try file_menu.separator();
    _ = try file_menu.item(.{
        .id = MenuId.exit,
        .text = "Exit",
        .accel = .{ .alt = true, .key = 'X' },
        .onClick = .init(d, onExit),
    });

    const view_menu = try bar.dropdown("View");
    _ = try view_menu.item(.{
        .id = MenuId.dark,
        .text = "Dark theme",
        .checked = window.is_dark,
        .onClick = .init(d, onDark),
    });
    try view_menu.separator();
    _ = try view_menu.item(.{
        .id = MenuId.relayout,
        .text = "Recalculate layout",
        .onClick = .init(d, onRelayout),
    });

    const help_menu = try bar.dropdown("Help");
    _ = try help_menu.item(.{
        .id = MenuId.about,
        .text = "About",
        .accel = .{ .key = winui.win32.user32.VK.F1 },
        .onClick = .init(d, onAbout),
    });
    window.setMenuBar(bar);

    // -----------------------------------------------------------------
    // Context menu (right-click in client area)
    // -----------------------------------------------------------------
    const ctx_menu = try winui.Menu.create(alloc);
    _ = try ctx_menu.item(.{
        .id = MenuId.clear,
        .text = "Clear log",
        .onClick = .init(d, onClear),
    });
    _ = try ctx_menu.item(.{
        .id = MenuId.about,
        .text = "About",
        .onClick = .init(d, onAbout),
    });
    window.setContextMenu(ctx_menu);

    // -----------------------------------------------------------------
    // Handlers
    // -----------------------------------------------------------------
    greet_btn.onClick = .init(d, onGreet);
    dark_check.onToggle = .init(d, onDarkToggle);
    style_combo.onSelection = .init(d, onStyleSelected);
    events_list.onSelection = .init(d, onListSelected);
    settings_tree.onSelection = .init(d, onTreeSelected);
    settings_tree.onItemActivate = .init(d, onTreeActivate);
    settings_tree.onItemExpand = .init(d, onTreeExpand);
    files_list.onSelection = .init(d, onFileSelected);
    files_list.onItemActivate = .init(d, onFileActivate);
    files_list.onItemCheck = .init(d, onFileCheck);
    files_list.onColumnClick = .init(d, onFileColumn);
    clear_btn.onClick = .init(d, onClearBtn);
    open_btn.onClick = .init(d, onOpenBtn);
    timer_btn.onClick = .init(d, onTimerToggle);
    name_edit.onChange = .init(d, onNameChanged);
    radio_m.onSelect = .init(d, onRadio);
    radio_f.onSelect = .init(d, onRadio);
    window.on_close = .init(d, onClose);
    window.on_resize = .init(d, onResize);
    window.on_timer = .init(d, onTimer);

    d.* = .{
        .app = app,
        .window = window,
        .name_edit = name_edit,
        .style_combo = style_combo,
        .events_list = events_list,
        .files_list = files_list,
        .settings_tree = settings_tree,
        .status = status,
        .dark_check = dark_check,
        .timer_button = timer_btn,
        .view_menu = view_menu,
    };

    log(
        d,
        "Application started: version {s}, window DPI {d}",
        .{ winui.version, window.dpi },
    );
    app.run();
}

// ---------------------------------------------------------------------------
// Handlers
// ---------------------------------------------------------------------------

fn onGreet(d: *Demo, e: *ClickEvent) void {
    _ = e;
    const alloc = d.app.alloc;
    const name = d.name_edit.text(alloc) catch "";
    defer alloc.free(name);
    const style = d.style_combo.itemText(
        alloc,
        d.style_combo.selected(),
    ) catch "";
    defer alloc.free(style);
    if (name.len == 0) {
        winui.MessageBox.alert(
            d.window,
            "Please enter a name first!",
            "winui",
        );
        d.name_edit.base.focus();
        return;
    }
    const msg = std.fmt.allocPrint(
        alloc,
        "{s}, {s}! Nice to meet you.",
        .{ style, name },
    ) catch return;
    winui.MessageBox.alert(d.window, msg, "winui");
    log(d, "greeting: {s}", .{msg});
}

fn onOpen(d: *Demo, e: *MenuEvent) void {
    _ = e;
    openFile(d);
}

fn onOpenBtn(d: *Demo, e: *ClickEvent) void {
    _ = e;
    openFile(d);
}

fn openFile(d: *Demo) void {
    const path = winui.FileDialog.pickOpen(
        d.app.alloc,
        d.window,
        .{
            .title = "Open file",
            .filters = &.{
                .{
                    .name = "Text files",
                    .pattern = "*.txt;*.log;*.md",
                },
                .{
                    .name = "All files",
                    .pattern = "*.*",
                },
            },
        },
    ) catch null;
    if (path) |p| {
        log(d, "opened file: {s}", .{p});
    } else {
        log(d, "file open cancelled", .{});
    }
}

fn onSave(d: *Demo, e: *MenuEvent) void {
    _ = e;
    saveFile(d);
}

fn saveFile(d: *Demo) void {
    const path = winui.FileDialog.pickSave(
        d.app.alloc,
        d.window,
        .{
            .title = "Save file",
            .initial_name = "untitled.txt",
            .default_ext = "txt",
        },
    ) catch null;
    if (path) |p| {
        log(d, "saving to: {s}", .{p});
    } else {
        log(d, "save cancelled", .{});
    }
}

fn onExit(d: *Demo, e: *MenuEvent) void {
    _ = e;
    d.window.close();
}

fn onAbout(d: *Demo, e: *MenuEvent) void {
    _ = e;
    const msg = std.fmt.allocPrint(
        d.app.alloc,
        "winui {s} - native Windows UI in Zig 0.16.\n" ++
            "Two API layers: idiomatic high-level and raw win32.\n" ++
            "Window DPI: {d}. Controls in window: {d}.",
        .{ winui.version, d.window.dpi, d.window.children.items.len },
    ) catch return;
    winui.MessageBox.alert(d.window, msg, "About");
}

fn onClear(d: *Demo, e: *MenuEvent) void {
    _ = e;
    clearLog(d);
}

fn onClearBtn(d: *Demo, e: *ClickEvent) void {
    _ = e;
    clearLog(d);
}

fn clearLog(d: *Demo) void {
    d.events_list.clear();
    d.status.setText("Log cleared.");
}

fn onDarkToggle(d: *Demo, e: *ToggleEvent) void {
    setDark(d, e.checked);
}

fn onDark(d: *Demo, e: *MenuEvent) void {
    _ = e;
    setDark(d, !d.window.is_dark);
}

fn setDark(d: *Demo, dark: bool) void {
    d.window.applyTheme(dark);
    d.dark_check.setChecked(dark);
    d.view_menu.check(MenuId.dark, dark);
    log(d, "theme: {s}", .{if (dark) "dark" else "light"});
}

fn onRelayout(d: *Demo, e: *MenuEvent) void {
    _ = e;
    d.window.relayout();
    log(d, "layout recalculated", .{});
}

fn onTimerToggle(d: *Demo, e: *ClickEvent) void {
    _ = e;
    d.timer_on = !d.timer_on;
    if (d.timer_on) {
        d.window.addTimer(1, 1000);
        d.timer_button.setText("Timer: on");
    } else {
        d.window.removeTimer(1);
        d.timer_button.setText("Timer: off");
    }
    d.status.setText(
        if (d.timer_on) "Timer started (1 s)." else "Timer stopped.",
    );
}

fn onTimer(d: *Demo, e: *TimerEvent) void {
    if (e.id != 1) return;
    d.ticks += 1;
    var buf: [64]u8 = undefined;
    const s = std.fmt.bufPrint(
        &buf,
        "Timer ticks: {d}",
        .{d.ticks},
    ) catch return;
    d.status.setText(s);
}

fn onClose(d: *Demo, e: *CloseEvent) void {
    const n = d.events_list.count();
    if (n == 0) return; // close silently
    const msg = std.fmt.allocPrint(
        d.app.alloc,
        "There are {d} events in the log. Are you sure you want to quit?",
        .{n},
    ) catch return;
    if (!winui.MessageBox.confirm(
        d.window,
        msg,
        "Confirmation",
    )) {
        e.cancelled = true; // CANCEL close - demonstrating a mutable event
        log(d, "close cancelled by user", .{});
    }
}

fn onResize(d: *Demo, e: *ResizeEvent) void {
    var buf: [64]u8 = undefined;
    const s = std.fmt.bufPrint(
        &buf,
        "Size: {d} x {d}",
        .{ e.new_size.w, e.new_size.h },
    ) catch return;
    d.status.setText(s);
}

fn onNameChanged(d: *Demo, e: *TextEvent) void {
    _ = e;
    d.status.setText("Typing name... (Enter - \"Greet\")");
}

fn onRadio(d: *Demo, e: *SelectEvent) void {
    log(d, "radio button #{d} selected", .{e.source.id});
}

fn onStyleSelected(d: *Demo, e: *SelectionEvent) void {
    log(d, "greeting style: {s}", .{e.text()});
}

fn onListSelected(d: *Demo, e: *SelectionEvent) void {
    log(d, "selected log row #{d}", .{e.index + 1});
}

fn onTreeSelected(d: *Demo, e: *TreeSelectionEvent) void {
    log(d, "settings: {s}", .{e.text()});
}

fn onTreeActivate(d: *Demo, e: *TreeItemEvent) void {
    _ = e;
    log(d, "settings: item activated (double-click)", .{});
}

fn onTreeExpand(d: *Demo, e: *TreeExpandEvent) void {
    const action = if (e.expanded) "expanded" else "collapsed";
    if (d.settings_tree.itemText(d.app.alloc, e.item orelse return) catch null) |txt| {
        defer d.app.alloc.free(txt);
        log(d, "settings: {s} ({s})", .{ txt, action });
    }
}

fn onFileSelected(d: *Demo, e: *SelectionEvent) void {
    _ = e;
    log(
        d,
        "files: selected {d} item(s)",
        .{d.files_list.selectedCount()},
    );
}

fn onFileActivate(d: *Demo, e: *ItemActivateEvent) void {
    if (e.index < 0) return;
    const name = d.files_list.itemText(
        d.app.alloc,
        e.index,
        0,
    ) catch return;
    defer d.app.alloc.free(name);
    log(d, "files: open {s}", .{name});
}

fn onFileCheck(d: *Demo, e: *ItemCheckEvent) void {
    log(
        d,
        "files: #{d} {s}",
        .{ e.index + 1, if (e.checked) "checked" else "unchecked" },
    );
}

fn onFileColumn(d: *Demo, e: *ColumnClickEvent) void {
    log(d, "files: sort by column #{d}", .{e.column + 1});
}

/// Appends a line to the log and scrolls the list to it.
fn log(d: *Demo, comptime fmt: []const u8, args: anytype) void {
    const text = std.fmt.allocPrint(
        d.app.alloc,
        fmt,
        args,
    ) catch return;
    const index = d.events_list.add(text);
    if (index >= 0) d.events_list.select(index);
}
