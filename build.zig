const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mod = b.addModule("tool_box", .{ .root_source_file = b.path("src/root.zig"), .target = target, .optimize = optimize });

    const mod_tests = b.addTest(.{
        .root_module = mod,
    });

    // 库测试
    const add_run_mod_tests = b.addRunArtifact(mod_tests);
    const mod_tests_step = b.step("mod_test", "Run mod tests");
    mod_tests_step.dependOn(&add_run_mod_tests.step);

    // 添加可执行文件
    const exe = b.addExecutable(.{
        .name = "tool_box_exe",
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

    const add_run = b.addRunArtifact(exe);
    add_run.step.dependOn(b.getInstallStep());
    add_run.addPassthruArgs();

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&add_run.step);

    const exe_tests = b.addTest(.{
        .root_module = exe.root_module,
    });

    // 可执行相关测试
    const add_run_exe_tests = b.addRunArtifact(exe_tests);
    const exe_tests_step = b.step("exe_test", "Run exe tests");
    exe_tests_step.dependOn(&add_run_exe_tests.step);

    // 所有的测试
    const all_tests_step = b.step("all_test", "Run all tests");
    all_tests_step.dependOn(&add_run_mod_tests.step);
    all_tests_step.dependOn(&add_run_exe_tests.step);

    // 生成文档
    const docs_object = b.addObject(.{ .name = "root", .root_module = mod });
    const docs_install = b.addInstallDirectory(.{ .source_dir = docs_object.getEmittedDocs(), .install_dir = .prefix, .install_subdir = "docs" });
    const docs_step = b.step("docs", "Generate documentation");
    docs_step.dependOn(&docs_install.step);
}
