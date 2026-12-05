//! Unit test aggregator for pure winui logic.
//!
//! Included modules either have no Win32 dependency at all or pull it in
//! only via types (lazy analysis keeps extern functions out of the binary),
//! so tests compile and run on any host.
//! Platform-specific code is verified by building with -Dtarget=...-windows.

test {
    _ = @import("win32/base.zig"); // bit macros - pure math
    _ = @import("win32/comctl32.zig"); // state-image masks, sentinels - pure
    _ = @import("win32/user32.zig"); // DM/DC dialog-manager constants - pure
    _ = @import("geometry.zig");
    _ = @import("strings.zig");
    _ = @import("events.zig");
    _ = @import("layout.zig");
    _ = @import("dpi.zig"); // scaling test - pure arithmetic
}
