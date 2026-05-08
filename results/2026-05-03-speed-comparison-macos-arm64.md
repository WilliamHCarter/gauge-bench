# Gauge vs zg Speed Comparison

Date: 2026-05-03  
Machine: macOS arm64  
Zig: 0.14.0  
Optimize: ReleaseFast  
Gauge: local main  
zg: 0.14.1 (Unicode 16.0.0)  
Methodology: 1 warmup pass + 5 timed runs per case; samples sorted; median ns/byte reported.

All measurements in ns/byte (lower is better). MiB/s uses median elapsed time.

## Width: `gauge.width` vs `zg.DisplayWidth.strWidth`

Both operations take a byte slice and return a display-column count.
Behavioral differences: Gauge strips ANSI sequences before counting; zg counts
escape payload bytes as text. Cases marked `†` have differing ANSI/malformed-UTF-8
behavior — speed numbers are included for completeness but are not comparable.

| Case | Gauge width (MiB/s) | zg strWidth (MiB/s) | zg / Gauge |
| --- | ---: | ---: | ---: |
| ascii | 53.6 | 4702 | 88× |
| cjk | 70.5 | 149 | 2.1× |
| emoji | 65.3 | 116 | 1.8× |
| mixed | 49.3 | 85 | 1.7× |
| vs15 | 58.9 | 103 | 1.7× |
| crlf | 52.0 | 1730 | 33× |
| odd_ri | 60.1 | 100 | 1.7× |
| special_emdash | 50.3 | 82 | 1.6× |
| tabs | 48.0 | 2236 | 47× |
| cli_help | 51.0 | 4573 | 90× |
| table_status | 49.6 | 81 | 1.6× |
| git_diff | 54.9 | 4612 | 84× |
| test_runner | 51.3 | 4536 | 88× |
| dashboard | 66.0 | 111 | 1.7× |
| ansi_sgr † | 64.8 | 80 | 1.2× |
| ansi_osc8 † | 85.8 | 91 | 1.1× |
| logs_ansi † | 63.3 | 79 | 1.2× |
| malformed † | 51.9 | 81 | 1.6× |
| hyperlinks † | 82.8 | 84 | 1.0× |

**† Different semantics:** Gauge is ANSI-aware (strips escapes); zg measures raw bytes.
Ratios for these cases reflect policy difference, not pure algorithm speed.

## Grapheme Iteration: `gauge.graphemes` vs `zg.Graphemes.iterator` + `strWidth`

Both operations iterate grapheme clusters and accumulate per-cluster display width.

| Case | Gauge graphemes (MiB/s) | zg graphemeWidth (MiB/s) | zg / Gauge |
| --- | ---: | ---: | ---: |
| ascii | 51.1 | 123 | 2.4× |
| cjk | 75.5 | 81 | 1.1× |
| emoji | 68.0 | 123 | 1.8× |
| mixed | 56.0 | 115 | 2.1× |
| vs15 | 62.8 | 112 | 1.8× |
| crlf | 58.6 | 115 | 2.0× |
| odd_ri | 70.6 | 118 | 1.7× |
| special_emdash | 60.0 | 108 | 1.8× |
| tabs | 53.1 | 117 | 2.2× |
| cli_help | 56.2 | 124 | 2.2× |
| table_status | 57.4 | 118 | 2.1× |
| git_diff | 55.8 | 125 | 2.2× |
| test_runner | 56.2 | 123 | 2.2× |
| dashboard | 71.2 | 93 | 1.3× |
| ansi_sgr † | 54.1 | 120 | 2.2× |
| ansi_osc8 † | 60.2 | 124 | 2.1× |
| logs_ansi † | 56.5 | 124 | 2.2× |
| malformed † | 60.4 | 86 | 1.4× |
| hyperlinks † | 54.0 | 124 | 2.3× |

## Key Observations

## uucode Speed Snapshot

uucode v0.2.0 was also measured from an out-of-tree harness using Zig 0.16.0
and Unicode 17.0. Its whole-string `utf8Wcwidth` path lands around 149-285
MiB/s across this corpus, and its `graphemeWidth` path lands around 151-312
MiB/s. Unlike zg, uucode does not have the extreme ASCII early-exit behavior:
ASCII `utf8Wcwidth` measured 174 MiB/s, versus zg `strWidth` at 4702 MiB/s and
Gauge `width` at 53.6 MiB/s in the earlier snapshot.

Representative median MiB/s:

| Case | Gauge width | zg strWidth | uucode utf8Wcwidth | Gauge graphemes | zg graphemeWidth | uucode graphemeWidth |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ascii | 53.6 | 4702 | 174.0 | 51.1 | 123 | 179.9 |
| cjk | 70.5 | 149 | 285.3 | 75.5 | 81 | 312.2 |
| emoji | 65.3 | 116 | 185.0 | 68.0 | 123 | 190.7 |
| mixed | 49.3 | 85 | 152.4 | 56.0 | 115 | 156.9 |
| cli_help | 51.0 | 4573 | 174.5 | 56.2 | 124 | 181.3 |
| dashboard | 66.0 | 111 | 214.4 | 71.2 | 93 | 207.5 |

Raw uucode results are in
`bench/results/2026-05-03-uucode-bench-macos-arm64.json` and `.md`.

**ASCII fast path (88× gap for pure ASCII).** zg detects ASCII-only runs and
exits early, achieving ~0.2 ns/byte. Gauge runs every byte through the grapheme
state machine regardless of content. Cases with all-ASCII input (ascii, cli_help,
git_diff, test_runner) or ASCII-dominant content (crlf, tabs) expose this gap
most. Adding an ASCII early-exit to Gauge's `width` path is the highest-leverage
single optimization.

**CJK is the equalizer (1.1× for graphemeWidth).** When input is entirely
wide Unicode codepoints, both libraries are doing real work per byte and the gap
closes to ~7%. Gauge's CJK grapheme iteration is competitive.

**Grapheme iteration is 1.3–2.4× slower.** Even for non-ASCII content zg
iterates grapheme clusters faster. zg uses a tighter state machine representation;
Gauge's current implementation has additional overhead per step that is visible
across all Unicode categories.

**ANSI-aware Gauge vs ANSI-unaware zg.** For ANSI corpus cases the speed ratio
shrinks toward 1× because Gauge is doing additional work (ANSI sequence parsing)
that zg skips entirely. This is by design — it is not a performance regression.

**Both are in the same ballpark for heavy-Unicode content.** For emoji (65
vs 116 MiB/s `width`, 68 vs 123 MiB/s `graphemes`), dashboard (66 vs 111, 71 vs 93),
and CJK (70 vs 149, 75 vs 81), the gaps are 1.1–1.8×. These are the cases
that matter most for Gauge's terminal layout use case.

## Environment

- OS: macOS (arm64)
- Zig: 0.14.0
- Gauge: local main, Unicode 16.0
- zg: 0.14.1, Unicode 16.0
- Results: `bench/results/2026-05-03-bench-macos-arm64.json` (Gauge),
  `bench/results/2026-05-03-zg-bench-macos-arm64.json` (zg)
