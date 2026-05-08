const std = @import("std");
const builtin = @import("builtin");
const DisplayWidth = @import("DisplayWidth");
const Graphemes = @import("Graphemes");

const target_bytes_per_case: u64 = 16 * 1024 * 1024;
const max_corpus_bytes: usize = 256 * 1024;
const max_cases: usize = 64;
const run_count: u8 = 5;

const OutputMode = enum { markdown, json };

const Operation = enum {
    str_width,
    grapheme_width,

    fn label(self: Operation) []const u8 {
        return switch (self) {
            .str_width => "strWidth",
            .grapheme_width => "graphemeWidth",
        };
    }
};

const ops = [_]Operation{ .str_width, .grapheme_width };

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

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const mode = try parseOutputMode();

    const stdin = std.io.getStdIn().reader();
    const input = try stdin.readAllAlloc(allocator, max_corpus_bytes);
    const cases = try readCorpus(allocator, input);

    var zg_graphemes = try Graphemes.init(allocator);
    defer zg_graphemes.deinit(allocator);

    var zg_width = try DisplayWidth.initWithGraphemes(allocator, zg_graphemes);
    defer zg_width.deinit(allocator);

    var results_buf: [ops.len * max_cases]BenchResult = undefined;
    var result_count: u32 = 0;

    for (ops) |operation| {
        for (cases) |case| {
            results_buf[result_count] = try benchCase(
                operation,
                case,
                &zg_width,
                &zg_graphemes,
            );
            result_count += 1;
        }
    }

    const results = results_buf[0..result_count];
    const stdout = std.io.getStdOut().writer();
    switch (mode) {
        .markdown => try writeMarkdown(stdout, results),
        .json => try writeJson(stdout, results),
    }
}

fn parseOutputMode() !OutputMode {
    var args = try std.process.argsWithAllocator(std.heap.page_allocator);
    defer args.deinit();
    _ = args.next();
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

fn benchCase(
    operation: Operation,
    case: CorpusCase,
    zg_width: *DisplayWidth,
    zg_graphemes: *Graphemes,
) !BenchResult {
    std.debug.assert(case.bytes.len > 0);

    const iterations = iterationCount(target_bytes_per_case, case.bytes.len);

    _ = runOnce(operation, case.bytes, iterations, zg_width, zg_graphemes);

    var samples: [run_count]u64 = undefined;
    var checksum: u64 = 0;
    for (&samples) |*sample| {
        var timer = try std.time.Timer.start();
        checksum = runOnce(operation, case.bytes, iterations, zg_width, zg_graphemes);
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

fn runOnce(
    operation: Operation,
    bytes: []const u8,
    iterations: u64,
    zg_width: *DisplayWidth,
    zg_graphemes: *Graphemes,
) u64 {
    return switch (operation) {
        .str_width => benchStrWidth(bytes, iterations, zg_width),
        .grapheme_width => benchGraphemeWidth(bytes, iterations, zg_width, zg_graphemes),
    };
}

fn benchStrWidth(bytes: []const u8, iterations: u64, zg_width: *DisplayWidth) u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        checksum +%= @intCast(zg_width.strWidth(bytes));
    }
    std.mem.doNotOptimizeAway(checksum);
    return checksum;
}

fn benchGraphemeWidth(
    bytes: []const u8,
    iterations: u64,
    zg_width: *DisplayWidth,
    zg_graphemes: *Graphemes,
) u64 {
    std.debug.assert(bytes.len > 0);
    var checksum: u64 = 0;
    var i: u64 = 0;
    while (i < iterations) : (i += 1) {
        var iter = zg_graphemes.iterator(bytes);
        while (iter.next()) |g| {
            checksum +%= @intCast(zg_width.strWidth(g.bytes(bytes)));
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

fn readCorpus(allocator: std.mem.Allocator, input: []const u8) ![]CorpusCase {
    std.debug.assert(input.len > 0);

    var cases = std.ArrayList(CorpusCase).init(allocator);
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
        try cases.append(.{
            .name = name,
            .bytes = bytes,
        });
    }

    if (cases.items.len == 0) return error.EmptyCorpus;
    std.debug.assert(cases.items.len <= max_cases);
    return cases.items;
}

fn writeMarkdown(writer: anytype, results: []const BenchResult) !void {
    try writer.writeAll("# zg Benchmark\n\n");
    try writer.writeAll("- zg: 0.14.1\n");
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

fn writeJson(writer: anytype, results: []const BenchResult) !void {
    try writer.print(
        "{{\"library\":\"zg\",\"library_version\":\"0.14.1\",\"unicode_version\":\"16.0.0\",\"zig_version\":\"{d}.{d}.{d}\",\"optimize\":\"{s}\",\"run_count\":{d},\"target_bytes_per_case\":{d},\"results\":[",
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
