# Gauge Correctness Matrix

- Zig: 0.14.0
- Optimize: ReleaseFast
- Backends: gauge, zg, uniseg
- Contract check: width must equal visible grapheme width sum unless a backend/case divergence is documented; `--check` also validates expected Gauge metrics

| Backend | Case | Bytes | Visible Bytes | Width | Height | Raw Graphemes | Visible Graphemes | Visible Width Sum | Width OK | Status | Reason |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- | --- |
| gauge | ascii | 367 | 367 | 357 | 11 | 367 | 367 | 357 | yes | pass | matches-gauge-contract |
| gauge | cjk | 263 | 263 | 173 | 7 | 95 | 95 | 173 | yes | pass | matches-gauge-contract |
| gauge | emoji | 219 | 219 | 131 | 6 | 123 | 123 | 131 | yes | pass | matches-gauge-contract |
| gauge | mixed | 361 | 361 | 303 | 11 | 303 | 303 | 303 | yes | pass | matches-gauge-contract |
| gauge | ansi_sgr | 102 | 74 | 70 | 3 | 98 | 70 | 70 | yes | pass | matches-gauge-contract |
| gauge | ansi_osc8 | 97 | 64 | 45 | 2 | 76 | 43 | 45 | yes | pass | matches-gauge-contract |
| gauge | malformed | 27 | 27 | 23 | 1 | 27 | 27 | 23 | yes | pass | matches-gauge-contract |
| gauge | vs15 | 33 | 33 | 22 | 2 | 23 | 23 | 22 | yes | pass | matches-gauge-contract |
| gauge | crlf | 15 | 15 | 11 | 3 | 13 | 13 | 11 | yes | pass | matches-gauge-contract |
| gauge | odd_ri | 34 | 34 | 25 | 2 | 24 | 24 | 25 | yes | pass | matches-gauge-contract |
| gauge | special_emdash | 31 | 31 | 26 | 2 | 27 | 27 | 26 | yes | pass | matches-gauge-contract |
| gauge | tabs | 18 | 18 | 15 | 2 | 18 | 18 | 15 | yes | pass | matches-gauge-contract |
| gauge | cli_help | 889 | 889 | 868 | 22 | 889 | 889 | 868 | yes | pass | matches-gauge-contract |
| gauge | table_status | 738 | 738 | 699 | 14 | 701 | 701 | 699 | yes | pass | matches-gauge-contract |
| gauge | logs_ansi | 608 | 473 | 459 | 7 | 597 | 462 | 459 | yes | pass | matches-gauge-contract |
| gauge | git_diff | 746 | 659 | 640 | 20 | 746 | 659 | 640 | yes | pass | matches-gauge-contract |
| gauge | test_runner | 754 | 754 | 737 | 18 | 754 | 754 | 737 | yes | pass | matches-gauge-contract |
| gauge | dashboard | 1594 | 1594 | 961 | 13 | 965 | 965 | 961 | yes | pass | matches-gauge-contract |
| gauge | hyperlinks | 343 | 213 | 192 | 6 | 326 | 196 | 192 | yes | pass | matches-gauge-contract |
| zg | ascii | 367 | 367 | 357 | 11 | 367 | 367 | 357 | yes | pass | matches-gauge-contract |
| zg | cjk | 263 | 263 | 173 | 7 | 95 | 95 | 173 | yes | pass | matches-gauge-contract |
| zg | emoji | 219 | 219 | 131 | 6 | 123 | 123 | 131 | yes | pass | matches-gauge-contract |
| zg | mixed | 361 | 361 | 303 | 11 | 303 | 303 | 303 | yes | pass | matches-gauge-contract |
| zg | ansi_sgr | 102 | 74 | 92 | 3 | 98 | 70 | 70 | no | expected-divergence | ansi-awareness |
| zg | ansi_osc8 | 97 | 64 | 74 | 2 | 76 | 43 | 45 | no | expected-divergence | ansi-awareness |
| zg | malformed | 27 | 27 | 26 | 1 | 26 | 27 | 23 | no | expected-divergence | invalid-utf8-policy |
| zg | vs15 | 33 | 33 | 22 | 2 | 23 | 23 | 22 | yes | pass | matches-gauge-contract |
| zg | crlf | 15 | 15 | 11 | 3 | 13 | 13 | 11 | yes | pass | matches-gauge-contract |
| zg | odd_ri | 34 | 34 | 25 | 2 | 24 | 24 | 25 | yes | pass | matches-gauge-contract |
| zg | special_emdash | 31 | 31 | 29 | 2 | 27 | 27 | 26 | no | expected-divergence | special-emdash-width |
| zg | tabs | 18 | 18 | 15 | 2 | 18 | 18 | 15 | yes | pass | matches-gauge-contract |
| zg | cli_help | 889 | 889 | 868 | 22 | 889 | 889 | 868 | yes | pass | matches-gauge-contract |
| zg | table_status | 738 | 738 | 699 | 14 | 701 | 701 | 699 | yes | pass | matches-gauge-contract |
| zg | logs_ansi | 608 | 473 | 566 | 7 | 597 | 462 | 459 | no | expected-divergence | ansi-awareness |
| zg | git_diff | 746 | 659 | 707 | 20 | 746 | 659 | 640 | no | expected-divergence | ansi-awareness |
| zg | test_runner | 754 | 754 | 737 | 18 | 754 | 754 | 737 | yes | pass | matches-gauge-contract |
| zg | dashboard | 1594 | 1594 | 961 | 13 | 965 | 965 | 961 | yes | pass | matches-gauge-contract |
| zg | hyperlinks | 343 | 213 | 310 | 6 | 326 | 196 | 192 | no | expected-divergence | ansi-awareness |
| uniseg | ascii | 367 | 367 | 357 | 11 | 367 | 367 | 357 | yes | pass | matches-gauge-contract |
| uniseg | cjk | 263 | 263 | 173 | 7 | 95 | 95 | 173 | yes | pass | matches-gauge-contract |
| uniseg | emoji | 219 | 219 | 131 | 6 | 123 | 123 | 131 | yes | pass | matches-gauge-contract |
| uniseg | mixed | 361 | 361 | 303 | 11 | 303 | 303 | 303 | yes | pass | matches-gauge-contract |
| uniseg | ansi_sgr | 102 | 74 | 92 | 3 | 98 | 70 | 70 | no | expected-divergence | ansi-awareness |
| uniseg | ansi_osc8 | 97 | 64 | 74 | 2 | 76 | 43 | 45 | no | expected-divergence | ansi-awareness |
| uniseg | malformed | 27 | 27 | 27 | 1 | 27 | 27 | 23 | no | expected-divergence | invalid-utf8-policy |
| uniseg | vs15 | 33 | 33 | 22 | 2 | 23 | 23 | 22 | yes | pass | matches-gauge-contract |
| uniseg | crlf | 15 | 15 | 11 | 3 | 13 | 13 | 11 | yes | pass | matches-gauge-contract |
| uniseg | odd_ri | 34 | 34 | 25 | 2 | 24 | 24 | 25 | yes | pass | matches-gauge-contract |
| uniseg | special_emdash | 31 | 31 | 31 | 2 | 27 | 27 | 26 | no | expected-divergence | special-emdash-width |
| uniseg | tabs | 18 | 18 | 15 | 2 | 18 | 18 | 15 | yes | pass | matches-gauge-contract |
| uniseg | cli_help | 889 | 889 | 868 | 22 | 889 | 889 | 868 | yes | pass | matches-gauge-contract |
| uniseg | table_status | 738 | 738 | 699 | 14 | 701 | 701 | 699 | yes | pass | matches-gauge-contract |
| uniseg | logs_ansi | 608 | 473 | 566 | 7 | 597 | 462 | 459 | no | expected-divergence | ansi-awareness |
| uniseg | git_diff | 746 | 659 | 707 | 20 | 746 | 659 | 640 | no | expected-divergence | ansi-awareness |
| uniseg | test_runner | 754 | 754 | 737 | 18 | 754 | 754 | 737 | yes | pass | matches-gauge-contract |
| uniseg | dashboard | 1594 | 1594 | 961 | 13 | 965 | 965 | 961 | yes | pass | matches-gauge-contract |
| uniseg | hyperlinks | 343 | 213 | 310 | 6 | 326 | 196 | 192 | no | expected-divergence | ansi-awareness |
