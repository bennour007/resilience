# Handoff WP8 — round 2
Files written: `R/fixtures.R`, `scripts/check_fixtures.R`, `handoffs/WP8-r2.md`
Plan sections implemented: unchanged from round 1; added §6.3–6.5 with tau = 0.4 → `expected_structure_r1_tau04()` → `R/fixtures.R`.
Contract compliance: unchanged from round 1 (matches DIVISION.md §4 C2, C4–C8 exactly). `fixture_space()` now carries no dimnames on `M`, `C`, `Phi`, `section_eq`, as the real C7.

Addressed (round 2):
- F1 — added `expected_structure_r1_tau04()` (4 rows for XA11, arithmetic in the roxygen `@details`) and one item in `scripts/check_fixtures.R`: `fixture_space()` with `tau <- 0.4`, `structure_region(space04, 1)`. Derived independently; all values agree with the Reviewer's: omega = omega_full = (2/3, 2/3, 1/2, 1); omega_tail NA (every link kept, tail = 0); K = (2, 2, 2, 3); spread = (log 2, log 2, log 2, log(8/3)); coh = 1/2 in all four (B02: numerator 5/16 = 0.3125 over 1 − 3/8 = 0.625); sigma = (1/2, 1/2, 0, 1/2). 0.4 is on no phi^- value (they are 1/2 and 1).
- F2 — `fixture_space()` builds `M` (`sparseMatrix` without `dimnames`), `C`, `Phi`, `section_eq` without dimnames; `expected_space()` matrices are unnamed too (they feed `fixture_space()`). `regions` and `techs` keep the order. The dense presence matrix used internally keeps dimnames only to build `fixture_states()`.
- F3 — `fixture_M_dense()` has a roxygen header (title, `@description` citing plan §4.5/§5, `@return`).
- F4 — accepted under D-17 (3): window 1 has n = 3 exactly at c_min (XA11 A01, XB11 B01) as a deliberate boundary case; it is an exact integer sum, so there is no floating-point risk, and it tests the `>=` direction of the n >= c_min rule.
- F5 — `norm`, `check`, `check_table`, `check_mat` now have roxygen headers. Unverified calls extended below.

## Unverified calls
- `Matrix::sparseMatrix(i, j, x = 1, dims)` — returns a `dgCMatrix` (x is double); no dimnames.
- `as.matrix()` on a `dgCMatrix` (`scripts/check_fixtures.R`, `C7 M values`) — returns the dense base matrix with the same values.
- `as.data.frame()` on a tibble — keeps column names and types (`typeof`) and gives a plain data frame; the check relies on it for the type items and for `norm()`.
- `build_space()` returns `C` with diagonal = u and `section_eq` with diagonal 1 (verified by the Reviewer against the code).
- `structure_region(space, r)` returns the C8 columns for one region; row order is free (the check sorts). With `space$tau` replaced by 0.4, it reads `space$tau` at call time, not a cached value.
- `all.equal()` on data frames treats NA positions as part of the comparison and integer vs double columns as equal, hence the separate type item.

## Choices (presentation only)
- The tau = 0.4 space is built in the check script by setting `tau` on a copy of `fixture_space()`; no new constructor.

## Flags
- None.

## Questions for the Planner
- None.
