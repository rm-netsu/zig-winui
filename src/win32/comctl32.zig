//! Bindings for comctl32.dll: Common Controls initialization, window
//! subclassing, and the item views (ListView/TreeView).
//!
//! Subclassing via `SetWindowSubclass` is the preferred way to intercept
//! messages from system controls. ListView and TreeView communicate with
//! the parent window through `WM_NOTIFY` (the `NMHDR` family of
//! structures); the notification codes are negative, declared here as
//! `UINT` (the type of `NMHDR.code`).
//!
//! The set of constants and structures is verified against commctrl.h
//! (Windows SDK 10.0.10240).

const std = @import("std");
const base = @import("base.zig");

const BOOL = base.BOOL;
const DWORD = base.DWORD;
const UINT = base.UINT;
const INT = base.INT;
const LONG = base.LONG;
const LRESULT = base.LRESULT;
const WPARAM = base.WPARAM;
const LPARAM = base.LPARAM;
const HWND = base.HWND;

pub const INITCOMMONCONTROLS = extern struct {
    dwSize: DWORD,
    dwICC: DWORD,
};

pub const ICC = struct {
    pub const LISTVIEW_CLASSES: DWORD = 0x00000001;
    pub const TREEVIEW_CLASSES: DWORD = 0x00000002;
    pub const BAR_CLASSES: DWORD = 0x00000004;
    pub const TAB_CLASSES: DWORD = 0x00000008;
    pub const UPDOWN_CLASS: DWORD = 0x00000010;
    pub const PROGRESS_CLASS: DWORD = 0x00000020;
    pub const HOTKEY_CLASS: DWORD = 0x00000040;
    pub const ANIMATE_CLASS: DWORD = 0x00000080;
    /// Full set of "Win95" classes: buttons, edit controls, list boxes,
    /// static controls...
    pub const WIN95_CLASSES: DWORD = 0x000000FF;
    pub const DATE_CLASSES: DWORD = 0x00000100;
    pub const USEREX_CLASSES: DWORD = 0x00000200;
    pub const COOL_CLASSES: DWORD = 0x00000400;
    pub const INTERNET_CLASSES: DWORD = 0x00000800;
    pub const PAGESCROLLER_CLASS: DWORD = 0x00001000;
    pub const NATIVEFNTCTL_CLASS: DWORD = 0x00002000;
    pub const STANDARD_CLASSES: DWORD = 0x00004000;
    pub const LINK_CLASS: DWORD = 0x00008000;
};

/// Subclass procedure (comctl32).
pub const SUBCLASSPROC = *const fn (
    hWnd: HWND,
    uMsg: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
    uIdSubclass: base.UINT_PTR,
    dwRefData: base.UINT_PTR,
) callconv(.winapi) LRESULT;

pub extern "comctl32" fn InitCommonControls() callconv(.winapi) void;
pub extern "comctl32" fn InitCommonControlsEx(
    picce: *const INITCOMMONCONTROLS,
) callconv(.winapi) BOOL;
pub extern "comctl32" fn SetWindowSubclass(
    hWnd: HWND,
    pfnSubclass: SUBCLASSPROC,
    uIdSubclass: base.UINT_PTR,
    dwRefData: base.UINT_PTR,
) callconv(.winapi) BOOL;
pub extern "comctl32" fn RemoveWindowSubclass(
    hWnd: HWND,
    pfnSubclass: SUBCLASSPROC,
    uIdSubclass: base.UINT_PTR,
) callconv(.winapi) BOOL;
pub extern "comctl32" fn DefSubclassProc(
    hWnd: HWND,
    uMsg: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
) callconv(.winapi) LRESULT;

// ===========================================================================
// WM_NOTIFY: the common header of all notification structures
// ===========================================================================

/// Header of any notification structure passed via WM_NOTIFY.
pub const NMHDR = extern struct {
    hwndFrom: HWND,
    idFrom: base.UINT_PTR,
    /// Notification code; negative codes are declared as `UINT`
    /// (see `LVN`, `TVN`, `NM`).
    code: UINT,
};

/// Universal notification codes (NM_FIRST = 0, declared as i32).
pub const NM = struct {
    pub const FIRST: i32 = 0;
    pub const CLICK: UINT = code(-2);
    pub const DBLCLK: UINT = code(-3);
    pub const RETURN: UINT = code(-4);
    pub const RCLICK: UINT = code(-5);
    pub const RDBLCLK: UINT = code(-6);
    pub const SETFOCUS: UINT = code(-7);
    pub const KILLFOCUS: UINT = code(-8);
    pub const CUSTOMDRAW: UINT = code(-12);
    pub const HOVER: UINT = code(-13);
    pub const RELEASEDCAPTURE: UINT = code(-16);
    pub const SETCURSOR: UINT = code(-17);
    pub const CHAR: UINT = code(-18);
};

/// Negative code in `UINT` representation (NMHDR.code).
fn code(n: i32) UINT {
    return @bitCast(n);
}

// ===========================================================================
// ListView (window class "SysListView32")
// ===========================================================================

/// Wide names of the common control classes.
pub const WC_LISTVIEW = std.unicode.utf8ToUtf16LeStringLiteral(
    "SysListView32",
);
pub const WC_TREEVIEW = std.unicode.utf8ToUtf16LeStringLiteral(
    "SysTreeView32",
);

/// Window styles (LVS_*).
pub const LVS = struct {
    pub const ICON: DWORD = 0x0000;
    pub const REPORT: DWORD = 0x0001;
    pub const SMALLICON: DWORD = 0x0002;
    pub const LIST: DWORD = 0x0003;
    pub const TYPEMASK: DWORD = 0x0003;
    pub const SINGLESEL: DWORD = 0x0004;
    pub const SHOWSELALWAYS: DWORD = 0x0008;
    pub const SORTASCENDING: DWORD = 0x0010;
    pub const SORTDESCENDING: DWORD = 0x0020;
    pub const SHAREIMAGELISTS: DWORD = 0x0040;
    pub const NOLABELWRAP: DWORD = 0x0080;
    pub const AUTOARRANGE: DWORD = 0x0100;
    pub const EDITLABELS: DWORD = 0x0200;
    pub const ALIGNTOP: DWORD = 0x0000;
    pub const ALIGNLEFT: DWORD = 0x0800;
    pub const ALIGNMASK: DWORD = 0x0C00;
    pub const OWNERDATA: DWORD = 0x1000;
    pub const NOSCROLL: DWORD = 0x2000;
    pub const NOCOLUMNHEADER: DWORD = 0x4000;
    pub const NOSORTHEADER: DWORD = 0x8000;
};

/// Extended ListView styles (LVS_EX_*), set via
/// LVM_SETEXTENDEDLISTVIEWSTYLE.
pub const LVS_EX = struct {
    pub const GRIDLINES: DWORD = 0x00000001;
    pub const SUBITEMIMAGES: DWORD = 0x00000002;
    pub const CHECKBOXES: DWORD = 0x00000004;
    pub const TRACKSELECT: DWORD = 0x00000008;
    pub const HEADERDRAGDROP: DWORD = 0x00000010;
    pub const FULLROWSELECT: DWORD = 0x00000020;
    pub const ONECLICKACTIVATE: DWORD = 0x00000040;
    pub const TWOCLICKACTIVATE: DWORD = 0x00000080;
    pub const FLATSB: DWORD = 0x00000100;
    pub const REGIONAL: DWORD = 0x00000200;
    pub const INFOTIP: DWORD = 0x00000400;
    pub const LABELTIP: DWORD = 0x00004000;
    pub const DOUBLEBUFFER: DWORD = 0x00010000;
    pub const HEADERINALLVIEWS: DWORD = 0x02000000;
};

/// ListView item fields (LVIF_*).
pub const LVIF = struct {
    pub const TEXT: UINT = 0x00000001;
    pub const IMAGE: UINT = 0x00000002;
    pub const PARAM: UINT = 0x00000004;
    pub const STATE: UINT = 0x00000008;
    pub const INDENT: UINT = 0x00000010;
    pub const GROUPID: UINT = 0x00000100;
    pub const COLUMNS: UINT = 0x00000200;
};

/// Column fields (LVCF_*).
pub const LVCF = struct {
    pub const FMT: UINT = 0x00000001;
    pub const WIDTH: UINT = 0x00000002;
    pub const TEXT: UINT = 0x00000004;
    pub const SUBITEM: UINT = 0x00000008;
    pub const IMAGE: UINT = 0x00000010;
    pub const ORDER: UINT = 0x00000020;
};

/// Column format (LVCFMT_*).
pub const LVCFMT = struct {
    pub const LEFT: INT = 0x0000;
    pub const RIGHT: INT = 0x0001;
    pub const CENTER: INT = 0x0002;
    pub const JUSTIFYMASK: INT = 0x0003;
    pub const IMAGE: INT = 0x0800;
    pub const BITMAP_ON_RIGHT: INT = 0x1000;
    pub const COL_HAS_IMAGES: INT = 0x8000;
};

/// Item states (LVIS_*).
pub const LVIS = struct {
    pub const FOCUSED: UINT = 0x0001;
    pub const SELECTED: UINT = 0x0002;
    pub const CUT: UINT = 0x0004;
    pub const DROPHILITED: UINT = 0x0008;
    pub const OVERLAYMASK: UINT = 0x0F00;
    pub const STATEIMAGEMASK: UINT = 0xF000;
};

/// Flags for LVM_GETNEXTITEM (LVNI_*).
pub const LVNI = struct {
    pub const FOCUSED: UINT = 0x0001;
    pub const SELECTED: UINT = 0x0002;
    pub const CUT: UINT = 0x0004;
    pub const DROPHILITED: UINT = 0x0008;
};

/// ListView messages (LVM_FIRST = 0x1000).
pub const LVM = struct {
    pub const FIRST: UINT = 0x1000;
    pub const SETBKCOLOR: UINT = FIRST + 1;
    pub const SETIMAGELIST: UINT = FIRST + 3;
    pub const GETITEMCOUNT: UINT = FIRST + 4;
    pub const DELETEITEM: UINT = FIRST + 8;
    pub const DELETEALLITEMS: UINT = FIRST + 9;
    pub const GETNEXTITEM: UINT = FIRST + 12;
    pub const ENSUREVISIBLE: UINT = FIRST + 19;
    pub const DELETECOLUMN: UINT = FIRST + 28;
    pub const GETCOLUMNWIDTH: UINT = FIRST + 29;
    pub const SETCOLUMNWIDTH: UINT = FIRST + 30;
    pub const GETHEADER: UINT = FIRST + 31;
    pub const SETTEXTCOLOR: UINT = FIRST + 36;
    pub const SETTEXTBKCOLOR: UINT = FIRST + 38;
    pub const SETITEMSTATE: UINT = FIRST + 43;
    pub const GETITEMSTATE: UINT = FIRST + 44;
    pub const GETSELECTEDCOUNT: UINT = FIRST + 48;
    /// LVM_INSERTITEMA is LVM_FIRST + 7, the W versions are +70
    /// (INSERTITEMW = 0x104D). +51 would be LVM_GETITEMSPACING: items
    /// would silently not be inserted.
    pub const INSERTITEMW: UINT = FIRST + 77;
    pub const SETEXTENDEDLISTVIEWSTYLE: UINT = FIRST + 54;
    pub const GETEXTENDEDLISTVIEWSTYLE: UINT = FIRST + 55;
    pub const GETITEMW: UINT = FIRST + 75;
    pub const SETITEMW: UINT = FIRST + 76;
    pub const INSERTCOLUMNW: UINT = FIRST + 97;
    pub const SETCOLUMNW: UINT = FIRST + 96;
    pub const GETITEMTEXTW: UINT = FIRST + 115;
    pub const SETITEMTEXTW: UINT = FIRST + 116;
};

/// ListView notifications (LVN_FIRST = -100).
pub const LVN = struct {
    pub const FIRST: i32 = -100;
    pub const ITEMCHANGING: UINT = code(-100);
    pub const ITEMCHANGED: UINT = code(-101);
    pub const INSERTITEM: UINT = code(-102);
    pub const DELETEITEM: UINT = code(-103);
    pub const DELETEALLITEMS: UINT = code(-104);
    pub const COLUMNCLICK: UINT = code(-108);
    pub const BEGINDRAG: UINT = code(-109);
    pub const BEGINRDRAG: UINT = code(-110);
    pub const ITEMACTIVATE: UINT = code(-114);
    pub const HOTTRACK: UINT = code(-121);
};

/// LVITEMW: item or cell (iSubItem) of a ListView.
/// The fields after lParam (iIndent etc., IE4+) are not included:
/// for the messages used here, a truncated structure is compatible.
pub const LVITEMW = extern struct {
    mask: UINT = 0,
    iItem: INT = 0,
    iSubItem: INT = 0,
    state: UINT = 0,
    stateMask: UINT = 0,
    pszText: ?[*:0]u16 = null,
    cchTextMax: INT = 0,
    iImage: INT = 0,
    lParam: LPARAM = 0,
};

/// LVCOLUMNW: ListView column (report view).
pub const LVCOLUMNW = extern struct {
    mask: UINT = 0,
    fmt: INT = 0,
    cx: INT = 0,
    pszText: ?[*:0]u16 = null,
    cchTextMax: INT = 0,
    iSubItem: INT = 0,
};

/// NMLISTVIEW: LVN_ITEMCHANGED and LVN_COLUMNCLICK.
pub const NMLISTVIEW = extern struct {
    hdr: NMHDR,
    iItem: INT,
    iSubItem: INT,
    uNewState: UINT,
    uOldState: UINT,
    uChanged: UINT,
    ptAction: base.POINT,
    lParam: LPARAM,
};

/// NMITEMACTIVATE: NM_CLICK/NM_DBLCLK and LVN_ITEMACTIVATE in a ListView.
pub const NMITEMACTIVATE = extern struct {
    hdr: NMHDR,
    iItem: INT,
    iSubItem: INT,
    uNewState: UINT,
    uOldState: UINT,
    uChanged: UINT,
    ptAction: base.POINT,
    lParam: LPARAM,
    uKeyFlags: UINT,
};

/// INDEXTOSTATEIMAGEMASK macro from commctrl.h: a checkbox state
/// image index (1 = not selected, 2 = checked) into LVIS.STATEIMAGEMASK
/// bits.
pub inline fn INDEXTOSTATEIMAGEMASK(i: UINT) UINT {
    return i << 12;
}

/// State image index extracted from item state
/// (inverse of INDEXTOSTATEIMAGEMASK): 0 - no state image,
/// 1 - unchecked, 2 - checked.
pub inline fn STATEIMAGEMASKTOINDEX(state: UINT) UINT {
    return (state & LVIS.STATEIMAGEMASK) >> 12;
}

// ===========================================================================
// TreeView (window class "SysTreeView32")
// ===========================================================================

/// Item handle; sentinel values are in `TVI`.
pub const HTREEITEM = *opaque {};

/// Sentinels for the position of an item (TVI_*).
/// Values from commctrl.h: sign-extended negative constants
/// ((HTREEITEM)(ULONG_PTR)-0x10000 etc.), not 32-bit patterns.
pub const TVI = struct {
    /// Parent for top-level items / deletion of the entire tree.
    pub const ROOT: ?HTREEITEM = @ptrFromInt(@as(usize, @bitCast(
        @as(isize, -0x10000),
    )));
    pub const FIRST: ?HTREEITEM = @ptrFromInt(@as(usize, @bitCast(
        @as(isize, -0xFFFF),
    )));
    pub const LAST: ?HTREEITEM = @ptrFromInt(@as(usize, @bitCast(
        @as(isize, -0xFFFE),
    )));
    pub const SORT: ?HTREEITEM = @ptrFromInt(@as(usize, @bitCast(
        @as(isize, -0xFFFD),
    )));
};

/// Window styles (TVS_*).
pub const TVS = struct {
    pub const HASBUTTONS: DWORD = 0x0001;
    pub const HASLINES: DWORD = 0x0002;
    pub const LINESATROOT: DWORD = 0x0004;
    pub const EDITLABELS: DWORD = 0x0008;
    pub const DISABLEDRAGDROP: DWORD = 0x0010;
    pub const SHOWSELALWAYS: DWORD = 0x0020;
    pub const RTLREADING: DWORD = 0x0040;
    pub const NOTOOLTIPS: DWORD = 0x0080;
    pub const CHECKBOXES: DWORD = 0x0100;
    pub const TRACKSELECT: DWORD = 0x0200;
    pub const SINGLEEXPAND: DWORD = 0x0400;
    pub const INFOTIP: DWORD = 0x0800;
    pub const FULLROWSELECT: DWORD = 0x1000;
    pub const NOSCROLL: DWORD = 0x2000;
    pub const NONEVENHEIGHT: DWORD = 0x4000;
    pub const NOHSCROLL: DWORD = 0x8000;
};

/// TVITEMW fields (TVIF_*).
pub const TVIF = struct {
    pub const TEXT: UINT = 0x0001;
    pub const IMAGE: UINT = 0x0002;
    pub const PARAM: UINT = 0x0004;
    pub const STATE: UINT = 0x0008;
    pub const HANDLE: UINT = 0x0010;
    pub const SELECTEDIMAGE: UINT = 0x0020;
    pub const CHILDREN: UINT = 0x0040;
    pub const INTEGRAL: UINT = 0x0080;
    pub const EXPANDEDIMAGE: UINT = 0x0100;
};

/// Item states (TVIS_*).
pub const TVIS = struct {
    pub const FOCUSED: UINT = 0x0001;
    pub const SELECTED: UINT = 0x0002;
    pub const CUT: UINT = 0x0004;
    pub const DROPHILITED: UINT = 0x0008;
    pub const BOLD: UINT = 0x0010;
    pub const EXPANDED: UINT = 0x0020;
    pub const EXPANDEDONCE: UINT = 0x0040;
    /// Same bits as LVIS.STATEIMAGEMASK.
    pub const STATEIMAGEMASK: UINT = 0xF000;
    pub const OVERLAYMASK: UINT = 0x0F00;
};

/// Flags for TVM_GETNEXTITEM (TVGN_*).
pub const TVGN = struct {
    pub const ROOT: UINT = 0x0000;
    pub const NEXT: UINT = 0x0001;
    pub const PREVIOUS: UINT = 0x0002;
    pub const PARENT: UINT = 0x0003;
    pub const CHILD: UINT = 0x0004;
    pub const FIRSTVISIBLE: UINT = 0x0005;
    pub const NEXTVISIBLE: UINT = 0x0006;
    pub const PREVIOUSVISIBLE: UINT = 0x0007;
    pub const DROPHELITE: UINT = 0x0008;
    pub const CARET: UINT = 0x0009;
    pub const LASTVISIBLE: UINT = 0x000A;
};

/// Flags for TVM_EXPAND (TVE_*).
pub const TVE = struct {
    pub const COLLAPSE: UINT = 0x0001;
    pub const EXPAND: UINT = 0x0002;
    pub const TOGGLE: UINT = 0x0003;
    pub const COLLAPSERESET: UINT = 0x8000;
    pub const EXPANDPARTIAL: UINT = 0x4000;
};

/// Action for TVN_SELCHANGED / TVN_ITEMEXPAND* (TVC_* / TVE_*).
pub const TVC = struct {
    pub const UNKNOWN: UINT = 0x0000;
    pub const BYMOUSE: UINT = 0x0001;
    pub const BYKEYBOARD: UINT = 0x0002;
};

/// TreeView messages (TV_FIRST = 0x1100).
pub const TVM = struct {
    pub const FIRST: UINT = 0x1100;
    pub const DELETEITEM: UINT = FIRST + 1;
    pub const EXPAND: UINT = FIRST + 2;
    pub const GETITEMRECT: UINT = FIRST + 4;
    pub const GETCOUNT: UINT = FIRST + 5;
    pub const GETINDENT: UINT = FIRST + 6;
    pub const SETINDENT: UINT = FIRST + 7;
    pub const GETNEXTITEM: UINT = FIRST + 10;
    pub const SELECTITEM: UINT = FIRST + 11;
    pub const GETVISIBLECOUNT: UINT = FIRST + 16;
    pub const ENSUREVISIBLE: UINT = FIRST + 20;
    pub const SETBKCOLOR: UINT = FIRST + 29;
    pub const SETTEXTCOLOR: UINT = FIRST + 30;
    pub const SETLINECOLOR: UINT = FIRST + 40;
    pub const GETLINECOLOR: UINT = FIRST + 41;
    pub const INSERTITEMW: UINT = FIRST + 50;
    pub const GETITEMW: UINT = FIRST + 62;
    pub const SETITEMW: UINT = FIRST + 63;
};

/// TreeView notifications (TVN_FIRST = -400).
pub const TVN = struct {
    pub const FIRST: i32 = -400;
    pub const SELCHANGING: UINT = code(-401);
    pub const SELCHANGED: UINT = code(-402);
    pub const GETDISPINFOW: UINT = code(-403);
    pub const SETDISPINFOW: UINT = code(-404);
    pub const ITEMEXPANDING: UINT = code(-405);
    pub const ITEMEXPANDED: UINT = code(-406);
    pub const BEGINDRAGW: UINT = code(-407);
    pub const BEGINRDRAGW: UINT = code(-408);
    pub const BEGINLABELEDITW: UINT = code(-410);
    pub const ENDLABELEDITW: UINT = code(-411);
    pub const KEYDOWN: UINT = code(-412);
};

/// TVITEMW: TreeView item.
/// The trailing field iIntegral (TVITEMEXW) is not used here;
/// where the SDK accepts TVITEMEXW, a TVITEMW is compatible
/// (a truncated structure for the messages used).
pub const TVITEMW = extern struct {
    mask: UINT = 0,
    hItem: ?HTREEITEM = null,
    state: UINT = 0,
    stateMask: UINT = 0,
    pszText: ?[*:0]u16 = null,
    cchTextMax: INT = 0,
    iImage: INT = 0,
    iSelectedImage: INT = 0,
    cChildren: INT = 0,
    lParam: LPARAM = 0,
};

/// TVINSERTSTRUCTW: item insertion. In the SDK header the payload is a
/// union of TVITEMW/TVITEMEXW; TVITEMEXW only adds the trailing iIntegral
/// field, so a single TVITEMW field is ABI-compatible.
pub const TVINSERTSTRUCTW = extern struct {
    hParent: ?HTREEITEM = null,
    hInsertAfter: ?HTREEITEM = null,
    item: TVITEMW = .{},
};

/// NMTREEVIEWW: TVN_SELCHANGED, TVN_ITEMEXPAND*, and mouse
/// notifications.
pub const NMTREEVIEWW = extern struct {
    hdr: NMHDR,
    action: UINT,
    itemOld: TVITEMW,
    itemNew: TVITEMW,
    ptDrag: base.POINT,
};

// ===========================================================================
// Common image indices (without image lists: "no image")
// ===========================================================================

pub const I_IMAGENONE: INT = -2;
pub const I_IMAGECALLBACK: INT = -1;

// ===========================================================================
// Tests (pure: bit macros and sentinels; no Win32 calls)
// =========================================================================-----------

const testing = std.testing;

test "INDEXTOSTATEIMAGEMASK: check state in LVIS bits" {
    const unchecked = INDEXTOSTATEIMAGEMASK(1);
    const checked = INDEXTOSTATEIMAGEMASK(2);
    try testing.expectEqual(@as(UINT, 0x1000), unchecked);
    try testing.expectEqual(@as(UINT, 0x2000), checked);

    // roundtrip: the image index is extracted from the item state
    try testing.expectEqual(
        @as(UINT, 2),
        STATEIMAGEMASKTOINDEX(checked | LVIS.SELECTED),
    );
    try testing.expectEqual(@as(UINT, 1), STATEIMAGEMASKTOINDEX(unchecked));

    // selection and checkbox states do not overlap
    const state = checked | LVIS.SELECTED | LVIS.FOCUSED;
    try testing.expect(state & LVIS.SELECTED != 0);
    try testing.expect(state & LVIS.FOCUSED != 0);
    try testing.expectEqual(@as(UINT, 2), STATEIMAGEMASKTOINDEX(state));
}

test "notification codes are negative in UINT representation" {
    try testing.expectEqual(@as(UINT, 0xFFFF_FF9B), LVN.ITEMCHANGED);
    try testing.expectEqual(@as(UINT, 0xFFFF_FF94), LVN.COLUMNCLICK);
    try testing.expectEqual(@as(UINT, 0xFFFF_FF8E), LVN.ITEMACTIVATE);
    try testing.expectEqual(@as(UINT, 0xFFFF_FFF4), NM.CUSTOMDRAW); // -12
    try testing.expectEqual(@as(UINT, 0xFFFF_FE6E), TVN.SELCHANGED);
    try testing.expectEqual(@as(UINT, 0xFFFF_FE6A), TVN.ITEMEXPANDED);
    // codes within one family do not collide
    try testing.expect(LVN.ITEMCHANGED != LVN.ITEMACTIVATE);
    try testing.expect(TVN.SELCHANGED != TVN.ITEMEXPANDING);
}

test "LVM and TVM message numbers match the SDK headers" {
    // LVM (LVM_FIRST = 0x1000): commctrl.h values; the W text messages are
    // A + 70 (GETITEMA = +5, SETITEMA = +6, INSERTITEMA = +7, ...)
    try testing.expectEqual(@as(UINT, 0x1001), LVM.SETBKCOLOR);
    try testing.expectEqual(@as(UINT, 0x1004), LVM.GETITEMCOUNT);
    try testing.expectEqual(@as(UINT, 0x100C), LVM.GETNEXTITEM);
    try testing.expectEqual(@as(UINT, 0x1013), LVM.ENSUREVISIBLE);
    try testing.expectEqual(@as(UINT, 0x102B), LVM.SETITEMSTATE);
    try testing.expectEqual(@as(UINT, 0x102C), LVM.GETITEMSTATE);
    try testing.expectEqual(@as(UINT, 0x1030), LVM.GETSELECTEDCOUNT);
    try testing.expectEqual(@as(UINT, 0x1036), LVM.SETEXTENDEDLISTVIEWSTYLE);
    try testing.expectEqual(@as(UINT, 0x104B), LVM.GETITEMW);
    try testing.expectEqual(@as(UINT, 0x104C), LVM.SETITEMW);
    try testing.expectEqual(@as(UINT, 0x104D), LVM.INSERTITEMW); // +77, NOT +51
    try testing.expectEqual(@as(UINT, 0x1060), LVM.SETCOLUMNW);
    try testing.expectEqual(@as(UINT, 0x1061), LVM.INSERTCOLUMNW);
    try testing.expectEqual(@as(UINT, 0x1073), LVM.GETITEMTEXTW);
    try testing.expectEqual(@as(UINT, 0x1074), LVM.SETITEMTEXTW);

    // TVM (TV_FIRST = 0x1100): the A/W delta here is +50/+62/+63
    try testing.expectEqual(@as(UINT, 0x1101), TVM.DELETEITEM);
    try testing.expectEqual(@as(UINT, 0x1102), TVM.EXPAND);
    try testing.expectEqual(@as(UINT, 0x110A), TVM.GETNEXTITEM);
    try testing.expectEqual(@as(UINT, 0x110B), TVM.SELECTITEM);
    try testing.expectEqual(@as(UINT, 0x1132), TVM.INSERTITEMW);
    try testing.expectEqual(@as(UINT, 0x113E), TVM.GETITEMW);
    try testing.expectEqual(@as(UINT, 0x113F), TVM.SETITEMW);
}

test "TVI sentinels" {
    // (HTREEITEM)(ULONG_PTR)-0x10000, -0xFFFF, -0xFFFE, -0xFFFD:
    // sign-extended negatives, identical to the SDK values.
    try testing.expectEqual(
        @as(usize, 0xFFFF_FFFF_FFFF_0000),
        @intFromPtr(TVI.ROOT orelse unreachable),
    );
    try testing.expectEqual(
        @as(usize, 0xFFFF_FFFF_FFFF_0001),
        @intFromPtr(TVI.FIRST orelse unreachable),
    );
    try testing.expectEqual(
        @as(usize, 0xFFFF_FFFF_FFFF_0002),
        @intFromPtr(TVI.LAST orelse unreachable),
    );
    try testing.expectEqual(
        @as(usize, 0xFFFF_FFFF_FFFF_0003),
        @intFromPtr(TVI.SORT orelse unreachable),
    );
    // sentinels must not collide with 32-bit zero-extended patterns,
    // which the control would take for real item pointers
    try testing.expect(@intFromPtr(TVI.ROOT orelse unreachable) != 0xFFFF_0000);
    try testing.expect(@intFromPtr(TVI.LAST orelse unreachable) != 0xFFFF_FFFF_FFFF_FFFF);
}
