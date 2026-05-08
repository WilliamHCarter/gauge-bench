pub const CorpusCase = struct {
    name: []const u8,
    bytes: []const u8,
};

const ansi_sgr =
    "\x1b[1;31mERROR\x1b[0m failed to measure \x1b[33m你好\x1b[0m\n" ++
    "\x1b[2mtrace\x1b[0m path=src/root.zig status=ok width=12\n";

const ansi_osc8 =
    "\x1b]8;;https://example.com\x1b\\click here\x1b]8;;\x1b\\ " ++
    "for docs, then measure 👨‍👩‍👧 and 你好\n";

const malformed = "valid A\xff\xfe truncated \xf0\x9f tail";
const vs15 = "text presentation: \u{2764}\u{fe0e} \u{263a}\u{fe0e}\n";
const crlf = "first\r\nsecond\r\n";
const odd_regional_indicators = "regional indicators: 🇺🇸🇫\n";
const special_emdash = "special em dash audit: \u{2e3a} \u{2e3b}\n";
const tabs = "tabs\tare\tcontrols\n";

pub const cases = [_]CorpusCase{
    .{ .name = "ascii", .bytes = @embedFile("corpus/ascii.txt") },
    .{ .name = "cjk", .bytes = @embedFile("corpus/cjk.txt") },
    .{ .name = "emoji", .bytes = @embedFile("corpus/emoji.txt") },
    .{ .name = "mixed", .bytes = @embedFile("corpus/mixed.txt") },
    .{ .name = "ansi_sgr", .bytes = ansi_sgr },
    .{ .name = "ansi_osc8", .bytes = ansi_osc8 },
    .{ .name = "malformed", .bytes = malformed },
    .{ .name = "vs15", .bytes = vs15 },
    .{ .name = "crlf", .bytes = crlf },
    .{ .name = "odd_ri", .bytes = odd_regional_indicators },
    .{ .name = "special_emdash", .bytes = special_emdash },
    .{ .name = "tabs", .bytes = tabs },
    .{ .name = "cli_help", .bytes = @embedFile("corpus/cli_help.txt") },
    .{ .name = "table_status", .bytes = @embedFile("corpus/table_status.txt") },
    .{ .name = "logs_ansi", .bytes = @embedFile("corpus/logs_ansi.txt") },
    .{ .name = "git_diff", .bytes = @embedFile("corpus/git_diff.txt") },
    .{ .name = "test_runner", .bytes = @embedFile("corpus/test_runner.txt") },
    .{ .name = "dashboard", .bytes = @embedFile("corpus/dashboard.txt") },
    .{ .name = "hyperlinks", .bytes = @embedFile("corpus/hyperlinks.txt") },
};

pub const max_bytes = blk: {
    var max: usize = 0;
    for (cases) |case| {
        if (case.bytes.len > max) max = case.bytes.len;
    }
    break :blk max;
};
