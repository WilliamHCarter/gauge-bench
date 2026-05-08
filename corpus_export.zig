const std = @import("std");
const corpus = @import("corpus.zig");

const OutputMode = enum {
    tsv,
};

pub fn main() !void {
    const mode = try parseOutputMode();
    const stdout = std.io.getStdOut().writer();

    switch (mode) {
        .tsv => try writeTsv(stdout),
    }
}

fn parseOutputMode() !OutputMode {
    var args = try std.process.argsWithAllocator(std.heap.page_allocator);
    defer args.deinit();

    _ = args.next();
    var mode: OutputMode = .tsv;
    while (args.next()) |arg| {
        if (std.mem.eql(u8, arg, "--format")) {
            const value = args.next() orelse return error.MissingFormatValue;
            if (std.mem.eql(u8, value, "tsv")) {
                mode = .tsv;
            } else {
                return error.InvalidFormatValue;
            }
        } else {
            return error.InvalidArgument;
        }
    }
    return mode;
}

fn writeTsv(writer: anytype) !void {
    try writer.writeAll("# Gauge corpus export v1\n");
    try writer.writeAll("# Columns: case<TAB>bytes_hex\n");
    try writer.writeAll("case\tbytes_hex\n");
    for (corpus.cases) |case| {
        try writer.print("{s}\t", .{case.name});
        try writeHex(writer, case.bytes);
        try writer.writeByte('\n');
    }
}

fn writeHex(writer: anytype, bytes: []const u8) !void {
    const alphabet = "0123456789abcdef";
    for (bytes) |byte| {
        try writer.writeByte(alphabet[byte >> 4]);
        try writer.writeByte(alphabet[byte & 0x0f]);
    }
}
