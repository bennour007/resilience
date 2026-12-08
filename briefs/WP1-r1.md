# Brief WP1 — round 1
Agent: S1
Files you may write: `R/load.R`, `handoffs/WP1-r1.md`. Nothing else.
plan.md sections: §3 (verbatim below)
Functions to write: `read_patents(path, params)` → C0; `standardise_columns(df, params)` → C1; `check_input(df)` → C1 or stop; `clean_patents(df, params)` → `list(data = C2, audit = C3)`
Input/Output contracts: C0–C3, DIVISION §3 (below)
Relevant decisions: D-03, D-08, D-10 (below)
Log ID prefix: L-WP1-
Depends on (PASS): WP0
Deliver: `handoffs/WP1-r1.md`

Read first: SWARM.md (all), LESSONS.md, decisions.md. Never run anything. File tools only; no MCP tools.

## Decisions
## D-03 — 2026-12-01
- Question: Q-02: source of $y_{\max}$ and of "first year in the data" (plan §3.2–3.3).
- Decision: both are taken from the data entering that cleaning step (i.e. after the preceding steps).
- Affects: plan §3.2, §3.3; WP1.
- Version: —

## D-08 — 2026-12-01
- Question: general guidance for future gaps.
- Decision: when in doubt, the simplest solution is preferred. (Gaps that can change results are still escalated; this guides the recommended option.)
- Affects: all WPs.
- Version: —

## D-10 — 2026-12-01
- Question: WP0 mock coverage (review WP0-r1 F1, F2; L-REV-01, L-REV-02).
- Decision: "every code path" (DIVISION §6) is read broadly. (1) Input may contain exact duplicate (patent, region, tech) rows; the §3.1 cross-product check is on distinct (region, tech) pairs per patent; the mock includes some duplicates. (2) The mock includes one region absent from some early interior windows and one tech absent from one interior window, so every §7.1 drop path and "region in t−1, cell not → h = 0" occur.
- Affects: plan §3.1, §3.2, §7.1; WP0, WP1.
- Version: —


## plan.md
**Generic data.** The code never assumes real column names or codes. Four internal names are used
everywhere: `patent`, `region`, `tech`, `year` (plus `window`). In the intended application a
region is a NUTS2 region, a tech is an IPC 4-digit class, and the data are EPO patents (OECD
REGPAT). Code-specific rules (extra-regio codes, country prefixes, IPC sections) are parameters.
No real data exists yet; development uses mock data.
## §3 Data

### §3.1 Input

One table, one row per patent × inventor region × technology class, with four columns mapped to:

| Internal name | Type | Meaning |
|---|---|---|
| `patent` | character | Patent identifier |
| `region` | character | Region of an inventor |
| `tech` | character | Technology class |
| `year` | integer | Year of the patent (priority or application: open, §14) |

Checks (after renaming): no missing values; `year` constant within `patent`; each patent's rows
form the full cross product of its regions and its classes.

### §3.2 Cleaning, in this order

1. Drop regions matching the extra-regio pattern.
2. Keep regions whose prefix is in `keep_prefixes` (all if empty).
3. Make rows distinct on (`patent`, `region`, `tech`).
4. Drop years $> y_{\max}-3$, with $y_{\max}$ the last year in the data.
5. Assign windows; drop incomplete windows (§3.3).

Each step's row counts go to the Gate 1 drop audit.

### §3.3 Windows

With anchor $a=2008$ and length $L=3$:

$$
t(y)=\left\lfloor\frac{y-a}{L}\right\rfloor,\qquad \text{window } t=\{a+Lt,\ \dots,\ a+Lt+L-1\}
$$

A window is kept only if all its years lie between the first year in the data and $y_{\max}-3$.
Window indices may be negative.

Why: pooling three years removes most count noise; anchoring on 2008 keeps the crisis years in one
window for a later extension.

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

**C0 `patents_raw`** — the input table, with raw column names per `params$cols`.

**C1 `patents_std`** — `patent` chr, `region` chr, `tech` chr, `year` int.

**C2 `patents_clean`** — C1 + `window` int. Key (`patent`, `region`, `tech`).

**C3 `clean_audit`** — `step` chr, `rows_before` int, `rows_after` int. Steps in order:
`drop_region_pattern`, `keep_prefixes`, `distinct`, `lag_trim`, `incomplete_windows`.
## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.
| WP | Scope | plan | Functions (exact signatures) | Depends on |
|---|---|---|---|---|
| **WP1** Input | Read, rename, check, clean, windows | §3 | `read_patents(path, params)` → C0; `standardise_columns(df, params)` → C1; `check_input(df)` → C1 or stop; `clean_patents(df, params)` → `list(data = C2, audit = C3)` | WP0 |

## Notes from the Planner
- Reviewer note L-REV-01 (D-10): the §3.1 cross-product check is on distinct (region, tech) pairs per patent; duplicates are valid input and are removed in cleaning step 3.
