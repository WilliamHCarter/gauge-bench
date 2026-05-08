const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const gauge_dep = b.dependency("gauge", .{
        .target = target,
        .optimize = optimize,
    });
    const gauge_mod = gauge_dep.module("gauge");

    const bench_exe = b.addExecutable(.{
        .name = "gauge-bench",
        .root_source_file = b.path("bench.zig"),
        .target = target,
        .optimize = optimize,
    });
    bench_exe.root_module.addImport("gauge", gauge_mod);

    const run_bench = b.addRunArtifact(bench_exe);
    run_bench.stdio = .inherit;
    if (b.args) |args| run_bench.addArgs(args);

    const bench_step = b.step("bench", "Run Gauge benchmarks");
    bench_step.dependOn(&run_bench.step);

    const compare_exe = b.addExecutable(.{
        .name = "gauge-compare",
        .root_source_file = b.path("compare.zig"),
        .target = target,
        .optimize = optimize,
    });
    compare_exe.root_module.addImport("gauge", gauge_mod);

    const run_compare = b.addRunArtifact(compare_exe);
    run_compare.stdio = .inherit;
    if (b.args) |args| run_compare.addArgs(args);

    const compare_step = b.step("compare", "Run Gauge correctness comparator");
    compare_step.dependOn(&run_compare.step);

    const corpus_export_exe = b.addExecutable(.{
        .name = "gauge-corpus-export",
        .root_source_file = b.path("corpus_export.zig"),
        .target = target,
        .optimize = optimize,
    });

    const run_corpus_export = b.addRunArtifact(corpus_export_exe);
    run_corpus_export.stdio = .inherit;
    if (b.args) |args| run_corpus_export.addArgs(args);

    const corpus_export_step = b.step("corpus", "Export the shared benchmark corpus");
    corpus_export_step.dependOn(&run_corpus_export.step);
}
