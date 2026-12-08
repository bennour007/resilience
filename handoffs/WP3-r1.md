# Handoff WP3 — round 1
Files written: `R/space.R`, `R/structure.R`, `handoffs/WP3-r1.md`
Plan sections implemented:
- §5.1-5.2, §6.5 (section_eq) → `build_space()` → `R/space.R`
- §5.3-5.4, §6.1-6.6 → `structure_region()` → `R/structure.R`
- §6 (loop over regions, full checks) → `structure_window()` → `R/structure.R`

Contract compliance:
- C7: matches DIVISION.md §3 exactly (names, order, types). `M` has no dimnames, so `C` has none either. Row/column order is given by `regions` and `techs`, both `sort(unique())`.
- C8: matches DIVISION.md §3 exactly. Column order is region, tech, window, omega, omega_full, omega_tail, K, spread, coh, sigma.

## Unverified calls
- `Matrix::sparseMatrix(i, j, x = 1, dims)` — assumed to return a `dgCMatrix` for double `x`. Checked with `inherits(M, "dgCMatrix")`.
- `Matrix::crossprod(M)` / `Matrix::colSums(M)` — assumed to return a symmetric sparse matrix (so `as.matrix` gives a base matrix) and a numeric vector.
- `space$M[r_index, ]` — assumed to drop to a plain vector for a `dgCMatrix` (`as.numeric` is applied).
- `tcrossprod(m)` on a numeric vector — assumed to give the I × I outer product m mᵀ.
- `dplyr::tibble`, `dplyr::bind_rows`, `purrr::map` with a `~` lambda.

## Choices (presentation only)
- Zero denominators (D-04, §5.3): `C / pmax(den, 1)`. Counts are integers, so the only cells this changes are 0/0 cells, and there C = 0.
- Densities use `rowSums(A * rep(m, each = I)) / rowSums(A)` instead of `A %*% m`. This is mathematically identical, and it keeps ω ≤ 1 exactly (same summation order).
- `coh` and `sigma` are clamped with `pmin(., 1)` against rounding just above 1, so the C8 range check cannot fail on float noise.
- `structure_region()` checks only lengths and dimensions. All matrix checks (symmetry, diagonal, ranges) run once in `build_space()`. All C8 checks run once in `structure_window()`.

## Flags
- L-WP3-01 — `R/space.R` (tau line) — plan §5.2 — a window with no positive upper-triangle proximity leaves the quantile undefined — it would make `tau` NA, which C7 forbids, and break every downstream comparison — current behaviour: `tau = Inf`, so no link survives pruning, ω = NA, K = 0. This is the simplest option (D-08/D-09), and the Planner should confirm it.
- L-WP3-02 — `R/space.R`, `R/structure.R` — C6 grid — `build_space()` takes regions and techs from the rows of `states` in the window, and `structure_window()` asserts R × I rows. This assumes C6 holds the full region × tech grid for each window (one row per cell). If C6 is incomplete, the assertion fails.

## Questions for the Planner
- None beyond confirming L-WP3-01.
