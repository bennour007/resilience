# Brief WP7 — round 2 (outputs + complete `_targets.R`)
Agent: S8
Files you may write: `R/report.R`, `_targets.R`, `handoffs/WP7-r2.md`. Nothing else.
plan.md sections: §9.7, §11 (verbatim below)
Functions to write: `write_table1(models_A, params)`; `write_table2(models_B, h2, ratios, params)`; `write_figure1(fig1, params)` → file paths. Extend `_targets.R` (currently up to `gate1`, passed) with targets `models_A`, `models_B`, `h2`, `ratios`, `fig1` (calls in `R/models.R`) and the three writers.
Contracts: C13, C14, DIVISION §3 `outputs`, `fig_size` (below). Read `R/models.R` for the exact object structure and `_targets.R` for the existing targets.
Relevant decisions: D-08, D-21 (writers run inside targets, like `gate1`), D-22 (storage "qs") (below)
Log ID prefix: L-WP7-
Depends on (PASS): WP6
Deliver: `handoffs/WP7-r2.md`

Read first: SWARM.md §0–§7. Never run anything. File tools only; no MCP tools. The Planner runs `tar_make()` and returns errors as a new round.

## Notes from the Planner
- C14 `table` = "table1"/"table2"; `model` = list name (e.g. `exit_c5`); `outcome`, `column` parsed from it; `nobs` = `nobs(fit)`, `nobs_removed` = `n_input − nobs(fit)`; values from `fixest::coeftable()`.
- `write_table2` writes Table 2 coefficients (C14) to `outputs$table2`, the H2 table (version, statistic, df, p-value, primary flag) to `outputs$h2`, and ratios to `outputs$ratios`.
- Figure 1 (plan §9.6): two panels (Spread, coh); λ with 95 % intervals against each bin's `mean_x`, faceted by tercile within panel; quintile 1 plotted at 0 as reference; caption text from §9.6. `ggplot2`, PDF at `outputs$figure1`, size `fig_size`. Create output directories if missing.
- Add `ggplot2` and `fixest` to the `tar_option_set(packages = ...)` list.

## Decisions
## D-08 — 2026-12-01
- Question: general guidance for future gaps.
- Decision: when in doubt, the simplest solution is preferred. (Gaps that can change results are still escalated; this guides the recommended option.)
- Affects: all WPs.
- Version: —

## D-21 — 2026-12-01
- Question: L-WP7-01 (separate `gate1_files` target vs writing inside `gate1`); L-PLN-01 (mock too thin for Table 2 / H2).
- Decision: (1) accept `write_gate1()` inside the `gate1` target (simplest; `tar_make(names = gate1)` writes the CSVs). (2) WP0 round 3: enlarge/sharpen the mock so that, among eligible rows, enter > 0 and lose > 0 clearly (targets: enter ≥ 3 %, lose ≥ 2 %, each risk set ≥ 300 eligible rows), keeping all previous coverage. The `make_mock_patents()` signature is unchanged; internals may scale with `n_patents` or use fixed larger sizes.
- Affects: WP0, WP7.
- Version: —

## D-22 — 2026-12-01
- Question: Planner run R-03: `tar_make()` fails, "unsupported format: qs2" (targets 1.12.0 accepts "qs", which it implements with the qs2 package; `qs` is not installed).
- Decision: `store_format = "qs"` (supersedes the value in D-19).
- Affects: R/config.R; WP0, WP7.
- Version: —


## plan.md
### §9.6 Figure 1

Present risk set, K ≥ 2, outcome `exit`. Terciles of ω; within each tercile, quintiles of Spread.
One regression:

$$
\text{exit}=f(\omega)+\sum_{g=1}^{3}\sum_{q=2}^{5}\lambda_{gq}\,\mathbb 1[\text{tercile }g,\ \text{quintile }q]+\beta_C\,\mathrm{coh}+\gamma_1\ell+\gamma_2h+\text{FE}+\varepsilon
$$

Plot $\lambda_{gq}$ with 95 % intervals against each bin's mean Spread; quintile 1 is the reference
in each tercile. Same for coh with Spread as the linear control. Caption: each panel shows a slope
within its tercile; levels are not comparable across panels.

### §9.7 Outputs

Coefficient tables (CSV): one row per model × term with `estimate`, `std_error`, `t_value`,
`p_value`, `nobs`, `nobs_removed`. H2 table (CSV): version, statistic, df, p-value, primary flag.
Ratios (CSV). Gate 1: one CSV per diagnostic. Figure 1: PDF. File names and figure size in
`config.R`.
## §11 Pipeline and run order

The pipeline is built with `targets` as specified in `DIVISION.md`. No agent runs code; the user
runs everything, in this order:

1. `scripts/check_fixtures.R` — hand-computed fixtures vs the code.
2. Mock-data run up to Gate 1: `tar_make(names = gate1)`; read the diagnostics; apply R2.
3. Full mock-data run: `tar_make()`.
4. Real data, once available: set `use_mock = FALSE`, the input path and `keep_prefixes`.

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
**C13 model results** — every fitted model is stored as `list(fit = <fixest>, n_input = <int>)`.
- `models_A`: named list `exit_c1` … `exit_c7`, `lose_c1` … `lose_c7`, `exit_bound_c5`.
- `models_B`: `enter_c1` … `enter_c5`.
- `h2`: `list(joint = <model>, spread = <model>, wald = tibble(version, stat, df, p_value), primary = chr)`.
- `ratios`: tibble `outcome`, `measure`, `beta`, `beta_omega`, `ratio`.
- `fig1`: `list(spread = <model>, coh = <model>, bins = tibble(panel, tercile, quintile, mean_x))`.
  Bin regressors are explicit columns named `bin_t{g}_q{q}` (g = 1–3, q = 2–5).

**C14 coefficient table (CSV)** — `table`, `model`, `outcome`, `column`, `term`, `estimate`,
`std_error`, `t_value`, `p_value`, `nobs`, `nobs_removed` (plan §9.7).

| **WP7** Outputs & pipeline | CSV tables (C14), H2 and ratios CSV, Figure 1 PDF; `_targets.R` | §9.7, §11 | `write_table1(models_A, params)`; `write_table2(models_B, h2, ratios, params)`; `write_figure1(fig1, params)` → file paths; `_targets.R` | Round 1 (`_targets.R` up to `gate1`): WP5. Round 2 (everything): WP6 |
**WP7 — `_targets.R`.** One target per contract object, `pattern = map()` over windows for `space`
and `structure`, parquet for tables, `params$store_format` for lists. When `params$use_mock` is
TRUE the input target is `make_mock_patents(params)`; otherwise a file target on
`params$paths$input` followed by `read_patents()`. Coefficient tables use
`fixest::coeftable()`, `nobs()` and `n_input`.
