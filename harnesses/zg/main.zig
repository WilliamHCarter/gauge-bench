const std = @import("std");
const DisplayWidth = @import("DisplayWidth");
const Graphemes = @import("Graphemes");

const max_corpus_bytes = 256 * 1024;

const CorpusCase = struct {
    name: []const u8,
    bytes: []const u8,
};

const GraphemeStats = struct {
    count: u32,
    width_sum: u32,
};

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const stdin = std.io.getStdIn().reader();
    const input = try stdin.readAllAlloc(allocator, max_corpus_bytes);
    const cases = try readCorpus(allocator, input);

    var graphemes = try Graphemes.init(allocator);
    defer graphemes.deinit(allocator);

    var display_width = try DisplayWidth.initWithGraphemes(allocator, graphemes);
    defer display_width.deinit(allocator);

    const stdout = std.io.getStdOut().writer();
    try stdout.writeAll("backend\tzg\n");
    try stdout.writeAll("unicode_version\t16.0.0\n");
    try stdout.writeAll("ansi_aware_width\tfalse\n");
    try stdout.writeAll("ansi_aware_graphemes\tfalse\n");
    try stdout.writeAll("ambiguous_width\tnarrow\n");
    try stdout.writeAll("invalid_utf8\treplacement\n");
    try stdout.writeAll("case\twidth\traw_graphemes\traw_grapheme_width_sum\texpected_divergence\n");

    for (cases) |case| {
        const width = display_width.strWidth(case.bytes);
        const stats = graphemeStats(&display_width, &graphemes, case.bytes);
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
    return cases.items;
}

fn graphemeStats(
    display_width: *const DisplayWidth,
    graphemes: *const Graphemes,
    bytes: []const u8,
) GraphemeStats {
    std.debug.assert(bytes.len > 0);

    var count: u32 = 0;
    var width_sum: u32 = 0;
    var iter = graphemes.iterator(bytes);
    while (iter.next()) |grapheme| {
        count += 1;
        width_sum += @intCast(display_width.strWidth(grapheme.bytes(bytes)));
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
