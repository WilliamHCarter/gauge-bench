const std = @import("std");
const gauge = @import("gauge");

pub const name = "gauge";
pub const unicode_version = "16.0";
pub const ansi_aware_width = true;
pub const ansi_aware_graphemes = false;
pub const ambiguous_width = "narrow";
pub const invalid_utf8 = "skip";

pub const GraphemeStats = struct {
    count: u32,
    width_sum: u32,
};

pub fn width(bytes: []const u8) u32 {
    std.debug.assert(bytes.len > 0);
    return gauge.width(bytes);
}

pub fn rawGraphemeStats(bytes: []const u8) GraphemeStats {
    std.debug.assert(bytes.len > 0);

    var count: u32 = 0;
    var width_sum: u32 = 0;
    var iter = gauge.graphemes(bytes);
    while (iter.next()) |grapheme| {
        count += 1;
        width_sum += grapheme.width;
    }

    std.debug.assert(count > 0);
    return .{
        .count = count,
        .width_sum = width_sum,
    };
}
