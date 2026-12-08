# Review WP1 — round 1
Verdict: CHANGES REQUIRED

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| F1 | Major | `R/load.R:89`, `:95`, `:104`, `:109-112`, `:114` | REVIEWER §5 E; LESSONS 4 | Two non-base calls are missing from the unverified-calls list: `dplyr::filter()` (four uses) and `dplyr::tibble()`. The window rule relies on a specific, unstated behaviour of `filter()`: at lines 109–112 `min(year)` is evaluated over all rows of `s4` because the data are ungrouped, which is exactly the D-03 "first year of the data entering step 5". The two conditions are also assumed to be combined with AND. | Add `dplyr::filter(df, cond1, cond2)` with these assumptions: conditions are combined with AND; on ungrouped data, a summary such as `min(year)` inside the call is computed over all rows of the input. Also add `dplyr::tibble()`. |
| F2 | Minor | `R/load.R:125-132` | LESSONS 5; SWARM §2, §4 | Four of the output checks are read-back checks on the audit built a few lines above, and none of them can fail: `identical(audit$step, <the same literal>)`, `rows_after <= rows_before`, `rows_before[-1] == rows_after[-5]` and `rows_after[5] == nrow(s5)`. | Keep the checks on `s5` and the audit column types; drop the four read-back assertions. |
| F3 | Minor | `R/load.R:66` | LESSONS 5; SWARM §2 | `check_input()` re-checks the C1 column names that `standardise_columns()` has already asserted in its own output check. | Drop the names assertion, or keep it only if the Planner wants `check_input()` to be usable on its own. |
| F4 | Minor | `R/load.R:54` | SWARM §3; REVIEWER §5 D | The `@return` of `check_input()` does not name the contract. | Write "C1 `patents_std`, unchanged." |

### Points asked about (checked)
- **Cross-product check on distinct pairs (D-10 (1)):** correct. `check_input()` (lines 57–63, 69–70) compares, per patent, `n_distinct(region, tech)` (distinct pairs) with `n_distinct(region) × n_distinct(tech)`. Exact duplicate rows do not affect either side, so mock duplicates pass. Missing values and a non-constant year are also checked, as §3.1 requires.
- **D-03 sources:** correct.
  - y_max (line 103) = `max(s3$year)`, the data entering step 4, i.e. after steps 1–3.
  - The first year (line 110) = `min(year)` over `s4`, the data entering step 5, i.e. after the trim (this relies on the `filter()` behaviour in F1).
  - The cutoff y_max − `lag_trim_years` is computed once and used in both steps 4 and 5, as §3.3 requires ("between the first year in the data and y_max − 3").
- **Audit vs C3:** correct. `step` is chr, with the five names in the C3 order. `rows_before`/`rows_after` are `nrow()` values, so they are integer. Each row's before/after is the table entering and leaving that step (df→s1, s1→s2, s2→s3, s3→s4, s4→s5).
- **Window completeness (§3.3):** correct.
  - `window = (year − a) %/% len` floors, including for negative values, and stays integer because `year`, `a` and `len` are all integer. `is.integer(s5$window)` asserts it.
  - A window {a + Lt, …, a + Lt + L − 1} is kept if and only if its first year is ≥ the first year in the data and its last year is ≤ the cutoff (lines 110–111).
  - On the WP0 mock (years 2000–2024, y_max = 2024, cutoff 2021) this keeps t = −2 … 3. Window −3 is dropped because 1999 < 2000, and window 4 because 2022 > 2021.

### Rest of the WP
- **§3.2 steps.**
  - Step 1 drops matching rows. A patent with only extra-regio regions therefore disappears entirely.
  - Step 2 is a no-op when `keep_prefixes` is empty and otherwise compares the first `region_prefix_chars` characters.
  - Step 3 (`distinct` over all four columns) gives the same result as distinct on (patent, region, tech), because `check_input()` guarantees a constant year within each patent. This is recorded under Choices and cannot change results.
  - Step 4 keeps `year <= y_max − 3`, i.e. it drops years > y_max − 3.
- **Signatures and contracts.** All four signatures match DIVISION §6 exactly. C1 types are set and asserted. C2 has the exact columns, a unique key and an integer `window`. No real column names or codes are hard-coded: everything goes through `params`.
- **Flag L-WP1-01** (line 102) is in both the code and the handoff. Its behaviour (an empty table returned with warnings) is acceptable under D-08.
- **Scope.** Packages used are only `dplyr`, `readr` and `arrow`. Roxygen headers are present for all four functions. Only the briefed files were written.

## Previous findings (round N > 1)
| ID | Resolved? | Note |
|---|---|---|
| — | — | Round 1 |

## New log issues
- none
