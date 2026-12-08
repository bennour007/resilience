# Handoff WP6 — round 1
Files written: `R/models.R`, `handoffs/WP6-r1.md`
Plan sections implemented: §9.1 → `fit_one` → `R/models.R`; §9.2 → `fit_table1` (+ `fit_cols`, `col_spec`); §9.3 → `fit_table2`; §9.4 → `fit_h2`; §9.5 → `fit_ratios`; §9.6 → `fit_figure1` (+ `quantile_index`).
Contract compliance:
- `models_A`, `models_B`: match C13 (names `exit_c1`..`exit_c7`, `lose_c1`..`lose_c7`, `exit_bound_c5`; `enter_c1`..`enter_c5`; each `list(fit, n_input)`).
- `h2`: matches C13 (`joint`, `spread`, `wald` tibble(version, stat, df, p_value), `primary`).
- `ratios`: matches C13 (4 rows: lose and enter, each for spread and coh).
- `fig1`: matches C13 (`spread`, `coh`, `bins` tibble(panel, tercile, quintile, mean_x)); bin columns `bin_t{g}_q{q}`.

## Unverified calls
- `fixest::feols(y ~ x1 + x2 | fe1 + fe2, data = d, cluster = ~ region + tech)` — assumes a formula built with `as.formula(paste0(...))` works, and that `|` with only `ell + h` as regressors (column 1) is fine.
- `stats::coef(fit)[theta]` and `stats::vcov(fit)[theta, theta, drop = FALSE]` — assume `vcov()` of a model fitted with `cluster = ~ region + tech` returns the two-way clustered matrix and that coefficient names equal the column names.
- `solve(V, b)` — assumes the clustered theta covariance is invertible.
- `dplyr::mutate(..., .before = 1)`, `.data[[m]]` inside grouped `mutate`/`summarise` — dplyr >= 1.0.
- `nobs(fit)` is not called here: `n_input` is stored; `nobs_removed` is computed downstream as `n_input - nobs(fit)`.
- Logical sample flags `k_ge1`/`k_ge2` are used as row indices (`data[data[[s]], ]`) — assumes they contain no NA (C11).

## Choices (presentation only)
- Spread and coh quintile panels both use the raw measure for quintiles and `mean_x`; the linear control in the other panel is the standardised column (`coh_z` / `spread_z`), as in Tables 1-2.
- `bins` contains all (tercile, quintile) cells that exist, including quintile 1 (the reference, no lambda).
- Bin dummies are created only for (g, q >= 2) cells that exist in the data; absent cells get no column (so no all-zero regressor).
- H2 density-bin fixed effect is `omega_bin` pasted with D; `h` and `ell` use `ell_d1`, `ell_d0`, `h_d1`, `h_d0`.
- Terciles of omega use the K >= 2 sample's raw `omega`, and are the same in both panels.

## Flags
- L-WP6-01 — `R/models.R` (`quantile_index`) — plan §9.6, D-06 — ties can leave fewer than 3 terciles or 5 quintiles; with fewer than 2 unique breaks all rows go to bin 1 — changes which lambda exist — current behaviour: unique breaks, consecutive numbering.
- L-WP6-02 — `R/models.R` (`fit_h2`) — plan §9.4 — scaling divides by the mean of `lose` or `enter` over the stacked rows; a mean of 0 gives NaN/Inf and the model fails — current behaviour: no guard.
- L-WP6-03 — `R/models.R` (`fit_h2` Wald, `fit_ratios`) — plan §9.4-§9.5 — if `feols` drops a theta (or omega) coefficient as collinear, indexing by name fails or `solve(V, b)` is singular — current behaviour: error.

## Questions for the Planner
- None blocking.
