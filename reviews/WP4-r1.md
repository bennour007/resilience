# Review WP4 — round 1
Verdict: CHANGES REQUIRED

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| F1 | Major | `R/panel.R:87-88`; `R/samples.R:32-33`; `handoffs/WP4-r1.md:9-13` | REVIEWER §5 E; LESSONS 4; precedent WP0-r1 F3 | Two `stats` (non-base) calls are not in the unverified-calls list. The first is `stats::sd(x, na.rm = TRUE)`. The code assumes it drops NA and uses n − 1, and that it returns NA for fewer than two values (which L-WP4-02 relies on). The second is `stats::setNames(values, names)`. `stats::quantile` is listed but these two are not. This is the same situation as `runif` / `plogis` in WP0-r1 F3. | Handoff only: add `stats::sd(x, na.rm = TRUE)` and `stats::setNames(x, nm)` to the unverified-calls list, each with its assumed behaviour. No code change. |
| F2 | Minor | `R/panel.R:91-93`; `handoffs/WP4-r1.md:22-23` | REVIEWER §5 E; SWARM §6 | Flag L-WP4-02 is in the handoff but has no `# FLAG [L-WP4-02]` marker in the code, at the `sd > 0` check in `pooled_scale()`. Neither handoff flag entry gives a line number. L-WP4-01 does have its marker (`R/samples.R:13`). | Add `# FLAG [L-WP4-02]: <one line>` at the check in `pooled_scale()`. Give `file:line` for both flags in the handoff. |
| F3 | Minor | `R/panel.R:12-13` | SWARM §2 | `state_prev` is created in `prev` but never used: `h` uses only `M_prev`, and `select()` drops `state_prev`. | Drop `state_prev` from the `transmute()` call. |
| F4 | Minor | `handoffs/WP4-r1.md:17` | SWARM §7 | The handoff lists "outcomes computed on every risk-set row with a t+1 cell, whatever its drop reason" under "Choices (presentation only)". This is a choice about content, not presentation. It does not affect eligible rows, C9 allows it ("NA where not applicable"), and D2 uses `state` / `state_next`, not the outcomes. | Move the sentence to "Contract compliance" (C9). No code change. |

### Plan fidelity (checked in detail)
- **§7.1 pairing.** `nxt` shifts states back one window, so `state_next` / `rca_next` are the cell's values at t+1. `prev` shifts them forward, so `M_prev` is the cell's value at t−1. `reg_prev` marks regions that have any row at t−1, which per the brief means the region is in Grid_{t−1}, because C6 holds the full grid. All joins are on the unique keys, and `nrow(out) == nrow(states)` is checked.
- **§7.1 drop-reason order and conditions.** The `case_when` order is `last_window` (window = max), `first_window` (window = min), `region_missing_prev` (region has no row at t−1), `missing_next` (cell has no row at t+1), `not_risk_set` (state undefined or intermediate), then `no_strong_neighbours` (`is.na(omega)`). This is exactly the §7.1 order, and each condition matches its rule. `state` in C6 is never NA, so `has_next = !is.na(state_next)` correctly means "the cell is in Grid_{t+1}". `is.na(omega)` means Σ_j φ̃_ij = 0 (§6.1; also covers τ = Inf under D-13).
- **h (§7.1, §7.3).** If the region is in Grid_{t−1}, `h = coalesce(M_prev, 0L)`. That gives 0 when the cell is missing at t−1 and 0 when the state at t−1 is undefined, intermediate or absent (M = 0). It gives 1 only when the cell was present. If the region is not in Grid_{t−1}, `h` is NA, but those rows are always dropped (`first_window` / `region_missing_prev`). Eligible rows are checked to have no NA `h`.
- **§7.2 outcomes.**
  - `exit` = 1 when s_{t+1} ≠ present, so undefined → 1.
  - `exit_bound` = 1 when s_{t+1} ∈ {intermediate, absent}, so undefined → 0.
  - `lose` = 1 when s_{t+1} = absent, so undefined → 0.
  - `enter` = 1 when s_{t+1} = present, for the absent risk set, so undefined → 0.

  Rows with an undefined state at t+1 are never dropped. Risk sets: present → `exit`, `exit_bound`, `lose`; absent → `enter`. Every comparison is guarded by `has_next`, and `risk %in% ...` is NA-safe.
- **§7.3 ℓ.** `log(rca)` for present and `log1p(rca)` = log(1 + RCA) for absent, chosen from the `risk` argument after filtering to that risk set. It is finite in both cases, which is checked.
- **§7.4 bins.** `density_bins()` is applied after `filter(is.na(drop_reason), risk == rs)`, so the breaks are computed within one risk set, on eligible rows only.
  - It gives `bin_0` for ω = 0 and uses the type-7 quantiles (`params$quantile_type`) at `seq(0, 1, length.out = n_bins + 1)` of the positive values only. It keeps the unique breaks and applies `cut(include.lowest = TRUE, right = TRUE)`, labelled `d%02d` by interval index, as D-06 requires.
  - `omega_full_bin` is built the same way from ω_full. ω_full is never NA on eligible rows: Σφ̃ > 0 implies ΣΦ⁻ > 0.
  - The ties case is flagged as C11 requires (L-WP4-01).
  - Note: with very few positive values, a type-7 interval can be empty, and then the label numbers skip. This does not change results, because the bins only enter as FE levels.
- **§7.5 standardisation sample.** `pooled_scale()` takes all eligible rows. That is both risk sets and all windows, because `not_risk_set` rows are not eligible. `na.rm = TRUE` restricts Spread to K ≥ 1 and coh to K ≥ 2, since C8 has NA iff K = 0 / K < 2. ω uses all eligible rows (never NA there). The SD is the sample SD (D-05). The same C10 constants are applied to both risk sets in `make_risk_set()`.
- **§7.6 FE ids.** `fe_rw` = `paste(region, window, sep = ":")` and `fe_tw` = `paste(tech, window, sep = ":")`, both character. Window values are integers, so negative windows give unique strings.
- **Contracts.** The signatures are exact. The C9 column order matches DIVISION §4: C8 measures `omega` … `sigma`, then `drop_reason`, and `M` is not carried. C10 has the three measures in order, with `sd > 0`. C11 is all C9 columns, then the ten added columns in contract order, with the correct types (`k_ge1`, `k_ge2` logical; bins character).
- **Other checks.** Each exported function has one `stopifnot()` on its output. Roxygen headers are complete. The helper `density_bins()` is used twice. Only `dplyr` and `stats` are used. No hard-coded codes: `n_bins` and `quantile_type` come from `params`. The handoff names only the three files in the brief.
- **Run evidence (D-18).** The drop counts and the present-set exit mean (0.36) are consistent with the code. `enter` mean 0 on the absent set is not a coding error: `enter` is coded exactly as in §7.2. It is a property of the mock, already logged as L-PLN-01.

## Previous findings (round N > 1)
| ID | Resolved? | Note |
|---|---|---|
| — | — | Round 1 |

## New log issues
- none (F1–F4 concern documentation and an unused column; none can change results or break a run)
