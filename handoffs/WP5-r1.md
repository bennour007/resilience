# Handoff WP5 — round 1
Files written: `R/gate1.R`, `handoffs/WP5-r1.md`
Plan sections implemented:
- §8.1 D1-D8, §8.2, §8.3 R2 → `gate1_diagnostics()` → `R/gate1.R`
- Gate 1 CSVs (§2 outputs) → `write_gate1()` → `R/gate1.R`

Contract compliance:
- C12: matches DIVISION.md §4 exactly. The list has `d1` … `d8` (tibbles) and `decisions = list(h2_primary = "joint" | "spread")`.
- Inputs are coded against C3, C6, C9 and C11. The columns used are:
  - `state_next`, `rca_next`, `K` and `drop_reason` from C9;
  - `fe_rw` and `fe_tw` from C11;
  - `omega`, `omega_full`, `omega_tail`, `spread` and `coh`.

## Unverified calls
- `stats::resid(fit, na.rm = FALSE)` on a `fixest` object — assumed to return a vector of the input length, with NA for observations that `feols` removed. This is the alignment mechanism (L-WP5-01).
- `fixest::feols(as.formula("x ~ 1 | fe_rw + fe_tw"), data = d)` — an intercept-only model with two fixed effects. Assumed to work, and to return residuals with the fixed effects partialled out.
- `tidyr::complete(..., fill = list(cells = 0L))` — assumed to include `window = NA` as a level in D2.
- `dplyr::count(window, state, state_next)` — assumed to give a column `n` even though the input has its own `n`. Only the new `n` is used.
- `dplyr::bind_rows(list_of_tibbles, .id = "risk")` — assumed to use the list names as the id. NULL elements are dropped.
- `purrr::walk2(tabs, paths, readr::write_csv)` — assumed to call `write_csv(tab, path)`.

## Choices (presentation only)
- D1 columns: `window`, `state`, `cells`, `share`. All four states appear in every window, with zeros filled in.
- D2: one tibble. `window = NA` is the pooled matrix. Columns are `window`, `state` (from), `state_next`, `n`, `share`. The share is within the from-state, and NA when the from-state has no rows. All 16 cells appear. The tibble covers panel rows with a non-NA `state_next` (the cell exists at t+1).
- D3, D7, D8: one-row tibbles with counts and `share`.
- D4: `risk`, `k_group` ("0", "1", ">=2"), `n`, `share`. Groups with no rows are not listed.
- D5: long format. Columns are `risk`, `stat` (raw_cor, within_cor, vif), `var1`, `var2`, `value`, `n_rows`. Correlations are upper-triangle pairs. VIF rows have `var2 = NA`. A risk set with fewer than 2 qualifying rows is omitted.
- D6: `part` ("cleaning" or "panel"), `step`, `n`, `rows_before`, `rows_after`. For cleaning rows, `n` = rows removed. For panel rows, `step` is the `drop_reason`, with "eligible" for NA. Reasons with no rows are not listed.
- Files: one CSV per diagnostic (`d1.csv` … `d8.csv`) plus `decisions.csv`, in `params$outputs$gate1_dir`. D2 is a single file with pooled and by-window rows.
- Eligible-row tables: D3, D7 and D8 use the C11 tables `risk_present` and `risk_absent`. D4 and D5 use the two bound together. D2 uses `panel`.

## Flags
- L-WP5-01 — `R/gate1.R:60` — plan §8.2 — `feols` can remove observations (for example, rows with missing values). The within-FE residuals could then be shorter than the input. This would silently misalign the residual columns. Current behaviour: `resid(..., na.rm = FALSE)` pads removed rows with NA, and `cor(use = "complete.obs")` skips them. The rows are all complete on the five measures, so removal is expected only through fixest's own handling.
- L-WP5-02 — `R/gate1.R:66` — plan §8.2 — a singular within-FE correlation matrix (two measures identical within FE, possible on small mock data) makes `solve()` fail. Current behaviour: the VIFs are NA, instead of stopping the run.
- L-WP5-03 — `R/gate1.R:99` — plan §8.3 R2 — if no absent row has K >= 1, the D8 share is NA, so the rule cannot be evaluated. Current behaviour: `isTRUE(share < h2_switch)` is FALSE, so `h2_primary = "joint"`. Neither H2 test is estimable then.

## Questions for the Planner
- None.
