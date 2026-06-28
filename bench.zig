const std = @import("std");
const builtin = @import("builtin");
const gauge = @import("gauge");
const corpus = @import("corpus.zig");

const target_bytes_per_case: u64 = 16 * 1024 * 1024;
const max_wrap_lines: u32 = 1024;
const run_count: u8 = 11;

const OutputMode = enum {
    markdown,
    json,
};

const Operation = enum {
    width,
    step,
    graphemes,
    strip_ansi,
    truncate,
    wrap,
    text_size,

    fn name(self: Operation) []const u8 {
        return switch (self) {
            .width => "width",
            .step => "step",
            .graphemes => "graphemes",
            .strip_ansi => "stripAnsiIntoBuf",
            .truncate => "truncateIntoBuf",
            .wrap => "wrap",
            .text_size => "textSize",
        };
    }

    fn targetBytes(self: Operation) u64 {
        return switch (self) {
            .width, .step, .graphemes => target_bytes_per_case,
            .strip_ansi, .truncate, .wrap, .text_size => target_bytes_per_case / 4,
        };
    }
};

const BenchResult = struct {
    operation: Operation,
    case_name: []const u8,
    input_bytes: usize,
    iterations: u64,
    samples_ns: [run_count]u64,
    checksum: u64,

    fn totalBytes(self: BenchResult) u64 {
        return @as(u64, @intCast(self.input_bytes)) * self.iterations;
    }

    fn minNs(self: BenchResult) u64 {
        return self.samples_ns[0];
    }

    fn medNs(self: BenchResult) u64 {
        return self.samples_ns[run_count / 2];
    }

    fn p75Ns(self: BenchResult) u64 {
        return self.samples_ns[percentileIndex(75, 100)];
    }

    fn maxNs(self: BenchResult) u64 {
        return self.samples_ns[run_count - 1];
    }

    fn meanNs(self: BenchResult) f64 {
        var sum: u128 = 0;
        for (self.samples_ns) |sample| sum += sample;
        return @as(f64, @floatFromInt(sum)) / @as(f64, @floatFromInt(run_count));
    }

    fn madNs(self: BenchResult) u64 {
        const med = self.medNs();
        var deviations: [run_count]u64 = undefined;
        for (self.samples_ns, 0..) |sample, index| {
            deviations[index] = if (sample >= med) sample - med else med - sample;
        }
        std.mem.sort(u64, &deviations, {}, std.sort.asc(u64));
        return deviations[run_count / 2];
    }

    fn nsPerByte(self: BenchResult, elapsed_ns: u64) f64 {
        std.debug.assert(elapsed_ns > 0);
        return @as(f64, @floatFromInt(elapsed_ns)) /
            @as(f64, @floatFromInt(self.totalBytes()));
    }

    fn meanNsPerByte(self: BenchResult) f64 {
        return self.meanNs() / @as(f64, @floatFromInt(self.totalBytes()));
    }

    fn madPct(self: BenchResult) f64 {
        return @as(f64, @floatFromInt(self.madNs())) * 100.0 /
            @as(f64, @floatFromInt(self.medNs()));
    }

    fn mibPerSecond(self: BenchResult, elapsed_ns: u64) f64 {
        std.debug.assert(elapsed_ns > 0);
        const bytes_per_second =
            @as(f64, @floatFromInt(self.totalBytes())) * 1_000_000_000.0 /
            @as(f64, @floatFromInt(elapsed_ns));
        return bytes_per_second / (1024.0 * 1024.0);
    }
};

fn percentileIndex(comptime numerator: u32, comptime denominator: u32) usize {
    comptime {
        std.debug.assert(numerator > 0);
        std.debug.assert(numerator <= denominator);
        const rank = (@as(usize, run_count) * numerator + denominator - 1) / denominator;
        return rank - 1;
    }
}

pub fn main() !void {
    const mode = try parseOutputMode();
    const stdout = std.io.getStdOut().writer();

    var results: [@typeInfo(Operation).@"enum".fields.len * corpus.cases.len]BenchResult = undefined;
    var result_count: u32 = 0;

    inline for (std.meta.fields(Operation)) |field| {
        const operation: Operation = @enumFromInt(field.value);
        for (corpus.cases) |case| {
            results[result_count] = try benchCase(operation, case);
            result_count += 1;
        }
    }

    switch (mode) {
        .markdown => try writeMarkdown(stdout, results[0..result_count]),
        .json => try writeJson(stdout, results[0..result_count]),
    }
}

fn parseOutputMode() !OutputMode {
    var args = try std.process.argsWithAllocator(std.heap.page_allocator);
    defer args.deinit();

    _ = args.next(); // executable path
    var mode: OutputMode = .markdown;
    while (args.next()) |arg| {
        if (std.mem.eql(u8, arg, "--format")) {
            const value = args.next() orelse return error.MissingFormatValue;
            if (std.mem.eql(u8, value, "markdown")) {
                mode = .markdown;
            } else if (std.mem.eql(u8, value, "json")) {
                mode = .json;
            } else {
                return error.InvalidFormatValue;
            }
        } else {
            return error.InvalidArgument;
        }
    }
    return mode;
}

fn writeMarkdown(writer: anytype, results: []const BenchResult) !void {
    try writer.print("# Gauge Benchmark\n\n", .{});
    try writer.print("- Zig: {d}.{d}.{d}\n", .{
        builtin.zig_version.major,
        builtin.zig_version.minor,
        builtin.zig_version.patch,
    });
    try writer.print("- Optimize: {s}\n", .{@tagName(builtin.mode)});
    try writer.print("- Runs per case: {d} timed + 1 warmup; samples sorted; median reported as MiB/s\n", .{run_count});
    try writer.print("- Target bytes per core scan case: {d}\n\n", .{target_bytes_per_case});
    try writer.writeAll("| Operation | Case | Bytes | Iter | min ns/B | med ns/B | p75 ns/B | max ns/B | mean ns/B | MAD % | MiB/s (med) |\n");
    try writer.writeAll("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |\n");

    for (results) |result| {
        try writer.print(
            "| {s} | {s} | {d} | {d} | {d:.3} | {d:.3} | {d:.3} | {d:.3} | {d:.3} | {d:.2} | {d:.1} |\n",
            .{
                result.operation.name(),
                result.case_name,
                result.input_bytes,
                result.iterations,
                result.nsPerByte(result.minNs()),
                result.nsPerByte(result.medNs()),
                result.nsPerByte(result.p75Ns()),
                result.nsPerByte(result.maxNs()),
                result.meanNsPerByte(),
                result.madPct(),
                result.mibPerSecond(result.medNs()),
            },
        );
    }
}

fn writeJson(writer: anytype, results: []const BenchResult) !void {
    try writer.print(
        "{{\"zig_version\":\"{d}.{d}.{d}\",\"optimize\":\"{s}\",\"run_count\":{d},\"target_bytes_per_core_scan_case\":{d},\"results\":[",
        .{
            builtin.zig_version.major,
            builtin.zig_version.minor,
            builtin.zig_version.patch,
            @tagName(builtin.mode),
            run_count,
            target_bytes_per_case,
        },
    );
    for (results, 0..) |result, index| {
        if (index != 0) try writer.writeByte(',');
        try writer.print(
            "{{\"operation\":\"{s}\",\"case\":\"{s}\",\"bytes\":{d},\"iterations\":{d},\"min_ns\":{d},\"med_ns\":{d},\"p75_ns\":{d},\"max_ns\":{d},\"mean_ns\":{d:.3},\"mad_ns\":{d},\"min_ns_per_byte\":{d:.6},\"med_ns_per_byte\":{d:.6},\"p75_ns_per_byte\":{d:.6},\"max_ns_per_byte\":{d:.6},\"mean_ns_per_byte\":{d:.6},\"mad_pct\":{d:.6},\"mib_per_second_med\":{d:.6},\"samples_ns\":[",
            .{
                result.operation.name(),
                result.case_name,
                result.input_bytes,
                result.iterations,
                result.minNs(),
                result.medNs(),
                result.p75Ns(),
                result.maxNs(),
                result.meanNs(),
                result.madNs(),
                result.nsPerByte(result.minNs()),
                result.nsPerByte(result.medNs()),
                result.nsPerByte(result.p75Ns()),
                result.nsPerByte(result.maxNs()),
                result.meanNsPerByte(),
                result.madPct(),
                result.mibPerSecond(result.medNs()),
            },
        );
        for (result.samples_ns, 0..) |sample, sample_index| {
            if (sample_index != 0) try writer.writeByte(',');
            try writer.print("{d}", .{sample});
        }
        try writer.print("],\"checksum\":{d}}}", .{result.checksum});
    }
    try writer.writeAll("]}\n");
}

fn runOnce(operation: Operation, bytes: []const u8, iterations: u64) !u64 {
    std.debug.assert(bytes.len > 0);
    std.debug.assert(iterations > 0);
    return switch (operation) {
        .width => benchWidth(bytes, iterations),
        .step => benchStep(bytes, iterations),
        .graphemes => benchGraphemes(bytes, iterations),
        .strip_ansi => try benchStripAnsi(bytes, iterations),
        .truncate => try benchTruncate(bytes, iterations),
        .wrap => try benchWrap(bytes, iterations),
        .text_size => try benchTextSize(bytes, iterations),
    };
}

fn benchCase(operation: Operation, case: corpus.CorpusCase) !BenchResult {
    std.debug.assert(case.bytes.len > 0);
    std.debug.assert(case.bytes.len <= corpus.max_bytes);

    const iterations = iterationCount(operation.targetBytes(), case.bytes.len);

    _ = try runOnce(operation, case.bytes, iterations);

    var samples: [run_count]u64 = undefined;
    var checksum: u64 = 0;
    for (&samples) |*sample| {
        var timer = try std.time.Timer.start();
        checksum = try runOnce(operation, case.bytes, iterations);
        sample.* = timer.read();
    }
    std.mem.doNotOptimizeAway(checksum);

    std.mem.sort(u64, &samples, {}, std.sort.asc(u64));

    std.debug.assert(samples[0] > 0);
    std.debug.assert(samples[0] <= samples[run_count - 1]);
    return .{
        .operation = operation,
        .case_name = case.name,
        .input_bytes = case.bytes.len,
        .iterations = iterations,
        .samples_ns = samples,
        .checksum = checksum,
    };
}

fn iterationCount(target_bytes: u64, input_bytes: usize) u64 {
    std.debug.assert(target_bytes > 0);
    std.debug.assert(input_bytes > 0);
    const input: u64 = @intCast(input_bytes);
    const count = target_bytes / input;
    return @max(count, 1);
}

fn benchWidth(bytes: []const u8, iterations: u64) u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        checksum +%= gauge.width(bytes);
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn benchStep(bytes: []const u8, iterations: u64) u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        var rest = bytes;
        while (gauge.step(rest)) |result| {
            checksum +%= result.grapheme.width;
            checksum +%= result.grapheme.bytes.len;
            rest = result.rest;
        }
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn benchGraphemes(bytes: []const u8, iterations: u64) u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        var iter = gauge.graphemes(bytes);
        while (iter.next()) |grapheme| {
            checksum +%= grapheme.width;
            checksum +%= grapheme.bytes.len;
        }
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn benchStripAnsi(bytes: []const u8, iterations: u64) !u64 {
    std.debug.assert(bytes.len > 0);
    var buf: [corpus.max_bytes]u8 = undefined;
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        const out = try gauge.stripAnsiIntoBuf(bytes, &buf);
        checksum +%= out.len;
        checksum +%= edgeByteChecksum(out);
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn benchTruncate(bytes: []const u8, iterations: u64) !u64 {
    std.debug.assert(bytes.len > 0);
    var buf: [corpus.max_bytes + 3]u8 = undefined;
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        const out = try gauge.truncateIntoBuf(bytes, 40, "...", &buf);
        checksum +%= out.len;
        checksum +%= edgeByteChecksum(out);
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn benchTextSize(bytes: []const u8, iterations: u64) !u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        const size = try gauge.textSize(bytes, 80);
        checksum +%= size.width;
        checksum +%= size.height;
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn edgeByteChecksum(bytes: []const u8) u64 {
    if (bytes.len == 0) return 0;
    return @as(u64, bytes[0]) + @as(u64, bytes[bytes.len - 1]);
}

fn benchWrap(bytes: []const u8, iterations: u64) !u64 {
    std.debug.assert(bytes.len > 0);
    var lines_buf: [max_wrap_lines]gauge.WrappedLine = undefined;
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        const lines = try gauge.wrap(bytes, 40, &lines_buf);
        checksum +%= lines.len;
        for (lines) |line| {
            checksum +%= line.bytes.len;
            checksum +%= line.width;
        }
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}
