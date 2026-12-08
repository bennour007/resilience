# Brief WP0 — round 1
Agent: S1
Files you may write: `R/config.R`, `R/mock.R`, `handoffs/WP0-r1.md`. Nothing else.
plan.md sections: §2, §3.1 (implemented); §3.2, §3.3, §4.4 (for mock coverage only; copied verbatim below)
Functions to write (exact signatures, DIVISION.md §6):
- `make_params()` → named list per DIVISION.md §3
- `make_mock_patents(params, n_patents = 5000L, seed = params$seed)` → C0
Relevant decisions: D-01 (start round 2 from scratch on plan.md v1; no round-1 files exist to consult).
Log ID prefix: L-WP0-
Depends on (PASS): —
To address (round N > 1): —
Deliver: `handoffs/WP0-r1.md` (template in SWARM.md §7)

Read first: SWARM.md (all of it), LESSONS.md, decisions.md. Never run anything. Do not use MCP tools.

---

## plan.md — verbatim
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

---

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

---

## DIVISION.md — verbatim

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

## 4. Data contracts

Keys are unique. Types are exact. NA is forbidden unless stated.

**C0 `patents_raw`** — the input table, with raw column names per `params$cols`.

**C1 `patents_std`** — `patent` chr, `region` chr, `tech` chr, `year` int.

## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.

| WP | Scope | plan | Functions (exact signatures) | Depends on |
|---|---|---|---|---|
| **WP0** Foundations | Parameters; mock data covering every code path | §2, §3.1 | `make_params()`; `make_mock_patents(params, n_patents = 5000L, seed = params$seed)` → C0 | — |

**WP0 — mock data** must exercise every code path: multi-region and multi-class patents as full
cross products; some regions matching `drop_region_pattern`; several region prefixes; years
spanning several windows with incomplete windows at both ends; groups of technologies that
co-occur so that K = 0, 1 and ≥ 2 all occur; some present → undefined transitions. It is built for
coverage, not realism.

## Notes from the Planner (pointers only)
- C0 is the raw table with column names taken from `params$cols` (DIVISION.md §4 C0). `make_mock_patents()` must name its columns through `params$cols`, not hard-code them; its types should match C1 so that WP1 can standardise it.
- `make_params()` returns exactly the elements of DIVISION.md §3, with those names, types and values, and nothing else.
- Mock coverage (DIVISION.md §6, WP0 note) is a requirement. In your handoff, state for each listed code path how the mock data covers it.
