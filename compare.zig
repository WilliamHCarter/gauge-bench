const std = @import("std");
const builtin = @import("builtin");
const gauge = @import("gauge");
const corpus = @import("corpus.zig");
const GaugeBackend = @import("backends/gauge.zig");

const backends = .{
    GaugeBackend,
};

const max_external_backends = 8;
const max_external_result_bytes = 256 * 1024;

const OutputMode = enum {
    markdown,
    json,
};

const Config = struct {
    output_mode: OutputMode,
    check: bool,
    external_result_paths: [max_external_backends][]const u8,
    external_result_path_count: u8,
};

const CompareStatus = enum {
    pass,
    expected_divergence,
    fail,

    fn label(self: CompareStatus) []const u8 {
        return switch (self) {
            .pass => "pass",
            .expected_divergence => "expected-divergence",
            .fail => "fail",
        };
    }
};

const DivergenceReason = enum {
    unicode_version,
    ansi_awareness,
    ambiguous_width_policy,
    invalid_utf8_policy,
    special_emdash_width,
    grapheme_segmentation,
    width_after_segmentation,

    fn label(self: DivergenceReason) []const u8 {
        return switch (self) {
            .unicode_version => "unicode-version",
            .ansi_awareness => "ansi-awareness",
            .ambiguous_width_policy => "ambiguous-width-policy",
            .invalid_utf8_policy => "invalid-utf8-policy",
            .special_emdash_width => "special-emdash-width",
            .grapheme_segmentation => "grapheme-segmentation",
            .width_after_segmentation => "width-after-segmentation",
        };
    }
};

const ExpectedDivergence = struct {
    backend_name: []const u8,
    case_name: []const u8,
    reason: DivergenceReason,
};

const expected_divergences = [_]ExpectedDivergence{};

const BackendMetadata = struct {
    name: []const u8,
    unicode_version: []const u8,
    ansi_aware_width: bool,
    ansi_aware_graphemes: bool,
    ambiguous_width: []const u8,
    invalid_utf8: []const u8,
};

const GraphemeStats = struct {
    count: u32,
    width_sum: u32,
};

const CompareResult = struct {
    backend_name: []const u8,
    case_name: []const u8,
    input_bytes: usize,
    visible_bytes: usize,
    width: u32,
    height: u32,
    raw_graphemes: u32,
    raw_grapheme_width_sum: u32,
    visible_graphemes: u32,
    visible_grapheme_width_sum: u32,
    width_matches_visible_sum: bool,
    status: CompareStatus,
    reason: []const u8,
};

const ExpectedGaugeResult = struct {
    case_name: []const u8,
    input_bytes: usize,
    visible_bytes: usize,
    width: u32,
    height: u32,
    raw_graphemes: u32,
    raw_grapheme_width_sum: u32,
    visible_graphemes: u32,
    visible_grapheme_width_sum: u32,
};

const expected_gauge_results = [_]ExpectedGaugeResult{
    .{ .case_name = "ascii", .input_bytes = 367, .visible_bytes = 367, .width = 357, .height = 11, .raw_graphemes = 367, .raw_grapheme_width_sum = 357, .visible_graphemes = 367, .visible_grapheme_width_sum = 357 },
    .{ .case_name = "cjk", .input_bytes = 263, .visible_bytes = 263, .width = 173, .height = 7, .raw_graphemes = 95, .raw_grapheme_width_sum = 173, .visible_graphemes = 95, .visible_grapheme_width_sum = 173 },
    .{ .case_name = "emoji", .input_bytes = 219, .visible_bytes = 219, .width = 131, .height = 6, .raw_graphemes = 123, .raw_grapheme_width_sum = 131, .visible_graphemes = 123, .visible_grapheme_width_sum = 131 },
    .{ .case_name = "mixed", .input_bytes = 361, .visible_bytes = 361, .width = 303, .height = 11, .raw_graphemes = 303, .raw_grapheme_width_sum = 303, .visible_graphemes = 303, .visible_grapheme_width_sum = 303 },
    .{ .case_name = "ansi_sgr", .input_bytes = 102, .visible_bytes = 74, .width = 70, .height = 3, .raw_graphemes = 98, .raw_grapheme_width_sum = 92, .visible_graphemes = 70, .visible_grapheme_width_sum = 70 },
    .{ .case_name = "ansi_osc8", .input_bytes = 97, .visible_bytes = 64, .width = 45, .height = 2, .raw_graphemes = 76, .raw_grapheme_width_sum = 74, .visible_graphemes = 43, .visible_grapheme_width_sum = 45 },
    .{ .case_name = "malformed", .input_bytes = 27, .visible_bytes = 27, .width = 23, .height = 1, .raw_graphemes = 27, .raw_grapheme_width_sum = 23, .visible_graphemes = 27, .visible_grapheme_width_sum = 23 },
    .{ .case_name = "vs15", .input_bytes = 33, .visible_bytes = 33, .width = 22, .height = 2, .raw_graphemes = 23, .raw_grapheme_width_sum = 22, .visible_graphemes = 23, .visible_grapheme_width_sum = 22 },
    .{ .case_name = "crlf", .input_bytes = 15, .visible_bytes = 15, .width = 11, .height = 3, .raw_graphemes = 13, .raw_grapheme_width_sum = 11, .visible_graphemes = 13, .visible_grapheme_width_sum = 11 },
    .{ .case_name = "odd_ri", .input_bytes = 34, .visible_bytes = 34, .width = 25, .height = 2, .raw_graphemes = 24, .raw_grapheme_width_sum = 25, .visible_graphemes = 24, .visible_grapheme_width_sum = 25 },
    .{ .case_name = "special_emdash", .input_bytes = 31, .visible_bytes = 31, .width = 26, .height = 2, .raw_graphemes = 27, .raw_grapheme_width_sum = 26, .visible_graphemes = 27, .visible_grapheme_width_sum = 26 },
    .{ .case_name = "tabs", .input_bytes = 18, .visible_bytes = 18, .width = 15, .height = 2, .raw_graphemes = 18, .raw_grapheme_width_sum = 15, .visible_graphemes = 18, .visible_grapheme_width_sum = 15 },
    .{ .case_name = "cli_help", .input_bytes = 889, .visible_bytes = 889, .width = 868, .height = 22, .raw_graphemes = 889, .raw_grapheme_width_sum = 868, .visible_graphemes = 889, .visible_grapheme_width_sum = 868 },
    .{ .case_name = "table_status", .input_bytes = 738, .visible_bytes = 738, .width = 699, .height = 14, .raw_graphemes = 701, .raw_grapheme_width_sum = 699, .visible_graphemes = 701, .visible_grapheme_width_sum = 699 },
    .{ .case_name = "logs_ansi", .input_bytes = 608, .visible_bytes = 473, .width = 459, .height = 7, .raw_graphemes = 597, .raw_grapheme_width_sum = 566, .visible_graphemes = 462, .visible_grapheme_width_sum = 459 },
    .{ .case_name = "git_diff", .input_bytes = 746, .visible_bytes = 659, .width = 640, .height = 20, .raw_graphemes = 746, .raw_grapheme_width_sum = 707, .visible_graphemes = 659, .visible_grapheme_width_sum = 640 },
    .{ .case_name = "test_runner", .input_bytes = 754, .visible_bytes = 754, .width = 737, .height = 18, .raw_graphemes = 754, .raw_grapheme_width_sum = 737, .visible_graphemes = 754, .visible_grapheme_width_sum = 737 },
    .{ .case_name = "dashboard", .input_bytes = 1594, .visible_bytes = 1594, .width = 961, .height = 13, .raw_graphemes = 965, .raw_grapheme_width_sum = 961, .visible_graphemes = 965, .visible_grapheme_width_sum = 961 },
    .{ .case_name = "hyperlinks", .input_bytes = 343, .visible_bytes = 213, .width = 192, .height = 6, .raw_graphemes = 326, .raw_grapheme_width_sum = 310, .visible_graphemes = 196, .visible_grapheme_width_sum = 192 },
};

pub fn main() !void {
    const config = try parseConfig();
    defer {
        var index: u8 = 0;
        while (index < config.external_result_path_count) : (index += 1) {
            std.heap.page_allocator.free(config.external_result_paths[index]);
        }
    }
    const stdout = std.io.getStdOut().writer();

    var results: [(backends.len + max_external_backends) * corpus.cases.len]CompareResult = undefined;
    var result_count: u32 = 0;
    inline for (backends) |Backend| {
        for (corpus.cases) |case| {
            results[result_count] = try compareCase(Backend, case);
            result_count += 1;
        }
    }

    var external_metadata: [max_external_backends]BackendMetadata = undefined;
    var external_metadata_count: u8 = 0;
    var external_file_buffers: [max_external_backends][]u8 = undefined;
    var external_file_buffer_count: u8 = 0;
    defer {
        var index: u8 = 0;
        while (index < external_file_buffer_count) : (index += 1) {
            std.heap.page_allocator.free(external_file_buffers[index]);
        }
    }

    var external_index: u8 = 0;
    while (external_index < config.external_result_path_count) : (external_index += 1) {
        const bytes = try std.fs.cwd().readFileAlloc(
            std.heap.page_allocator,
            config.external_result_paths[external_index],
            max_external_result_bytes,
        );
        external_file_buffers[external_file_buffer_count] = bytes;
        external_file_buffer_count += 1;

        try appendExternalResults(
            bytes,
            results[0..],
            &result_count,
            &external_metadata[external_metadata_count],
        );
        external_metadata_count += 1;
    }

    const result_slice = results[0..result_count];
    const external_metadata_slice = external_metadata[0..external_metadata_count];

    if (config.check) {
        try checkResults(result_slice);
    }

    switch (config.output_mode) {
        .markdown => try writeMarkdown(stdout, result_slice, external_metadata_slice),
        .json => try writeJson(stdout, result_slice, external_metadata_slice),
    }
}

fn parseConfig() !Config {
    var args = try std.process.argsWithAllocator(std.heap.page_allocator);
    defer args.deinit();

    _ = args.next();
    var mode: OutputMode = .markdown;
    var check = false;
    var external_result_paths: [max_external_backends][]const u8 = undefined;
    var external_result_path_count: u8 = 0;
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
        } else if (std.mem.eql(u8, arg, "--external-results")) {
            if (external_result_path_count == max_external_backends) {
                return error.TooManyExternalResultFiles;
            }
            const value = args.next() orelse return error.MissingExternalResultsPath;
            external_result_paths[external_result_path_count] = try std.heap.page_allocator.dupe(u8, value);
            external_result_path_count += 1;
        } else {
            if (std.mem.eql(u8, arg, "--check")) {
                check = true;
            } else {
                return error.InvalidArgument;
            }
        }
    }
    return .{
        .output_mode = mode,
        .check = check,
        .external_result_paths = external_result_paths,
        .external_result_path_count = external_result_path_count,
    };
}

fn compareCase(comptime Backend: type, case: corpus.CorpusCase) !CompareResult {
    std.debug.assert(case.bytes.len > 0);
    std.debug.assert(case.bytes.len <= corpus.max_bytes);

    var stripped_buf: [corpus.max_bytes]u8 = undefined;
    const visible = try gauge.stripAnsiIntoBuf(case.bytes, &stripped_buf);
    const raw = Backend.rawGraphemeStats(case.bytes);
    const visible_stats = graphemeStats(visible);
    const width = Backend.width(case.bytes);
    const classification = classifyResult(Backend.name, case.name, width, visible_stats.width_sum, null);

    return .{
        .backend_name = Backend.name,
        .case_name = case.name,
        .input_bytes = case.bytes.len,
        .visible_bytes = visible.len,
        .width = width,
        .height = gauge.height(case.bytes),
        .raw_graphemes = raw.count,
        .raw_grapheme_width_sum = raw.width_sum,
        .visible_graphemes = visible_stats.count,
        .visible_grapheme_width_sum = visible_stats.width_sum,
        .width_matches_visible_sum = width == visible_stats.width_sum,
        .status = classification.status,
        .reason = classification.reason,
    };
}

fn classifyResult(
    backend_name: []const u8,
    case_name: []const u8,
    width: u32,
    visible_grapheme_width_sum: u32,
    explicit_expected_divergence: ?DivergenceReason,
) struct { status: CompareStatus, reason: []const u8 } {
    std.debug.assert(backend_name.len > 0);
    std.debug.assert(case_name.len > 0);

    if (width == visible_grapheme_width_sum) {
        return .{
            .status = .pass,
            .reason = "matches-gauge-contract",
        };
    }

    if (explicit_expected_divergence) |reason| {
        return .{
            .status = .expected_divergence,
            .reason = reason.label(),
        };
    } else if (expectedDivergence(backend_name, case_name)) |divergence| {
        return .{
            .status = .expected_divergence,
            .reason = divergence.reason.label(),
        };
    }

    return .{
        .status = .fail,
        .reason = "width-visible-sum-mismatch",
    };
}

fn appendExternalResults(
    bytes: []const u8,
    results: []CompareResult,
    result_count: *u32,
    metadata_out: *BackendMetadata,
) !void {
    std.debug.assert(bytes.len > 0);
    std.debug.assert(results.len >= corpus.cases.len);

    var metadata = BackendMetadata{
        .name = "",
        .unicode_version = "unknown",
        .ansi_aware_width = false,
        .ansi_aware_graphemes = false,
        .ambiguous_width = "unknown",
        .invalid_utf8 = "unknown",
    };
    var saw_backend_name = false;
    var row_count: u32 = 0;

    var lines = std.mem.splitScalar(u8, bytes, '\n');
    while (lines.next()) |raw_line| {
        const line = std.mem.trim(u8, raw_line, " \r\n");
        if (line.len == 0) continue;
        if (line[0] == '#') continue;

        var fields: [5][]const u8 = undefined;
        const field_count = splitTabFields(line, &fields);
        if (field_count == 0) continue;

        const key = fields[0];
        if (std.mem.eql(u8, key, "backend") or std.mem.eql(u8, key, "name")) {
            if (field_count < 2) return error.InvalidExternalMetadataLine;
            metadata.name = fields[1];
            saw_backend_name = true;
            continue;
        }
        if (std.mem.eql(u8, key, "unicode_version")) {
            if (field_count < 2) return error.InvalidExternalMetadataLine;
            metadata.unicode_version = fields[1];
            continue;
        }
        if (std.mem.eql(u8, key, "ansi_aware_width")) {
            if (field_count < 2) return error.InvalidExternalMetadataLine;
            metadata.ansi_aware_width = try parseBool(fields[1]);
            continue;
        }
        if (std.mem.eql(u8, key, "ansi_aware_graphemes")) {
            if (field_count < 2) return error.InvalidExternalMetadataLine;
            metadata.ansi_aware_graphemes = try parseBool(fields[1]);
            continue;
        }
        if (std.mem.eql(u8, key, "ambiguous_width")) {
            if (field_count < 2) return error.InvalidExternalMetadataLine;
            metadata.ambiguous_width = fields[1];
            continue;
        }
        if (std.mem.eql(u8, key, "invalid_utf8")) {
            if (field_count < 2) return error.InvalidExternalMetadataLine;
            metadata.invalid_utf8 = fields[1];
            continue;
        }
        if (std.mem.eql(u8, key, "case")) continue;
        if (!saw_backend_name) return error.MissingExternalBackendName;
        if (field_count < 4) return error.InvalidExternalResultLine;

        const case = findCorpusCase(key) orelse return error.UnknownExternalCase;
        const width = try std.fmt.parseUnsigned(u32, fields[1], 10);
        const raw_graphemes = try std.fmt.parseUnsigned(u32, fields[2], 10);
        const raw_grapheme_width_sum = try std.fmt.parseUnsigned(u32, fields[3], 10);
        const explicit_divergence = if (field_count >= 5)
            try parseOptionalDivergenceReason(fields[4])
        else
            null;

        if (result_count.* == results.len) return error.TooManyExternalResults;
        results[result_count.*] = try compareExternalCase(
            metadata.name,
            case,
            width,
            .{
                .count = raw_graphemes,
                .width_sum = raw_grapheme_width_sum,
            },
            explicit_divergence,
        );
        result_count.* += 1;
        row_count += 1;
    }

    if (!saw_backend_name) return error.MissingExternalBackendName;
    if (row_count == 0) return error.NoExternalResultRows;
    metadata_out.* = metadata;
}

fn compareExternalCase(
    backend_name: []const u8,
    case: corpus.CorpusCase,
    width: u32,
    raw: GraphemeStats,
    explicit_expected_divergence: ?DivergenceReason,
) !CompareResult {
    std.debug.assert(backend_name.len > 0);
    std.debug.assert(case.bytes.len > 0);
    std.debug.assert(case.bytes.len <= corpus.max_bytes);

    var stripped_buf: [corpus.max_bytes]u8 = undefined;
    const visible = try gauge.stripAnsiIntoBuf(case.bytes, &stripped_buf);
    const visible_stats = graphemeStats(visible);
    const classification = classifyResult(
        backend_name,
        case.name,
        width,
        visible_stats.width_sum,
        explicit_expected_divergence,
    );

    return .{
        .backend_name = backend_name,
        .case_name = case.name,
        .input_bytes = case.bytes.len,
        .visible_bytes = visible.len,
        .width = width,
        .height = gauge.height(case.bytes),
        .raw_graphemes = raw.count,
        .raw_grapheme_width_sum = raw.width_sum,
        .visible_graphemes = visible_stats.count,
        .visible_grapheme_width_sum = visible_stats.width_sum,
        .width_matches_visible_sum = width == visible_stats.width_sum,
        .status = classification.status,
        .reason = classification.reason,
    };
}

fn splitTabFields(line: []const u8, fields: *[5][]const u8) u8 {
    std.debug.assert(line.len > 0);

    var count: u8 = 0;
    var it = std.mem.splitScalar(u8, line, '\t');
    while (it.next()) |field| {
        if (count == fields.len) break;
        fields[count] = std.mem.trim(u8, field, " \r\n");
        count += 1;
    }
    return count;
}

fn parseBool(bytes: []const u8) !bool {
    std.debug.assert(bytes.len > 0);

    if (std.mem.eql(u8, bytes, "true")) return true;
    if (std.mem.eql(u8, bytes, "false")) return false;
    return error.InvalidExternalBoolean;
}

fn parseOptionalDivergenceReason(bytes: []const u8) !?DivergenceReason {
    const value = std.mem.trim(u8, bytes, " \r\n");
    if (value.len == 0) return null;
    if (std.mem.eql(u8, value, "none")) return null;
    if (std.mem.eql(u8, value, "-")) return null;
    return try parseDivergenceReason(value);
}

fn parseDivergenceReason(bytes: []const u8) !DivergenceReason {
    std.debug.assert(bytes.len > 0);

    inline for (std.meta.fields(DivergenceReason)) |field| {
        const reason: DivergenceReason = @enumFromInt(field.value);
        if (std.mem.eql(u8, bytes, reason.label())) return reason;
    }
    return error.InvalidDivergenceReason;
}

fn findCorpusCase(case_name: []const u8) ?corpus.CorpusCase {
    std.debug.assert(case_name.len > 0);

    for (corpus.cases) |case| {
        if (std.mem.eql(u8, case.name, case_name)) return case;
    }
    return null;
}

fn graphemeStats(bytes: []const u8) GraphemeStats {
    std.debug.assert(bytes.len <= corpus.max_bytes);
    var count: u32 = 0;
    var width_sum: u32 = 0;
    var iter = gauge.graphemes(bytes);
    while (iter.next()) |grapheme| {
        count += 1;
        width_sum += grapheme.width;
    }
    return .{
        .count = count,
        .width_sum = width_sum,
    };
}

fn checkResults(results: []const CompareResult) !void {
    var failures: u32 = 0;
    for (results) |result| {
        if (result.status == .fail) {
            failures += 1;
            std.debug.print(
                "undocumented divergence: backend={s} case={s} status={s} reason={s}\n",
                .{ result.backend_name, result.case_name, result.status.label(), result.reason },
            );
        }
        if (std.mem.eql(u8, result.backend_name, GaugeBackend.name) and result.status != .pass) {
            failures += 1;
            std.debug.print(
                "Gauge contract failure: case={s} status={s} reason={s}\n",
                .{ result.case_name, result.status.label(), result.reason },
            );
        }
        if (std.mem.eql(u8, result.backend_name, GaugeBackend.name)) {
            if (expectedGaugeResult(result.case_name)) |expected| {
                failures += checkGaugeResult(result, expected);
            } else {
                failures += 1;
                std.debug.print("contract failure: missing expected Gauge result for case={s}\n", .{result.case_name});
            }
        }
    }
    if (failures != 0) return error.ContractCheckFailed;
}

fn expectedDivergence(backend_name: []const u8, case_name: []const u8) ?ExpectedDivergence {
    std.debug.assert(backend_name.len > 0);
    std.debug.assert(case_name.len > 0);

    for (expected_divergences) |divergence| {
        if (std.mem.eql(u8, divergence.backend_name, backend_name) and
            std.mem.eql(u8, divergence.case_name, case_name))
        {
            return divergence;
        }
    }
    return null;
}

fn expectedGaugeResult(case_name: []const u8) ?ExpectedGaugeResult {
    for (expected_gauge_results) |expected| {
        if (std.mem.eql(u8, expected.case_name, case_name)) return expected;
    }
    return null;
}

fn checkGaugeResult(result: CompareResult, expected: ExpectedGaugeResult) u32 {
    std.debug.assert(std.mem.eql(u8, result.case_name, expected.case_name));
    var failures: u32 = 0;
    failures += checkField(result, expected, "input_bytes", result.input_bytes, expected.input_bytes);
    failures += checkField(result, expected, "visible_bytes", result.visible_bytes, expected.visible_bytes);
    failures += checkField(result, expected, "width", result.width, expected.width);
    failures += checkField(result, expected, "height", result.height, expected.height);
    failures += checkField(result, expected, "raw_graphemes", result.raw_graphemes, expected.raw_graphemes);
    failures += checkField(result, expected, "raw_grapheme_width_sum", result.raw_grapheme_width_sum, expected.raw_grapheme_width_sum);
    failures += checkField(result, expected, "visible_graphemes", result.visible_graphemes, expected.visible_graphemes);
    failures += checkField(result, expected, "visible_grapheme_width_sum", result.visible_grapheme_width_sum, expected.visible_grapheme_width_sum);
    return failures;
}

fn checkField(
    result: CompareResult,
    expected: ExpectedGaugeResult,
    field_name: []const u8,
    actual: anytype,
    wanted: @TypeOf(actual),
) u32 {
    if (actual == wanted) return 0;
    std.debug.print(
        "contract failure: backend={s} case={s} field={s} actual={d} expected={d}\n",
        .{ result.backend_name, expected.case_name, field_name, actual, wanted },
    );
    return 1;
}

fn writeMarkdown(
    writer: anytype,
    results: []const CompareResult,
    external_metadata: []const BackendMetadata,
) !void {
    try writer.writeAll("# Gauge Correctness Matrix\n\n");
    try writer.print("- Zig: {d}.{d}.{d}\n", .{
        builtin.zig_version.major,
        builtin.zig_version.minor,
        builtin.zig_version.patch,
    });
    try writer.print("- Optimize: {s}\n", .{@tagName(builtin.mode)});
    try writer.writeAll("- Backends: ");
    try writeBackendNames(writer, external_metadata);
    try writer.writeByte('\n');
    try writer.writeAll("- Contract check: width must equal visible grapheme width sum unless a backend/case divergence is documented; `--check` also validates expected Gauge metrics\n\n");
    try writer.writeAll("| Backend | Case | Bytes | Visible Bytes | Width | Height | Raw Graphemes | Visible Graphemes | Visible Width Sum | Width OK | Status | Reason |\n");
    try writer.writeAll("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- | --- |\n");

    for (results) |result| {
        try writer.print(
            "| {s} | {s} | {d} | {d} | {d} | {d} | {d} | {d} | {d} | {s} | {s} | {s} |\n",
            .{
                result.backend_name,
                result.case_name,
                result.input_bytes,
                result.visible_bytes,
                result.width,
                result.height,
                result.raw_graphemes,
                result.visible_graphemes,
                result.visible_grapheme_width_sum,
                if (result.width_matches_visible_sum) "yes" else "no",
                result.status.label(),
                result.reason,
            },
        );
    }
}

fn writeJson(
    writer: anytype,
    results: []const CompareResult,
    external_metadata: []const BackendMetadata,
) !void {
    try writer.print(
        "{{\"zig_version\":\"{d}.{d}.{d}\",\"optimize\":\"{s}\",\"backends\":[",
        .{
            builtin.zig_version.major,
            builtin.zig_version.minor,
            builtin.zig_version.patch,
            @tagName(builtin.mode),
        },
    );
    try writeBackendMetadataJson(writer, external_metadata);
    try writer.writeAll("],\"expected_divergences\":[");
    try writeExpectedDivergencesJson(writer);
    try writer.writeAll("],\"results\":[");

    for (results, 0..) |result, index| {
        if (index != 0) try writer.writeByte(',');
        try writer.print(
            "{{\"backend\":\"{s}\",\"case\":\"{s}\",\"bytes\":{d},\"visible_bytes\":{d},\"width\":{d},\"height\":{d},\"raw_graphemes\":{d},\"raw_grapheme_width_sum\":{d},\"visible_graphemes\":{d},\"visible_grapheme_width_sum\":{d},\"width_matches_visible_sum\":{s},\"status\":\"{s}\",\"reason\":\"{s}\"}}",
            .{
                result.backend_name,
                result.case_name,
                result.input_bytes,
                result.visible_bytes,
                result.width,
                result.height,
                result.raw_graphemes,
                result.raw_grapheme_width_sum,
                result.visible_graphemes,
                result.visible_grapheme_width_sum,
                if (result.width_matches_visible_sum) "true" else "false",
                result.status.label(),
                result.reason,
            },
        );
    }

    try writer.writeAll("]}\n");
}

fn writeBackendNames(writer: anytype, external_metadata: []const BackendMetadata) !void {
    inline for (backends, 0..) |Backend, index| {
        if (index != 0) try writer.writeAll(", ");
        try writer.writeAll(Backend.name);
    }
    for (external_metadata) |metadata| {
        try writer.writeAll(", ");
        try writer.writeAll(metadata.name);
    }
}

fn writeBackendMetadataJson(writer: anytype, external_metadata: []const BackendMetadata) !void {
    inline for (backends, 0..) |Backend, index| {
        if (index != 0) try writer.writeByte(',');
        try writer.print(
            "{{\"name\":\"{s}\",\"unicode_version\":\"{s}\",\"ansi_aware_width\":{s},\"ansi_aware_graphemes\":{s},\"ambiguous_width\":\"{s}\",\"invalid_utf8\":\"{s}\"}}",
            .{
                Backend.name,
                Backend.unicode_version,
                if (Backend.ansi_aware_width) "true" else "false",
                if (Backend.ansi_aware_graphemes) "true" else "false",
                Backend.ambiguous_width,
                Backend.invalid_utf8,
            },
        );
    }
    for (external_metadata) |metadata| {
        if (backends.len != 0) try writer.writeByte(',');
        try writer.print(
            "{{\"name\":\"{s}\",\"unicode_version\":\"{s}\",\"ansi_aware_width\":{s},\"ansi_aware_graphemes\":{s},\"ambiguous_width\":\"{s}\",\"invalid_utf8\":\"{s}\"}}",
            .{
                metadata.name,
                metadata.unicode_version,
                if (metadata.ansi_aware_width) "true" else "false",
                if (metadata.ansi_aware_graphemes) "true" else "false",
                metadata.ambiguous_width,
                metadata.invalid_utf8,
            },
        );
    }
}

fn writeExpectedDivergencesJson(writer: anytype) !void {
    for (expected_divergences, 0..) |divergence, index| {
        if (index != 0) try writer.writeByte(',');
        try writer.print(
            "{{\"backend\":\"{s}\",\"case\":\"{s}\",\"reason\":\"{s}\"}}",
            .{ divergence.backend_name, divergence.case_name, divergence.reason.label() },
        );
    }
}
