# uniseg Harness

This optional harness compares Gauge's corpus against `github.com/rivo/uniseg`
without making uniseg a Gauge dependency.

Run it from a temporary Go module outside the repository:

```sh
zig build corpus -Doptimize=ReleaseFast > /tmp/gauge-corpus.tsv
tmp="$(mktemp -d)"
cp bench/harnesses/uniseg/main.go "$tmp/main.go"
(
  cd "$tmp"
  go mod init gauge-uniseg-harness
  go get github.com/rivo/uniseg@v0.4.7
  go run . < /tmp/gauge-corpus.tsv
) > bench/results/uniseg.tsv

zig build compare -Doptimize=ReleaseFast -- \
  --check \
  --external-results bench/results/uniseg.tsv
```

Expected policy differences are marked by case name in `main.go`; the
comparator still decides whether a row passes, diverges as expected, or fails.

## Speed harness

Run the Go benchmark harness from the same temporary module:

```sh
go test -run '^$' -bench=. -benchmem \
  -args -corpus /tmp/gauge-corpus.tsv \
  > /path/to/gauge/bench/results/2026-05-03-uniseg-bench-macos-arm64.txt
```

Operations benchmarked:

| uniseg operation | Gauge analog | Notes |
| --- | --- | --- |
| `StringWidth` | `width` | Whole-string width over a Go string |
| `FirstGraphemeCluster` | `graphemes` | Byte-slice grapheme loop with width |
| `FirstGraphemeClusterInString` | `graphemes` | String grapheme loop with width |
| `StepString` | `step` | Full uniseg step state machine over a Go string |

The normalized markdown/json snapshots in `bench/results/` convert `go test`
output to ns/byte and MiB/s. Treat Go-vs-Zig throughput as directional: the Go
runtime, `testing.B` auto-scaling, and GC behavior differ from the fixed Zig
timer loops.
