//! kernel32.dll bindings: modules, errors, files, activation contexts.
//!
//! An activation context is needed to enable Common Controls v6 visual styles
//! without embedding a manifest into the executable: the manifest can be
//! written to a temporary file and activated at runtime.

const base = @import("base.zig");

const BOOL = base.BOOL;
const DWORD = base.DWORD;
const HANDLE = base.HANDLE;
const HMODULE = base.HMODULE;
const HRESULT = base.HRESULT;
const ULONG = base.ULONG;

// ---------------------------------------------------------------------------
// Activation context
// ---------------------------------------------------------------------------

/// ACTCTXW (winbase.h, verified against SDK 10.0.10240).
pub const ACTCTXW = extern struct {
    cbSize: ULONG,
    dwFlags: DWORD = 0,
    lpSource: ?base.LPCWSTR = null,
    wProcessorArchitecture: base.USHORT = 0,
    wLangId: base.LANGID = 0,
    lpAssemblyDirectory: ?base.LPCWSTR = null,
    lpResourceName: ?base.LPCWSTR = null,
    lpApplicationName: ?base.LPCWSTR = null,
    hModule: ?HMODULE = null,
};

pub const ACTCTX_FLAG_PROCESSOR_ARCHITECTURE_VALID: DWORD = 0x001;
pub const ACTCTX_FLAG_LANGID_VALID: DWORD = 0x002;
pub const ACTCTX_FLAG_ASSEMBLY_DIRECTORY_VALID: DWORD = 0x004;
pub const ACTCTX_FLAG_RESOURCE_NAME_VALID: DWORD = 0x008;
pub const ACTCTX_FLAG_SET_PROCESS_DEFAULT: DWORD = 0x010;
pub const ACTCTX_FLAG_APPLICATION_NAME_VALID: DWORD = 0x020;
pub const ACTCTX_FLAG_HMODULE_VALID: DWORD = 0x080;

/// Creates an activation context; returns `base.INVALID_HANDLE_VALUE` on
/// failure, see `GetLastError()` for details.
pub extern "kernel32" fn CreateActCtxW(
    pActCtx: *const ACTCTXW,
) callconv(.winapi) base.HACTCTX;
pub extern "kernel32" fn ActivateActCtx(
    hActCtx: base.HACTCTX,
    ulCookie: *ULONG_PTR,
) callconv(.winapi) BOOL;
pub extern "kernel32" fn DeactivateActCtx(
    dwFlags: DWORD,
    ulCookie: ULONG_PTR,
) callconv(.winapi) BOOL;
pub extern "kernel32" fn ReleaseActCtx(
    hActCtx: base.HACTCTX,
) callconv(.winapi) void;

pub const ULONG_PTR = base.ULONG_PTR;

// ---------------------------------------------------------------------------
// Modules and procedures
// ---------------------------------------------------------------------------

pub extern "kernel32" fn GetModuleHandleW(
    lpModuleName: ?base.LPCWSTR,
) callconv(.winapi) ?HMODULE;
pub extern "kernel32" fn GetModuleFileNameW(
    hModule: ?HMODULE,
    lpFilename: [*]u16,
    nSize: DWORD,
) callconv(.winapi) DWORD;
pub extern "kernel32" fn LoadLibraryW(
    lpLibFileName: base.LPCWSTR,
) callconv(.winapi) ?HMODULE;
pub extern "kernel32" fn GetProcAddress(
    hModule: HMODULE,
    lpProcName: [*:0]const u8,
) callconv(.winapi) ?*const anyopaque;

// ---------------------------------------------------------------------------
// Errors
// ---------------------------------------------------------------------------

pub extern "kernel32" fn GetLastError() callconv(.winapi) DWORD;
pub extern "kernel32" fn SetLastError(dwErrCode: DWORD) callconv(.winapi) void;
pub extern "kernel32" fn FormatMessageW(
    dwFlags: DWORD,
    lpSource: base.LPCVOID,
    dwMessageId: DWORD,
    dwLanguageId: DWORD,
    lpBuffer: ?[*]u16,
    nSize: DWORD,
    Arguments: ?*const anyopaque,
) callconv(.winapi) DWORD;

pub const FORMAT_MESSAGE_ALLOCATE_BUFFER: DWORD = 0x00000100;
pub const FORMAT_MESSAGE_IGNORE_INSERTS: DWORD = 0x00000200;
pub const FORMAT_MESSAGE_FROM_STRING: DWORD = 0x00000400;
pub const FORMAT_MESSAGE_FROM_HMODULE: DWORD = 0x00000800;
pub const FORMAT_MESSAGE_FROM_SYSTEM: DWORD = 0x00001000;

// ---------------------------------------------------------------------------
// Files (minimal set for writing a temporary manifest)
// ---------------------------------------------------------------------------

pub extern "kernel32" fn CreateFileW(
    lpFileName: base.LPCWSTR,
    dwDesiredAccess: DWORD,
    dwShareMode: DWORD,
    lpSecurityAttributes: ?*const anyopaque,
    dwCreationDisposition: DWORD,
    dwFlagsAndAttributes: DWORD,
    hTemplateFile: ?HANDLE,
) callconv(.winapi) HANDLE;
pub const INVALID_FILE_HANDLE: HANDLE = base.INVALID_HANDLE_VALUE;

pub extern "kernel32" fn WriteFile(
    hFile: HANDLE,
    lpBuffer: *const anyopaque,
    nNumberOfBytesToWrite: DWORD,
    lpNumberOfBytesWritten: ?*DWORD,
    lpOverlapped: ?*const anyopaque,
) callconv(.winapi) BOOL;

pub extern "kernel32" fn CloseHandle(hObject: HANDLE) callconv(.winapi) BOOL;
pub extern "kernel32" fn DeleteFileW(
    lpFileName: base.LPCWSTR,
) callconv(.winapi) BOOL;
pub extern "kernel32" fn GetTempPathW(
    nBufferLength: DWORD,
    lpBuffer: [*]u16,
) callconv(.winapi) DWORD;

pub const GENERIC_READ: DWORD = 0x80000000;
pub const GENERIC_WRITE: DWORD = 0x40000000;
pub const CREATE_NEW: DWORD = 1;
pub const CREATE_ALWAYS: DWORD = 2;
pub const OPEN_EXISTING: DWORD = 3;
pub const FILE_ATTRIBUTE_NORMAL: DWORD = 0x00000080;

// ---------------------------------------------------------------------------
// Miscellaneous
// ---------------------------------------------------------------------------

/// Length of a null-terminated string (lazy, but useful).
pub extern "kernel32" fn lstrlenW(lpString: base.LPCWSTR) callconv(.winapi) i32;

/// Status code HRESULT_FROM_WIN32(err).
pub inline fn HRESULT_FROM_WIN32(x: DWORD) HRESULT {
    if (x == 0) return 0;
    const bits: u32 = x | 0x8007_0000;
    return @bitCast(bits);
}
