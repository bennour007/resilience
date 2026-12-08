# Brief WP5 — round 1
Agent: S5
Files you may write: `R/gate1.R`, `handoffs/WP5-r1.md`. Nothing else.
plan.md sections: §8 (verbatim below); §7.1–7.2 for context
Functions to write: `gate1_diagnostics(clean_audit, states, panel, risk_present, risk_absent, params)` → C12; `write_gate1(gate1, params)` → file paths
Input/Output contracts: C3, C6, C9, C11, C12, DIVISION §3 (below). Upstream code that has passed review may be read for exact columns: R/load.R, R/measure.R, R/structure.R, and R/panel.R, R/samples.R once they exist.
Relevant decisions: D-07, D-08, D-09 (below)
Log ID prefix: L-WP5-
Depends on (PASS): WP4
Deliver: `handoffs/WP5-r1.md`

Read first: SWARM.md (all), LESSONS.md, decisions.md. Never run anything. File tools only; no MCP tools.

## Notes from the Planner (pointers only)
- D5 within-FE residuals: `fixest::feols(x ~ 1 | fe_rw + fe_tw)` per plan §8.2; residuals must align with the input rows (handle any removed observations explicitly and FLAG).
- Gate 1 CSVs go to `params$outputs$gate1_dir`, one file per diagnostic (D2 pooled and by window may be two files; record under Choices).

## Decisions
## D-07 — 2026-12-01
- Question: Q-06: denominator of D3 (plan §8.1).
- Decision: all eligible present rows.
- Affects: plan §8.1 D3; WP5.
- Version: —

## D-08 — 2026-12-01
- Question: general guidance for future gaps.
- Decision: when in doubt, the simplest solution is preferred. (Gaps that can change results are still escalated; this guides the recommended option.)
- Affects: all WPs.
- Version: —

## D-09 — 2026-12-01
- Question: who decides gaps from here on.
- Decision: the Planner decides on the user's behalf, choosing the simplest option (D-08), and records each decision here before relying on it. Running code remains the user's job.
- Affects: PLANNER §6 (escalation); all WPs.
- Version: —


## plan.md
## §2 Parameters (all in `R/config.R`)

| Parameter | Value |
|---|---|
| Input columns | Mapped to `patent`, `region`, `tech`, `year` via `params$cols` |
| Extra-regio pattern | Drop regions matching `"ZZ$"` |
| Region prefix | First 2 characters of `region`; keep those in `keep_prefixes` (empty = keep all until real data exists). Note: NUTS uses `EL` for Greece and `UK` for the United Kingdom |
| Filing-lag trim | Drop years $> y_{\max}-3$ |
| Windows | Length 3, non-overlapping, anchored so 2008–2010 is a window; incomplete windows dropped |
| Presence | $\mathrm{RCA}>\tau_1=1$ and $n\ge c_{\min}=3$ |
| Absence | $\mathrm{RCA}<\tau_0=0.1$ |
| Link threshold | $q=0.75$ quantile of positive upper-triangle full-sample proximities, per window |
| Quantiles | R `stats::quantile(type = 7)` everywhere (threshold, deciles, terciles, quintiles) |
| Supporters | Present technologies only |
| Section | First 1 character of `tech` |
| Density bins | `bin_0` + 10 deciles of positive values |
| Estimator | Linear probability model, `fixest::feols`, `fixest` defaults otherwise |
| Fixed effects | region × window, tech × window |
| Clustering | Two-way: `region`, `tech` |
| Storage | Parquet for tables; `"qs2"`, else `"qs"`, else `"rds"` for lists (user sets) |
| Outputs | Tables as CSV, figure as PDF, file names in `config.R` |
## §7 Panel

### §7.1 Pairs and drops

One panel row per cell $(r,i,t)$ of $\text{Grid}_t$, paired with $(r,i,t+1)$ and $(r,i,t-1)$.

| Case | Rule |
|---|---|
| Cell not in $\text{Grid}_{t+1}$ (incl. last window) | Drop |
| Region not in $\text{Grid}_{t-1}$ (incl. first window) | Drop |
| Region in $\text{Grid}_{t-1}$, cell not | $h=0$ |
| $s_{ri,t-1}$ undefined, intermediate or absent | $h=0$ |
| $s_{rit}$ not present and not absent | Not in a risk set |
| $\sum_j\tilde\phi_{ij}=0$ | Drop |

Each row carries one `drop_reason`, the **first** that applies in this order: `last_window`,
`first_window`, `region_missing_prev`, `missing_next`, `not_risk_set`, `no_strong_neighbours`.
Eligible rows have no drop reason. Counts go to the drop audit.

### §7.2 Risk sets and outcomes

| Outcome | Risk set at t | Definition | Undefined at t+1 |
|---|---|---|---|
| `exit` (**primary**) | present | $\mathbb 1[s_{t+1}\ne\text{present}]$ | 1 |
| `exit_bound` | present | $\mathbb 1[s_{t+1}\in\{\text{intermediate},\text{absent}\}]$ | 0 |
| `lose` | present | $\mathbb 1[s_{t+1}=\text{absent}]$ | 0 |
| `enter` | absent | $\mathbb 1[s_{t+1}=\text{present}]$ | 0 |

Undefined at $t+1$ is never dropped. For `lose` and `enter` the coding is exact; for `exit` the two
codings bound the result. `exit` is primary for power. The dead band does not protect `exit` (RCA
1.02 → 0.99 is an exit); the depth control ℓ absorbs distance from the threshold, and Gate 1 D3
reports boundary exits.

## §8 Gate 1 — diagnostics and pre-committed rules

### §8.1 Diagnostics (before any regression)

| # | Diagnostic | Computed on |
|---|---|---|
| D1 | State shares by window | All grid cells |
| D2 | 4 × 4 transition matrix (present, intermediate, absent, undefined), pooled and by window | Panel rows whose cell exists at t+1 |
| D3 | Share of present → intermediate with $\mathrm{RCA}_{t+1}\in[0.8,1.0]$ | Eligible present rows |
| D4 | Shares of K = 0, 1, ≥ 2 | Eligible rows, by risk set |
| D5 | Correlations among ω, ω_full, ω_tail, Spread, coh — raw and within fixed effects — and VIFs within fixed effects | Eligible K ≥ 2 rows with all five defined, by risk set |
| D6 | Drop audit: cleaning steps (§3.2) and drop reasons (§7.1) | — |
| D7 | Share of present → undefined | Eligible present rows |
| D8 | Among absent rows with K ≥ 1, the share with K ≥ 2 | Eligible absent rows |

### §8.2 How D5 is computed

Within-FE values: residuals of `feols(x ~ 1 | fe_rw + fe_tw)` for each measure. VIFs:
$\mathrm{diag}(R^{-1})$, with $R$ the within-FE correlation matrix.

### §8.3 Pre-committed rules

Operational thresholds fixed before seeing data, not cited conventions.

- **R1.** Undefined at t+1 is coded as in §7.2; `exit_bound` is always reported.
- **R2.** H2-Joint (K ≥ 2) is the primary H2 test; if D8 < 25 %, H2-Spread (K ≥ 1) becomes primary.
- **R3.** D3 and D7 are reported and change no specification.

Run Gate 1 first; read it; then run Gate 2.

## DIVISION.md
## 3. Configuration contract (`R/config.R`)

`make_params()` returns a named list with exactly these elements:

| Element | Type | Value | plan |
|---|---|---|---|
| `cols` | named list | `list(patent = "patent", region = "region", tech = "tech", year = "year")` — raw input names | §3.1 |
| `paths` | named list | `list(input = "data/raw/patents.parquet")` | — |
| `input_format` | character | `"parquet"` (or `"csv"`) | — |
| `use_mock` | logical | `TRUE` | §11 |
| `drop_region_pattern` | character (regex) | `"ZZ$"` | §3.2 |
| `region_prefix_chars` | integer | `2L` | §3.2 |
| `keep_prefixes` | character | `character(0)` — empty means keep all | §3.2, §14 |
| `lag_trim_years` | integer | `3L` | §3.2 |
| `window_length` | integer | `3L` | §3.3 |
| `window_anchor` | integer | `2008L` | §3.3 |
| `tau1`, `tau0` | numeric | `1`, `0.1` | §4.4 |
| `c_min` | numeric | `3` | §4.4 |
| `q_link` | numeric | `0.75` | §5.2 |
| `quantile_type` | integer | `7L` | §2 |
| `section_chars` | integer | `1L` | §6.5 |
| `n_bins` | integer | `10L` | §7.4 |
| `n_terciles`, `n_quintiles` | integer | `3L`, `5L` | §9.6 |
| `boundary_band` | numeric(2) | `c(0.8, 1.0)` | §8.1 D3 |
| `h2_switch` | numeric | `0.25` | §8.3 R2 |
| `store_format` | character | `"rds"` (user switches to `"qs2"` or `"qs"` if installed) | §2 |
| `seed` | integer | `1L` | — |
| `outputs` | named list | `list(gate1_dir = "output/gate1", table1 = "output/tables/table1.csv", table2 = "output/tables/table2.csv", h2 = "output/tables/h2.csv", ratios = "output/tables/ratios.csv", figure1 = "output/figures/figure1.pdf")` | §9.7 |
| `fig_size` | numeric(2) | `c(width = 8, height = 4)` (inches) | §9.7 |
Keys are unique. Types are exact. NA is forbidden unless stated.

**C3 `clean_audit`** — `step` chr, `rows_before` int, `rows_after` int. Steps in order:
`drop_region_pattern`, `keep_prefixes`, `distinct`, `lag_trim`, `incomplete_windows`.
**C6 `states`** — `region`, `tech`, `window`, `n` dbl, `rca` dbl (≥ 0), `state` chr ∈ {present,
intermediate, absent, undefined}, `M` int ∈ {0, 1}.
**C9 `panel`** — one row per grid cell. Columns: `region`, `tech`, `window`; `state`,
`state_next` chr (NA allowed); `n`, `rca` dbl; `rca_next` dbl (NA allowed); `h` int (NA allowed);
`risk` chr ∈ {present, absent} (NA allowed); `exit`, `exit_bound`, `lose`, `enter` int 0/1 (NA
where not applicable); all C8 measures; `drop_reason` chr (NA allowed), first match in the order
of plan §7.1. Eligible rows: `is.na(drop_reason)`.

**C10 `scale_params`** — `measure` chr ∈ {spread, coh, omega}, `mean` dbl, `sd` dbl (> 0)
(plan §7.5).

**C11 `risk_present`, `risk_absent`** — eligible C9 rows of one risk set, plus: `ell` dbl;
`omega_bin`, `omega_full_bin` chr (`bin_0`, `d01` … `d10`); `spread_z`, `coh_z`, `omega_z` dbl
(NA where the raw measure is NA); `k_ge1`, `k_ge2` lgl; `fe_rw`, `fe_tw` chr (plan §7.6).
Decile breaks: unique type-7 quantiles of the positive values within the risk set; if ties leave
fewer than 11 breaks, use the unique breaks and FLAG.

**C12 `gate1`** — list with `d1` … `d8` (tibbles, plan §8.1) and
`decisions = list(h2_primary = "joint" | "spread")` (plan §8.3 R2).
## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.
| WP | Scope | plan | Functions | Depends on |
|---|---|---|---|---|
| **WP5** Gate 1 | D1–D8, rule R2, Gate 1 CSVs | §8 | `gate1_diagnostics(clean_audit, states, panel, risk_present, risk_absent, params)` → C12; `write_gate1(gate1, params)` → file paths | WP4 |
