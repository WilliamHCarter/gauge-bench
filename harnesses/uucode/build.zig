const std = @import("std");

const uucode_fields: []const []const u8 = &.{
    "grapheme_break",
    "is_emoji_vs_base",
    "wcwidth_standalone",
    "wcwidth_zero_in_grapheme",
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const uucode = b.dependency("uucode", .{
        .target = target,
        .optimize = optimize,
        .fields = uucode_fields,
    });

    const correctness_mod = b.createModule(.{
        .root_source_file = b.path("main.zig"),
        .target = target,
        .optimize = optimize,
    });
    correctness_mod.addImport("uucode", uucode.module("uucode"));

    const correctness_exe = b.addExecutable(.{
        .name = "gauge-uucode-harness",
        .root_module = correctness_mod,
    });

    const run = b.addRunArtifact(correctness_exe);
    run.stdio = .inherit;
    if (b.args) |args| {
        run.addArgs(args);
    }

    const run_step = b.step("run", "Run the uucode correctness harness");
    run_step.dependOn(&run.step);

    const bench_mod = b.createModule(.{
        .root_source_file = b.path("bench.zig"),
        .target = target,
        .optimize = optimize,
    });
    bench_mod.addImport("uucode", uucode.module("uucode"));

    const bench_exe = b.addExecutable(.{
        .name = "gauge-uucode-bench",
        .root_module = bench_mod,
    });

    const run_bench = b.addRunArtifact(bench_exe);
    run_bench.stdio = .inherit;
    if (b.args) |args| {
        run_bench.addArgs(args);
    }

    const bench_step = b.step("bench", "Run the uucode speed harness");
    bench_step.dependOn(&run_bench.step);
}
