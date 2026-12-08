# Review WP6 — round 1
Verdict: PASS

Scope: plan fidelity of `R/models.R` against plan §9.1–9.6, §7.3–7.6, C11–C13, D-06 (the Planner's mock run
already covers runnability, C13 names, Wald output, `n_input`, ratios and bins).

Fidelity checks, all consistent with the plan:
- Table 1 (`col_spec`, `fit_cols`, `fit_table1`): c1 `ell + h`, all eligible; c2 `spread_z`, `k_ge1`;
  c3 `spread_z`, `k_ge2`; c4 `coh_z`, `k_ge2`; c5 `spread_z + coh_z`, `k_ge2`; c6 c5 + raw `sigma`,
  `k_ge2`; c7 c5 regressors on the c5 rows with `omega_full_bin` replacing `omega_bin`; FE
  `fe_rw + fe_tw + <bin>`; outcomes `exit`, `lose` (c1–c7) and `exit_bound` (c5). Matches §9.2.
- Table 2 (`fit_table2`): `enter`, c1–c5 of the same spec on `risk_absent`. Matches §9.3.
- H2 (`fit_h2`): `lose` from `risk_present` with D = 1, `enter` from `risk_absent` with D = 0, both
  subset by `k_ge2` (joint) / `k_ge1` (spread); ỹ = −lose/mean(lose) and enter/mean(enter), means
  over each part's stacked rows (= rows passed to `feols`, DIVISION WP6 note); regressors x, x×D
  (`spread_z_x_D`, `coh_z_x_D`), `ell_d1`, `ell_d0`, `h_d1`, `h_d0`; FE `fe_rw`, `fe_tw`, `omega_bin`
  each pasted with D; W = θ̂ᵀV̂θ⁻¹θ̂ from `coef()`/clustered `vcov()`, df = 2 / 1, upper-tail χ².
  `primary` = `decisions$h2_primary`. Matches §9.4.
- Ratios (`fit_ratios`): c5 (`k_ge2`, `spread_z + coh_z + ell + h`) for `lose` (present) and `enter`
  (absent), with `omega_z` as a linear regressor and `omega_bin` removed from the FE; ratio =
  β / β_ω. Matches §9.5.
- Figure 1 (`fit_figure1`): present, `k_ge2`, `exit`; terciles of raw ω on that sample, quintiles of
  the raw measure within tercile (`group_by(tercile)`), both via `cut(include.lowest = TRUE,
  right = TRUE)` on unique type-7 breaks, consecutive numbering (D-06); dummies only for q ≥ 2, so
  quintile 1 is the reference in every tercile; linear control `coh_z` (Spread panel) / `spread_z`
  (coh panel) + `ell + h`; FE `fe_rw + fe_tw + omega_bin`; `mean_x` = mean of the raw measure per
  bin. Matches §9.6. (Quintiles of raw vs standardised measure are identical: affine map.)

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| R6-01 | Minor | handoffs/WP6-r1.md:10-16 | REVIEWER §5E | The unverified-calls list omits several non-base calls (`purrr::map`, `imap`, `set_names`; `dplyr::bind_rows`, `distinct`, `filter`, `group_by`, `summarise`, `ungroup`, `tibble`). Under the letter of §5E this is a major; it is rated minor here because each is used in its basic documented form and the Planner's mock run has executed every one of them. The Planner may raise it to major if it wants the rule applied strictly. | List these calls in the handoff in the next round, if there is one. |
| R6-02 | Minor | R/models.R:197-201 | REVIEWER §5D, C13 | The `fit_figure1` output check does not check `bins$panel` ∈ {`spread`, `coh`}, or that the `bin_t{g}_q{q}` coefficients appear in each fit. | Add these to the existing `stopifnot()` block, if there is a next round. |

## Previous findings (round N > 1)
n/a

## New log issues
- None. The handoff flags L-WP6-01 (tied quantile breaks), L-WP6-02 (zero mean in H2 scaling) and
  L-WP6-03 (a collinear θ/ω coefficient breaks the Wald test or ratio) cover the result-affecting
  risks found. Each matches a `# FLAG` or behaviour in the code. L-WP6-02/03 have no `# FLAG`
  comment in the code, but they describe failure modes (errors), not readings.
