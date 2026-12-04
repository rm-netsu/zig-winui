//! Menus: main menu bar (MenuBar), dropdown and context menus,
//! checkboxes, separators, hotkeys (accelerators).
//!
//! Item IDs: user-defined (`ItemOptions.id`) or automatic (starting from 1000).
//! Accelerators are built from `AccelSpec` specifications when attaching
//! the menu to a window (window.setMenuBar) and are wired into the message loop
//! automatically.

const std = @import("std");
const win32 = @import("win32/win32.zig");
const errors = @import("errors.zig");
const events = @import("events.zig");
const strings = @import("strings.zig");
const window_mod = @import("window.zig");

/// Hotkey specification for a menu item.
pub const AccelSpec = struct {
    ctrl: bool = false,
    alt: bool = false,
    shift: bool = false,
    /// Virtual key code (`win32.user32.VK.*`, literals 'A'..'Z', '0'..'9').
    key: u16 = 0,
};

pub const ItemOptions = struct {
    /// Item ID (passed in MenuEvent.id); 0 - assign automatically.
    id: u32 = 0,
    text: []const u8 = "",
    checked: bool = false,
    enabled: bool = true,
    accel: ?AccelSpec = null,
    onClick: events.Handler(events.MenuEvent) = .none,
};

/// Counter for automatic IDs (GUI thread).
var next_auto_id: u32 = 1000;

fn nextId() u32 {
    const id = next_auto_id;
    next_auto_id += 1;
    return id;
}

pub const MenuItem = struct {
    id: u32,
    /// Item text (owned by the menu, UTF-8).
    text: []u8,
    checked: bool,
    enabled: bool,
    accel: ?AccelSpec = null,
    onClick: events.Handler(events.MenuEvent) = .none,
    /// Submenu (for MenuBar header items).
    sub: ?*Menu = null,
};

pub const Menu = struct {
    alloc: std.mem.Allocator,
    hmenu: win32.HMENU,
    items: std.ArrayList(MenuItem) = .empty,

    /// Creates a popup menu (CreatePopupMenu).
    pub fn create(alloc: std.mem.Allocator) errors.Error!*Menu {
        const hmenu = win32.user32.CreatePopupMenu() orelse
            return error.MenuCreationFailed;
        const self = alloc.create(Menu) catch return error.OutOfMemory;
        self.* = .{ .alloc = alloc, .hmenu = hmenu };
        return self;
    }

    /// Adds an item; returns it (for setting onClick, etc.).
    pub fn item(self: *Menu, opts: ItemOptions) errors.Error!*MenuItem {
        const id = if (opts.id != 0) opts.id else nextId();
        var flags: win32.DWORD = win32.user32.MF.STRING;
        if (opts.checked) flags |= win32.user32.MF.CHECKED;
        if (!opts.enabled) flags |= win32.user32.MF.GRAYED;

        // text is owned by the item
        const text_owned = self.alloc.dupe(u8, opts.text) catch
            return error.OutOfMemory;
        errdefer self.alloc.free(text_owned);

        var buf: [256]u16 = undefined;
        if (strings.toUtf16Buf(text_owned, &buf)) |w| {
            const ok = win32.boolOf(
                win32.user32.AppendMenuW(
                    self.hmenu,
                    flags,
                    id,
                    w.ptr,
                ),
            );
            if (!ok) return error.MenuCreationFailed;
        } else {
            return error.InvalidUnicode;
        }

        self.items.append(self.alloc, .{
            .id = id,
            .text = text_owned,
            .checked = opts.checked,
            .enabled = opts.enabled,
            .accel = opts.accel,
            .onClick = opts.onClick,
        }) catch return error.OutOfMemory;
        return &self.items.items[self.items.items.len - 1];
    }

    /// Separator.
    pub fn separator(self: *Menu) errors.Error!void {
        const ok = win32.boolOf(
            win32.user32.AppendMenuW(
                self.hmenu,
                win32.user32.MF.SEPARATOR,
                0,
                null,
            ),
        );
        if (!ok) return error.MenuCreationFailed;
    }

    /// Check/uncheck an item.
    pub fn check(self: *Menu, id: u32, on: bool) void {
        const flag: win32.DWORD = if (on)
            win32.user32.MF.CHECKED | win32.user32.MF.BYCOMMAND
        else
            win32.user32.MF.UNCHECKED | win32.user32.MF.BYCOMMAND;
        _ = win32.user32.CheckMenuItem(
            self.hmenu,
            id,
            flag,
        );
        for (self.items.items) |*it| {
            if (it.id == id) it.checked = on;
        }
    }

    /// Enable/disable (gray out) an item.
    pub fn enable(self: *Menu, id: u32, on: bool) void {
        const flag: win32.DWORD = if (on)
            win32.user32.MF.ENABLED | win32.user32.MF.BYCOMMAND
        else
            win32.user32.MF.GRAYED | win32.user32.MF.BYCOMMAND;
        _ = win32.user32.EnableMenuItem(
            self.hmenu,
            id,
            flag,
        );
        for (self.items.items) |*it| {
            if (it.id == id) it.enabled = on;
        }
    }

    /// Finds an item by ID (including nested submenus).
    pub fn find(self: *Menu, id: u32) ?*MenuItem {
        for (self.items.items) |*it| {
            if (it.id == id) return it;
            if (it.sub) |sub| {
                if (sub.find(id)) |found| return found;
            }
        }
        return null;
    }

    /// Displays as a context menu at a point (screen coordinates).
    /// The selected item is dispatched as a standard menu command.
    pub fn showAt(
        self: *Menu,
        window: *window_mod.Window,
        x: i32,
        y: i32,
    ) void {
        const cmd = win32.user32.TrackPopupMenu(
            self.hmenu,
            win32.user32.TPM.RETURNCMD | win32.user32.TPM.RIGHTBUTTON |
                win32.user32.TPM.LEFTALIGN | win32.user32.TPM.TOPALIGN,
            x,
            y,
            0,
            window.handle,
            null,
        );
        const id: i32 = @intCast(cmd); // BOOL carries the selected ID with TPM_RETURNCMD
        if (id > 0) window.dispatchMenuCommand(@intCast(id));
    }

    /// Recursively frees items, submenus, and the object itself.
    /// The Win32 handle is destroyed only when `destroy_handle = true`
    /// (root MenuBar or standalone context menu); nested HMENUs
    /// are destroyed automatically by the root's DestroyMenu.
    pub fn deinit(self: *Menu, destroy_handle: bool) void {
        for (self.items.items) |it| {
            self.alloc.free(it.text);
            if (it.sub) |sub| sub.deinit(false);
        }
        self.items.deinit(self.alloc);
        if (destroy_handle) _ = win32.user32.DestroyMenu(self.hmenu);
        self.alloc.destroy(self);
    }
};

/// Main menu bar of a window.
pub const MenuBar = struct {
    alloc: std.mem.Allocator,
    /// Root menu (CreateMenu).
    menu: *Menu,

    pub fn create(alloc: std.mem.Allocator) errors.Error!*MenuBar {
        const hmenu = win32.user32.CreateMenu() orelse
            return error.MenuCreationFailed;
        const menu = alloc.create(Menu) catch return error.OutOfMemory;
        menu.* = .{ .alloc = alloc, .hmenu = hmenu };
        const self = alloc.create(MenuBar) catch
            return error.OutOfMemory;
        self.* = .{ .alloc = alloc, .menu = menu };
        return self;
    }

    /// Adds a dropdown menu (a header in the menu bar); populate it
    /// via item()/separator() on the returned Menu.
    pub fn dropdown(self: *MenuBar, title: []const u8) errors.Error!*Menu {
        const sub = try Menu.create(self.alloc);
        errdefer sub.deinit(false);

        const text_owned = self.alloc.dupe(u8, title) catch
            return error.OutOfMemory;
        errdefer self.alloc.free(text_owned);

        var buf: [128]u16 = undefined;
        if (strings.toUtf16Buf(text_owned, &buf)) |w| {
            const ok = win32.boolOf(win32.user32.AppendMenuW(
                self.menu.hmenu,
                win32.user32.MF.POPUP,
                @intFromPtr(sub.hmenu),
                w.ptr,
            ));
            if (!ok) return error.MenuCreationFailed;
        } else return error.InvalidUnicode;

        // header item in the root's items (id 0 - not referenced)
        self.menu.items.append(self.alloc, .{
            .id = 0,
            .text = text_owned,
            .checked = false,
            .enabled = true,
            .sub = sub,
        }) catch return error.OutOfMemory;
        return sub;
    }

    /// Builds an accelerator table from all items with an AccelSpec.
    /// null - no accelerators present.
    pub fn buildAccelTable(self: *MenuBar) ?win32.HACCEL {
        var accels: std.ArrayList(win32.user32.ACCEL) = .empty;
        defer accels.deinit(self.alloc);

        collectAccelsRecursive(self.menu, &accels) catch return null;
        if (accels.items.len == 0) return null;
        const table = win32.user32.CreateAcceleratorTableW(
            accels.items.ptr,
            @intCast(accels.items.len),
        );
        return table;
    }

    pub fn deinit(self: *MenuBar) void {
        self.menu.deinit(true);
        self.alloc.destroy(self);
    }
};

fn collectAccelsRecursive(
    menu: *Menu,
    list: *std.ArrayList(win32.user32.ACCEL),
) errors.Error!void {
    for (menu.items.items) |it| {
        if (it.accel) |a| {
            var virt: u8 = win32.user32.FVIRT.VIRTKEY;
            if (a.ctrl) virt |= win32.user32.FVIRT.CONTROL;
            if (a.alt) virt |= win32.user32.FVIRT.ALT;
            if (a.shift) virt |= win32.user32.FVIRT.SHIFT;
            list.append(
                menu.alloc,
                .{
                    .fVirt = virt,
                    .key = a.key,
                    .cmd = @intCast(it.id),
                },
            ) catch
                return error.OutOfMemory;
        }
        if (it.sub) |sub|
            try collectAccelsRecursive(sub, list);
    }
}
