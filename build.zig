const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mod = b.addModule("tool_box", .{ .root_source_file = b.path("src/root.zig"), .target = target, .optimize = optimize });

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });

    // 库测试
    const run_mod_tests = b.addRunArtifact(mod_tests);
    const mod_tests_step = b.step("mod_test", "Run mod tests");
    mod_tests_step.dependOn(&run_mod_tests.step);

    // 添加可执行文件
    const exe = b.addExecutable(.{
        .name = "tool_box",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "tool_box", .module = mod },
            },
        }),
    });

    b.installArtifact(exe);

    const run_step = b.step("run", "Run the app");
    const run_cmd = b.addRunArtifact(exe);

    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    // 可执行相关测试
    const run_exe_tests = b.addRunArtifact(exe_tests);
    const exe_tests_step = b.step("exe_test", "Run exe tests");
    exe_tests_step.dependOn(&run_exe_tests.step);

    // 所有的测试
    const all_tests_step = b.step("all_test", "Run all tests");
    all_tests_step.dependOn(&run_mod_tests.step);
    all_tests_step.dependOn(&run_exe_tests.step);
}
