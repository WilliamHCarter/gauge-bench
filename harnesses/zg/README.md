# zg Harness

Optional correctness and speed harness for `zg`.

This should stay outside Gauge's package graph:

1. Export Gauge's shared corpus:

   ```sh
   zig build corpus -Doptimize=ReleaseFast > /tmp/gauge-corpus.tsv
   ```

2. Create a temporary Zig package outside this repo and copy
   `bench/harnesses/zg/build.zig`, `bench/harnesses/zg/main.zig`, and
   `bench/harnesses/zg/bench.zig` into it.
3. Pin `zg v0.14.1` there while Gauge targets Zig 0.14 and Unicode 16.0.

Example temp-package setup:

```sh
# Create build.zig.zon (Zig 0.14 requires a fingerprint field — it will suggest
# the value if missing; add it and re-run):
cat > build.zig.zon << 'EOF'
.{
    .name = .gauge_zg_harness,
    .fingerprint = 0x0000000000000000,  # replace with suggested value
    .version = "0.0.0",
    .minimum_zig_version = "0.14.0",
    .dependencies = .{},
    .paths = .{"."},
}
EOF
zig fetch --save https://codeberg.org/atman/zg/archive/v0.14.1.tar.gz
```

## Correctness harness

Run and write results to `bench/results/zg.tsv`:

```sh
zig build run -Doptimize=ReleaseFast 2>/dev/null \
  < /tmp/gauge-corpus.tsv > /path/to/gauge/bench/results/zg.tsv
```

Compare with Gauge:

```sh
zig build compare -Doptimize=ReleaseFast -- \
  --check \
  --external-results bench/results/zg.tsv
```

The harness uses `DisplayWidth.strWidth` for whole-string width and
`Graphemes.iterator` plus `Grapheme.bytes(str)` for raw grapheme count and
per-grapheme width accumulation.

Verified against `zg v0.14.1`:

- Plain ASCII, CJK, emoji, mixed text, VS-15, CRLF, odd regional indicators,
  tabs, CLI help, status table, test runner output, and dashboard fixtures match
  Gauge's visible-width contract.
- ANSI fixtures diverge because zg measures escape payload bytes as text.
- The malformed UTF-8 fixture diverges because zg uses replacement-character
  semantics while Gauge currently skips invalid UTF-8 bytes.
- The U+2E3A/U+2E3B fixture diverges because zg gives those code points widths
  2 and 3, while Gauge currently keeps a strict 0/1/2 terminal-cell model.

## Speed harness

Benchmarks `DisplayWidth.strWidth` (whole-string width) and grapheme iteration
with per-cluster width accumulation over the shared corpus. Matches Gauge's
bench harness structure: 1 warmup pass, 5 timed runs, min/median/max ns/byte.

Run and write results:

```sh
zig build bench -Doptimize=ReleaseFast < /tmp/gauge-corpus.tsv
zig build bench -Doptimize=ReleaseFast -- --format json \
  < /tmp/gauge-corpus.tsv > /path/to/gauge/bench/results/2026-05-03-zg-bench-macos-arm64.json
```

Operations benchmarked:

| zg operation | Gauge analog | Notes |
| --- | --- | --- |
| `strWidth` | `width` | Whole-string width, one pass |
| `graphemeWidth` | `graphemes` | Iterator + per-cluster strWidth |
