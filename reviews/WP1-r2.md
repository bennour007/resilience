# Review WP1 — round 2
Verdict: PASS

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| — | — | — | — | No new findings. | — |

### Re-review of the whole WP
- **Logic.** Apart from the removed checks, the code is unchanged from round 1. Everything verified in round 1 still holds:
  - The §3.1 checks use distinct (region, tech) pairs (D-10).
  - y_max is `max(s3$year)`, the data entering step 4. The first year is `min(year)` over `s4`, the data entering step 5 (D-03). The cutoff is computed once.
  - The five §3.2 steps run in order.
  - The §3.3 completeness rule keeps a window only if its first year is ≥ the first year in the data and its last year is ≤ y_max − 3. Window indices are integer and floor correctly for negative values.
  - The C3 step names and order are exact, and the counts are integer.
- **Output checks.** Each function has one block. `clean_patents()` checks the C2 columns, an integer `window`, no NA, a unique key and integer audit counts; no read-back checks remain. `check_input()` checks exactly the three §3.1 conditions.
- **Unverified calls.** The list is complete. Every non-base call in `R/load.R` is listed: `arrow::read_parquet`, `readr::read_csv` with `cols`/`col_character`, and from `dplyr`: `filter`, `mutate`/`across`, `distinct`, `summarise(.by)`, `n_distinct` and `tibble`.
- **Flag L-WP1-01** is at `R/load.R:101`, and the handoff entry matches.
- **Roxygen.** All four headers are complete and each `@return` names its contract.
- **Scope.** Only the briefed files were written. Packages used are only `dplyr`, `readr` and `arrow`. Nothing is hard-coded outside `params`.

## Previous findings (round N > 1)
| ID | Resolved? | Note |
|---|---|---|
| F1 | Yes | `dplyr::filter()` and `dplyr::tibble()` are listed. The listing states the AND combination and that `min(year)` is taken over all rows of the ungrouped input. |
| F2 | Yes | The four audit read-back assertions are removed (lines 119–125). |
| F3 | Yes | The names assertion is removed from `check_input()`. |
| F4 | Yes | The `@return` now reads "C1 `patents_std`, unchanged." |

## New log issues
- none
