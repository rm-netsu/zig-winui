//! Dialogs: MessageBox and file name selection (open/save).

const std = @import("std");
const win32 = @import("win32/win32.zig");
const errors = @import("errors.zig");
const strings = @import("strings.zig");
const window_mod = @import("window.zig");

// ---------------------------------------------------------------------------
// MessageBox
// ---------------------------------------------------------------------------

pub const MessageBox = struct {
    pub const Kind = enum { none, info, warning, @"error", question };
    pub const Buttons = enum {
        ok,
        ok_cancel,
        yes_no,
        yes_no_cancel,
        retry_cancel,
        abort_retry_ignore,
    };
    pub const Result = enum {
        ok,
        cancel,
        yes,
        no,
        abort,
        retry,
        ignore,
        none,
    };

    /// Full control: icon, button set, default button (1..4).
    pub fn show(
        parent: ?*window_mod.Window,
        text: []const u8,
        caption: []const u8,
        kind: Kind,
        buttons: Buttons,
        default_button: u8,
    ) Result {
        var text_w: [1024]u16 = undefined;
        var caption_w: [256]u16 = undefined;
        const t = strings.toUtf16Buf(
            text,
            &text_w,
        ) orelse return .none;
        const c = strings.toUtf16Buf(
            caption,
            &caption_w,
        ) orelse return .none;

        var flags: win32.DWORD = switch (buttons) {
            .ok => win32.user32.MB.OK,
            .ok_cancel => win32.user32.MB.OKCANCEL,
            .yes_no => win32.user32.MB.YESNO,
            .yes_no_cancel => win32.user32.MB.YESNOCANCEL,
            .retry_cancel => win32.user32.MB.RETRYCANCEL,
            .abort_retry_ignore => win32.user32.MB.ABORTRETRYIGNORE,
        };
        flags |= switch (kind) {
            .none => @as(win32.DWORD, 0),
            .info => win32.user32.MB.ICONINFORMATION,
            .warning => win32.user32.MB.ICONWARNING,
            .@"error" => win32.user32.MB.ICONERROR,
            .question => win32.user32.MB.ICONQUESTION,
        };
        if (default_button == 2) flags |= win32.user32.MB.DEFBUTTON2;
        if (default_button == 3) flags |= win32.user32.MB.DEFBUTTON3;
        if (default_button == 4) flags |= win32.user32.MB.DEFBUTTON4;

        const hwnd: ?win32.HWND = if (parent) |p| p.handle else null;
        const r = win32.user32.MessageBoxW(
            hwnd,
            t.ptr,
            c.ptr,
            flags,
        );
        return switch (r) {
            win32.user32.ID.OK => .ok,
            win32.user32.ID.CANCEL => .cancel,
            win32.user32.ID.YES => .yes,
            win32.user32.ID.NO => .no,
            win32.user32.ID.ABORT => .abort,
            win32.user32.ID.RETRY => .retry,
            win32.user32.ID.IGNORE => .ignore,
            else => .none,
        };
    }

    /// Simple informational message.
    pub fn alert(
        parent: ?*window_mod.Window,
        text: []const u8,
        caption: []const u8,
    ) void {
        _ = show(
            parent,
            text,
            caption,
            .info,
            .ok,
            1,
        );
    }

    /// Yes/No confirmation.
    pub fn confirm(
        parent: ?*window_mod.Window,
        text: []const u8,
        caption: []const u8,
    ) bool {
        return show(
            parent,
            text,
            caption,
            .question,
            .yes_no,
            1,
        ) == .yes;
    }
};

// ---------------------------------------------------------------------------
// File selection dialogs
// ---------------------------------------------------------------------------

pub const FileDialog = struct {
    pub const Filter = struct {
        /// Display name of the filter ("Text files").
        name: []const u8,
        /// Pattern ("*.txt;*.log").
        pattern: []const u8,
    };

    pub const Options = struct {
        title: ?[]const u8 = null,
        filters: []const Filter = &.{},
        initial_dir: ?[]const u8 = null,
        /// Suggested file name (usually for saving).
        initial_name: ?[]const u8 = null,
        /// Default extension if the user does not specify one ("txt").
        default_ext: ?[]const u8 = null,
    };

    /// File open dialog. Returns the path (allocated) or null on cancel.
    pub fn pickOpen(
        alloc: std.mem.Allocator,
        parent: ?*window_mod.Window,
        opts: Options,
    ) errors.Error!?[]u8 {
        return run(alloc, parent, opts, .open);
    }

    /// File save dialog. Returns the path (allocated) or null on cancel.
    pub fn pickSave(
        alloc: std.mem.Allocator,
        parent: ?*window_mod.Window,
        opts: Options,
    ) errors.Error!?[]u8 {
        return run(alloc, parent, opts, .save);
    }

    const Mode = enum { open, save };

    fn run(
        alloc: std.mem.Allocator,
        parent: ?*window_mod.Window,
        opts: Options,
        mode: Mode,
    ) errors.Error!?[]u8 {
        // 1. filter string: "name\0pattern\0...\0\0"
        var filter: [1024]u16 = undefined;
        var flen: usize = 0;
        var have_filter = false;
        for (opts.filters) |f| {
            const after_name = appendPart(
                &filter,
                flen,
                f.name,
            ) orelse break;
            const after_pattern = appendPart(
                &filter,
                after_name,
                f.pattern,
            ) orelse break;
            flen = after_pattern;
            have_filter = true;
        }
        if (flen < filter.len) filter[flen] = 0;

        // 2. parameter buffers
        var file: [1024]u16 = undefined;
        if (opts.initial_name) |nm| {
            if (strings.toUtf16Buf(nm, &file) == null)
                return error.InvalidUnicode;
        } else file[0] = 0;

        var title_w: [128]u16 = undefined;
        var dir_w: [512]u16 = undefined;
        var ext_w: [32]u16 = undefined;
        const title_ptr: ?win32.LPCWSTR = if (opts.title) |t|
            (strings.toUtf16Buf(t, &title_w) orelse
                return error.InvalidUnicode).ptr
        else
            null;
        const dir_ptr: ?win32.LPCWSTR = if (opts.initial_dir) |d|
            (strings.toUtf16Buf(d, &dir_w) orelse
                return error.InvalidUnicode).ptr
        else
            null;
        const ext_ptr: ?win32.LPCWSTR = if (opts.default_ext) |e|
            (strings.toUtf16Buf(e, &ext_w) orelse
                return error.InvalidUnicode).ptr
        else
            null;

        var ofn: win32.comdlg32.OPENFILENAMEW = .{
            .lStructSize = @sizeOf(win32.comdlg32.OPENFILENAMEW),
            .hwndOwner = if (parent) |p|
                p.handle
            else
                null,
            .lpstrFilter = if (have_filter)
                @ptrCast(&filter)
            else
                null,
            .nFilterIndex = 1,
            .lpstrFile = @ptrCast(&file),
            .nMaxFile = @intCast(file.len),
            .lpstrTitle = title_ptr,
            .lpstrInitialDir = dir_ptr,
            .lpstrDefExt = ext_ptr,
            .Flags = switch (mode) {
                .open => win32.comdlg32.OFN.FILEMUSTEXIST |
                    win32.comdlg32.OFN.PATHMUSTEXIST |
                    win32.comdlg32.OFN.HIDEREADONLY |
                    win32.comdlg32.OFN.NOCHANGEDIR,
                .save => win32.comdlg32.OFN.OVERWRITEPROMPT |
                    win32.comdlg32.OFN.PATHMUSTEXIST |
                    win32.comdlg32.OFN.NOCHANGEDIR |
                    win32.comdlg32.OFN.HIDEREADONLY,
            },
        };

        const ok = switch (mode) {
            .open => win32.boolOf(win32.comdlg32.GetOpenFileNameW(&ofn)),
            .save => win32.boolOf(win32.comdlg32.GetSaveFileNameW(&ofn)),
        };
        if (!ok) return null; // canceled (diagnostics: comdlg32.CommDlgExtendedError())

        // 3. path from buffer
        const len: usize = std.mem.indexOfScalar(
            u16,
            &file,
            0,
        ) orelse file.len;
        const out = try strings.fromUtf16Alloc(
            alloc,
            file[0..len],
        );
        return out;
    }
};

/// Appends `part` + terminator to the filter buffer; returns the new position
/// or null if there is not enough space.
fn appendPart(buf: []u16, at: usize, part: []const u8) ?usize {
    if (at >= buf.len) return null;
    const room = buf[at..];
    const w = strings.toUtf16Buf(
        part,
        room,
    ) orelse return null;
    return at + w.len + 1; // including the written terminator
}
