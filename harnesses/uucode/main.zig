const std = @import("std");
const uucode = @import("uucode");

const max_corpus_bytes = 256 * 1024;
const max_cases = 64;

const CorpusCase = struct {
    name: []const u8,
    bytes: []const u8,
};

const GraphemeStats = struct {
    count: u32,
    width_sum: u32,
};

pub fn main(init: std.process.Init) !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const input = try readStdin(allocator);
    const cases = try readCorpus(allocator, input);

    var output = std.Io.Writer.Allocating.init(allocator);
    defer output.deinit();
    const stdout = &output.writer;
    try stdout.writeAll("backend\tuucode\n");
    try stdout.writeAll("unicode_version\t17.0.0\n");
    try stdout.writeAll("ansi_aware_width\tfalse\n");
    try stdout.writeAll("ansi_aware_graphemes\tfalse\n");
    try stdout.writeAll("ambiguous_width\tnarrow\n");
    try stdout.writeAll("invalid_utf8\treplacement\n");
    try stdout.writeAll("case\twidth\traw_graphemes\traw_grapheme_width_sum\texpected_divergence\n");

    for (cases) |case| {
        const width = uucode.grapheme.utf8Wcwidth(case.bytes);
        const stats = graphemeStats(case.bytes);
        try stdout.print(
            "{s}\t{d}\t{d}\t{d}\t{s}\n",
            .{
                case.name,
                width,
                stats.count,
                stats.width_sum,
                expectedDivergence(case.name),
            },
        );
    }

    const output_bytes = try output.toOwnedSlice();
    defer allocator.free(output_bytes);
    try writeStdout(init.io, output_bytes);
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

fn writeStdout(io: std.Io, bytes: []const u8) !void {
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writer(io, &buffer);
    try writer.interface.writeAll(bytes);
    try writer.interface.flush();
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

fn graphemeStats(bytes: []const u8) GraphemeStats {
    std.debug.assert(bytes.len > 0);

    var count: u32 = 0;
    var width_sum: u32 = 0;
    var iter = uucode.grapheme.utf8Iterator(bytes);
    while (iter.next_cp != null) {
        count += 1;
        width_sum += @intCast(uucode.grapheme.wcwidthNext(&iter));
    }

    return .{
        .count = count,
        .width_sum = width_sum,
    };
}

fn expectedDivergence(name: []const u8) []const u8 {
    if (std.mem.eql(u8, name, "ansi_sgr")) return "ansi-awareness";
    if (std.mem.eql(u8, name, "ansi_osc8")) return "ansi-awareness";
    if (std.mem.eql(u8, name, "logs_ansi")) return "ansi-awareness";
    if (std.mem.eql(u8, name, "git_diff")) return "ansi-awareness";
    if (std.mem.eql(u8, name, "hyperlinks")) return "ansi-awareness";
    if (std.mem.eql(u8, name, "malformed")) return "invalid-utf8-policy";
    if (std.mem.eql(u8, name, "special_emdash")) return "special-emdash-width";
    return "none";
}
