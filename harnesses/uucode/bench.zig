const std = @import("std");
const builtin = @import("builtin");
const uucode = @import("uucode");

const target_bytes_per_case: u64 = 16 * 1024 * 1024;
const max_corpus_bytes: usize = 256 * 1024;
const max_cases: usize = 64;
const run_count: u8 = 5;

const OutputMode = enum { markdown, json };

const Operation = enum {
    utf8_wcwidth,
    wcwidth_remaining,
    grapheme_width,

    fn label(self: Operation) []const u8 {
        return switch (self) {
            .utf8_wcwidth => "utf8Wcwidth",
            .wcwidth_remaining => "wcwidthRemaining",
            .grapheme_width => "graphemeWidth",
        };
    }
};

const ops = [_]Operation{ .utf8_wcwidth, .wcwidth_remaining, .grapheme_width };

const CorpusCase = struct {
    name: []const u8,
    bytes: []const u8,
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

    fn maxNs(self: BenchResult) u64 {
        return self.samples_ns[run_count - 1];
    }

    fn nsPerByte(self: BenchResult, elapsed_ns: u64) f64 {
        std.debug.assert(elapsed_ns > 0);
        return @as(f64, @floatFromInt(elapsed_ns)) /
            @as(f64, @floatFromInt(self.totalBytes()));
    }

    fn mibPerSecond(self: BenchResult, elapsed_ns: u64) f64 {
        std.debug.assert(elapsed_ns > 0);
        const bytes_per_second =
            @as(f64, @floatFromInt(self.totalBytes())) * 1_000_000_000.0 /
            @as(f64, @floatFromInt(elapsed_ns));
        return bytes_per_second / (1024.0 * 1024.0);
    }
};

pub fn main(init: std.process.Init) !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const mode = try parseOutputMode(init, allocator);
    const input = try readStdin(allocator);
    const cases = try readCorpus(allocator, input);

    var results_buf: [ops.len * max_cases]BenchResult = undefined;
    var result_count: u32 = 0;
    for (ops) |operation| {
        for (cases) |case| {
            results_buf[result_count] = benchCase(init.io, operation, case);
            result_count += 1;
        }
    }

    var output = std.Io.Writer.Allocating.init(allocator);
    defer output.deinit();
    switch (mode) {
        .markdown => try writeMarkdown(&output.writer, results_buf[0..result_count]),
        .json => try writeJson(&output.writer, results_buf[0..result_count]),
    }

    const output_bytes = try output.toOwnedSlice();
    defer allocator.free(output_bytes);
    try writeStdout(init.io, output_bytes);
}

fn parseOutputMode(init: std.process.Init, allocator: std.mem.Allocator) !OutputMode {
    const args = try init.minimal.args.toSlice(allocator);
    var mode: OutputMode = .markdown;
    var index: usize = 1;
    while (index < args.len) : (index += 1) {
        const arg = args[index];
        if (std.mem.eql(u8, arg, "--format")) {
            index += 1;
            if (index == args.len) return error.MissingFormatValue;
            const value = args[index];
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

fn benchCase(io: std.Io, operation: Operation, case: CorpusCase) BenchResult {
    std.debug.assert(case.bytes.len > 0);

    const iterations = iterationCount(target_bytes_per_case, case.bytes.len);
    _ = runOnce(operation, case.bytes, iterations);

    var samples: [run_count]u64 = undefined;
    var checksum: u64 = 0;
    for (&samples) |*sample| {
        const start = std.Io.Timestamp.now(io, .awake);
        checksum = runOnce(operation, case.bytes, iterations);
        const elapsed = start.untilNow(io, .awake);
        std.debug.assert(elapsed.nanoseconds > 0);
        sample.* = @intCast(elapsed.nanoseconds);
    }
    std.mem.doNotOptimizeAway(checksum);

    sortSamples(&samples);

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

fn runOnce(operation: Operation, bytes: []const u8, iterations: u64) u64 {
    return switch (operation) {
        .utf8_wcwidth => benchUtf8Wcwidth(bytes, iterations),
        .wcwidth_remaining => benchWcwidthRemaining(bytes, iterations),
        .grapheme_width => benchGraphemeWidth(bytes, iterations),
    };
}

fn benchUtf8Wcwidth(bytes: []const u8, iterations: u64) u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        checksum +%= @intCast(uucode.grapheme.utf8Wcwidth(bytes));
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn benchWcwidthRemaining(bytes: []const u8, iterations: u64) u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        var iter = uucode.grapheme.utf8Iterator(bytes);
        checksum +%= @intCast(uucode.grapheme.wcwidthRemaining(&iter));
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn benchGraphemeWidth(bytes: []const u8, iterations: u64) u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        var iter = uucode.grapheme.utf8Iterator(bytes);
        while (iter.next_cp != null) {
            checksum +%= @intCast(uucode.grapheme.wcwidthNext(&iter));
        }
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn iterationCount(target_bytes: u64, input_bytes: usize) u64 {
    std.debug.assert(target_bytes > 0);
    std.debug.assert(input_bytes > 0);
    const input: u64 = @intCast(input_bytes);
    const count = target_bytes / input;
    return @max(count, 1);
}

fn readStdin(allocator: std.mem.Allocator) ![]u8 {
    const bytes = try allocator.alloc(u8, max_corpus_bytes);
    var len: usize = 0;
    while (len < bytes.len) {
        const read_count = try std.posix.read(std.posix.STDIN_FILENO, bytes[len..]);
        if (read_count == 0) break;
        len += read_count;
    }
    if (len == bytes.len) return error.CorpusTooLarge;
    return bytes[0..len];
}

fn readCorpus(allocator: std.mem.Allocator, input: []const u8) ![]CorpusCase {
    std.debug.assert(input.len > 0);

    const cases = try allocator.alloc(CorpusCase, max_cases);
    var case_count: usize = 0;
    var lines = std.mem.splitScalar(u8, input, '\n');
    while (lines.next()) |raw_line| {
        const line = std.mem.trim(u8, raw_line, " \r\n");
        if (line.len == 0) continue;
        if (line[0] == '#') continue;
        if (std.mem.eql(u8, line, "case\tbytes_hex")) continue;

        const tab_index = std.mem.indexOfScalar(u8, line, '\t') orelse return error.InvalidCorpusRow;
        const name = line[0..tab_index];
        const hex = line[tab_index + 1 ..];
        if (name.len == 0) return error.InvalidCorpusRow;
        if (hex.len == 0) return error.InvalidCorpusRow;
        if (hex.len % 2 != 0) return error.InvalidCorpusHex;

        const bytes = try allocator.alloc(u8, hex.len / 2);
        _ = try std.fmt.hexToBytes(bytes, hex);
        if (case_count == cases.len) return error.TooManyCorpusCases;
        cases[case_count] = .{
            .name = name,
            .bytes = bytes,
        };
        case_count += 1;
    }

    if (case_count == 0) return error.EmptyCorpus;
    return cases[0..case_count];
}

fn writeMarkdown(writer: *std.Io.Writer, results: []const BenchResult) !void {
    try writer.writeAll("# uucode Benchmark\n\n");
    try writer.writeAll("- uucode: 0.2.0\n");
    try writer.print("- Unicode: 17.0.0\n", .{});
    try writer.print("- Zig: {d}.{d}.{d}\n", .{
        builtin.zig_version.major,
        builtin.zig_version.minor,
        builtin.zig_version.patch,
    });
    try writer.print("- Optimize: {s}\n", .{@tagName(builtin.mode)});
    try writer.print("- Runs per case: {d} timed + 1 warmup; samples sorted; median reported as MiB/s\n", .{run_count});
    try writer.print("- Target bytes per case: {d}\n\n", .{target_bytes_per_case});
    try writer.writeAll("| Operation | Case | Bytes | Iter | min ns/B | med ns/B | max ns/B | MiB/s (med) |\n");
    try writer.writeAll("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |\n");
    for (results) |result| {
        try writer.print(
            "| {s} | {s} | {d} | {d} | {d:.3} | {d:.3} | {d:.3} | {d:.1} |\n",
            .{
                result.operation.label(),
                result.case_name,
                result.input_bytes,
                result.iterations,
                result.nsPerByte(result.minNs()),
                result.nsPerByte(result.medNs()),
                result.nsPerByte(result.maxNs()),
                result.mibPerSecond(result.medNs()),
            },
        );
    }
}

fn writeJson(writer: *std.Io.Writer, results: []const BenchResult) !void {
    try writer.print(
        "{{\"library\":\"uucode\",\"library_version\":\"0.2.0\",\"unicode_version\":\"17.0.0\",\"zig_version\":\"{d}.{d}.{d}\",\"optimize\":\"{s}\",\"run_count\":{d},\"target_bytes_per_case\":{d},\"results\":[",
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
            "{{\"operation\":\"{s}\",\"case\":\"{s}\",\"bytes\":{d},\"iterations\":{d},\"min_ns\":{d},\"med_ns\":{d},\"max_ns\":{d},\"min_ns_per_byte\":{d:.6},\"med_ns_per_byte\":{d:.6},\"max_ns_per_byte\":{d:.6},\"mib_per_second_med\":{d:.6},\"checksum\":{d}}}",
            .{
                result.operation.label(),
                result.case_name,
                result.input_bytes,
                result.iterations,
                result.minNs(),
                result.medNs(),
                result.maxNs(),
                result.nsPerByte(result.minNs()),
                result.nsPerByte(result.medNs()),
                result.nsPerByte(result.maxNs()),
                result.mibPerSecond(result.medNs()),
                result.checksum,
            },
        );
    }
    try writer.writeAll("]}\n");
}

fn writeStdout(io: std.Io, bytes: []const u8) !void {
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(io, &buffer);
    try writer.interface.writeAll(bytes);
    try writer.interface.flush();
}

fn sortSamples(samples: *[run_count]u64) void {
    var i: usize = 1;
    while (i < samples.len) : (i += 1) {
        const value = samples[i];
        var j = i;
        while (j > 0 and samples[j - 1] > value) : (j -= 1) {
            samples[j] = samples[j - 1];
        }
        samples[j] = value;
    }
}
