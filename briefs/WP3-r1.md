# Brief WP3 — round 1
Agent: S5
Files you may write: `R/space.R`, `R/structure.R`, `handoffs/WP3-r1.md`. Nothing else.
plan.md sections: §5, §6 (verbatim below; §4.4–4.5 for M)
Functions to write: `build_space(states, window_id, params)` → C7; `structure_region(space, r_index)` → C8 rows of one region; `structure_window(space)` → C8
Input/Output contracts: C6, C7, C8, DIVISION §3 (below)
Relevant decisions: D-04, D-08 (below)
Log ID prefix: L-WP3-
Depends on (PASS): WP0
Deliver: `handoffs/WP3-r1.md`

Read first: SWARM.md (all), LESSONS.md, decisions.md. Never run anything. File tools only; no MCP tools. Do not read R/fixtures.R or scripts/check_fixtures.R (independence of WP8).

## Decisions
## D-04 — 2026-12-01
- Question: Q-03: zero denominator in the full-sample Φ (plan §5.2).
- Decision: Φ_ij = 0 where max(u_i, u_j) = 0, as in §5.3.
- Affects: plan §5.2; WP3, WP8.
- Version: —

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
## §5 Technology space

### §5.1 Full-sample counts (once per window)

$$
C=M^\top M,\qquad u=M^\top\mathbf 1
$$

$C_{ij}$: regions specialised in both $i$ and $j$. $u_i$: regions specialised in $i$.

### §5.2 Full-sample proximity and link threshold

$$
\Phi_{ij}=\frac{C_{ij}}{\max(u_i,u_j)},\qquad \Phi_{ii}=0,\qquad
\tau_t=Q_{0.75}\{\Phi_{ij}:\ i<j,\ \Phi_{ij}>0\}
$$

One threshold per window, without leave-out, so every region faces the same bar.

### §5.3 Leave region r out

$$
C^{-}=C-m_r m_r^\top,\qquad u^{-}=u-m_r,\qquad
\phi^{-}_{ij}=\frac{C^{-}_{ij}}{\max(u^{-}_i,u^{-}_j)},\qquad \phi^{-}_{ii}=0
$$

$\phi^{-}_{ij}=0$ where the denominator is 0. Why: region $r$ must not create the links used to
predict its own survival.

### §5.4 Pruning

$$
\tilde\phi_{ij}=\phi^{-}_{ij}\,\mathbb 1[\phi^{-}_{ij}\ge\tau_t]
$$

Why: with hundreds of regions, almost any two technologies co-specialise somewhere by chance.

---

## §6 Structure measures (region r, technology i, window t)

Computed for **every** cell of $\text{Grid}_t$.

### §6.1 Densities

$$
\omega=\frac{\sum_j\tilde\phi_{ij}m_{j}}{\sum_j\tilde\phi_{ij}},\qquad
\omega^{\text{full}}=\frac{\sum_j\phi^{-}_{ij}m_{j}}{\sum_j\phi^{-}_{ij}},\qquad
\omega^{\text{tail}}=\frac{\sum_j(\phi^{-}_{ij}-\tilde\phi_{ij})m_{j}}{\sum_j(\phi^{-}_{ij}-\tilde\phi_{ij})}
$$

- $\omega$: share of $i$'s strong neighbourhood the region holds (the level control).
- $\omega^{\text{full}}$: unpruned density (robustness column).
- $\omega^{\text{tail}}$: density in sub-threshold links (Gate 1 check).

Each is NA where its denominator is 0.

### §6.2 Supporters

$$
S=\{j\ne i:\ m_j=1,\ \tilde\phi_{ij}>0\},\qquad K=|S|
$$

$\omega=0$ exactly when $K=0$.

### §6.3 Spread (K ≥ 1)

$$
p_{ij}=\frac{\tilde\phi_{ij}m_j}{\sum_k\tilde\phi_{ik}m_k},\qquad
\mathrm{HHI}=\sum_j p_{ij}^2,\qquad
\mathrm{Spread}=-\log\mathrm{HHI}=\log N^{\text{eff}}
$$

0 with one supporter, $\log K$ with $K$ equal supporters: it combines how many and how evenly.

### §6.4 Cohesion (K ≥ 2)

$$
\mathrm{coh}=\frac{\sum_{j\ne k}p_{ij}p_{ik}\tilde\phi_{jk}}{\sum_{j\ne k}p_{ij}p_{ik}}=\frac{p_i^\top\tilde\Phi p_i}{1-\mathrm{HHI}}\in[0,1]
$$

Weighted average relatedness among $i$'s supporters: high = one tight cluster; low = $i$ bridges
separate domains.

### §6.5 Same-section share (K ≥ 1)

$$
\sigma=\sum_j p_{ij}\,\mathbb 1[\text{sec}(j)=\text{sec}(i)]
$$

$\text{sec}$ = first `section_chars` characters of `tech`. Used only in the mechanism column.

### §6.6 Computation (one window, one region, all technologies at once)

1. $C^{-}=C-mm^\top$; $u^{-}=u-m$.
2. $\Phi^{-}_{ij}=C^{-}_{ij}/\max(u^-_i,u^-_j)$; diagonal 0; 0 where the denominator is 0.
3. $\omega^{\text{full}}=\Phi^{-}m/\text{rowSums}(\Phi^{-})$.
4. $\tilde\Phi=\Phi^{-}\circ\mathbb 1[\Phi^{-}\ge\tau_t]$; $T=\Phi^{-}-\tilde\Phi$;
   $\omega^{\text{tail}}=Tm/\text{rowSums}(T)$.
5. $W=\tilde\Phi\circ(\mathbf 1m^\top)$; $\omega=\text{rowSums}(W)/\text{rowSums}(\tilde\Phi)$;
   $K=\text{rowSums}(W>0)$.
6. $P=W/\text{rowSums}(W)$, then rows with $K=0$ set to 0; $\mathrm{HHI}=\text{rowSums}(P\circ P)$;
   $\mathrm{Spread}=-\log\mathrm{HHI}$ (NA if $K=0$).
7. $\mathrm{coh}=\text{rowSums}((P\tilde\Phi)\circ P)/(1-\mathrm{HHI})$ (NA if $K<2$).
8. $\sigma=\text{rowSums}(P\circ\Sigma)$, $\Sigma_{ij}=\mathbb 1[\text{sec}_i=\text{sec}_j]$ (NA if $K=0$).

Per region: dense base matrices of size $I\times I$, discarded after use. Expensive checks run once
per window, never inside the region loop.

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
## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.
| WP | Scope | plan | Functions (exact signatures) | Depends on |
|---|---|---|---|---|
| **WP3** Space & structure | Matrices, threshold, leave-one-out, measures | §5, §6 | `build_space(states, window_id, params)` → C7; `structure_region(space, r_index)` → C8 rows of one region; `structure_window(space)` → C8 | WP0 |

**WP3 — performance.** `structure_region()` uses dense base matrices for the I × I per-region
computation and only cheap checks (plan §6.6). `structure_window()` loops over regions with
`purrr::map()` and runs the full checks once.
