# Handoff WP8 — round 1
Files written: `R/fixtures.R`, `scripts/check_fixtures.R`, `handoffs/WP8-r1.md`
Plan sections implemented: §4.1–4.4 → `fixture_patents()`, `expected_measure()` → `R/fixtures.R`; §5.1–5.2, §6.5 → `fixture_states()`, `expected_space()` → `R/fixtures.R`; §5.4, §6.1–6.5 → `fixture_space()`, `expected_structure()` → `R/fixtures.R`; §11 step 1 → `scripts/check_fixtures.R`.
Contract compliance: `fixture_patents()` returns C2 (`patent`, `region`, `tech`, `year`, `window`; year and window integer). `expected_measure()` returns `list(counts = C4, grid = C5, states = C6)` with C4/C5/C6 columns and types per DIVISION §4 (n double, window integer, M integer). `fixture_space()` returns C7 with `M` a `Matrix::dgCMatrix` (D-02), base matrices for `C`, `Phi`, `section_eq`, `tau = 0.6` set by hand (D-15). `expected_structure()` returns C8 (16 rows, K integer, NA where the contract allows). All match DIVISION.md exactly, with the extra functions listed under Choices.

## Unverified calls
- `Matrix::sparseMatrix(i, j, x = 1, dims, dimnames)` — assumed to return a `dgCMatrix` (x is double).
- `build_space()` is assumed to return `C` with diagonal = u (C = M'M, plan §5.1) and `section_eq` with diagonal 1 (Sigma_ij = 1[sec_i = sec_j]). If WP3 zeroes either diagonal, the check will fail on those items and the fixture, not WP3, may need adjusting.
- `structure_region()` is assumed to return a data frame with the C8 columns for one region; the check sorts rows, so order is free.

## Choices (presentation only)
- Coverage split: pair 1 covers §4 (counts, grid, RCA, all four states, n < c_min floor, per-window grid); pair 2 covers §5 (via `build_space()` on `fixture_states()`) and §6 (all 16 cells, tau = 0.6). Design exactly as fixed in D-15.
- Window 1 of pair 1: XA11 = (A01 3, B01 0), XB11 = (A01 1, B01 3), so it also has a zero-filled cell (absent) and a present cell at exactly n = 3 (c_min boundary). XC11 and A02 are absent from window 1.
- Extra helper functions beyond the brief's list: `fixture_states()` (C6 input for the §5 check), `expected_space()` (hand-computed C, u, Phi, tau, section_eq), and the internal `fixture_M_dense()` (used twice).
- Pair 1 hand values (window 0): n = XA11 (4.25, 0.25, 0), XB11 (0.25, 2.25, 2), XC11 (2, 1, 5); N_r = (4.5, 4.5, 8), N_i = (6.5, 3.5, 7), N_t = 17. RCA values: 2.470 present, 0.270 intermediate, 0 absent, 0.145 intermediate, 2.429 undefined, 1.079 undefined, 0.654 and 0.607 intermediate, 1.518 present. None is on 1 or 0.1 (D-12), so no count was changed.
- The check script feeds each §4 step the hand-computed output of the previous step, so one failure does not hide the others. It compares values with `all.equal()` after sorting by key, and compares column types separately. Matrices are compared without dimnames; `regions` and `techs` order are checked as their own items. It must be run from the project root.
- `Spread` for K = 1 is `-log(1)`, which is `-0`; `all.equal()` treats it as 0.

## Flags
- None in code (no plan gaps hit).

## Questions for the Planner
- Planner's worked examples checked; all correct (r1 A01, B01, B02; r2 B01, B02). Planner's arithmetic for u, C, Phi and tau 2/3 also verified.
- Coverage limitation: in the fixed design every K = 2 cell has coh = 0 (the supporters' mutual link is always pruned). A bug that returns 0 for coh would pass. The design needs no change to meet the brief's listed paths (K = 0, 1, >= 2, NA rules), but coh > 0 is untested. Option: a later round adds a fixture with a supporting pair linked above tau; this costs one more hand-built space. No action needed if you accept the limitation.
