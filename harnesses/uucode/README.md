# uucode Harness

Optional correctness harness for `uucode` (https://github.com/jacobsandlund/uucode).

`main.zig` and `build.zig` live here and are ready to copy into a temporary Zig
package outside this repo. The harness uses `uucode.grapheme.utf8Wcwidth` for
whole-string width and `uucode.grapheme.utf8Iterator` +
`uucode.grapheme.wcwidthNext` for per-grapheme width accumulation.

API checked locally against `uucode 0.2.0` on 2026-05-03. That release requires
Zig 0.16.0 or newer and exposes the wcwidth helpers from the root `uucode`
module's `grapheme` namespace. Its build is field-configured, so this harness
requests the Unicode fields used by `utf8Iterator` and `wcwidthNext`.

Run it from a temporary Zig package outside the repository:

1. Export Gauge's shared corpus:

   ```sh
   zig build corpus -Doptimize=ReleaseFast 2>/dev/null > /tmp/gauge-corpus.tsv
   ```

2. Create a temp Zig package outside this repo and copy
   `bench/harnesses/uucode/build.zig`, `bench/harnesses/uucode/main.zig`, and
   `bench/harnesses/uucode/bench.zig` into it.

3. Create `build.zig.zon` with a `fingerprint` field (Zig will suggest the value
   on first build) and fetch `jacobsandlund/uucode`:

   ```sh
   zig fetch --save https://github.com/jacobsandlund/uucode/archive/<commit>.tar.gz
   ```

4. Run the harness:

   ```sh
   zig build run -Doptimize=ReleaseFast < /tmp/gauge-corpus.tsv \
     > /path/to/gauge/bench/results/uucode.tsv
   ```

5. Compare with:

   ```sh
   zig build compare -Doptimize=ReleaseFast -- \
     --check \
     --external-results bench/results/uucode.tsv
   ```

Do not add `uucode` to Gauge's `build.zig.zon`. The benchmark value comes from
an optional out-of-tree harness.

## Speed harness

Benchmarks whole-string width and grapheme iteration over the shared corpus.
Matches Gauge's bench harness structure: 1 warmup pass, 5 timed runs, min,
median, and max ns/byte.

Run and write results:

```sh
zig build bench -Doptimize=ReleaseFast < /tmp/gauge-corpus.tsv
zig build bench -Doptimize=ReleaseFast -- --format json \
  < /tmp/gauge-corpus.tsv > /path/to/gauge/bench/results/2026-05-03-uucode-bench-macos-arm64.json
```

Operations benchmarked:

| uucode operation | Gauge analog | Notes |
| --- | --- | --- |
| `utf8Wcwidth` | `width` | Whole-string width convenience helper |
| `wcwidthRemaining` | `width` | Explicit iterator + remaining-width helper |
| `graphemeWidth` | `graphemes` | Iterator + `wcwidthNext` per cluster |

Why uucode fits:

- It is an active Zig Unicode library.
- It exposes UTF-8 and grapheme iterators.
- Its README documents `uucode.grapheme.utf8Wcwidth`, `wcwidthNext`, and
  `wcwidthRemaining`, which directly overlap Gauge's width/grapheme needs.
- It is configurable at build time, so a harness can include only the Unicode
  fields required for grapheme and wcwidth behavior.

Why it is not a perfect baseline:

- Width support requires the `wcwidth_standalone` and
  `wcwidth_zero_in_grapheme` fields.
- Gauge's ANSI behavior is a policy difference, classified as `ansi-awareness`.
- Invalid UTF-8 decodes to U+FFFD in `uucode 0.2.0`; the harness marks
  `malformed` as `invalid-utf8-policy`.
- `special_emdash` is marked `special-emdash-width`; uucode gives U+2E3A and
  U+2E3B special widths.
