//! ListView (Win32 "SysListView32", comctl32): table (report view)
//! or icon/list views with columns, multi-selection, and checkboxes.
//!
//! Communicates with the parent window via WM_NOTIFY (the notification
//! codes and structures are in `win32.comctl32`).
//! Dark mode: uxtheme (DarkMode_Explorer) + LVM_SETBKCOLOR /
//! LVM_SETTEXTCOLOR / LVM_SETTEXTBKCOLOR.

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");
const strings = @import("../strings.zig");
const dpi = @import("../dpi.zig");

const comctl = win32.comctl32;

pub const ListView = struct {
    base: widget.Widget,

    /// Fires on each change of item selection (including deselection):
    /// `index` - the item whose state changed, the actual state can be
    /// queried via `isSelected`/`selectedIndices`.
    onSelection: events.Handler(events.SelectionEvent) = .none,
    /// Double-click / Enter on an item.
    onItemActivate: events.Handler(events.ItemActivateEvent) = .none,
    /// Toggle of an item checkbox (with `.checkboxes = true`).
    onItemCheck: events.Handler(events.ItemCheckEvent) = .none,
    /// Click on a column header (report view).
    onColumnClick: events.Handler(events.ColumnClickEvent) = .none,

    /// Number of columns added through `addColumn` (for insertion).
    column_count: i32 = 0,

    // -----------------------------------------------------------------------
    // Options
    // -----------------------------------------------------------------------

    pub const View = enum {
        /// Table with columns.
        details,
        /// Large icons (without image lists - text only).
        icons,
        /// Small icons (without image lists - text only).
        small_icons,
        /// Plain list.
        list,
    };

    pub const ColumnAlign = enum { left, center, right };

    /// Column (report view). The width is set in 96-DPI logical
    /// pixels and scales with the window DPI.
    pub const Column = struct {
        text: []const u8,
        width: i32 = 110,
        alignment: ColumnAlign = .left,
    };

    pub const Options = struct {
        view: View = .details,
        columns: []const Column = &.{},
        /// Checkboxes in the first column (LVS_EX_CHECKBOXES).
        checkboxes: bool = false,
        /// Grid lines (report view only).
        grid_lines: bool = true,
        /// Select the row entirely (report view only).
        full_row_select: bool = true,
        /// Multi-selection; false - a single item.
        multi_select: bool = true,
        /// Show selection even without focus.
        show_selection_always: bool = true,
        enabled: bool = true,
        visible: bool = true,
    };

    // -----------------------------------------------------------------------
    // Creation
    // -----------------------------------------------------------------------

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*ListView {
        var style: win32.DWORD = switch (opts.view) {
            .details => comctl.LVS.REPORT,
            .icons => comctl.LVS.ICON,
            .small_icons => comctl.LVS.SMALLICON,
            .list => comctl.LVS.LIST,
        };
        if (!opts.multi_select) style |= comctl.LVS.SINGLESEL;
        if (opts.show_selection_always) style |= comctl.LVS.SHOWSELALWAYS;

        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.listview,
                .style = style,
                .ex_style = win32.user32.WS_EX.CLIENTEDGE,
            },
            win32.user32.WS.TABSTOP,
        );

        const self = window.alloc.create(
            ListView,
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

        // extended styles (a single LVM_SETEXTENDEDLISTVIEWSTYLE call)
        var ex: win32.DWORD = comctl.LVS_EX.DOUBLEBUFFER;
        if (opts.view == .details) {
            if (opts.grid_lines) ex |= comctl.LVS_EX.GRIDLINES;
            if (opts.full_row_select) ex |= comctl.LVS_EX.FULLROWSELECT;
        }
        if (opts.checkboxes) ex |= comctl.LVS_EX.CHECKBOXES;
        _ = self.base.send(
            comctl.LVM.SETEXTENDEDLISTVIEWSTYLE,
            0xFFFF_FFFF,
            ex,
        );

        // colors of the current window theme
        applyThemeFn(&self.base, window.is_dark);

        for (opts.columns) |c| _ = self.addColumn(c);
        if (!opts.enabled) self.base.setEnabled(false);
        if (!opts.visible) self.base.setVisible(false);
        return self;
    }

    // -----------------------------------------------------------------------
    // Columns (report view)
    // -----------------------------------------------------------------------

    /// Adds a column; returns its index or -1.
    pub fn addColumn(self: *ListView, col: Column) i32 {
        var buf: [256]u16 = undefined;
        const w = strings.toUtf16Buf(col.text, &buf) orelse return -1;
        var lvc = comctl.LVCOLUMNW{
            .mask = comctl.LVCF.FMT |
                comctl.LVCF.WIDTH |
                comctl.LVCF.TEXT,
            .fmt = switch (col.alignment) {
                .left => comctl.LVCFMT.LEFT,
                .center => comctl.LVCFMT.CENTER,
                .right => comctl.LVCFMT.RIGHT,
            },
            .cx = dpi.scaleFrom96(col.width, self.base.window.dpi),
            .pszText = w.ptr,
        };
        const res = self.base.send(
            comctl.LVM.INSERTCOLUMNW,
            @intCast(self.column_count),
            @bitCast(@intFromPtr(&lvc)),
        );
        if (res < 0) return -1;
        self.column_count += 1;
        return self.column_count - 1;
    }

    // -----------------------------------------------------------------------
    // Items
    // -----------------------------------------------------------------------

    /// Appends an item (the text of the first column); returns the index.
    pub fn add(self: *ListView, text: []const u8) i32 {
        return self.addWithParam(text, 0);
    }

    /// Appends an item with user data (lParam); returns the index.
    pub fn addWithParam(
        self: *ListView,
        text: []const u8,
        user_data: isize,
    ) i32 {
        var buf: [512]u16 = undefined;
        const w = strings.toUtf16Buf(text, &buf) orelse return -1;
        var lvi = comctl.LVITEMW{
            .mask = comctl.LVIF.TEXT | comctl.LVIF.PARAM,
            .iItem = @intCast(self.itemCount()),
            .pszText = w.ptr,
            .lParam = @bitCast(user_data),
        };
        const res = self.base.send(
            comctl.LVM.INSERTITEMW,
            0,
            @bitCast(@intFromPtr(&lvi)),
        );
        return @intCast(res);
    }

    /// Sets the text of a cell (column 0 - the item itself).
    pub fn setItemText(
        self: *ListView,
        index: i32,
        column: i32,
        text: []const u8,
    ) void {
        var buf: [512]u16 = undefined;
        const w = strings.toUtf16Buf(text, &buf) orelse return;
        var lvi = comctl.LVITEMW{
            .mask = comctl.LVIF.TEXT,
            .iItem = index,
            .iSubItem = column,
            .pszText = w.ptr,
        };
        _ = self.base.send(
            comctl.LVM.SETITEMTEXTW,
            @bitCast(@as(isize, index)),
            @bitCast(@intFromPtr(&lvi)),
        );
    }

    /// Reads the text of a cell (allocated).
    pub fn itemText(
        self: *const ListView,
        alloc: std.mem.Allocator,
        index: i32,
        column: i32,
    ) errors.Error![]u8 {
        var wide: [512]u16 = undefined;
        var lvi = comctl.LVITEMW{
            .mask = comctl.LVIF.TEXT,
            .iItem = index,
            .iSubItem = column,
            .pszText = @ptrCast(&wide),
            .cchTextMax = @intCast(wide.len),
        };
        const res = self.base.send(
            comctl.LVM.GETITEMTEXTW,
            @bitCast(@as(isize, index)),
            @bitCast(@intFromPtr(&lvi)),
        );
        if (res <= 0) return alloc.alloc(u8, 0) catch error.OutOfMemory;
        const n: usize = @intCast(
            @min(res, @as(win32.LRESULT, @intCast(wide.len))),
        );
        return strings.fromUtf16Alloc(alloc, wide[0..n]);
    }

    /// User data (lParam) of an item.
    pub fn param(self: *const ListView, index: i32) isize {
        var lvi = comctl.LVITEMW{
            .mask = comctl.LVIF.PARAM,
            .iItem = index,
        };
        const ok = self.base.send(
            comctl.LVM.GETITEMW,
            0,
            @bitCast(@intFromPtr(&lvi)),
        );
        if (ok != 1) return 0; // FALSE
        return @bitCast(lvi.lParam);
    }

    /// Number of items.
    pub fn itemCount(self: *const ListView) u32 {
        const res = self.base.send(comctl.LVM.GETITEMCOUNT, 0, 0);
        return if (res > 0) @intCast(res) else 0;
    }

    /// Removes the item at index.
    pub fn removeAt(self: *ListView, index: i32) void {
        _ = self.base.send(
            comctl.LVM.DELETEITEM,
            @bitCast(@as(isize, index)),
            0,
        );
    }

    /// Removes all items.
    pub fn clear(self: *ListView) void {
        _ = self.base.send(comctl.LVM.DELETEALLITEMS, 0, 0);
    }

    // -----------------------------------------------------------------------
    // Selection
    // -----------------------------------------------------------------------

    /// Index of the selected item (the first one in multi-selection),
    /// or -1.
    pub fn selected(self: *const ListView) i32 {
        const res = self.base.send(
            comctl.LVM.GETNEXTITEM,
            @bitCast(@as(isize, -1)),
            comctl.LVNI.SELECTED,
        );
        return @intCast(res);
    }

    /// Number of selected items.
    pub fn selectedCount(self: *const ListView) u32 {
        const res = self.base.send(
            comctl.LVM.GETSELECTEDCOUNT,
            0,
            0,
        );
        return if (res > 0) @intCast(res) else 0;
    }

    /// Is the item selected?
    pub fn isSelected(self: *const ListView, index: i32) bool {
        const res = self.base.send(
            comctl.LVM.GETITEMSTATE,
            @bitCast(@as(isize, index)),
            comctl.LVIS.SELECTED,
        );
        return (res & comctl.LVIS.SELECTED) != 0;
    }

    /// Indices of all selected items (allocated).
    pub fn selectedIndices(
        self: *const ListView,
        alloc: std.mem.Allocator,
    ) errors.Error![]u32 {
        var list: std.ArrayList(u32) = .empty;
        defer list.deinit(alloc);
        var i: i32 = -1;
        while (true) {
            const res = self.base.send(
                comctl.LVM.GETNEXTITEM,
                @bitCast(@as(isize, i)),
                comctl.LVNI.SELECTED,
            );
            if (res < 0) break;
            i = @intCast(res);
            list.append(alloc, @intCast(i)) catch
                return error.OutOfMemory;
        }
        return list.toOwnedSlice(alloc) catch error.OutOfMemory;
    }

    /// Selects an item (removing the selection from the others) and
    /// scrolls to it.
    pub fn select(self: *ListView, index: i32) void {
        self.deselectAll();
        self.setItemState(index, comctl.LVIS.SELECTED | comctl.LVIS.FOCUSED);
        self.ensureVisible(index, false);
    }

    /// Removes the selection from all items.
    pub fn deselectAll(self: *ListView) void {
        var lvi = comctl.LVITEMW{
            .stateMask = comctl.LVIS.SELECTED,
            .state = 0,
        };
        _ = self.base.send(
            comctl.LVM.SETITEMSTATE,
            @bitCast(@as(isize, -1)), // all items
            @bitCast(@intFromPtr(&lvi)),
        );
    }

    /// Scrolls so the item becomes visible. `partial_ok` - it is enough
    /// for the item to be partially visible.
    pub fn ensureVisible(self: *ListView, index: i32, partial_ok: bool) void {
        _ = self.base.send(
            comctl.LVM.ENSUREVISIBLE,
            @bitCast(@as(isize, index)),
            @intFromBool(partial_ok),
        );
    }

    // -----------------------------------------------------------------------
    // Checkboxes (LVS_EX_CHECKBOXES)
    // -----------------------------------------------------------------------

    /// Checkbox state of an item (with `.checkboxes = true`).
    pub fn isChecked(self: *const ListView, index: i32) bool {
        const res = self.base.send(
            comctl.LVM.GETITEMSTATE,
            @bitCast(@as(isize, index)),
            comctl.LVIS.STATEIMAGEMASK,
        );
        return comctl.STATEIMAGEMASKTOINDEX(
            @intCast(res),
        ) == 2;
    }

    /// Sets the checkbox state of an item.
    pub fn setChecked(self: *ListView, index: i32, checked: bool) void {
        self.setItemStateMask(
            index,
            comctl.LVIS.STATEIMAGEMASK,
            comctl.INDEXTOSTATEIMAGEMASK(if (checked) 2 else 1),
        );
    }

    // -----------------------------------------------------------------------
    // Internal helpers
    // -----------------------------------------------------------------------

    fn setItemState(self: *ListView, index: i32, state: win32.UINT) void {
        self.setItemStateMask(index, state, state);
    }

    fn setItemStateMask(
        self: *ListView,
        index: i32,
        state_mask: win32.UINT,
        state: win32.UINT,
    ) void {
        var lvi = comctl.LVITEMW{
            .stateMask = state_mask,
            .state = state,
        };
        _ = self.base.send(
            comctl.LVM.SETITEMSTATE,
            @bitCast(@as(isize, index)),
            @bitCast(@intFromPtr(&lvi)),
        );
    }

    /// Fills event text with the text of column 0 of the item.
    fn fillEventText(
        w: *widget.Widget,
        index: i32,
        ev: *events.SelectionEvent,
    ) void {
        if (index < 0) return;
        var wide: [512]u16 = undefined;
        var lvi = comctl.LVITEMW{
            .mask = comctl.LVIF.TEXT,
            .iItem = index,
            .pszText = @ptrCast(&wide),
            .cchTextMax = @intCast(wide.len),
        };
        const res = w.send(
            comctl.LVM.GETITEMTEXTW,
            @bitCast(@as(isize, index)),
            @bitCast(@intFromPtr(&lvi)),
        );
        if (res <= 0) return;
        const n: usize = @intCast(
            @min(res, @as(win32.LRESULT, @intCast(wide.len))),
        );
        if (strings.fromUtf16Buf(
            wide[0..n],
            &ev.text_buf,
        )) |utf8| {
            ev.text_len = utf8.len;
        }
    }

    // -----------------------------------------------------------------------
    // Notifications (WM_NOTIFY)
    // -----------------------------------------------------------------------

    fn notifyFn(
        w: *widget.Widget,
        hdr: *const comctl.NMHDR,
    ) win32.LRESULT {
        const self: *ListView = @fieldParentPtr("base", w);
        switch (hdr.code) {
            comctl.LVN.ITEMCHANGED => {
                const nm: *const comctl.NMLISTVIEW =
                    @ptrCast(@alignCast(hdr));
                if ((nm.uChanged & comctl.LVIF.STATE) == 0) return 0;
                const changed = nm.uNewState ^ nm.uOldState;
                if ((changed & comctl.LVIS.SELECTED) != 0) {
                    var ev = events.SelectionEvent{
                        .source = w,
                        .index = nm.iItem,
                    };
                    if ((nm.uNewState & comctl.LVIS.SELECTED) != 0) {
                        fillEventText(w, nm.iItem, &ev);
                    }
                    self.onSelection.call(&ev);
                }
                if ((changed & comctl.LVIS.STATEIMAGEMASK) != 0) {
                    var cev = events.ItemCheckEvent{
                        .source = w,
                        .index = nm.iItem,
                        .checked = comctl.STATEIMAGEMASKTOINDEX(
                            nm.uNewState,
                        ) == 2,
                    };
                    self.onItemCheck.call(&cev);
                }
                return 0;
            },

            comctl.LVN.ITEMACTIVATE, comctl.NM.DBLCLK => {
                var index: i32 = self.selected();
                if (hdr.code == comctl.NM.DBLCLK) {
                    const nm: *const comctl.NMITEMACTIVATE =
                        @ptrCast(@alignCast(hdr));
                    index = nm.iItem;
                }
                var ev = events.ItemActivateEvent{
                    .source = w,
                    .index = index,
                };
                self.onItemActivate.call(&ev);
                return 0;
            },

            comctl.LVN.COLUMNCLICK => {
                const nm: *const comctl.NMLISTVIEW =
                    @ptrCast(@alignCast(hdr));
                var ev = events.ColumnClickEvent{
                    .source = w,
                    .column = nm.iSubItem,
                };
                self.onColumnClick.call(&ev);
                return 0;
            },

            else => return 0,
        }
    }

    // -----------------------------------------------------------------------
    // Theme
    // -----------------------------------------------------------------------

    /// Sets the colors of the ListView to the current window palette
    /// (called by the window when the theme changes).
    fn applyThemeFn(w: *widget.Widget, dark: bool) void {
        _ = dark;
        const pal = w.window.currentPalette();
        _ = w.send(
            comctl.LVM.SETBKCOLOR,
            0,
            colorRef(pal.window_bg),
        );
        _ = w.send(
            comctl.LVM.SETTEXTCOLOR,
            0,
            colorRef(pal.text),
        );
        _ = w.send(
            comctl.LVM.SETTEXTBKCOLOR,
            0,
            colorRef(pal.control_bg),
        );
        _ = w.invalidate();
    }

    /// COLORREF -> LPARAM for color messages.
    fn colorRef(c: win32.COLORREF) win32.LPARAM {
        return @bitCast(@as(isize, @as(i32, @bitCast(c))));
    }

    // -----------------------------------------------------------------------
    // VTable
    // -----------------------------------------------------------------------

    fn dispatch(w: *widget.Widget, notification: win32.UINT) void {
        _ = w;
        _ = notification;
    }

    fn deinitFn(w: *widget.Widget) void {
        const self: *ListView = @fieldParentPtr("base", w);
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        // "natural" size: ~6 font lines + header (the control's window
        // text is unrelated to the items - measure the font line itself)
        const line = w.measureLineHeight();
        return .{ .w = 240, .h = line * 6 + line + 10 };
    }

    const vtable = widget.Widget.VTable{
        .kind = .listview,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
        .notify = notifyFn,
        .applyTheme = applyThemeFn,
    };
};
