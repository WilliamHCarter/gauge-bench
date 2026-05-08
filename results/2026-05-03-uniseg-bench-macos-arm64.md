# uniseg Benchmark

- uniseg: v0.4.7
- Unicode: 15.0.0
- Go: go1.26.2
- OS/Arch: darwin/arm64
- CPU: Apple M4
- Harness: go test -run '^$' -bench=. -benchmem -args -corpus /tmp/gauge-corpus.tsv
- Caveat: Go testing.B auto-scales iteration counts; compare cross-language throughput directionally.

| Operation | Case | Bytes | ns/op | ns/B | MB/s | MiB/s | B/op | allocs/op |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| StringWidth | ascii | 367 | 3208.0 | 8.741 | 114.40 | 109.10 | 0 | 0 |
| StringWidth | cjk | 263 | 2684.0 | 10.205 | 98.00 | 93.46 | 0 | 0 |
| StringWidth | emoji | 219 | 1772.0 | 8.091 | 123.60 | 117.87 | 0 | 0 |
| StringWidth | mixed | 361 | 3111.0 | 8.618 | 116.05 | 110.67 | 0 | 0 |
| StringWidth | ansi_sgr | 102 | 898.6 | 8.810 | 113.51 | 108.25 | 0 | 0 |
| StringWidth | ansi_osc8 | 97 | 1125.0 | 11.598 | 86.23 | 82.24 | 0 | 0 |
| StringWidth | malformed | 27 | 331.2 | 12.267 | 81.51 | 77.73 | 0 | 0 |
| StringWidth | vs15 | 33 | 266.3 | 8.070 | 123.93 | 118.19 | 0 | 0 |
| StringWidth | crlf | 15 | 127.3 | 8.487 | 117.81 | 112.35 | 0 | 0 |
| StringWidth | odd_ri | 34 | 248.5 | 7.309 | 136.81 | 130.47 | 0 | 0 |
| StringWidth | special_emdash | 31 | 263.1 | 8.487 | 117.84 | 112.38 | 0 | 0 |
| StringWidth | tabs | 18 | 159.4 | 8.856 | 112.93 | 107.70 | 0 | 0 |
| StringWidth | cli_help | 889 | 7719.0 | 8.683 | 115.16 | 109.83 | 0 | 0 |
| StringWidth | table_status | 738 | 6648.0 | 9.008 | 111.01 | 105.87 | 0 | 0 |
| StringWidth | logs_ansi | 608 | 5372.0 | 8.836 | 113.17 | 107.93 | 0 | 0 |
| StringWidth | git_diff | 746 | 6583.0 | 8.824 | 113.32 | 108.07 | 0 | 0 |
| StringWidth | test_runner | 754 | 6615.0 | 8.773 | 113.98 | 108.70 | 0 | 0 |
| StringWidth | dashboard | 1594 | 15113.0 | 9.481 | 105.47 | 100.58 | 0 | 0 |
| StringWidth | hyperlinks | 343 | 3011.0 | 8.778 | 113.93 | 108.65 | 0 | 0 |
| FirstGraphemeCluster | ascii | 367 | 3394.0 | 9.248 | 108.12 | 103.11 | 0 | 0 |
| FirstGraphemeCluster | cjk | 263 | 2695.0 | 10.247 | 97.58 | 93.06 | 0 | 0 |
| FirstGraphemeCluster | emoji | 219 | 1824.0 | 8.329 | 120.09 | 114.53 | 0 | 0 |
| FirstGraphemeCluster | mixed | 361 | 3389.0 | 9.388 | 106.51 | 101.58 | 0 | 0 |
| FirstGraphemeCluster | ansi_sgr | 102 | 971.3 | 9.523 | 105.02 | 100.15 | 0 | 0 |
| FirstGraphemeCluster | ansi_osc8 | 97 | 861.1 | 8.877 | 112.65 | 107.43 | 0 | 0 |
| FirstGraphemeCluster | malformed | 27 | 343.3 | 12.715 | 78.64 | 75.00 | 0 | 0 |
| FirstGraphemeCluster | vs15 | 33 | 278.7 | 8.445 | 118.39 | 112.91 | 0 | 0 |
| FirstGraphemeCluster | crlf | 15 | 136.8 | 9.120 | 109.67 | 104.59 | 0 | 0 |
| FirstGraphemeCluster | odd_ri | 34 | 263.0 | 7.735 | 129.28 | 123.29 | 0 | 0 |
| FirstGraphemeCluster | special_emdash | 31 | 286.9 | 9.255 | 108.06 | 103.05 | 0 | 0 |
| FirstGraphemeCluster | tabs | 18 | 167.6 | 9.311 | 107.43 | 102.45 | 0 | 0 |
| FirstGraphemeCluster | cli_help | 889 | 8161.0 | 9.180 | 108.93 | 103.88 | 0 | 0 |
| FirstGraphemeCluster | table_status | 738 | 6976.0 | 9.453 | 105.79 | 100.89 | 0 | 0 |
| FirstGraphemeCluster | logs_ansi | 608 | 5664.0 | 9.316 | 107.34 | 102.37 | 0 | 0 |
| FirstGraphemeCluster | git_diff | 746 | 6878.0 | 9.220 | 108.46 | 103.44 | 0 | 0 |
| FirstGraphemeCluster | test_runner | 754 | 6942.0 | 9.207 | 108.62 | 103.59 | 0 | 0 |
| FirstGraphemeCluster | dashboard | 1594 | 15081.0 | 9.461 | 105.69 | 100.79 | 0 | 0 |
| FirstGraphemeCluster | hyperlinks | 343 | 3126.0 | 9.114 | 109.72 | 104.64 | 0 | 0 |
| FirstGraphemeClusterInString | ascii | 367 | 3280.0 | 8.937 | 111.89 | 106.71 | 0 | 0 |
| FirstGraphemeClusterInString | cjk | 263 | 2728.0 | 10.373 | 96.41 | 91.94 | 0 | 0 |
| FirstGraphemeClusterInString | emoji | 219 | 1793.0 | 8.187 | 122.12 | 116.46 | 0 | 0 |
| FirstGraphemeClusterInString | mixed | 361 | 3242.0 | 8.981 | 111.35 | 106.19 | 0 | 0 |
| FirstGraphemeClusterInString | ansi_sgr | 102 | 949.0 | 9.304 | 107.48 | 102.50 | 0 | 0 |
| FirstGraphemeClusterInString | ansi_osc8 | 97 | 845.1 | 8.712 | 114.78 | 109.46 | 0 | 0 |
| FirstGraphemeClusterInString | malformed | 27 | 341.7 | 12.656 | 79.01 | 75.35 | 0 | 0 |
| FirstGraphemeClusterInString | vs15 | 33 | 272.2 | 8.248 | 121.22 | 115.60 | 0 | 0 |
| FirstGraphemeClusterInString | crlf | 15 | 131.0 | 8.733 | 114.50 | 109.20 | 0 | 0 |
| FirstGraphemeClusterInString | odd_ri | 34 | 319.7 | 9.403 | 106.35 | 101.42 | 0 | 0 |
| FirstGraphemeClusterInString | special_emdash | 31 | 273.3 | 8.816 | 113.44 | 108.18 | 0 | 0 |
| FirstGraphemeClusterInString | tabs | 18 | 161.8 | 8.989 | 111.23 | 106.08 | 0 | 0 |
| FirstGraphemeClusterInString | cli_help | 889 | 7889.0 | 8.874 | 112.68 | 107.46 | 0 | 0 |
| FirstGraphemeClusterInString | table_status | 738 | 6780.0 | 9.187 | 108.84 | 103.80 | 0 | 0 |
| FirstGraphemeClusterInString | logs_ansi | 608 | 5500.0 | 9.046 | 110.54 | 105.42 | 0 | 0 |
| FirstGraphemeClusterInString | git_diff | 746 | 6671.0 | 8.942 | 111.84 | 106.66 | 0 | 0 |
| FirstGraphemeClusterInString | test_runner | 754 | 6744.0 | 8.944 | 111.80 | 106.62 | 0 | 0 |
| FirstGraphemeClusterInString | dashboard | 1594 | 14798.0 | 9.284 | 107.72 | 102.73 | 0 | 0 |
| FirstGraphemeClusterInString | hyperlinks | 343 | 3087.0 | 9.000 | 111.10 | 105.95 | 0 | 0 |
| StepString | ascii | 367 | 20089.0 | 54.738 | 18.27 | 17.42 | 0 | 0 |
| StepString | cjk | 263 | 9348.0 | 35.544 | 28.14 | 26.84 | 0 | 0 |
| StepString | emoji | 219 | 9552.0 | 43.616 | 22.93 | 21.87 | 0 | 0 |
| StepString | mixed | 361 | 20407.0 | 56.529 | 17.69 | 16.87 | 0 | 0 |
| StepString | ansi_sgr | 102 | 6021.0 | 59.029 | 16.94 | 16.16 | 0 | 0 |
| StepString | ansi_osc8 | 97 | 5200.0 | 53.608 | 18.65 | 17.79 | 0 | 0 |
| StepString | malformed | 27 | 1671.0 | 61.889 | 16.15 | 15.40 | 0 | 0 |
| StepString | vs15 | 33 | 1518.0 | 46.000 | 21.74 | 20.73 | 0 | 0 |
| StepString | crlf | 15 | 828.6 | 55.240 | 18.10 | 17.26 | 0 | 0 |
| StepString | odd_ri | 34 | 1476.0 | 43.412 | 23.04 | 21.97 | 0 | 0 |
| StepString | special_emdash | 31 | 1660.0 | 53.548 | 18.68 | 17.81 | 0 | 0 |
| StepString | tabs | 18 | 963.7 | 53.539 | 18.68 | 17.81 | 0 | 0 |
| StepString | cli_help | 889 | 50151.0 | 56.413 | 17.73 | 16.91 | 0 | 0 |
| StepString | table_status | 738 | 41079.0 | 55.663 | 17.97 | 17.14 | 0 | 0 |
| StepString | logs_ansi | 608 | 36084.0 | 59.349 | 16.85 | 16.07 | 0 | 0 |
| StepString | git_diff | 746 | 45752.0 | 61.330 | 16.31 | 15.55 | 0 | 0 |
| StepString | test_runner | 754 | 43914.0 | 58.241 | 17.17 | 16.37 | 0 | 0 |
| StepString | dashboard | 1594 | 63883.0 | 40.077 | 24.95 | 23.79 | 0 | 0 |
| StepString | hyperlinks | 343 | 19516.0 | 56.898 | 17.58 | 16.77 | 0 | 0 |
