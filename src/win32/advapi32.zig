//! Bindings for advapi32.dll: reading registry values.
//! Used to detect the system dark/light theme
//! (AppsUseLightTheme in HKCU).

const base = @import("base.zig");

const DWORD = base.DWORD;
const LONG = base.LONG;

pub const HKEY = base.HKEY;

// Predefined registry keys.
pub const HKEY_CLASSES_ROOT: HKEY = @ptrFromInt(0x8000_0000);
pub const HKEY_CURRENT_USER: HKEY = @ptrFromInt(0x8000_0001);
pub const HKEY_LOCAL_MACHINE: HKEY = @ptrFromInt(0x8000_0002);

pub const RRF = struct {
    pub const RT_REG_SZ: DWORD = 0x00000002;
    pub const RT_REG_BINARY: DWORD = 0x00000008;
    pub const RT_REG_DWORD: DWORD = 0x00000010;
    pub const RT_REG_QWORD: DWORD = 0x00000040;
    pub const RT_REG_MULTI_SZ: DWORD = 0x00000080;
};

/// RegGetValueW: reads a value into a provided buffer.
/// Returns ERROR_SUCCESS (0) on success.
pub extern "advapi32" fn RegGetValueW(
    hkey: HKEY,
    lpSubKey: ?base.LPCWSTR,
    lpValue: ?base.LPCWSTR,
    dwFlags: DWORD,
    pdwType: ?*DWORD,
    pvData: ?*anyopaque,
    pcbData: ?*DWORD,
) callconv(.winapi) LONG;
