const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Unit tests are crossplatform
    const tests_mod = b.createModule(.{
        .root_source_file = b.path("src/tests.zig"),
        .target = target,
    });
    const unit_tests = b.addTest(.{
        .root_module = tests_mod,
    });
    const run_unit_tests = b.addRunArtifact(unit_tests);
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_unit_tests.step);

    if (target.result.os.tag != .windows) {
        const info = b.step("windows-only",
            \\winui buildable only for Windows targets.
            \\Example: zig build -Dtarget=x86_64-windows run
        );
        test_step.dependOn(info);
        return;
    }

    const winui_mod = b.addModule("winui", .{
        .root_source_file = b.path("src/winui.zig"),
        .target = target,
    });

    winui_mod.linkSystemLibrary("user32", .{});
    winui_mod.linkSystemLibrary("gdi32", .{});
    winui_mod.linkSystemLibrary("comctl32", .{});
    winui_mod.linkSystemLibrary("comdlg32", .{});
    winui_mod.linkSystemLibrary("uxtheme", .{});
    winui_mod.linkSystemLibrary("dwmapi", .{});
    winui_mod.linkSystemLibrary("advapi32", .{});

    const lib = b.addLibrary(.{
        .name = "winui",
        .root_module = winui_mod,
        .linkage = .static,
    });
    b.installArtifact(lib);

    const demo = b.addExecutable(.{
        .name = "winui-demo",
        .root_module = b.createModule(.{
            .root_source_file = b.path("examples/demo.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "winui", .module = winui_mod },
            },
        }),
    });
    demo.root_module.addWin32ResourceFile(.{
        .file = b.path("examples/demo.rc"),
    });
    demo.subsystem = .windows;
    b.installArtifact(demo);

    const run_cmd = b.addRunArtifact(demo);
    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| run_cmd.addArgs(args);
    const run_step = b.step("run", "Run the demo app");
    run_step.dependOn(&run_cmd.step);

    // API completeness check (compilation only; lazy analysis compiles
    // just what is referenced, so all public declarations are referenced
    // explicitly): zig build -Dtarget=x86_64-windows api-check
    const api_check = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/api_check.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "winui", .module = winui_mod },
            },
        }),
    });
    const api_check_step = b.step(
        "api-check",
        "Verify that the entire public API compiles for the target",
    );
    api_check_step.dependOn(&api_check.step);
    // the full build also verifies the API
    b.getInstallStep().dependOn(&api_check.step);
}
