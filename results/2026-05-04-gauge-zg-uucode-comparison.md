# Gauge vs zg vs uucode Benchmark Comparison

- Gauge: bench/results/2026-05-04-bench-ascii-fast-macos-arm64.json
- zg: bench/results/2026-05-03-zg-bench-macos-arm64.json
- uucode: bench/results/2026-05-03-uucode-bench-macos-arm64.json
- Metric: median MiB/s; higher is better. Ratios greater than 1 mean the named library is faster in that direction.
- Caveat: Gauge is ANSI-aware for terminal measurement; zg/uucode width calls are Unicode width baselines and do not implement the same ANSI policy.

## Whole-String Width

| Case | Gauge | zg | zg/Gauge | uucode | Gauge/uucode |
| --- | ---: | ---: | ---: | ---: | ---: |
| ascii | 1579.9 | 4686.6 | 3 | 174 | 9.1 |
| cjk | 76.1 | 155.4 | 2 | 285.3 | 0.3 |
| emoji | 145.8 | 118.7 | 0.8 | 185 | 0.8 |
| mixed | 230.2 | 89.3 | 0.4 | 152.4 | 1.5 |
| ansi_sgr | 401.3 | 80.1 | 0.2 | 166.8 | 2.4 |
| ansi_osc8 | 266.8 | 91.2 | 0.3 | 163.1 | 1.6 |
| malformed | 369.7 | 81.2 | 0.2 | 183.5 | 2 |
| vs15 | 161.9 | 103.3 | 0.6 | 171.9 | 0.9 |
| crlf | 1600.4 | 1822.2 | 1.1 | 149.2 | 10.7 |
| odd_ri | 201.9 | 102 | 0.5 | 166.6 | 1.2 |
| special_emdash | 171.1 | 81.3 | 0.5 | 171.3 | 1 |
| tabs | 1592.2 | 2093.4 | 1.3 | 175.7 | 9.1 |
| cli_help | 1609 | 4610.3 | 2.9 | 174.5 | 9.2 |
| table_status | 285.3 | 80.6 | 0.3 | 151 | 1.9 |
| logs_ansi | 437.3 | 80.1 | 0.2 | 153.4 | 2.9 |
| git_diff | 1689.7 | 4729.1 | 2.8 | 180.4 | 9.4 |
| test_runner | 1624.6 | 4499.4 | 2.8 | 178.8 | 9.1 |
| dashboard | 120.9 | 112.5 | 0.9 | 214.4 | 0.6 |
| hyperlinks | 452.5 | 82.9 | 0.2 | 155.3 | 2.9 |

## Grapheme + Width Accumulation

| Case | Gauge | zg | zg/Gauge | uucode | Gauge/uucode |
| --- | ---: | ---: | ---: | ---: | ---: |
| ascii | 505.1 | 125.4 | 0.2 | 179.9 | 2.8 |
| cjk | 80.4 | 82.3 | 1 | 312.2 | 0.3 |
| emoji | 154.3 | 125.2 | 0.8 | 190.7 | 0.8 |
| mixed | 250.7 | 116.3 | 0.5 | 156.9 | 1.6 |
| ansi_sgr | 373.5 | 118.4 | 0.3 | 169.5 | 2.2 |
| ansi_osc8 | 252.7 | 125.6 | 0.5 | 167.1 | 1.5 |
| malformed | 389.8 | 88.5 | 0.2 | 190 | 2.1 |
| vs15 | 185.2 | 115.9 | 0.6 | 172.7 | 1.1 |
| crlf | 745.1 | 119.9 | 0.2 | 153.3 | 4.9 |
| odd_ri | 233.2 | 113.8 | 0.5 | 171.5 | 1.4 |
| special_emdash | 197.2 | 109 | 0.6 | 177.2 | 1.1 |
| tabs | 708.6 | 118.6 | 0.2 | 176.8 | 4 |
| cli_help | 507.1 | 127.9 | 0.3 | 181.3 | 2.8 |
| table_status | 320.8 | 120.7 | 0.4 | 155.2 | 2.1 |
| logs_ansi | 450.9 | 126 | 0.3 | 151.7 | 3 |
| git_diff | 506.4 | 127.6 | 0.3 | 176.4 | 2.9 |
| test_runner | 506.8 | 127.8 | 0.3 | 172.9 | 2.9 |
| dashboard | 128.9 | 96.3 | 0.7 | 207.5 | 0.6 |
| hyperlinks | 434.6 | 128.3 | 0.3 | 153.6 | 2.8 |
