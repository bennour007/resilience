# Brief WP4 — round 1
Agent: S4
Files you may write: `R/panel.R`, `R/samples.R`, `handoffs/WP4-r1.md`. Nothing else.
plan.md sections: §7 (verbatim below); §4.4 states, §6 measures for reference
Functions to write: `build_panel(states, structure)` → C9; `pooled_scale(panel)` → C10; `make_risk_set(panel, risk, scale_params, params)` → C11
Input/Output contracts: C6, C8, C9, C10, C11, DIVISION §3 (below)
Relevant decisions: D-05, D-06, D-08, D-09, D-10 (below)
Log ID prefix: L-WP4-
Depends on (PASS): WP1, WP2, WP3 (and the user's fixture check)
Deliver: `handoffs/WP4-r1.md`

Read first: SWARM.md (all), LESSONS.md, decisions.md. Never run anything. File tools only; no MCP tools.

## Notes from the Planner (pointers only)
- Windows are consecutive integers (plan §3.3), so t+1 / t−1 are `window ± 1`; `last_window` / `first_window` refer to the max / min window in `states`.
- `no_strong_neighbours` (Σ_j φ̃_ij = 0) is exactly `is.na(omega)` in C8 (plan §6.1: ω is NA iff its denominator is 0).
- Region in Grid_{t−1} means the region has any row in `states` at window t−1 (C5/C6 hold the full grid).

## Decisions
## D-05 — 2026-12-01
- Question: Q-04: SD used for standardisation (plan §7.5).
- Decision: sample SD, `stats::sd()` (n − 1).
- Affects: plan §7.5; WP4.
- Version: —

## D-06 — 2026-12-01
- Question: Q-05: interval assignment and labels for quantile bins (plan §7.4, §9.6).
- Decision: `cut(x, breaks, include.lowest = TRUE, right = TRUE)` on the unique type-7 breaks; labels numbered consecutively over the bins that exist (`d01`, `d02`, …; likewise terciles and quintiles).
- Affects: plan §7.4, §9.6; WP4, WP6.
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

## D-10 — 2026-12-01
- Question: WP0 mock coverage (review WP0-r1 F1, F2; L-REV-01, L-REV-02).
- Decision: "every code path" (DIVISION §6) is read broadly. (1) Input may contain exact duplicate (patent, region, tech) rows; the §3.1 cross-product check is on distinct (region, tech) pairs per patent; the mock includes some duplicates. (2) The mock includes one region absent from some early interior windows and one tech absent from one interior window, so every §7.1 drop path and "region in t−1, cell not → h = 0" occur.
- Affects: plan §3.1, §3.2, §7.1; WP0, WP1.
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
### §4.4 States

$$
s_{rit}=
\begin{cases}
\text{present} & \mathrm{RCA}>1,\ n\ge 3\\
\text{undefined} & \mathrm{RCA}>1,\ n<3\\
\text{intermediate} & 0.1\le\mathrm{RCA}\le 1\\
\text{absent} & \mathrm{RCA}<0.1
\end{cases}
$$

The intermediate band stops small moves around RCA = 1 from counting as entries or losses
(O'Clery et al. 2021). The floor stops specialisations built on one or two patents from counting.

### §4.5 Presence

$M_{rit}=\mathbb 1[s_{rit}=\text{present}]$. $m_r$ is region $r$'s presence vector, a **column**
vector of length $|\mathcal I_t|$. This convention holds everywhere below.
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

### §7.3 Controls

$$
\ell=\begin{cases}\log\mathrm{RCA}&\text{present}\\ \log(1+\mathrm{RCA})&\text{absent}\end{cases},\qquad h=M_{ri,t-1}
$$

$\log\mathrm{RCA}=\log n-\log N_{rt}-\log N_{it}+\log N_t$, and the fixed effects absorb the last
three terms, so ℓ also controls for $\log n$, which drives falls below the count floor.

### §7.4 Density bins

Within each risk set, on eligible rows: `bin_0` for $\omega=0$; deciles `d01`–`d10` of
$\omega>0$ (unique breaks, type 7). The same bins are used in every column. $f(\omega^{\text{full}})$
is built the same way from $\omega^{\text{full}}$.

### §7.5 Standardisation

Spread and coh are standardised once, pooled over both risk sets and all windows, on eligible rows
where each is defined (Spread: $K\ge1$; coh: $K\ge2$). $\omega$ likewise (eligible rows), used only
in §9.5. The same constants everywhere.

### §7.6 Fixed-effect identifiers

Explicit character columns: `fe_rw` = region × window, `fe_tw` = tech × window. Density bins enter
as a fixed-effect factor.

## DIVISION.md
## 1. Internal names

Right after loading, columns are renamed to the internal names. All later code uses only these.

| Internal | Type | Meaning |
|---|---|---|
| `patent` | character | patent identifier |
| `region` | character | region code |
| `tech` | character | technology class code |
| `year` | integer | year (meaning open: plan §14) |
| `window` | integer | window index (plan §3.3) |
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

**C6 `states`** — `region`, `tech`, `window`, `n` dbl, `rca` dbl (≥ 0), `state` chr ∈ {present,
intermediate, absent, undefined}, `M` int ∈ {0, 1}.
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
## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.
| WP | Scope | plan | Functions (exact signatures) | Depends on |
|---|---|---|---|---|
| **WP4** Panel & samples | Pairs, drops, outcomes, controls, bins, scaling, FE ids | §7 | `build_panel(states, structure)` → C9; `pooled_scale(panel)` → C10; `make_risk_set(panel, risk, scale_params, params)` → C11 | WP1, WP2, WP3 |
