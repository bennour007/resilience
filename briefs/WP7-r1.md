# Brief WP7 — round 1 (`_targets.R` up to `gate1`)
Agent: S1
Files you may write: `_targets.R`, `handoffs/WP7-r1.md`, and in `R/config.R` only the `store_format` value → `"qs2"` (D-19; S1 owns WP0). Nothing else (no `R/report.R` this round).
plan.md sections: §11 (verbatim below)
Functions to write: none; `_targets.R` with targets up to and including `gate1` (and writing Gate 1 CSVs via `write_gate1()`).
Contracts: C0–C12 and function signatures, DIVISION §4, §6 (below). Read the passed code in `R/` for exact function names.
Relevant decisions: D-08, D-19 (below)
Log ID prefix: L-WP7-
Depends on (PASS): WP5 (written in parallel; functions per DIVISION signatures)
Deliver: `handoffs/WP7-r1.md`

Read first: SWARM.md (all), LESSONS.md, decisions.md. Never run anything. File tools only; no MCP tools.

## Notes from the Planner
- Target names = contract names: `patents_raw`, `patents_std`, `clean` (list) or `patents_clean` + `clean_audit`, `counts`, `grid`, `states`, `windows`, `space`, `structure`, `panel`, `scale_params`, `risk_present`, `risk_absent`, `gate1`, `gate1_files`. The final Gate 1 target must be named `gate1` (the user runs `tar_make(names = gate1)`).
- Storage: D-19 — `arrow` is not installed; use `format = params$store_format` ("qs2") for all targets, not parquet. `qs2` is installed (0.2.1).
- `space` and `structure`: `pattern = map(windows)`; `structure` combines branches into one C8 table (iteration "vector" with row-binding).
- Source all `R/*.R` files with `tar_source()`.

## Decisions
## D-08 — 2026-12-01
- Question: general guidance for future gaps.
- Decision: when in doubt, the simplest solution is preferred. (Gaps that can change results are still escalated; this guides the recommended option.)
- Affects: all WPs.
- Version: —

## D-19 — 2026-12-01
- Question: installed packages (checked by the Planner): `arrow` is NOT installed; `qs2` 0.2.1 is; `qs` is not. Open item plan §14.3.
- Decision: `store_format = "qs2"` (WP0 config change when WP7 starts). Targets store tables with `params$store_format` as well (no parquet) while `arrow` is absent; parquet input (`read_patents`) is needed only for real data, at which point `arrow` must be installed by the user.
- Affects: plan §2 storage, §14.3; DIVISION §3 `store_format`, §6 WP7 note; WP0, WP7.
- Version: —


## plan.md
## §11 Pipeline and run order

The pipeline is built with `targets` as specified in `DIVISION.md`. No agent runs code; the user
runs everything, in this order:

1. `scripts/check_fixtures.R` — hand-computed fixtures vs the code.
2. Mock-data run up to Gate 1: `tar_make(names = gate1)`; read the diagnostics; apply R2.
3. Full mock-data run: `tar_make()`.
4. Real data, once available: set `use_mock = FALSE`, the input path and `keep_prefixes`.

## DIVISION.md
## 2. File ownership

| File | Writer |
|---|---|
| `plan.md`, `DIVISION.md`, `LESSONS.md`, `PLANNER.md`, `REVIEWER.md`, `SWARM.md` | User only |
| `STATUS.md`, `briefs/*`, `log.md`, `decisions.md` | Planner |
| `reviews/*` | Reviewer |
| `handoffs/WPx-*` | The agent assigned to WPx |
| `R/config.R`, `R/mock.R` | WP0 |
| `R/load.R` | WP1 |
| `R/measure.R` | WP2 |
| `R/space.R`, `R/structure.R` | WP3 |
| `R/panel.R`, `R/samples.R` | WP4 |
| `R/gate1.R` | WP5 |
| `R/models.R` | WP6 |
| `R/report.R`, `_targets.R` | WP7 |
| `R/fixtures.R`, `scripts/check_fixtures.R` | WP8 |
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
## 4. Data contracts

Keys are unique. Types are exact. NA is forbidden unless stated.

**C0 `patents_raw`** — the input table, with raw column names per `params$cols`.

**C1 `patents_std`** — `patent` chr, `region` chr, `tech` chr, `year` int.

**C2 `patents_clean`** — C1 + `window` int. Key (`patent`, `region`, `tech`).

**C3 `clean_audit`** — `step` chr, `rows_before` int, `rows_after` int. Steps in order:
`drop_region_pattern`, `keep_prefixes`, `distinct`, `lag_trim`, `incomplete_windows`.

**C4 `counts`** — `region`, `tech`, `window`, `n` dbl (> 0). Key (`region`, `tech`, `window`).

**C5 `grid`** — C4 columns, zeros filled within each window's active regions × active techs; `n ≥ 0`.

**C6 `states`** — `region`, `tech`, `window`, `n` dbl, `rca` dbl (≥ 0), `state` chr ∈ {present,
intermediate, absent, undefined}, `M` int ∈ {0, 1}.

**C7 `space`** — a list per window:

| Element | Type |
|---|---|
| `window` | int(1) |
| `regions` | chr(R), row order of `M` |
| `techs` | chr(I), column order of `M` and row/column order of `C`, `Phi`, `section_eq` |
| `M` | `Matrix::dgCMatrix`, R × I, 0/1 |
| `C` | base numeric matrix, I × I |
| `u` | numeric(I) |
| `Phi` | base numeric matrix, I × I, diagonal 0 (full sample, §5.2) |
| `tau` | numeric(1) |
| `section_eq` | base numeric matrix, I × I, 1 where sections match, else 0 (§6.5) |

**C8 `structure`** — `region`, `tech`, `window`; `omega`, `omega_full`, `omega_tail` dbl in [0, 1]
(NA allowed); `K` int ≥ 0; `spread` dbl ≥ 0 (NA iff K = 0); `coh` dbl in [0, 1] (NA iff K < 2);
`sigma` dbl in [0, 1] (NA iff K = 0). One row per cell of the window's grid.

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

**C13 model results** — every fitted model is stored as `list(fit = <fixest>, n_input = <int>)`.
- `models_A`: named list `exit_c1` … `exit_c7`, `lose_c1` … `lose_c7`, `exit_bound_c5`.
- `models_B`: `enter_c1` … `enter_c5`.
- `h2`: `list(joint = <model>, spread = <model>, wald = tibble(version, stat, df, p_value), primary = chr)`.
- `ratios`: tibble `outcome`, `measure`, `beta`, `beta_omega`, `ratio`.
- `fig1`: `list(spread = <model>, coh = <model>, bins = tibble(panel, tercile, quintile, mean_x))`.
  Bin regressors are explicit columns named `bin_t{g}_q{q}` (g = 1–3, q = 2–5).

**C14 coefficient table (CSV)** — `table`, `model`, `outcome`, `column`, `term`, `estimate`,
## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.
## 6. Work packages

| WP | Scope | plan | Functions (exact signatures) | Depends on |
|---|---|---|---|---|
| **WP0** Foundations | Parameters; mock data covering every code path | §2, §3.1 | `make_params()`; `make_mock_patents(params, n_patents = 5000L, seed = params$seed)` → C0 | — |
| **WP1** Input | Read, rename, check, clean, windows | §3 | `read_patents(path, params)` → C0; `standardise_columns(df, params)` → C1; `check_input(df)` → C1 or stop; `clean_patents(df, params)` → `list(data = C2, audit = C3)` | WP0 |
| **WP2** Measurement | Counts, grid, RCA, states | §4 | `fractional_counts(patents_clean)` → C4; `complete_grid(counts)` → C5; `assign_states(grid, params)` → C6 | WP0 |
| **WP3** Space & structure | Matrices, threshold, leave-one-out, measures | §5, §6 | `build_space(states, window_id, params)` → C7; `structure_region(space, r_index)` → C8 rows of one region; `structure_window(space)` → C8 | WP0 |
| **WP4** Panel & samples | Pairs, drops, outcomes, controls, bins, scaling, FE ids | §7 | `build_panel(states, structure)` → C9; `pooled_scale(panel)` → C10; `make_risk_set(panel, risk, scale_params, params)` → C11 | WP1, WP2, WP3 |
| **WP5** Gate 1 | D1–D8, rule R2, Gate 1 CSVs | §8 | `gate1_diagnostics(clean_audit, states, panel, risk_present, risk_absent, params)` → C12; `write_gate1(gate1, params)` → file paths | WP4 |
| **WP6** Models | Tables 1–2, H2 with Wald, ratios, Figure 1 models | §9.1–9.6 | `fit_table1(risk_present)`; `fit_table2(risk_absent)`; `fit_h2(risk_present, risk_absent, decisions)`; `fit_ratios(risk_present, risk_absent)`; `fit_figure1(risk_present, params)` → C13 | WP5 |
| **WP7** Outputs & pipeline | CSV tables (C14), H2 and ratios CSV, Figure 1 PDF; `_targets.R` | §9.7, §11 | `write_table1(models_A, params)`; `write_table2(models_B, h2, ratios, params)`; `write_figure1(fig1, params)` → file paths; `_targets.R` | Round 1 (`_targets.R` up to `gate1`): WP5. Round 2 (everything): WP6 |
| **WP8** Fixtures (independent) | Hand-computed check cases; a check script for the user | §4–§6, §11 | `fixture_patents()` + `expected_measure()`; `fixture_space()` + `expected_structure()`; `scripts/check_fixtures.R` | WP0 |
**WP7 — `_targets.R`.** One target per contract object, `pattern = map()` over windows for `space`
and `structure`, parquet for tables, `params$store_format` for lists. When `params$use_mock` is
TRUE the input target is `make_mock_patents(params)`; otherwise a file target on
`params$paths$input` followed by `read_patents()`. Coefficient tables use
`fixest::coeftable()`, `nobs()` and `n_input`.
## 7. Waves

| Wave | WPs (parallel) | Starts when | Then the user runs |
|---|---|---|---|
| A | WP0, WP8 | immediately | — |
| B | WP1, WP2, WP3 | WP0 PASS | `scripts/check_fixtures.R` (needs WP8 PASS) |
| C | WP4, then WP5 | WP1–WP3 PASS and fixture check passed | `tar_make(names = gate1)` on mock data |
| D | WP6, then WP7 | WP5 PASS and Gate 1 mock run passed | `tar_make()` on mock data |

Wave C's Gate 1 run needs a minimal `_targets.R`. WP7 therefore writes `_targets.R` in two rounds:
round 1 in wave C (targets up to `gate1`), round 2 in wave D (complete).
