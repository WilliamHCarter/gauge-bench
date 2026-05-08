const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const zg = b.dependency("zg", .{
        .target = target,
        .optimize = optimize,
    });

    const correctness_exe = b.addExecutable(.{
        .name = "gauge-zg-harness",
        .root_source_file = b.path("main.zig"),
        .target = target,
        .optimize = optimize,
    });
    correctness_exe.root_module.addImport("DisplayWidth", zg.module("DisplayWidth"));
    correctness_exe.root_module.addImport("Graphemes", zg.module("Graphemes"));

    const run_correctness = b.addRunArtifact(correctness_exe);
    run_correctness.stdio = .inherit;
    if (b.args) |args| {
        run_correctness.addArgs(args);
    }

    const run_step = b.step("run", "Run the zg correctness harness");
    run_step.dependOn(&run_correctness.step);

    const bench_exe = b.addExecutable(.{
        .name = "gauge-zg-bench",
        .root_source_file = b.path("bench.zig"),
        .target = target,
        .optimize = optimize,
    });
    bench_exe.root_module.addImport("DisplayWidth", zg.module("DisplayWidth"));
    bench_exe.root_module.addImport("Graphemes", zg.module("Graphemes"));

    const run_bench = b.addRunArtifact(bench_exe);
    run_bench.stdio = .inherit;
    if (b.args) |args| {
        run_bench.addArgs(args);
    }

    const bench_step = b.step("bench", "Run the zg speed harness");
    bench_step.dependOn(&run_bench.step);
}
