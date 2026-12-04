//! Compilation check of the entire public API for the Windows target.
//!
//! Zig analyzes code lazily: unreferenced public functions are not
//! compiled. This file references all module declarations, so
//! `zig build -Dtarget=x86_64-windows api-check` guarantees that the
//! entire public API compiles (and its extern names resolve against the
//! system import libraries).

const std = @import("std");

test {
    refAllDeclsRecursive(@import("winui"));
}

/// Like std.testing.refAllDecls, but nested into container types
/// (std.testing.refAllDeclsRecursive was removed from std).
fn refAllDeclsRecursive(comptime T: type) void {
    inline for (comptime std.meta.declarations(T)) |decl| {
        if (@TypeOf(@field(T, decl.name)) == type) {
            switch (@typeInfo(@field(T, decl.name))) {
                .@"struct", .@"enum", .@"union", .@"opaque" =>
                    refAllDeclsRecursive(@field(T, decl.name)),
                else => {},
            }
        }
        _ = &@field(T, decl.name);
    }
}
