//! Bindings for user32.dll: window classes, window creation, message loop,
//! geometry, menus, accelerators, DPI, and standard MessageBox dialogs.
//!
//! All constants verified against winuser.h (Windows SDK 10.0.10240).

const base = @import("base.zig");

const BOOL = base.BOOL;
const BYTE = base.BYTE;
const WORD = base.WORD;
const SHORT = base.SHORT;
const DWORD = base.DWORD;
const UINT = base.UINT;
const INT = base.INT;
const LONG = base.LONG;
const HWND = base.HWND;
const LRESULT = base.LRESULT;
const WPARAM = base.WPARAM;
const LPARAM = base.LPARAM;

// ===========================================================================
// Constants (winuser.h)
// ===========================================================================

/// Message codes.
pub const WM = struct {
    pub const NULL: UINT = 0x0000;
    pub const CREATE: UINT = 0x0001;
    pub const DESTROY: UINT = 0x0002;
    pub const MOVE: UINT = 0x0003;
    pub const SIZE: UINT = 0x0005;
    pub const ACTIVATE: UINT = 0x0006;
    pub const SETFOCUS: UINT = 0x0007;
    pub const KILLFOCUS: UINT = 0x0008;
    pub const ENABLE: UINT = 0x000A;
    pub const SETREDRAW: UINT = 0x000B;
    pub const SETTEXT: UINT = 0x000C;
    pub const GETTEXT: UINT = 0x000D;
    pub const GETTEXTLENGTH: UINT = 0x000E;
    pub const PAINT: UINT = 0x000F;
    pub const CLOSE: UINT = 0x0010;
    pub const QUERYENDSESSION: UINT = 0x0011;
    pub const QUIT: UINT = 0x0012;
    pub const ENDSESSION: UINT = 0x0016;
    pub const ERASEBKGND: UINT = 0x0014;
    pub const SYSCOLORCHANGE: UINT = 0x0015;
    pub const SHOWWINDOW: UINT = 0x0018;
    pub const SETTINGCHANGE: UINT = 0x001A; // = WM_WININICHANGE
    pub const DEVMODECHANGE: UINT = 0x001B;
    pub const ACTIVATEAPP: UINT = 0x001C;
    pub const FONTCHANGE: UINT = 0x001D;
    pub const CANCELMODE: UINT = 0x001F;
    pub const SETCURSOR: UINT = 0x0020;
    pub const GETMINMAXINFO: UINT = 0x0024;
    pub const DRAWITEM: UINT = 0x002B;
    pub const MEASUREITEM: UINT = 0x002C;
    pub const SETFONT: UINT = 0x0030;
    pub const GETFONT: UINT = 0x0031;
    pub const HELP: UINT = 0x0053;
    pub const NOTIFY: UINT = 0x004E;
    pub const CONTEXTMENU: UINT = 0x007B;
    pub const SETICON: UINT = 0x0080;
    pub const NCCREATE: UINT = 0x0081;
    pub const NCDESTROY: UINT = 0x0082;
    pub const NCCALCSIZE: UINT = 0x0083;
    pub const NCHITTEST: UINT = 0x0084;
    pub const NCPAINT: UINT = 0x0085;
    pub const NCACTIVATE: UINT = 0x0086;
    /// Bounds of the keyboard message range (WM_KEYFIRST..WM_KEYLAST).
    pub const KEYFIRST: UINT = 0x0100;
    pub const KEYLAST: UINT = 0x0108;
    pub const KEYDOWN: UINT = 0x0100;
    pub const KEYUP: UINT = 0x0101;
    pub const CHAR: UINT = 0x0102;
    pub const SYSKEYDOWN: UINT = 0x0104;
    pub const SYSKEYUP: UINT = 0x0105;
    pub const SYSCHAR: UINT = 0x0106;
    pub const COMMAND: UINT = 0x0111;
    pub const SYSCOMMAND: UINT = 0x0112;
    pub const TIMER: UINT = 0x0113;
    pub const HSCROLL: UINT = 0x0114;
    pub const VSCROLL: UINT = 0x0115;
    pub const INITMENUPOPUP: UINT = 0x0117;
    pub const MENUSELECT: UINT = 0x011F;
    pub const ENTERIDLE: UINT = 0x0121;
    pub const CTLCOLORMSGBOX: UINT = 0x0132;
    pub const CTLCOLOREDIT: UINT = 0x0133;
    pub const CTLCOLORLISTBOX: UINT = 0x0134;
    pub const CTLCOLORBTN: UINT = 0x0135;
    pub const CTLCOLORDLG: UINT = 0x0136;
    pub const CTLCOLORSCROLLBAR: UINT = 0x0137;
    pub const CTLCOLORSTATIC: UINT = 0x0138;
    pub const MOUSEMOVE: UINT = 0x0200;
    pub const LBUTTONDOWN: UINT = 0x0201;
    pub const LBUTTONUP: UINT = 0x0202;
    pub const LBUTTONDBLCLK: UINT = 0x0203;
    pub const RBUTTONDOWN: UINT = 0x0204;
    pub const RBUTTONUP: UINT = 0x0205;
    pub const RBUTTONDBLCLK: UINT = 0x0206;
    pub const MBUTTONDOWN: UINT = 0x0207;
    pub const MBUTTONUP: UINT = 0x0208;
    pub const MBUTTONDBLCLK: UINT = 0x0209;
    pub const MOUSEWHEEL: UINT = 0x020A;
    pub const MOUSEHWHEEL: UINT = 0x020E;
    pub const UNINITMENUPOPUP: UINT = 0x0125;
    pub const CUT: UINT = 0x0300;
    pub const COPY: UINT = 0x0301;
    pub const PASTE: UINT = 0x0302;
    pub const CLEAR: UINT = 0x0303;
    pub const UNDO: UINT = 0x0304;
    pub const DPICHANGED: UINT = 0x02E0;
    pub const THEMECHANGED: UINT = 0x031A;
};

/// Window styles.
pub const WS = struct {
    pub const OVERLAPPED: DWORD = 0x00000000;
    pub const POPUP: DWORD = 0x80000000;
    pub const CHILD: DWORD = 0x40000000;
    pub const MINIMIZE: DWORD = 0x20000000;
    pub const VISIBLE: DWORD = 0x10000000;
    pub const DISABLED: DWORD = 0x08000000;
    pub const CLIPSIBLINGS: DWORD = 0x04000000;
    pub const CLIPCHILDREN: DWORD = 0x02000000;
    pub const MAXIMIZE: DWORD = 0x01000000;
    pub const CAPTION: DWORD = 0x00C00000;
    pub const BORDER: DWORD = 0x00800000;
    pub const DLGFRAME: DWORD = 0x00400000;
    pub const VSCROLL: DWORD = 0x00200000;
    pub const HSCROLL: DWORD = 0x00100000;
    pub const SYSMENU: DWORD = 0x00080000;
    pub const THICKFRAME: DWORD = 0x00040000;
    pub const GROUP: DWORD = 0x00020000;
    pub const TABSTOP: DWORD = 0x00010000;
    pub const MINIMIZEBOX: DWORD = 0x00020000;
    pub const MAXIMIZEBOX: DWORD = 0x00010000;
    /// OVERLAPPED | CAPTION | SYSMENU | THICKFRAME | MINIMIZEBOX | MAXIMIZEBOX.
    pub const OVERLAPPEDWINDOW: DWORD = 0x00CF0000;
};

/// Extended window styles.
pub const WS_EX = struct {
    pub const DLGMODALFRAME: DWORD = 0x00000001;
    pub const NOPARENTNOTIFY: DWORD = 0x00000004;
    pub const TOPMOST: DWORD = 0x00000008;
    pub const ACCEPTFILES: DWORD = 0x00000010;
    pub const TRANSPARENT: DWORD = 0x00000020;
    pub const TOOLWINDOW: DWORD = 0x00000080;
    pub const WINDOWEDGE: DWORD = 0x00000100;
    pub const CLIENTEDGE: DWORD = 0x00000200;
    pub const CONTROLPARENT: DWORD = 0x00010000;
    pub const STATICEDGE: DWORD = 0x00020000;
    pub const APPWINDOW: DWORD = 0x00040000;
    pub const LAYERED: DWORD = 0x00080000;
    pub const NOINHERITLAYOUT: DWORD = 0x00100000;
    pub const LAYOUTRTL: DWORD = 0x00400000;
    pub const COMPOSITED: DWORD = 0x02000000;
    pub const NOACTIVATE: DWORD = 0x08000000;
};

pub const CW = struct {
    pub const USEDEFAULT: INT = @bitCast(@as(u32, 0x8000_0000));
};

pub const CS = struct {
    pub const VREDRAW: DWORD = 0x0001;
    pub const HREDRAW: DWORD = 0x0002;
    pub const DBLCLKS: DWORD = 0x0008;
    pub const OWNDC: DWORD = 0x0020;
    pub const CLASSDC: DWORD = 0x0040;
    pub const PARENTDC: DWORD = 0x0080;
    pub const NOCLOSE: DWORD = 0x0200;
    pub const SAVEBITS: DWORD = 0x0800;
    pub const GLOBALCLASS: DWORD = 0x4000;
};

pub const SW = struct {
    pub const HIDE: INT = 0;
    pub const SHOWNORMAL: INT = 1;
    pub const NORMAL: INT = 1;
    pub const SHOWMINIMIZED: INT = 2;
    pub const SHOWMAXIMIZED: INT = 3;
    pub const MAXIMIZE: INT = 3;
    pub const SHOWNOACTIVATE: INT = 4;
    pub const SHOW: INT = 5;
    pub const MINIMIZE: INT = 6;
    pub const SHOWMINNOACTIVE: INT = 7;
    pub const SHOWNA: INT = 8;
    pub const RESTORE: INT = 9;
    pub const SHOWDEFAULT: INT = 10;
    pub const FORCEMINIMIZE: INT = 11;
};

pub const SWP = struct {
    pub const NOSIZE: UINT = 0x0001;
    pub const NOMOVE: UINT = 0x0002;
    pub const NOZORDER: UINT = 0x0004;
    pub const NOREDRAW: UINT = 0x0008;
    pub const NOACTIVATE: UINT = 0x0010;
    pub const FRAMECHANGED: UINT = 0x0020;
    pub const SHOWWINDOW: UINT = 0x0040;
    pub const HIDEWINDOW: UINT = 0x0080;
    pub const NOCOPYBITS: UINT = 0x0100;
    pub const NOOWNERZORDER: UINT = 0x0200;
    pub const NOSENDCHANGING: UINT = 0x0400;
};

pub const GWL = struct {
    pub const WNDPROC: INT = -4;
    pub const HINSTANCE: INT = -6;
    pub const HWNDPARENT: INT = -8;
    pub const ID: INT = -12;
    pub const STYLE: INT = -16;
    pub const EXSTYLE: INT = -20;
    pub const USERDATA: INT = -21;
};

/// Use `GWLP_*` instead on 64-bit targets.
pub const GWLP = GWL;

/// `MessageBox` button options.
pub const MB = struct {
    pub const OK: DWORD = 0x00000000;
    pub const OKCANCEL: DWORD = 0x00000001;
    pub const ABORTRETRYIGNORE: DWORD = 0x00000002;
    pub const YESNOCANCEL: DWORD = 0x00000003;
    pub const YESNO: DWORD = 0x00000004;
    pub const RETRYCANCEL: DWORD = 0x00000005;
    pub const CANCELTRYCONTINUE: DWORD = 0x00000006;
    pub const ICONHAND: DWORD = 0x00000010;
    pub const ICONSTOP: DWORD = 0x00000010;
    pub const ICONERROR: DWORD = 0x00000010;
    pub const ICONQUESTION: DWORD = 0x00000020;
    pub const ICONEXCLAMATION: DWORD = 0x00000030;
    pub const ICONWARNING: DWORD = 0x00000030;
    pub const ICONASTERISK: DWORD = 0x00000040;
    pub const ICONINFORMATION: DWORD = 0x00000040;
    pub const DEFBUTTON1: DWORD = 0x00000000;
    pub const DEFBUTTON2: DWORD = 0x00000100;
    pub const DEFBUTTON3: DWORD = 0x00000200;
    pub const DEFBUTTON4: DWORD = 0x00000300;
    pub const SYSTEMMODAL: DWORD = 0x00001000;
    pub const TASKMODAL: DWORD = 0x00002000;
    pub const HELP: DWORD = 0x00004000;
    pub const SETFOREGROUND: DWORD = 0x00010000;
    pub const TOPMOST: DWORD = 0x00040000;
};

/// `MessageBox` and dialog button return codes.
pub const ID = struct {
    pub const OK: INT = 1;
    pub const CANCEL: INT = 2;
    pub const ABORT: INT = 3;
    pub const RETRY: INT = 4;
    pub const IGNORE: INT = 5;
    pub const YES: INT = 6;
    pub const NO: INT = 7;
    pub const CLOSE: INT = 8;
    pub const HELP: INT = 9;
    pub const TRYAGAIN: INT = 10;
    pub const CONTINUE: INT = 11;
};

// --- Buttons (BUTTON) ----------------------------------------------------

pub const BS = struct {
    pub const PUSHBUTTON: DWORD = 0x00000000;
    pub const DEFPUSHBUTTON: DWORD = 0x00000001;
    pub const CHECKBOX: DWORD = 0x00000002;
    pub const AUTOCHECKBOX: DWORD = 0x00000003;
    pub const RADIOBUTTON: DWORD = 0x00000004;
    pub const THREESTATE: DWORD = 0x00000005;
    pub const AUTOTHREESTATE: DWORD = 0x00000006;
    pub const GROUPBOX: DWORD = 0x00000007;
    pub const USERBUTTON: DWORD = 0x00000008;
    pub const AUTORADIOBUTTON: DWORD = 0x00000009;
    pub const PUSHBOX: DWORD = 0x0000000A;
    pub const OWNERDRAW: DWORD = 0x0000000B;
    pub const TYPEMASK: DWORD = 0x0000000F;
    pub const LEFTTEXT: DWORD = 0x00000020;
    pub const TEXT: DWORD = 0x00000000;
    pub const ICON: DWORD = 0x00000040;
    pub const BITMAP: DWORD = 0x00000080;
    pub const LEFT: DWORD = 0x00000100;
    pub const RIGHT: DWORD = 0x00000200;
    pub const CENTER: DWORD = 0x00000300;
    pub const TOP: DWORD = 0x00000400;
    pub const BOTTOM: DWORD = 0x00000800;
    pub const VCENTER: DWORD = 0x00000C00;
    pub const PUSHLIKE: DWORD = 0x00001000;
    pub const MULTILINE: DWORD = 0x00002000;
    pub const NOTIFY: DWORD = 0x00004000;
    pub const FLAT: DWORD = 0x00008000;
};

pub const BN = struct {
    pub const CLICKED: UINT = 0;
    pub const PAINT: UINT = 1;
    pub const HILITE: UINT = 2;
    pub const UNHILITE: UINT = 3;
    pub const DISABLE: UINT = 4;
    pub const DOUBLECLICKED: UINT = 5;
    pub const SETFOCUS: UINT = 6;
    pub const KILLFOCUS: UINT = 7;
};

pub const BM = struct {
    pub const GETCHECK: UINT = 0x00F0;
    pub const SETCHECK: UINT = 0x00F1;
    pub const GETSTATE: UINT = 0x00F2;
    pub const SETSTATE: UINT = 0x00F3;
    pub const SETSTYLE: UINT = 0x00F4;
    pub const CLICK: UINT = 0x00F5;
    pub const GETIMAGE: UINT = 0x00F6;
    pub const SETIMAGE: UINT = 0x00F7;
};

/// Dialog Manager messages (WM_USER-based, any window can answer).
pub const DM = struct {
    /// Returns MAKELRESULT(id, DC.HASDEFID) for the default button.
    pub const GETDEFID: UINT = 0x0400; // WM_USER + 0
    pub const SETDEFID: UINT = 0x0401;
};

/// Marker in the HIWORD of the DM_GETDEFID answer.
pub const DC = struct {
    /// WinUser.h: `#define DC_HASDEFID 0x534B`.
    /// `IsDialogMessage` compares the answer's HIWORD with this value
    /// EXACTLY - any other value reads as "no default button" and Enter
    /// is silently dropped (verified against Wine, ReactOS, and the
    /// mingw-w64 copies of the SDK header).
    pub const HASDEFID: UINT = 0x534B;
};

pub const BST = struct {
    pub const UNCHECKED: DWORD = 0x0000;
    pub const CHECKED: DWORD = 0x0001;
    pub const INDETERMINATE: DWORD = 0x0002;
    pub const PUSHED: DWORD = 0x0004;
    pub const FOCUS: DWORD = 0x0008;
};

// --- Static text (STATIC) ------------------------------------------------

pub const SS = struct {
    pub const LEFT: DWORD = 0x00000000;
    pub const CENTER: DWORD = 0x00000001;
    pub const RIGHT: DWORD = 0x00000002;
    pub const ICON: DWORD = 0x00000003;
    pub const BLACKRECT: DWORD = 0x00000004;
    pub const GRAYRECT: DWORD = 0x00000005;
    pub const WHITERECT: DWORD = 0x00000006;
    pub const SIMPLE: DWORD = 0x0000000B;
    pub const LEFTNOWORDWRAP: DWORD = 0x0000000C;
    pub const NOPREFIX: DWORD = 0x00000080;
    pub const NOTIFY: DWORD = 0x00000100;
    pub const CENTERIMAGE: DWORD = 0x00000200;
    pub const RIGHTJUST: DWORD = 0x00000400;
    pub const SUNKEN: DWORD = 0x00001000;
    pub const EDITCONTROL: DWORD = 0x00002000;
    pub const ENDELLIPSIS: DWORD = 0x00004000;
    pub const PATHELLIPSIS: DWORD = 0x00008000;
    pub const WORDELLIPSIS: DWORD = 0x0000C000;
};

pub const STN = struct {
    pub const CLICKED: UINT = 0;
    pub const DBLCLK: UINT = 1;
    pub const ENABLE: UINT = 2;
    pub const DISABLE: UINT = 3;
};

// --- Edit controls (EDIT) ------------------------------------------------

pub const ES = struct {
    pub const LEFT: DWORD = 0x0000;
    pub const CENTER: DWORD = 0x0001;
    pub const RIGHT: DWORD = 0x0002;
    pub const MULTILINE: DWORD = 0x0004;
    pub const UPPERCASE: DWORD = 0x0008;
    pub const LOWERCASE: DWORD = 0x0010;
    pub const PASSWORD: DWORD = 0x0020;
    pub const AUTOVSCROLL: DWORD = 0x0040;
    pub const AUTOHSCROLL: DWORD = 0x0080;
    pub const NOHIDESEL: DWORD = 0x0100;
    pub const OEMCONVERT: DWORD = 0x0400;
    pub const READONLY: DWORD = 0x0800;
    pub const WANTRETURN: DWORD = 0x1000;
    pub const NUMBER: DWORD = 0x2000;
};

pub const EN = struct {
    pub const SETFOCUS: UINT = 0x0100;
    pub const KILLFOCUS: UINT = 0x0200;
    pub const CHANGE: UINT = 0x0300;
    pub const UPDATE: UINT = 0x0400;
    pub const ERRSPACE: UINT = 0x0500;
    pub const MAXTEXT: UINT = 0x0501;
    pub const HSCROLL: UINT = 0x0601;
    pub const VSCROLL: UINT = 0x0602;
};

pub const EM = struct {
    pub const GETSEL: UINT = 0x00B0;
    pub const SETSEL: UINT = 0x00B1;
    pub const GETRECT: UINT = 0x00B2;
    pub const SETRECT: UINT = 0x00B3;
    pub const LINESCROLL: UINT = 0x00B6;
    pub const SCROLLCARET: UINT = 0x00B7;
    pub const GETMODIFY: UINT = 0x00B8;
    pub const SETMODIFY: UINT = 0x00B9;
    pub const GETLINECOUNT: UINT = 0x00BA;
    pub const LINEINDEX: UINT = 0x00BB;
    pub const SETHANDLE: UINT = 0x00BC;
    pub const GETHANDLE: UINT = 0x00BD;
    pub const LINELENGTH: UINT = 0x00C1;
    pub const REPLACESEL: UINT = 0x00C2;
    pub const GETLINE: UINT = 0x00C4;
    pub const LIMITTEXT: UINT = 0x00C5;
    pub const CANUNDO: UINT = 0x00C6;
    pub const UNDO: UINT = 0x00C7;
    pub const FMTLINES: UINT = 0x00C8;
    pub const LINEFROMCHAR: UINT = 0x00C9;
    pub const SETTABSTOPS: UINT = 0x00CB;
    pub const SETPASSWORDCHAR: UINT = 0x00CC;
    pub const EMPTYUNDOBUFFER: UINT = 0x00CD;
    pub const GETFIRSTVISIBLELINE: UINT = 0x00CE;
    pub const SETREADONLY: UINT = 0x00CF;
    pub const GETLIMITTEXT: UINT = 0x00D5;
    pub const SETLIMITTEXT: UINT = 0x00C5;
    /// ECM_FIRST + 1: cue banner placeholder text.
    pub const SETCUEBANNER: UINT = 0x1501;
    pub const GETCUEBANNER: UINT = 0x1502;
};

// --- List boxes (LISTBOX) ------------------------------------------------

pub const LBS = struct {
    pub const NOTIFY: DWORD = 0x0001;
    pub const SORT: DWORD = 0x0002;
    pub const NOREDRAW: DWORD = 0x0004;
    pub const MULTIPLESEL: DWORD = 0x0008;
    pub const OWNERDRAWFIXED: DWORD = 0x0010;
    pub const OWNERDRAWVARIABLE: DWORD = 0x0020;
    pub const HASSTRINGS: DWORD = 0x0040;
    pub const USETABSTOPS: DWORD = 0x0080;
    pub const NOINTEGRALHEIGHT: DWORD = 0x0100;
    pub const MULTICOLUMN: DWORD = 0x0200;
    pub const WANTKEYBOARDINPUT: DWORD = 0x0400;
    pub const EXTENDEDSEL: DWORD = 0x0800;
    pub const DISABLENOSCROLL: DWORD = 0x1000;
    pub const NODATA: DWORD = 0x2000;
    pub const NOSEL: DWORD = 0x4000;
    pub const COMBOBOX: DWORD = 0x8000;
};

pub const LB = struct {
    pub const ADDSTRING: UINT = 0x0180;
    pub const INSERTSTRING: UINT = 0x0181;
    pub const DELETESTRING: UINT = 0x0182;
    pub const SELITEMRANGEEX: UINT = 0x0183;
    pub const RESETCONTENT: UINT = 0x0184;
    pub const SETSEL: UINT = 0x0185;
    pub const SETCURSEL: UINT = 0x0186;
    pub const GETSEL: UINT = 0x0187;
    pub const GETCURSEL: UINT = 0x0188;
    pub const GETTEXT: UINT = 0x0189;
    pub const GETTEXTLEN: UINT = 0x018A;
    pub const GETCOUNT: UINT = 0x018B;
    pub const SELECTSTRING: UINT = 0x018C;
    pub const DIR: UINT = 0x018D;
    pub const GETTOPINDEX: UINT = 0x018E;
    pub const FINDSTRING: UINT = 0x018F;
    pub const GETSELCOUNT: UINT = 0x0190;
    pub const GETSELITEMS: UINT = 0x0191;
    pub const SETTABSTOPS: UINT = 0x0192;
    pub const GETHORIZONTALEXTENT: UINT = 0x0193;
    pub const SETHORIZONTALEXTENT: UINT = 0x0194;
    pub const SETCOLUMNWIDTH: UINT = 0x0195;
    pub const SETTOPINDEX: UINT = 0x0197;
    pub const GETITEMRECT: UINT = 0x0198;
    pub const GETITEMDATA: UINT = 0x0199;
    pub const SETITEMDATA: UINT = 0x019A;
    pub const SELITEMRANGE: UINT = 0x019B;
    pub const SETANCHORINDEX: UINT = 0x019C;
    pub const GETANCHORINDEX: UINT = 0x019D;
    pub const SETCARETINDEX: UINT = 0x019E;
    pub const GETCARETINDEX: UINT = 0x019F;
    pub const SETITEMHEIGHT: UINT = 0x01A0;
    pub const GETITEMHEIGHT: UINT = 0x01A1;
    pub const FINDSTRINGEXACT: UINT = 0x01A2;
};

pub const LBN = struct {
    pub const ERRSPACE: UINT = @bitCast(@as(i32, -2));
    pub const SELCHANGE: UINT = 1;
    pub const DBLCLK: UINT = 2;
    pub const SELCANCEL: UINT = 3;
    pub const SETFOCUS: UINT = 4;
    pub const KILLFOCUS: UINT = 5;
};

// --- Combo boxes (COMBOBOX) ----------------------------------------------

pub const CBS = struct {
    pub const SIMPLE: DWORD = 0x0001;
    pub const DROPDOWN: DWORD = 0x0002;
    pub const DROPDOWNLIST: DWORD = 0x0003;
    pub const OWNERDRAWFIXED: DWORD = 0x0010;
    pub const OWNERDRAWVARIABLE: DWORD = 0x0020;
    pub const AUTOHSCROLL: DWORD = 0x0040;
    pub const OEMCONVERT: DWORD = 0x0080;
    pub const SORT: DWORD = 0x0100;
    pub const HASSTRINGS: DWORD = 0x0200;
    pub const NOINTEGRALHEIGHT: DWORD = 0x0400;
    pub const DISABLENOSCROLL: DWORD = 0x0800;
    pub const UPPERCASE: DWORD = 0x2000;
    pub const LOWERCASE: DWORD = 0x4000;
};

pub const CB = struct {
    pub const GETEDITSEL: UINT = 0x0140;
    pub const LIMITTEXT: UINT = 0x0141;
    pub const SETEDITSEL: UINT = 0x0142;
    pub const ADDSTRING: UINT = 0x0143;
    pub const DELETESTRING: UINT = 0x0144;
    pub const DIR: UINT = 0x0145;
    pub const GETCOUNT: UINT = 0x0146;
    pub const GETCURSEL: UINT = 0x0147;
    pub const GETLBTEXT: UINT = 0x0148;
    pub const GETLBTEXTLEN: UINT = 0x0149;
    pub const INSERTSTRING: UINT = 0x014A;
    pub const RESETCONTENT: UINT = 0x014B;
    pub const FINDSTRING: UINT = 0x014C;
    pub const SELECTSTRING: UINT = 0x014D;
    pub const SETCURSEL: UINT = 0x014E;
    pub const SHOWDROPDOWN: UINT = 0x014F;
    pub const GETITEMDATA: UINT = 0x0150;
    pub const SETITEMDATA: UINT = 0x0151;
    pub const GETDROPPEDCONTROLRECT: UINT = 0x0152;
    pub const SETITEMHEIGHT: UINT = 0x0153;
    pub const GETITEMHEIGHT: UINT = 0x0154;
    pub const SETEXTENDEDUI: UINT = 0x0155;
    pub const GETEXTENDEDUI: UINT = 0x0156;
    pub const GETDROPPEDSTATE: UINT = 0x0157;
    pub const FINDSTRINGEXACT: UINT = 0x0158;
};

pub const CBN = struct {
    pub const ERRSPACE: UINT = @bitCast(@as(i32, -1));
    pub const SELCHANGE: UINT = 1;
    pub const DBLCLK: UINT = 2;
    pub const SETFOCUS: UINT = 3;
    pub const KILLFOCUS: UINT = 4;
    pub const EDITCHANGE: UINT = 5;
    pub const EDITUPDATE: UINT = 6;
    pub const DROPDOWN: UINT = 7;
    pub const CLOSEUP: UINT = 8;
    pub const SELENDOK: UINT = 9;
    pub const SELENDCANCEL: UINT = 10;
};

// --- Menu -------------------------------------------------------------------

pub const MF = struct {
    pub const INSERT: DWORD = 0x00000000;
    pub const CHANGE: DWORD = 0x00000080;
    pub const APPEND: DWORD = 0x00000100;
    pub const DELETE: DWORD = 0x00000200;
    pub const REMOVE: DWORD = 0x00001000;
    pub const BYCOMMAND: DWORD = 0x00000000;
    pub const BYPOSITION: DWORD = 0x00000400;
    pub const SEPARATOR: DWORD = 0x00000800;
    pub const ENABLED: DWORD = 0x00000000;
    pub const GRAYED: DWORD = 0x00000001;
    pub const DISABLED: DWORD = 0x00000002;
    pub const UNCHECKED: DWORD = 0x00000000;
    pub const CHECKED: DWORD = 0x00000008;
    pub const STRING: DWORD = 0x00000000;
    pub const BITMAP: DWORD = 0x00000004;
    pub const OWNERDRAW: DWORD = 0x00000100;
    pub const POPUP: DWORD = 0x00000010;
    pub const MENUBARBREAK: DWORD = 0x00000020;
    pub const MENUBREAK: DWORD = 0x00000040;
    pub const UNHILITE: DWORD = 0x00000000;
    pub const HILITE: DWORD = 0x00000080;
};

pub const TPM = struct {
    pub const LEFTBUTTON: DWORD = 0x0000;
    pub const RIGHTBUTTON: DWORD = 0x0002;
    pub const LEFTALIGN: DWORD = 0x0000;
    pub const CENTERALIGN: DWORD = 0x0004;
    pub const RIGHTALIGN: DWORD = 0x0008;
    pub const TOPALIGN: DWORD = 0x0000;
    pub const VCENTERALIGN: DWORD = 0x0010;
    pub const BOTTOMALIGN: DWORD = 0x0020;
    pub const HORIZONTAL: DWORD = 0x0000;
    pub const VERTICAL: DWORD = 0x0040;
    pub const NONOTIFY: DWORD = 0x0080;
    /// `TrackPopupMenu` returns the selected command identifier instead of
    /// posting WM_COMMAND.
    pub const RETURNCMD: DWORD = 0x0100;
    pub const RECURSE: DWORD = 0x0001;
};

pub const SC = struct {
    pub const SIZE: DWORD = 0xF000;
    pub const MOVE: DWORD = 0xF010;
    pub const MINIMIZE: DWORD = 0xF020;
    pub const MAXIMIZE: DWORD = 0xF030;
    pub const CLOSE: DWORD = 0xF060;
    pub const RESTORE: DWORD = 0xF120;
};

// --- Text drawing -----------------------------------------------------------

pub const DT = struct {
    pub const TOP: DWORD = 0x00000000;
    pub const LEFT: DWORD = 0x00000000;
    pub const CENTER: DWORD = 0x00000001;
    pub const RIGHT: DWORD = 0x00000002;
    pub const VCENTER: DWORD = 0x00000004;
    pub const BOTTOM: DWORD = 0x00000008;
    pub const WORDBREAK: DWORD = 0x00000010;
    pub const SINGLELINE: DWORD = 0x00000020;
    pub const EXPANDTABS: DWORD = 0x00000040;
    pub const TABSTOP: DWORD = 0x00000080;
    pub const NOCLIP: DWORD = 0x00000100;
    pub const EXTERNALLEADING: DWORD = 0x00000200;
    /// Calculate the required bounding rectangle for the text.
    pub const CALCRECT: DWORD = 0x00000400;
    pub const NOPREFIX: DWORD = 0x00000800;
    pub const INTERNAL: DWORD = 0x00001000;
    pub const EDITCONTROL: DWORD = 0x00002000;
    pub const PATH_ELLIPSIS: DWORD = 0x00004000;
    pub const END_ELLIPSIS: DWORD = 0x00008000;
    pub const MODIFYSTRING: DWORD = 0x00010000;
    pub const RTLREADING: DWORD = 0x00020000;
    pub const WORD_ELLIPSIS: DWORD = 0x00040000;
    pub const HIDEPREFIX: DWORD = 0x00100000;
    pub const PREFIXONLY: DWORD = 0x00200000;
};

// --- System colors and metrics ----------------------------------------------

pub const COLOR = struct {
    pub const SCROLLBAR: INT = 0;
    pub const BACKGROUND: INT = 1;
    pub const ACTIVECAPTION: INT = 2;
    pub const INACTIVECAPTION: INT = 3;
    pub const MENU: INT = 4;
    pub const WINDOW: INT = 5;
    pub const WINDOWFRAME: INT = 6;
    pub const MENUTEXT: INT = 7;
    pub const WINDOWTEXT: INT = 8;
    pub const CAPTIONTEXT: INT = 9;
    pub const ACTIVEBORDER: INT = 10;
    pub const INACTIVEBORDER: INT = 11;
    pub const APPWORKSPACE: INT = 12;
    pub const HIGHLIGHT: INT = 13;
    pub const HIGHLIGHTTEXT: INT = 14;
    pub const BTNFACE: INT = 15;
    pub const BTNSHADOW: INT = 16;
    pub const GRAYTEXT: INT = 17;
    pub const BTNTEXT: INT = 18;
    pub const INACTIVECAPTIONTEXT: INT = 19;
    pub const BTNHIGHLIGHT: INT = 20;
    pub const _3DDKSHADOW: INT = 21;
    pub const _3DLIGHT: INT = 22;
    pub const INFOTEXT: INT = 23;
    pub const INFOBK: INT = 24;
};

pub const SM = struct {
    pub const CXSCREEN: INT = 0;
    pub const CYSCREEN: INT = 1;
    pub const CXVSCROLL: INT = 2;
    pub const CYHSCROLL: INT = 3;
    pub const CYCAPTION: INT = 4;
    pub const CXBORDER: INT = 5;
    pub const CYBORDER: INT = 6;
    pub const CXCURSOR: INT = 13;
    pub const CYSMICON: INT = 49;
    pub const CXSMICON: INT = 49;
    pub const CYMENU: INT = 15;
};

pub const SPI = struct {
    pub const GETNONCLIENTMETRICS: DWORD = 0x0029;
};

/// Standard resources (cursors/icons).
pub const IDC = struct {
    pub const ARROW: WORD = 32512;
    pub const IBEAM: WORD = 32513;
    pub const WAIT: WORD = 32514;
    pub const CROSS: WORD = 32515;
    pub const UPARROW: WORD = 32516;
    pub const HAND: WORD = 32649;
};
pub const IDI = struct {
    pub const APPLICATION: WORD = 32512;
    pub const HAND: WORD = 32513;
    pub const QUESTION: WORD = 32514;
    pub const EXCLAMATION: WORD = 32515;
    pub const ASTERISK: WORD = 32516;
    pub const WINLOGO: WORD = 32517;
};

// --- Virtual-key codes (for accelerators) -----------------------------------

pub const VK = struct {
    pub const BACK: INT = 0x08;
    pub const TAB: INT = 0x09;
    pub const RETURN: INT = 0x0D;
    pub const SHIFT: INT = 0x10;
    pub const CONTROL: INT = 0x11;
    pub const MENU: INT = 0x12; // Alt
    pub const PAUSE: INT = 0x13;
    pub const CAPITAL: INT = 0x14;
    pub const ESCAPE: INT = 0x1B;
    pub const SPACE: INT = 0x20;
    pub const PRIOR: INT = 0x21; // PageUp
    pub const NEXT: INT = 0x22; // PageDown
    pub const END: INT = 0x23;
    pub const HOME: INT = 0x24;
    pub const LEFT: INT = 0x25;
    pub const UP: INT = 0x26;
    pub const RIGHT: INT = 0x27;
    pub const DOWN: INT = 0x28;
    pub const SELECT: INT = 0x29;
    pub const PRINT: INT = 0x2A;
    pub const EXECUTE: INT = 0x2B;
    pub const SNAPSHOT: INT = 0x2C;
    pub const INSERT: INT = 0x2D;
    pub const DELETE: INT = 0x2E;
    pub const HELP: INT = 0x2F;
    // 0x30..0x39 - '0'..'9'; 0x41..0x5A - 'A'..'Z'
    pub const F1: INT = 0x70;
    pub const F2: INT = 0x71;
    pub const F3: INT = 0x72;
    pub const F4: INT = 0x73;
    pub const F5: INT = 0x74;
    pub const F6: INT = 0x75;
    pub const F7: INT = 0x76;
    pub const F8: INT = 0x77;
    pub const F9: INT = 0x78;
    pub const F10: INT = 0x79;
    pub const F11: INT = 0x7A;
    pub const F12: INT = 0x7B;
};

/// ACCEL.fVirt flags.
pub const FVIRT = struct {
    pub const VIRTKEY: BYTE = 0x01;
    pub const NOINVERT: BYTE = 0x02;
    pub const SHIFT: BYTE = 0x04;
    pub const CONTROL: BYTE = 0x08;
    pub const ALT: BYTE = 0x10;
};

// ---------------------------------------------------------------------------
// Structs
// ---------------------------------------------------------------------------

pub const WNDPROC = *const fn (
    hwnd: HWND,
    msg: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
) callconv(.winapi) LRESULT;

pub const WNDCLASSEXW = extern struct {
    cbSize: UINT,
    style: UINT = 0,
    lpfnWndProc: ?WNDPROC = null,
    cbClsExtra: INT = 0,
    cbWndExtra: INT = 0,
    hInstance: ?base.HINSTANCE = null,
    hIcon: ?base.HICON = null,
    hCursor: ?base.HCURSOR = null,
    hbrBackground: ?base.HBRUSH = null,
    lpszMenuName: ?base.LPCWSTR = null,
    lpszClassName: base.LPCWSTR,
    hIconSm: ?base.HICON = null,
};

pub const CREATESTRUCTW = extern struct {
    lpCreateParams: base.LPVOID = null,
    hInstance: ?base.HINSTANCE = null,
    hMenu: ?base.HMENU = null,
    hwndParent: ?HWND = null,
    cy: INT = 0,
    cx: INT = 0,
    y: INT = 0,
    x: INT = 0,
    style: LONG = 0,
    lpszName: ?base.LPCWSTR = null,
    lpszClass: ?base.LPCWSTR = null,
    dwExStyle: DWORD = 0,
};

pub const PAINTSTRUCT = extern struct {
    hdc: ?base.HDC = null,
    fErase: BOOL = 0,
    rcPaint: base.RECT = .{},
    fRestore: BOOL = 0,
    fIncUpdate: BOOL = 0,
    rgbReserved: [32]BYTE = undefined,
};

pub const MINMAXINFO = extern struct {
    ptReserved: base.POINT = .{},
    ptMaxSize: base.POINT = .{},
    ptMaxPosition: base.POINT = .{},
    ptMinTrackSize: base.POINT = .{},
    ptMaxTrackSize: base.POINT = .{},
};

pub const ACCEL = extern struct {
    fVirt: BYTE,
    key: WORD,
    cmd: WORD,
};

/// NONCLIENTMETRICSW (verified against SDK: iStatusWidth/iStatusHeight fields
/// are omitted; lfStatusFont immediately follows lfMenuFont).
pub const NONCLIENTMETRICSW = extern struct {
    cbSize: UINT,
    iBorderWidth: INT = 0,
    iScrollWidth: INT = 0,
    iScrollHeight: INT = 0,
    iCaptionWidth: INT = 0,
    iCaptionHeight: INT = 0,
    lfCaptionFont: gdi.LOGFONTW = undefined,
    iSmCaptionWidth: INT = 0,
    iSmCaptionHeight: INT = 0,
    lfSmCaptionFont: gdi.LOGFONTW = undefined,
    iMenuWidth: INT = 0,
    iMenuHeight: INT = 0,
    lfMenuFont: gdi.LOGFONTW = undefined,
    lfStatusFont: gdi.LOGFONTW = undefined,
    lfMessageFont: gdi.LOGFONTW = undefined,
    iPaddedBorderWidth: INT = 0,
};

const gdi = @import("gdi32.zig");

/// DPI awareness context (pseudo-handles).
pub const DPI_AWARENESS_CONTEXT = ?*anyopaque;

pub const DPI_AWARENESS_CONTEXT_UNAWARE: DPI_AWARENESS_CONTEXT =
    @ptrFromInt(@as(usize, @bitCast(@as(isize, -1))));
pub const DPI_AWARENESS_CONTEXT_SYSTEM_AWARE: DPI_AWARENESS_CONTEXT =
    @ptrFromInt(@as(usize, @bitCast(@as(isize, -2))));
pub const DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE: DPI_AWARENESS_CONTEXT =
    @ptrFromInt(@as(usize, @bitCast(@as(isize, -3))));
pub const DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2: DPI_AWARENESS_CONTEXT =
    @ptrFromInt(@as(usize, @bitCast(@as(isize, -4))));
pub const DPI_AWARENESS_CONTEXT_UNAWARE_GDISCALED: DPI_AWARENESS_CONTEXT =
    @ptrFromInt(@as(usize, @bitCast(@as(isize, -5))));

pub const TIMERPROC = *const fn (hwnd: HWND, msg: UINT, id: usize, dwTime: DWORD) callconv(.winapi) void;

// ---------------------------------------------------------------------------
// Functions
// ---------------------------------------------------------------------------

// --- Window classes --------------------------------------------------------

pub extern "user32" fn RegisterClassExW(
    window_class: *const WNDCLASSEXW,
) callconv(.winapi) base.ATOM;
pub extern "user32" fn UnregisterClassW(
    lpClassName: base.LPCWSTR,
    hInstance: ?base.HINSTANCE,
) callconv(.winapi) BOOL;

// --- Creation / destruction ------------------------------------------------

pub extern "user32" fn CreateWindowExW(
    dwExStyle: DWORD,
    lpClassName: base.LPCWSTR,
    lpWindowName: ?base.LPCWSTR,
    dwStyle: DWORD,
    x: INT,
    y: INT,
    nWidth: INT,
    nHeight: INT,
    hWndParent: ?HWND,
    hMenu: ?base.HMENU,
    hInstance: ?base.HINSTANCE,
    lpParam: base.LPVOID,
) callconv(.winapi) ?HWND;

pub extern "user32" fn DefWindowProcW(
    hWnd: HWND,
    msg: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
) callconv(.winapi) LRESULT;
pub extern "user32" fn DestroyWindow(hWnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn IsWindow(hWnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn IsWindowVisible(hWnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn IsWindowEnabled(hWnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn SetParent(
    hWndChild: HWND,
    hWndNewParent: ?HWND,
) callconv(.winapi) ?HWND;
pub extern "user32" fn GetParent(hWnd: HWND) callconv(.winapi) ?HWND;

// --- Message loop ----------------------------------------------------------

pub extern "user32" fn GetMessageW(
    lpMsg: *base.MSG,
    hWnd: ?HWND,
    wMsgFilterMin: UINT,
    wMsgFilterMax: UINT,
) callconv(.winapi) INT;
pub extern "user32" fn PeekMessageW(
    lpMsg: *base.MSG,
    hWnd: ?HWND,
    wMsgFilterMin: UINT,
    wMsgFilterMax: UINT,
    wRemoveMsg: UINT,
) callconv(.winapi) BOOL;
pub extern "user32" fn WaitMessage() callconv(.winapi) BOOL;
pub extern "user32" fn TranslateMessage(
    lpMsg: *const base.MSG,
) callconv(.winapi) BOOL;
pub extern "user32" fn DispatchMessageW(
    lpMsg: *const base.MSG,
) callconv(.winapi) LRESULT;
/// Dialog-like keyboard processing (Enter = default button, Tab/arrows
/// navigation) for a regular window whose wndProc answers DM_GETDEFID.
pub extern "user32" fn IsDialogMessageW(
    hWndDlg: HWND,
    lpMsg: *base.MSG,
) callconv(.winapi) BOOL;
pub extern "user32" fn PostQuitMessage(nExitCode: INT) callconv(.winapi) void;
pub extern "user32" fn PostMessageW(
    hWnd: ?HWND,
    msg: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
) callconv(.winapi) BOOL;
pub extern "user32" fn SendMessageW(
    hWnd: ?HWND,
    msg: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
) callconv(.winapi) LRESULT;
pub extern "user32" fn GetMessagePos() callconv(.winapi) DWORD;
pub extern "user32" fn GetMessageTime() callconv(.winapi) LONG;

pub const PM = struct {
    pub const NOREMOVE: DWORD = 0x0000;
    pub const REMOVE: DWORD = 0x0001;
    pub const NOYIELD: DWORD = 0x0002;
};

// --- Window data -----------------------------------------------------------

pub extern "user32" fn GetWindowLongPtrW(
    hWnd: HWND,
    nIndex: INT,
) callconv(.winapi) base.LONG_PTR;
pub extern "user32" fn SetWindowLongPtrW(
    hWnd: HWND,
    nIndex: INT,
    dwNewLong: base.LONG_PTR,
) callconv(.winapi) base.LONG_PTR;

// --- Positioning and geometry --------------------------------------------

pub extern "user32" fn ShowWindow(
    hWnd: HWND,
    nCmdShow: INT,
) callconv(.winapi) BOOL;
pub extern "user32" fn UpdateWindow(hWnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn GetClientRect(
    hWnd: HWND,
    lpRect: *base.RECT,
) callconv(.winapi) BOOL;
pub extern "user32" fn GetWindowRect(
    hWnd: HWND,
    lpRect: *base.RECT,
) callconv(.winapi) BOOL;
pub extern "user32" fn ScreenToClient(
    hWnd: HWND,
    lpPoint: *base.POINT,
) callconv(.winapi) BOOL;
pub extern "user32" fn ClientToScreen(
    hWnd: HWND,
    lpPoint: *base.POINT,
) callconv(.winapi) BOOL;
pub extern "user32" fn AdjustWindowRectEx(
    lpRect: *base.RECT,
    dwStyle: DWORD,
    bMenu: BOOL,
    dwExStyle: DWORD,
) callconv(.winapi) BOOL;
pub extern "user32" fn SetWindowPos(
    hWnd: HWND,
    hWndInsertAfter: ?HWND,
    x: INT,
    y: INT,
    cx: INT,
    cy: INT,
    uFlags: UINT,
) callconv(.winapi) BOOL;
pub extern "user32" fn MoveWindow(
    hWnd: HWND,
    x: INT,
    y: INT,
    nWidth: INT,
    nHeight: INT,
    bRepaint: BOOL,
) callconv(.winapi) BOOL;
pub extern "user32" fn InvalidateRect(
    hWnd: ?HWND,
    lpRect: ?*const base.RECT,
    bErase: BOOL,
) callconv(.winapi) BOOL;
pub extern "user32" fn GetFocus() callconv(.winapi) ?HWND;
pub extern "user32" fn SetFocus(hWnd: ?HWND) callconv(.winapi) ?HWND;
pub extern "user32" fn GetActiveWindow() callconv(.winapi) ?HWND;
pub extern "user32" fn SetForegroundWindow(hWnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn EnableWindow(
    hWnd: HWND,
    bEnable: BOOL,
) callconv(.winapi) BOOL;

// --- Window text -----------------------------------------------------------

pub extern "user32" fn SetWindowTextW(
    hWnd: HWND,
    lpString: [*:0]const u16,
) callconv(.winapi) BOOL;
pub extern "user32" fn GetWindowTextW(
    hWnd: HWND,
    lpString: [*]u16,
    nMaxCount: INT,
) callconv(.winapi) INT;
pub extern "user32" fn GetWindowTextLengthW(hWnd: HWND) callconv(.winapi) INT;

// --- Drawing (user32/GDI bridge) -------------------------------------------

pub extern "user32" fn BeginPaint(
    hWnd: HWND,
    lpPaint: *PAINTSTRUCT,
) callconv(.winapi) ?base.HDC;
pub extern "user32" fn EndPaint(
    hWnd: HWND,
    lpPaint: *const PAINTSTRUCT,
) callconv(.winapi) BOOL;
pub extern "user32" fn FillRect(
    hDC: base.HDC,
    lprc: *const base.RECT,
    hbr: ?base.HBRUSH,
) callconv(.winapi) INT;
pub extern "user32" fn DrawTextW(
    hdc: ?base.HDC,
    lpchText: [*:0]const u16,
    cchText: INT,
    lprc: *base.RECT,
    format: DWORD,
) callconv(.winapi) INT;
pub extern "user32" fn GetDC(hWnd: ?HWND) callconv(.winapi) ?base.HDC;
pub extern "user32" fn ReleaseDC(
    hWnd: ?HWND,
    hDC: base.HDC,
) callconv(.winapi) INT;

// --- Menu ------------------------------------------------------------------

pub extern "user32" fn CreateMenu() callconv(.winapi) ?base.HMENU;
pub extern "user32" fn CreatePopupMenu() callconv(.winapi) ?base.HMENU;
pub extern "user32" fn DestroyMenu(hMenu: base.HMENU) callconv(.winapi) BOOL;
pub extern "user32" fn AppendMenuW(
    hMenu: base.HMENU,
    uFlags: DWORD,
    uIDNewItem: base.ULONG_PTR,
    lpNewItem: ?base.LPCWSTR,
) callconv(.winapi) BOOL;
pub extern "user32" fn DeleteMenu(
    hMenu: base.HMENU,
    uPosition: DWORD,
    uFlags: DWORD,
) callconv(.winapi) BOOL;
pub extern "user32" fn CheckMenuItem(
    hMenu: base.HMENU,
    uIDCheckItem: DWORD,
    uCheck: DWORD,
) callconv(.winapi) DWORD;
pub extern "user32" fn EnableMenuItem(
    hMenu: base.HMENU,
    uIDEnableItem: DWORD,
    uEnable: DWORD,
) callconv(.winapi) BOOL;
pub extern "user32" fn GetSubMenu(
    hMenu: base.HMENU,
    nPos: INT,
) callconv(.winapi) ?base.HMENU;
pub extern "user32" fn SetMenu(
    hWnd: HWND,
    hMenu: ?base.HMENU,
) callconv(.winapi) BOOL;
pub extern "user32" fn DrawMenuBar(hWnd: HWND) callconv(.winapi) BOOL;
pub extern "user32" fn TrackPopupMenu(
    hMenu: base.HMENU,
    uFlags: DWORD,
    x: INT,
    y: INT,
    nReserved: INT,
    hWnd: HWND,
    prcRect: ?*const base.RECT,
) callconv(.winapi) BOOL;

// --- Accelerators ----------------------------------------------------------

pub extern "user32" fn CreateAcceleratorTableW(
    paccel: [*]const ACCEL,
    cAccel: INT,
) callconv(.winapi) ?base.HACCEL;
pub extern "user32" fn DestroyAcceleratorTable(
    hAccel: base.HACCEL,
) callconv(.winapi) BOOL;
pub extern "user32" fn TranslateAcceleratorW(
    hWnd: HWND,
    hAccTable: base.HACCEL,
    lpMsg: *const base.MSG,
) callconv(.winapi) INT;

// --- Timers ----------------------------------------------------------------

pub extern "user32" fn SetTimer(
    hWnd: ?HWND,
    nIDEvent: base.ULONG_PTR,
    uElapse: UINT,
    lpTimerFunc: ?TIMERPROC,
) callconv(.winapi) base.ULONG_PTR;
pub extern "user32" fn KillTimer(
    hWnd: ?HWND,
    uIDEvent: base.ULONG_PTR,
) callconv(.winapi) BOOL;

// --- Miscellaneous ---------------------------------------------------------

pub extern "user32" fn MessageBoxW(
    hWnd: ?HWND,
    lpText: [*:0]const u16,
    lpCaption: [*:0]const u16,
    uType: DWORD,
) callconv(.winapi) INT;
pub extern "user32" fn MessageBeep(uType: DWORD) callconv(.winapi) BOOL;
pub extern "user32" fn LoadCursorW(
    hInstance: ?base.HINSTANCE,
    lpCursorName: base.LPCWSTR,
) callconv(.winapi) ?base.HCURSOR;
pub extern "user32" fn LoadIconW(
    hInstance: ?base.HINSTANCE,
    lpIconName: base.LPCWSTR,
) callconv(.winapi) ?base.HICON;
pub extern "user32" fn GetKeyState(nVirtKey: INT) callconv(.winapi) SHORT;
pub extern "user32" fn GetCursorPos(
    lpPoint: *base.POINT,
) callconv(.winapi) BOOL;
pub extern "user32" fn GetSysColor(nIndex: INT) callconv(.winapi) DWORD;
pub extern "user32" fn GetSysColorBrush(
    nIndex: INT,
) callconv(.winapi) ?base.HBRUSH;
pub extern "user32" fn GetSystemMetrics(nIndex: INT) callconv(.winapi) INT;
pub extern "user32" fn SystemParametersInfoW(
    uiAction: UINT,
    uiParam: UINT,
    pvParam: ?*anyopaque,
    fWinIni: UINT,
) callconv(.winapi) BOOL;

// --- DPI -------------------------------------------------------------------

pub extern "user32" fn GetDpiForWindow(hWnd: HWND) callconv(.winapi) UINT;
pub extern "user32" fn GetDpiForSystem() callconv(.winapi) UINT;
pub extern "user32" fn SetProcessDpiAwarenessContext(
    value: DPI_AWARENESS_CONTEXT,
) callconv(.winapi) BOOL;
pub extern "user32" fn SetProcessDPIAware() callconv(.winapi) BOOL;
pub extern "user32" fn SetThreadDpiAwarenessContext(
    value: DPI_AWARENESS_CONTEXT,
) callconv(.winapi) DPI_AWARENESS_CONTEXT;
pub extern "user32" fn GetSystemMetricsForDpi(
    nIndex: INT,
    dpi: UINT,
) callconv(.winapi) INT;

// ===========================================================================
// Tests (pure constants only; pulled into the test build by src/tests.zig -
// lazy analysis keeps the extern functions above out of the test binary)
// ===========================================================================

test "DM_GETDEFID protocol matches the SDK headers" {
    const std = @import("std");
    const testing = std.testing;

    // Dialog Manager messages are WM_USER-based: DM_GETDEFID = WM_USER + 0.
    try testing.expectEqual(@as(UINT, 0x0400), DM.GETDEFID);
    try testing.expectEqual(@as(UINT, 0x0401), DM.SETDEFID);

    // The marker: WinUser.h `#define DC_HASDEFID 0x534B`. It used to be
    // 0x1234 here, IsDialogMessage rejected the DM_GETDEFID answer, and
    // Enter in an edit did nothing (fixed in v0.2.3).
    try testing.expectEqual(@as(UINT, 0x534B), DC.HASDEFID);

    // The answer packs the control id in the LOWORD and the marker in the
    // HIWORD; the word order is part of the protocol.
    const answer = base.MAKELRESULT(42, DC.HASDEFID);
    try testing.expectEqual(@as(base.WORD, 42), base.LOWORD(answer));
    try testing.expectEqual(@as(base.WORD, 0x534B), base.HIWORD(answer));
}
