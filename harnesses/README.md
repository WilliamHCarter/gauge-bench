# External Backend Harnesses

These harnesses are optional validation tools. They are not imported by
`build.zig`, are not listed in `build.zig.zon` as dependencies, and must not be
used by Gauge's library code.

The flow is deliberately file-based:

```sh
zig build corpus -Doptimize=ReleaseFast > /tmp/gauge-corpus.tsv

# Run an external harness outside Gauge's Zig package graph.
# It reads corpus TSV from stdin and writes comparator TSV to stdout.
some-harness < /tmp/gauge-corpus.tsv > bench/results/backend.tsv

zig build compare -Doptimize=ReleaseFast -- \
  --check \
  --external-results bench/results/backend.tsv
```

Harness output format is documented in `bench/external-results.example.tsv`.

