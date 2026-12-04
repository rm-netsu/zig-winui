//! Bindings for comdlg32.dll: open/save file dialogs.
//! OPENFILENAMEW layout verified against commdlg.h (SDK 10.0.10240).

const base = @import("base.zig");

const BOOL = base.BOOL;
const DWORD = base.DWORD;
const WORD = base.WORD;
const LPARAM = base.LPARAM;
const HWND = base.HWND;

pub const OFN = struct {
    pub const READONLY: DWORD = 0x00000001;
    pub const OVERWRITEPROMPT: DWORD = 0x00000002;
    pub const HIDEREADONLY: DWORD = 0x00000004;
    pub const NOCHANGEDIR: DWORD = 0x00000008;
    pub const SHOWHELP: DWORD = 0x00000010;
    pub const ENABLEHOOK: DWORD = 0x00000020;
    pub const ENABLETEMPLATE: DWORD = 0x00000040;
    pub const ENABLETEMPLATEHANDLE: DWORD = 0x00000080;
    pub const NOVALIDATE: DWORD = 0x00000100;
    pub const ALLOWMULTISELECT: DWORD = 0x00000200;
    pub const EXTENSIONDIFFERENT: DWORD = 0x00000400;
    pub const PATHMUSTEXIST: DWORD = 0x00000800;
    pub const FILEMUSTEXIST: DWORD = 0x00001000;
    pub const CREATEPROMPT: DWORD = 0x00002000;
    pub const SHAREAWARE: DWORD = 0x00004000;
    pub const NOREADONLYRETURN: DWORD = 0x00008000;
    pub const NOTESTFILECREATE: DWORD = 0x00010000;
    pub const NONETWORKBUTTON: DWORD = 0x00020000;
    pub const NOLONGNAMES: DWORD = 0x00040000;
    pub const EXPLORER: DWORD = 0x00080000;
    pub const NODEREFERENCELINKS: DWORD = 0x00100000;
    pub const LONGNAMES: DWORD = 0x00200000;
    pub const ENABLEINCLUDENOTIFY: DWORD = 0x00400000;
    pub const ENABLESIZING: DWORD = 0x00800000;
    pub const DONTADDTORECENT: DWORD = 0x02000000;
    pub const FORCESHOWHIDDEN: DWORD = 0x10000000;
};

pub const OFNHOOKPROC = *const fn (
    hdlg: HWND,
    uiMsg: DWORD,
    wParam: base.WPARAM,
    lParam: base.LPARAM,
) callconv(.winapi) base.LRESULT;

/// OPENFILENAMEW (comdlg.h; including the "new" tail for _WIN32_WINNT >= 0x500).
pub const OPENFILENAMEW = extern struct {
    lStructSize: DWORD,
    hwndOwner: ?HWND = null,
    hInstance: ?base.HINSTANCE = null,
    lpstrFilter: ?base.LPCWSTR = null,
    lpstrCustomFilter: ?base.LPWSTR = null,
    nMaxCustFilter: DWORD = 0,
    nFilterIndex: DWORD = 0,
    lpstrFile: ?base.LPWSTR = null,
    nMaxFile: DWORD = 0,
    lpstrFileTitle: ?base.LPWSTR = null,
    nMaxFileTitle: DWORD = 0,
    lpstrInitialDir: ?base.LPCWSTR = null,
    lpstrTitle: ?base.LPCWSTR = null,
    Flags: DWORD = 0,
    nFileOffset: WORD = 0,
    nFileExtension: WORD = 0,
    lpstrDefExt: ?base.LPCWSTR = null,
    lCustData: LPARAM = 0,
    lpfnHook: ?OFNHOOKPROC = null,
    lpTemplateName: ?base.LPCWSTR = null,
    pvReserved: ?*anyopaque = null,
    dwReserved: DWORD = 0,
    FlagsEx: DWORD = 0,
};

pub extern "comdlg32" fn GetOpenFileNameW(
    lpofn: *OPENFILENAMEW,
) callconv(.winapi) BOOL;
pub extern "comdlg32" fn GetSaveFileNameW(
    lpofn: *OPENFILENAMEW,
) callconv(.winapi) BOOL;
pub extern "comdlg32" fn CommDlgExtendedError() callconv(.winapi) DWORD;
