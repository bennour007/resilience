# Brief WP2 — round 1
Agent: S4
Files you may write: `R/measure.R`, `handoffs/WP2-r1.md`. Nothing else.
plan.md sections: §4 (verbatim below)
Functions to write: `fractional_counts(patents_clean)` → C4; `complete_grid(counts)` → C5; `assign_states(grid, params)` → C6
Input/Output contracts: C2, C4–C6, DIVISION §3 (below)
Relevant decisions: D-08 (below)
Log ID prefix: L-WP2-
Depends on (PASS): WP0
Deliver: `handoffs/WP2-r1.md`

Read first: SWARM.md (all), LESSONS.md, decisions.md. Never run anything. File tools only; no MCP tools. Do not read R/fixtures.R or scripts/check_fixtures.R (independence of WP8).

## Decisions
## D-08 — 2026-12-01
- Question: general guidance for future gaps.
- Decision: when in doubt, the simplest solution is preferred. (Gaps that can change results are still escalated; this guides the recommended option.)
- Affects: all WPs.
- Version: —


## plan.md
**Generic data.** The code never assumes real column names or codes. Four internal names are used
everywhere: `patent`, `region`, `tech`, `year` (plus `window`). In the intended application a
region is a NUTS2 region, a tech is an IPC 4-digit class, and the data are EPO patents (OECD
REGPAT). Code-specific rules (extra-regio codes, country prefixes, IPC sections) are parameters.
No real data exists yet; development uses mock data.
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
## §4 Measurement

### §4.1 Fractional counts

$$
w_p=\frac{1}{|R_p|\,|I_p|},\qquad n_{rit}=\sum_{p:\,t(y_p)=t}w_p\,\mathbb 1[r\in R_p]\,\mathbb 1[i\in I_p]
$$

$R_p$ and $I_p$ are the distinct regions and classes of patent $p$. Each patent adds exactly 1.

### §4.2 Active grid

$$
\mathcal R_t=\{r:\textstyle\sum_i n_{rit}>0\},\quad \mathcal I_t=\{i:\textstyle\sum_r n_{rit}>0\},\quad \text{Grid}_t=\mathcal R_t\times\mathcal I_t
$$

Zeros are filled only inside each window's grid, so every row and column total is positive.

### §4.3 RCA

With $N_{rt}=\sum_i n_{rit}$, $N_{it}=\sum_r n_{rit}$, $N_t=\sum_{r,i}n_{rit}$:

$$
\mathrm{RCA}_{rit}=\frac{n_{rit}/N_{rt}}{N_{it}/N_t}
$$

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

**C2 `patents_clean`** — C1 + `window` int. Key (`patent`, `region`, `tech`).
**C4 `counts`** — `region`, `tech`, `window`, `n` dbl (> 0). Key (`region`, `tech`, `window`).

**C5 `grid`** — C4 columns, zeros filled within each window's active regions × active techs; `n ≥ 0`.

**C6 `states`** — `region`, `tech`, `window`, `n` dbl, `rca` dbl (≥ 0), `state` chr ∈ {present,
intermediate, absent, undefined}, `M` int ∈ {0, 1}.
## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.
| WP | Scope | plan | Functions (exact signatures) | Depends on |
|---|---|---|---|---|
| **WP2** Measurement | Counts, grid, RCA, states | §4 | `fractional_counts(patents_clean)` → C4; `complete_grid(counts)` → C5; `assign_states(grid, params)` → C6 | WP0 |
