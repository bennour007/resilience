# Handoff WP3 — round 2
Files written: `R/space.R`, `R/structure.R`, `handoffs/WP3-r2.md`
Plan sections implemented: unchanged from round 1 (§5.1-5.2, §6.5 → `build_space()`; §5.3-5.4, §6.1-6.6 → `structure_region()`; §6 → `structure_window()`).
Contract compliance: C7 and C8 match DIVISION.md §4 exactly (the round 1 handoff cited §3 in error).

Addressed (round 2):
- F1 — both `pmin(., 1)` clamps removed from `coh` and `sigma`. Steps 7-8 are computed exactly as in §6.6. Per D-16 the range check in `structure_window()` now allows 1e-9: `in01()` accepts values in [-1e-9, 1 + 1e-9]. I applied the same tolerance to the `spread >= 0` check, because −log(HHI) can come out as −ε when HHI = 1 + ε. Stored values are never altered. No FLAG L-WP3-03, as the brief says.
- F2 — dropped `nrow(on) == sum(s$M)` (space.R) and `nrow(out) == I` (structure_region). The region loop keeps only `length(m) == I`.
- F3 — L-WP3-02 dropped. L-WP3-01 is at `R/space.R:28`.
- F4 — the `purrr::map()` lambda is now `\(r) structure_region(space, r)`.
- F5 — the `build_space()` description now cites §6.5. The contract reference is corrected to DIVISION §4. Two calls are added to the unverified list. The equivalences are moved to "Implementation notes".

## Unverified calls
- `Matrix::sparseMatrix(i, j, x = 1, dims)` — assumed to return a `dgCMatrix` for double `x`. Checked with `inherits(M, "dgCMatrix")`.
- `M@x` — assumed to hold the stored non-zero values of a `dgCMatrix`. Used in `all(M@x == 1)`.
- `Matrix::crossprod(M)` / `Matrix::colSums(M)` — assumed to return a symmetric sparse matrix (so `as.matrix` gives a base matrix) and a numeric vector.
- `space$M[r_index, ]` — assumed to drop to a plain vector for a `dgCMatrix` (`as.numeric` is applied).
- `tcrossprod(m)` on a numeric vector — assumed to give the I × I outer product m mᵀ.
- `stats::quantile(pos, q_link, type = 7)` — assumed to return a numeric(1) with a name (`unname` is applied).
- `dplyr::tibble`, `dplyr::bind_rows`, `purrr::map` with a `\(r)` lambda (needs R >= 4.1).

## Implementation notes
- Zero denominators (D-04, §5.3): `C / pmax(den, 1)`. Counts are integers, so only 0/0 cells change, and there C = 0.
- Densities use `rowSums(A * rep(m, each = I)) / rowSums(A)` instead of `A %*% m`. This is mathematically identical, and it keeps ω ≤ 1 exactly (same summation order).
- `M` has no dimnames, so `C` has none either. `regions` and `techs` are `sort(unique())`.

## Flags
- L-WP3-01 — `R/space.R:28` — plan §5.2 — no positive proximity in the window — the quantile is undefined, and C7 forbids NA in `tau` — current behaviour: `tau = Inf`, so ω = NA and K = 0 (D-13).

## Questions for the Planner
- None.
