//! TreeView (Win32 "SysTreeView32", comctl32): hierarchical item view.
//!
//! Communicates with the parent window via WM_NOTIFY (codes and
//! structures are in `win32.comctl32`). Items are identified by the
//! `ItemHandle` handles returned from `insert` (sentinel TVI_* values
//! are also exposed there, via the low-level layer).
//!
//! Dark mode: uxtheme (DarkMode_Explorer) + TVM_SETBKCOLOR /
//! TVM_SETTEXTCOLOR / TVM_SETLINECOLOR.

const std = @import("std");
const win32 = @import("../win32/win32.zig");
const errors = @import("../errors.zig");
const events = @import("../events.zig");
const widget = @import("../widget.zig");
const window_mod = @import("../window.zig");
const geometry = @import("../geometry.zig");
const strings = @import("../strings.zig");

const comctl = win32.comctl32;

pub const TreeView = struct {
    base: widget.Widget,

    /// Item selection (TVN_SELCHANGED); the text of the new item is
    /// available via `e.text()`.
    onSelection: events.Handler(events.TreeSelectionEvent) = .none,
    /// Activation (double-click) of an item.
    onItemActivate: events.Handler(events.TreeItemEvent) = .none,
    /// Expansion/collapse of an item.
    onItemExpand: events.Handler(events.TreeExpandEvent) = .none,

    // -----------------------------------------------------------------------
    // Types
    // -----------------------------------------------------------------------

    /// Item handle (Win32 HTREEITEM); null is used only inside
    /// events/queries.
    pub const ItemHandle = comctl.HTREEITEM;

    pub const Options = struct {
        /// "+/-" buttons before items with children.
        has_buttons: bool = true,
        /// Connector lines between items.
        has_lines: bool = true,
        /// Lines from the root (top-level items).
        lines_at_root: bool = true,
        /// Checkboxes (TVS_CHECKBOXES).
        checkboxes: bool = false,
        /// Hot-tracking (TVS_TRACKSELECT).
        track_select: bool = false,
        /// Show selection even without focus.
        show_selection_always: bool = true,
        /// F2/Click renaming of item labels.
        edit_labels: bool = false,
        enabled: bool = true,
        visible: bool = true,
    };

    /// Item insertion parameters.
    pub const InsertOptions = struct {
        /// Parent (null - top-level; the sentinel TVI.ROOT from the
        /// low-level layer behaves the same way).
        parent: ?ItemHandle = null,
        /// Insert after this item; null - at the end of the parent's
        /// child list.
        after: ?ItemHandle = null,
        text: []const u8 = "",
        /// User data (lParam).
        param: isize = 0,
        /// Bold text.
        bold: bool = false,
        /// Show the expand button immediately (even before children
        /// are inserted).
        children: bool = false,
        /// Expand after insertion.
        expanded: bool = false,
    };

    // -----------------------------------------------------------------------
    // Creation
    // -----------------------------------------------------------------------

    pub fn create(
        window: *window_mod.Window,
        opts: Options,
    ) errors.Error!*TreeView {
        var style: win32.DWORD = 0;
        if (opts.has_buttons) style |= comctl.TVS.HASBUTTONS;
        if (opts.has_lines) style |= comctl.TVS.HASLINES;
        if (opts.has_lines and opts.lines_at_root) {
            style |= comctl.TVS.LINESATROOT;
        }
        if (opts.show_selection_always) style |= comctl.TVS.SHOWSELALWAYS;
        if (opts.checkboxes) style |= comctl.TVS.CHECKBOXES;
        if (opts.track_select) style |= comctl.TVS.TRACKSELECT;
        if (opts.edit_labels) style |= comctl.TVS.EDITLABELS;

        const created = try widget.createControl(
            window,
            .{
                .class = widget.classes.treeview,
                .style = style,
                .ex_style = win32.user32.WS_EX.CLIENTEDGE,
            },
            win32.user32.WS.TABSTOP,
        );

        const self = window.alloc.create(
            TreeView,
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

        // colors of the current window theme
        applyThemeFn(&self.base, window.is_dark);

        if (!opts.enabled) self.base.setEnabled(false);
        if (!opts.visible) self.base.setVisible(false);
        return self;
    }

    // -----------------------------------------------------------------------
    // Items
    // -----------------------------------------------------------------------

    /// Inserts an item; returns its handle or null.
    pub fn insert(self: *TreeView, opts: InsertOptions) ?ItemHandle {
        var buf: [512]u16 = undefined;
        const w = strings.toUtf16Buf(opts.text, &buf) orelse
            return null;
        var tvi = comctl.TVINSERTSTRUCTW{
            .hParent = opts.parent orelse comctl.TVI.ROOT,
            .hInsertAfter = opts.after orelse comctl.TVI.LAST,
            .item = .{
                .mask = comctl.TVIF.TEXT | comctl.TVIF.PARAM,
                .pszText = w.ptr,
                .lParam = @bitCast(opts.param),
            },
        };
        if (opts.bold) {
            tvi.item.mask |= comctl.TVIF.STATE;
            tvi.item.stateMask = comctl.TVIS.BOLD;
            tvi.item.state = comctl.TVIS.BOLD;
        }
        if (opts.children) {
            tvi.item.mask |= comctl.TVIF.CHILDREN;
            tvi.item.cChildren = 1;
        }
        const res = self.base.send(
            comctl.TVM.INSERTITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
        if (res == 0) return null;
        const item: ItemHandle = @ptrFromInt(@as(usize, @bitCast(res)));
        if (opts.expanded) self.expand(item);
        return item;
    }

    /// Inserts a child item (shorthand for `insert`); null - a top-level
    /// item.
    pub fn insertChild(
        self: *TreeView,
        parent: ?ItemHandle,
        text: []const u8,
    ) ?ItemHandle {
        return self.insert(.{ .parent = parent, .text = text });
    }

    /// Removes an item with its subtree; null - the entire tree.
    pub fn remove(self: *TreeView, item: ?ItemHandle) void {
        _ = self.base.send(
            comctl.TVM.DELETEITEM,
            0,
            treeItemToLParam(item orelse comctl.TVI.ROOT),
        );
    }

    /// Removes all items.
    pub fn removeAll(self: *TreeView) void {
        self.remove(null);
    }

    /// Number of items.
    pub fn count(self: *const TreeView) u32 {
        const res = self.base.send(comctl.TVM.GETCOUNT, 0, 0);
        return if (res > 0) @intCast(res) else 0;
    }

    // -----------------------------------------------------------------------
    // Traversal
    // -----------------------------------------------------------------------

    /// First child of an item; null - the first top-level item.
    pub fn firstChild(self: *const TreeView, parent: ?ItemHandle) ?ItemHandle {
        return self.nextOf(
            comctl.TVGN.CHILD,
            parent orelse comctl.TVI.ROOT,
        );
    }

    /// Next sibling.
    pub fn nextSibling(self: *const TreeView, item: ItemHandle) ?ItemHandle {
        return self.nextOf(comctl.TVGN.NEXT, item);
    }

    /// Previous sibling.
    pub fn prevSibling(self: *const TreeView, item: ItemHandle) ?ItemHandle {
        return self.nextOf(comctl.TVGN.PREVIOUS, item);
    }

    /// Parent item (null - top-level).
    pub fn parentOf(self: *const TreeView, item: ItemHandle) ?ItemHandle {
        return self.nextOf(comctl.TVGN.PARENT, item);
    }

    fn nextOf(self: *const TreeView, rel: win32.UINT, item: ?ItemHandle) ?ItemHandle {
        const res = self.base.send(
            comctl.TVM.GETNEXTITEM,
            rel,
            treeItemToLParam(item),
        );
        if (res == 0) return null;
        return @ptrFromInt(@as(usize, @bitCast(res)));
    }

    // -----------------------------------------------------------------------
    // Selection and expansion
    // -----------------------------------------------------------------------

    /// Selected item (caret) or null.
    pub fn selection(self: *const TreeView) ?ItemHandle {
        return self.nextOf(comctl.TVGN.CARET, null);
    }

    /// Selects an item and scrolls to it.
    pub fn select(self: *TreeView, item: ItemHandle) void {
        _ = self.base.send(
            comctl.TVM.SELECTITEM,
            comctl.TVGN.CARET,
            treeItemToLParam(item),
        );
        self.ensureVisible(item);
    }

    /// Expands an item.
    pub fn expand(self: *TreeView, item: ItemHandle) void {
        _ = self.base.send(
            comctl.TVM.EXPAND,
            comctl.TVE.EXPAND,
            treeItemToLParam(item),
        );
    }

    /// Collapses an item.
    pub fn collapse(self: *TreeView, item: ItemHandle) void {
        _ = self.base.send(
            comctl.TVM.EXPAND,
            comctl.TVE.COLLAPSE,
            treeItemToLParam(item),
        );
    }

    /// Toggles the expanded state.
    pub fn toggle(self: *TreeView, item: ItemHandle) void {
        _ = self.base.send(
            comctl.TVM.EXPAND,
            comctl.TVE.TOGGLE,
            treeItemToLParam(item),
        );
    }

    /// Is the item expanded (TVIS_EXPANDED)?
    pub fn isExpanded(self: *const TreeView, item: ItemHandle) bool {
        var tvi = comctl.TVITEMW{
            .mask = comctl.TVIF.STATE | comctl.TVIF.HANDLE,
            .hItem = item,
            .stateMask = comctl.TVIS.EXPANDED,
        };
        const ok = self.base.send(
            comctl.TVM.GETITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
        if (ok == 0) return false;
        return (tvi.state & comctl.TVIS.EXPANDED) != 0;
    }

    /// Scrolls so the item becomes visible.
    pub fn ensureVisible(self: *TreeView, item: ItemHandle) void {
        _ = self.base.send(
            comctl.TVM.ENSUREVISIBLE,
            0,
            treeItemToLParam(item),
        );
    }

    // -----------------------------------------------------------------------
    // Text and item data
    // -----------------------------------------------------------------------

    /// Reads the item text (allocated).
    pub fn itemText(
        self: *const TreeView,
        alloc: std.mem.Allocator,
        item: ItemHandle,
    ) errors.Error![]u8 {
        var wide: [512]u16 = undefined;
        var tvi = comctl.TVITEMW{
            .mask = comctl.TVIF.HANDLE | comctl.TVIF.TEXT,
            .hItem = item,
            .pszText = @ptrCast(&wide),
            .cchTextMax = @intCast(wide.len),
        };
        const ok = self.base.send(
            comctl.TVM.GETITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
        if (ok == 0) return alloc.alloc(u8, 0) catch error.OutOfMemory;
        const text: [*:0]const u16 = @ptrCast(&wide);
        const n = std.mem.len(text);
        return strings.fromUtf16Alloc(alloc, wide[0..n]);
    }

    /// Sets the item text.
    pub fn setItemText(self: *TreeView, item: ItemHandle, text: []const u8) void {
        var buf: [512]u16 = undefined;
        const w = strings.toUtf16Buf(text, &buf) orelse return;
        var tvi = comctl.TVITEMW{
            .mask = comctl.TVIF.HANDLE | comctl.TVIF.TEXT,
            .hItem = item,
            .pszText = w.ptr,
        };
        _ = self.base.send(
            comctl.TVM.SETITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
    }

    /// User data (lParam) of an item.
    pub fn itemParam(self: *const TreeView, item: ItemHandle) isize {
        var tvi = comctl.TVITEMW{
            .mask = comctl.TVIF.HANDLE | comctl.TVIF.PARAM,
            .hItem = item,
        };
        const ok = self.base.send(
            comctl.TVM.GETITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
        if (ok == 0) return 0;
        return @bitCast(tvi.lParam);
    }

    /// Sets user data (lParam) of an item.
    pub fn setItemParam(
        self: *TreeView,
        item: ItemHandle,
        param: isize,
    ) void {
        var tvi = comctl.TVITEMW{
            .mask = comctl.TVIF.HANDLE | comctl.TVIF.PARAM,
            .hItem = item,
            .lParam = @bitCast(param),
        };
        _ = self.base.send(
            comctl.TVM.SETITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
    }

    // -----------------------------------------------------------------------
    // Checkboxes (TVS_CHECKBOXES)
    // -----------------------------------------------------------------------

    /// Checkbox state of an item (with `.checkboxes = true`).
    pub fn isChecked(self: *const TreeView, item: ItemHandle) bool {
        var tvi = comctl.TVITEMW{
            .mask = comctl.TVIF.HANDLE | comctl.TVIF.STATE,
            .hItem = item,
            .stateMask = comctl.TVIS.STATEIMAGEMASK,
        };
        const ok = self.base.send(
            comctl.TVM.GETITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
        if (ok == 0) return false;
        return comctl.STATEIMAGEMASKTOINDEX(tvi.state) == 2;
    }

    /// Sets the checkbox state of an item.
    pub fn setChecked(self: *TreeView, item: ItemHandle, checked: bool) void {
        var tvi = comctl.TVITEMW{
            .mask = comctl.TVIF.HANDLE | comctl.TVIF.STATE,
            .hItem = item,
            .stateMask = comctl.TVIS.STATEIMAGEMASK,
            .state = comctl.INDEXTOSTATEIMAGEMASK(if (checked) 2 else 1),
        };
        _ = self.base.send(
            comctl.TVM.SETITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
    }

    // -----------------------------------------------------------------------
    // Notifications (WM_NOTIFY)
    // -----------------------------------------------------------------------

    fn notifyFn(
        w: *widget.Widget,
        hdr: *const comctl.NMHDR,
    ) win32.LRESULT {
        const self: *TreeView = @fieldParentPtr("base", w);
        switch (hdr.code) {
            comctl.TVN.SELCHANGED => {
                const nm: *const comctl.NMTREEVIEWW =
                    @ptrCast(@alignCast(hdr));
                var ev = events.TreeSelectionEvent{
                    .source = w,
                    .old = nm.itemOld.hItem,
                    .new = nm.itemNew.hItem,
                };
                fillEventText(w, nm.itemNew.hItem, &ev);
                self.onSelection.call(&ev);
                return 0;
            },

            comctl.NM.DBLCLK => {
                var ev = events.TreeItemEvent{
                    .source = w,
                    .item = self.selection(),
                };
                self.onItemActivate.call(&ev);
                return 0;
            },

            comctl.TVN.ITEMEXPANDED => {
                const nm: *const comctl.NMTREEVIEWW =
                    @ptrCast(@alignCast(hdr));
                var ev = events.TreeExpandEvent{
                    .source = w,
                    .item = nm.itemNew.hItem,
                    .expanded = (nm.action & comctl.TVE.EXPAND) != 0,
                };
                self.onItemExpand.call(&ev);
                return 0;
            },

            else => return 0,
        }
    }

    /// Fills event text with the item's text.
    fn fillEventText(
        w: *widget.Widget,
        item: ?ItemHandle,
        ev: *events.TreeSelectionEvent,
    ) void {
        const it = item orelse return;
        var wide: [512]u16 = undefined;
        var tvi = comctl.TVITEMW{
            .mask = comctl.TVIF.HANDLE | comctl.TVIF.TEXT,
            .hItem = it,
            .pszText = @ptrCast(&wide),
            .cchTextMax = @intCast(wide.len),
        };
        const ok = w.send(
            comctl.TVM.GETITEMW,
            0,
            @bitCast(@intFromPtr(&tvi)),
        );
        if (ok == 0) return;
        const text: [*:0]const u16 = @ptrCast(&wide);
        const n = std.mem.len(text);
        if (strings.fromUtf16Buf(
            wide[0..n],
            &ev.text_buf,
        )) |utf8| {
            ev.text_len = utf8.len;
        }
    }

    // -----------------------------------------------------------------------
    // Theme
    // -----------------------------------------------------------------------

    /// Sets the colors of the TreeView to the current window palette
    /// (called by the window when the theme changes).
    fn applyThemeFn(w: *widget.Widget, dark: bool) void {
        const pal = w.window.currentPalette();
        _ = w.send(
            comctl.TVM.SETBKCOLOR,
            0,
            colorRef(pal.window_bg),
        );
        _ = w.send(
            comctl.TVM.SETTEXTCOLOR,
            0,
            colorRef(pal.text),
        );
        // connector lines: system color in light, dimmed in dark
        if (dark) {
            _ = w.send(
                comctl.TVM.SETLINECOLOR,
                0,
                colorRef(win32.gdi32.RGB(0x40, 0x40, 0x40)),
            );
        }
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
        const self: *TreeView = @fieldParentPtr("base", w);
        const alloc = self.base.window.alloc;
        _ = win32.user32.DestroyWindow(self.base.handle);
        alloc.destroy(self);
    }

    fn measureFn(w: *widget.Widget) geometry.Size {
        // "natural" size: ~6 font lines (a tree has no window text of
        // its own - measure a sample line of the font)
        return .{ .w = 200, .h = w.measureLineHeight() * 6 + 8 };
    }

    const vtable = widget.Widget.VTable{
        .kind = .treeview,
        .dispatch = dispatch,
        .deinit = deinitFn,
        .measure = measureFn,
        .notify = notifyFn,
        .applyTheme = applyThemeFn,
    };
};

/// HTREEITEM (including TVI_* sentinels) -> LPARAM.
inline fn treeItemToLParam(item: ?comctl.HTREEITEM) win32.LPARAM {
    const p: usize = @intFromPtr(item orelse return 0);
    return @bitCast(p);
}
