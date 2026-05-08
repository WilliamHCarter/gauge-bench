# uucode Benchmark

- uucode: 0.2.0
- Unicode: 17.0.0
- Zig: 0.16.0
- Optimize: ReleaseFast
- Runs per case: 5 timed + 1 warmup; samples sorted; median reported as MiB/s
- Target bytes per case: 16777216

| Operation | Case | Bytes | Iter | min ns/B | med ns/B | max ns/B | MiB/s (med) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| utf8Wcwidth | ascii | 367 | 45714 | 5.375 | 5.557 | 5.662 | 171.6 |
| utf8Wcwidth | cjk | 263 | 63791 | 3.240 | 3.244 | 3.248 | 294.0 |
| utf8Wcwidth | emoji | 219 | 76608 | 5.018 | 5.035 | 5.044 | 189.4 |
| utf8Wcwidth | mixed | 361 | 46474 | 6.117 | 6.123 | 6.135 | 155.8 |
| utf8Wcwidth | ansi_sgr | 102 | 164482 | 5.687 | 5.763 | 5.810 | 165.5 |
| utf8Wcwidth | ansi_osc8 | 97 | 172960 | 5.746 | 5.749 | 5.760 | 165.9 |
| utf8Wcwidth | malformed | 27 | 621378 | 5.055 | 5.064 | 5.072 | 188.3 |
| utf8Wcwidth | vs15 | 33 | 508400 | 5.548 | 5.561 | 5.569 | 171.5 |
| utf8Wcwidth | crlf | 15 | 1118481 | 6.212 | 6.276 | 6.363 | 152.0 |
| utf8Wcwidth | odd_ri | 34 | 493447 | 5.611 | 5.657 | 5.829 | 168.6 |
| utf8Wcwidth | special_emdash | 31 | 541200 | 5.411 | 5.435 | 5.448 | 175.5 |
| utf8Wcwidth | tabs | 18 | 932067 | 5.437 | 5.451 | 6.411 | 175.0 |
| utf8Wcwidth | cli_help | 889 | 18872 | 5.362 | 5.641 | 12.126 | 169.1 |
| utf8Wcwidth | table_status | 738 | 22733 | 6.131 | 6.145 | 6.258 | 155.2 |
| utf8Wcwidth | logs_ansi | 608 | 27594 | 6.036 | 6.050 | 6.089 | 157.6 |
| utf8Wcwidth | git_diff | 746 | 22489 | 5.185 | 5.232 | 5.290 | 182.3 |
| utf8Wcwidth | test_runner | 754 | 22250 | 5.185 | 5.217 | 5.319 | 182.8 |
| utf8Wcwidth | dashboard | 1594 | 10525 | 4.442 | 4.446 | 4.556 | 214.5 |
| utf8Wcwidth | hyperlinks | 343 | 48913 | 6.240 | 6.250 | 6.277 | 152.6 |
| wcwidthRemaining | ascii | 367 | 45714 | 5.234 | 5.556 | 5.594 | 171.6 |
| wcwidthRemaining | cjk | 263 | 63791 | 3.214 | 3.240 | 3.280 | 294.3 |
| wcwidthRemaining | emoji | 219 | 76608 | 4.997 | 5.032 | 5.102 | 189.5 |
| wcwidthRemaining | mixed | 361 | 46474 | 6.194 | 6.961 | 7.336 | 137.0 |
| wcwidthRemaining | ansi_sgr | 102 | 164482 | 5.653 | 5.668 | 5.764 | 168.3 |
| wcwidthRemaining | ansi_osc8 | 97 | 172960 | 5.886 | 5.959 | 6.234 | 160.0 |
| wcwidthRemaining | malformed | 27 | 621378 | 5.166 | 5.199 | 5.282 | 183.4 |
| wcwidthRemaining | vs15 | 33 | 508400 | 5.709 | 5.727 | 5.752 | 166.5 |
| wcwidthRemaining | crlf | 15 | 1118481 | 6.401 | 6.425 | 6.441 | 148.4 |
| wcwidthRemaining | odd_ri | 34 | 493447 | 5.566 | 5.606 | 5.738 | 170.1 |
| wcwidthRemaining | special_emdash | 31 | 541200 | 5.503 | 5.548 | 5.574 | 171.9 |
| wcwidthRemaining | tabs | 18 | 932067 | 5.430 | 5.444 | 5.618 | 175.2 |
| wcwidthRemaining | cli_help | 889 | 18872 | 5.430 | 5.482 | 5.504 | 174.0 |
| wcwidthRemaining | table_status | 738 | 22733 | 6.148 | 6.331 | 6.341 | 150.6 |
| wcwidthRemaining | logs_ansi | 608 | 27594 | 6.053 | 6.129 | 6.270 | 155.6 |
| wcwidthRemaining | git_diff | 746 | 22489 | 5.203 | 5.299 | 5.439 | 180.0 |
| wcwidthRemaining | test_runner | 754 | 22250 | 5.289 | 5.400 | 5.532 | 176.6 |
| wcwidthRemaining | dashboard | 1594 | 10525 | 4.439 | 4.567 | 4.600 | 208.8 |
| wcwidthRemaining | hyperlinks | 343 | 48913 | 6.157 | 6.201 | 6.286 | 153.8 |
| graphemeWidth | ascii | 367 | 45714 | 5.295 | 5.408 | 5.519 | 176.3 |
| graphemeWidth | cjk | 263 | 63791 | 3.163 | 3.218 | 3.292 | 296.4 |
| graphemeWidth | emoji | 219 | 76608 | 5.028 | 5.090 | 5.170 | 187.3 |
| graphemeWidth | mixed | 361 | 46474 | 6.144 | 6.278 | 6.289 | 151.9 |
| graphemeWidth | ansi_sgr | 102 | 164482 | 5.706 | 5.794 | 5.915 | 164.6 |
| graphemeWidth | ansi_osc8 | 97 | 172960 | 5.706 | 5.723 | 5.856 | 166.6 |
| graphemeWidth | malformed | 27 | 621378 | 5.078 | 5.160 | 5.216 | 184.8 |
| graphemeWidth | vs15 | 33 | 508400 | 5.508 | 5.539 | 5.593 | 172.2 |
| graphemeWidth | crlf | 15 | 1118481 | 6.189 | 6.213 | 6.221 | 153.5 |
| graphemeWidth | odd_ri | 34 | 493447 | 5.550 | 5.562 | 5.565 | 171.4 |
| graphemeWidth | special_emdash | 31 | 541200 | 5.384 | 5.387 | 5.392 | 177.0 |
| graphemeWidth | tabs | 18 | 932067 | 5.396 | 5.401 | 5.422 | 176.6 |
| graphemeWidth | cli_help | 889 | 18872 | 5.306 | 5.317 | 5.340 | 179.4 |
| graphemeWidth | table_status | 738 | 22733 | 6.136 | 6.140 | 6.143 | 155.3 |
| graphemeWidth | logs_ansi | 608 | 27594 | 6.044 | 6.049 | 6.076 | 157.7 |
| graphemeWidth | git_diff | 746 | 22489 | 5.176 | 5.277 | 5.364 | 180.7 |
| graphemeWidth | test_runner | 754 | 22250 | 5.196 | 5.201 | 5.309 | 183.4 |
| graphemeWidth | dashboard | 1594 | 10525 | 4.446 | 4.447 | 4.453 | 214.4 |
| graphemeWidth | hyperlinks | 343 | 48913 | 6.139 | 6.141 | 6.149 | 155.3 |
