# Handoff WP4 — round 1
Files written: `R/panel.R`, `R/samples.R`, `handoffs/WP4-r1.md`
Plan sections implemented: §7.1, §7.2 → `build_panel` → `R/panel.R`; §7.5 → `pooled_scale` → `R/panel.R`; §7.3, §7.4, §7.6 (and applying §7.5) → `make_risk_set` + helper `density_bins` → `R/samples.R`
Contract compliance:
- C9 `panel`: matches DIVISION.md exactly (column order as listed; the C8 measures are `omega`, `omega_full`, `omega_tail`, `K`, `spread`, `coh`, `sigma`; one row per C6 cell; `M` is not carried).
- C10 `scale_params`: matches exactly (rows spread, coh, omega; sd > 0 checked).
- C11 `risk_present` / `risk_absent`: matches exactly (all C9 columns, then `ell`, `omega_bin`, `omega_full_bin`, `spread_z`, `coh_z`, `omega_z`, `k_ge1`, `k_ge2`, `fe_rw`, `fe_tw`).

## Unverified calls
- `dplyr::distinct(states, region, window = window + 1L)` — assumes `distinct()` creates the new `window` column and keeps only `region` and `window`.
- `stats::quantile(x, probs, type = 7, names = FALSE)` — assumes a plain numeric vector is returned. For an empty `x` it returns NA values (handled by the `< 2` breaks branch).
- `cut(x, breaks, include.lowest = TRUE, right = TRUE)` — assumes it errors only when fewer than 2 breaks are given (handled).
- `dplyr::if_else(in_prev, dplyr::coalesce(M_prev, 0L), NA_integer_)` — assumes `M` in C6 is integer, as the contract says.

## Choices (presentation only)
- `fe_rw` = `paste(region, window, sep = ":")`, `fe_tw` = `paste(tech, window, sep = ":")`.
- Outcomes are computed on every row that is in a risk set and has a t+1 cell, whatever its drop reason. This does not affect eligible rows. Other rows are NA.
- The helper `density_bins()` is used twice (omega and omega_full), so it is a separate function in `R/samples.R`.
- `region_missing_prev`, `missing_next`, `last_window`, `first_window` are evaluated from window min/max in `states`, and from the presence of rows at window ± 1.

## Flags
- L-WP4-01 — `R/samples.R` (`density_bins`) — plan §7.4, C11 — ties among positive omega can leave fewer than 11 unique type-7 breaks; if only one unique break remains (or there are no positive values) `cut()` cannot be called — it changes the number of bins and the labels (`d01`...) between risk sets — current behaviour: unique breaks are used and labels are numbered consecutively over the intervals of `cut()`; with fewer than 2 breaks all positive values go to `d01`.
- L-WP4-02 — `R/panel.R` (`pooled_scale`) — plan §7.5 — if a measure has fewer than 2 defined eligible values, or is constant, `sd` is NA or 0 and the `stopifnot` stops the run (this can happen on tiny mock data) — current behaviour: stop, no fallback.

## Questions for the Planner
- None blocking.
