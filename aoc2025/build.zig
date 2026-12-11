const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const libaoc_dependency = b.dependency("libaoc", .{
        .target = target,
        .optimize = optimize,
    });

    const setup = b.addRunArtifact(libaoc_dependency.artifact("fetch"));
    setup.setCwd(b.path("."));

    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{
                .name = "libaoc",
                .module = libaoc_dependency.module("libaoc"),
            },
        },
    });

    const exe = b.addExecutable(.{
        .name = "aoc",
        .root_module = exe_mod,
    });
    exe.step.dependOn(&setup.step);

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    run_cmd.addPassthruArgs();

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);

    // Unit tests
    {
        const test_filters = b.option(
            []const []const u8,
            "test-filter",
            "Skip tests that do not match any filter",
        ) orelse &.{};

        const exe_unit_tests = b.addTest(.{ .root_module = exe_mod, .filters = test_filters });
        const run_exe_unit_tests = b.addRunArtifact(exe_unit_tests);

        const test_step = b.step("test", "Run unit tests");
        test_step.dependOn(&run_exe_unit_tests.step);
    }

    // Lsp stuff
    {
        const exe_check = b.addExecutable(.{ .name = "aoc2024", .root_module = exe_mod });
        const check = b.step("check", "Check if it compiles");
        check.dependOn(&exe_check.step);
    }
}
