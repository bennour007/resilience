# Brief WP8 — round 1
Agent: S3 (restart; see D-11)
Files you may write: `R/fixtures.R`, `scripts/check_fixtures.R`, `handoffs/WP8-r1.md`. Nothing else.
plan.md sections: §4, §5, §6, §11 (verbatim below)
Functions to write (exact signatures, DIVISION.md §6): `fixture_patents()` + `expected_measure()`; `fixture_space()` + `expected_structure()`; `scripts/check_fixtures.R`
Functions your fixtures check (written by other WPs; you do NOT write them, and you must not read any R/measure.R, R/space.R, R/structure.R if they exist):
- WP2: `fractional_counts(patents_clean)` → C4; `complete_grid(counts)` → C5; `assign_states(grid, params)` → C6
- WP3: `build_space(states, window_id, params)` → C7; `structure_region(space, r_index)` → C8 rows of one region; `structure_window(space)` → C8
- Parameters come from `make_params()` (WP0, `R/config.R`, contract DIVISION.md §3, copied below).
Relevant decisions: D-11 (smaller fixtures allowed; simple fractions; write incrementally); D-01; D-02 (`Matrix` allowed in `R/fixtures.R` solely to build C7's `M`); D-04 (full-sample Φ = 0 where max(u_i, u_j) = 0); D-08 (when in doubt, the simplest solution). Text below.
Log ID prefix: L-WP8-
Depends on (PASS): WP0 (wave A starts WP0 and WP8 in parallel, DIVISION §7). Use only the `make_params()` contract in DIVISION §3, not WP0's code.
To address (round N > 1): —
Deliver: `handoffs/WP8-r1.md` (template in SWARM.md §7)

Read first: SWARM.md (all of it), LESSONS.md, decisions.md. Never run anything. Do not use MCP tools.

## Decisions — verbatim
## D-02 — 2026-12-01
- Question: Q-01 (STATUS.md): WP8 needs C7 `M` as `Matrix::dgCMatrix`, but `Matrix` is "WP3 only".
- Decision: `Matrix` is allowed in `R/fixtures.R`, solely to build C7's `M`.
- Affects: DIVISION §5, §4 C7; WP8.
- Version: —

## D-03 — 2026-12-01
- Question: Q-02: source of $y_{\max}$ and of "first year in the data" (plan §3.2–3.3).
- Decision: both are taken from the data entering that cleaning step (i.e. after the preceding steps).
- Affects: plan §3.2, §3.3; WP1.
- Version: —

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


---

## plan.md — verbatim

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

---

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

## §11 Pipeline and run order

The pipeline is built with `targets` as specified in `DIVISION.md`. No agent runs code; the user
runs everything, in this order:

1. `scripts/check_fixtures.R` — hand-computed fixtures vs the code.
2. Mock-data run up to Gate 1: `tar_make(names = gate1)`; read the diagnostics; apply R2.
3. Full mock-data run: `tar_make()`.
4. Real data, once available: set `use_mock = FALSE`, the input path and `keep_prefixes`.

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

## 4. Data contracts (excerpt)

Keys are unique. Types are exact. NA is forbidden unless stated.


**C2 `patents_clean`** — C1 + `window` int. Key (`patent`, `region`, `tech`).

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

## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.

| WP | Scope | plan | Functions (exact signatures) | Depends on |
|---|---|---|---|---|
| **WP2** Measurement | Counts, grid, RCA, states | §4 | `fractional_counts(patents_clean)` → C4; `complete_grid(counts)` → C5; `assign_states(grid, params)` → C6 | WP0 |
| **WP3** Space & structure | Matrices, threshold, leave-one-out, measures | §5, §6 | `build_space(states, window_id, params)` → C7; `structure_region(space, r_index)` → C8 rows of one region; `structure_window(space)` → C8 | WP0 |
| **WP8** Fixtures (independent) | Hand-computed check cases; a check script for the user | §4–§6, §11 | `fixture_patents()` + `expected_measure()`; `fixture_space()` + `expected_structure()`; `scripts/check_fixtures.R` | WP0 |

**WP3 — performance.** `structure_region()` uses dense base matrices for the I × I per-region
computation and only cheap checks (plan §6.6). `structure_window()` loops over regions with
`purrr::map()` and runs the full checks once.

**WP8 — independence.** Written by an agent who does not write WP2 or WP3. Fixtures are tiny
(about 5 regions × 6 techs × 2 windows); the structure fixture starts from a hand-built C7 list so
the arithmetic stays checkable. Expected values are computed by hand, with the arithmetic shown in
comments. The check script compares with `all.equal()` and prints PASS or FAIL per item.

## Notes from the Planner (pointers only)
- `fractional_counts()` takes C2 (`patents_clean`, with `window`), so `fixture_patents()` returns a C2 table.
- Coverage: the fixtures must exercise §4 (counts, grid, RCA, all four states including the n < c_min floor), §5 (C, u, Φ, τ; checked through `build_space()` on fixture states) and §6 (ω, ω_full, ω_tail, K = 0, 1, ≥ 2, Spread, coh, σ, NA rules). How you split this between the two fixture pairs is your choice; record it under "Choices".
- The check script loads the project's R files itself; it must not depend on `targets`.

---

## Fixture design fixed by the Planner (D-15) — use it, do not redesign

Files do not exist yet: `R/fixtures.R` and `scripts/` are absent. Create them.

**Order of work (save after each step):** (1) `R/fixtures.R` with all inputs and empty expected skeletons; (2) fill §4 expected; (3) fill §5 expected; (4) fill §6 expected; (5) `scripts/check_fixtures.R`; (6) handoff.

### Pair 1 — §4: `fixture_patents()` (C2) + `expected_measure()` (C4, C5, C6)
Window 0 (years 2008–2010), regions `XA11`, `XB11`, `XC11`, techs `A01`, `A02`, `B01`. Single-region single-tech patents, counts:

| region | A01 | A02 | B01 |
|---|---|---|---|
| XA11 | 4 | 0 | 0 |
| XB11 | 0 | 2 | 2 |
| XC11 | 2 | 1 | 5 |

plus one patent with regions {XA11, XB11} × techs {A01, A02} (weight 1/4 per cell, tests §4.1).
Window 1 (2011–2013): regions `XA11`, `XB11` only, techs `A01`, `B01` only, a few integer counts of your choice (tests that the grid is per window: `XC11` and `A02` must be absent from window 1's grid).
Compute n, N's, RCA and states by hand. Expected coverage in window 0: present (n ≥ 3, RCA > 1), undefined (n < 3, RCA > 1), intermediate, absent (zero-filled cell). Check no RCA lands exactly on 1 or 0.1 (D-12); if one does, change a single count by 1.

### Pair 2 — §5/§6: `fixture_space()` (C7) + `expected_structure()` (C8)
Regions r1–r4 (`XA11`, `XA21`, `XB11`, `XB21`), techs `A01`, `A02`, `B01`, `B02` (sections A, A, B, B).

| M | A01 | A02 | B01 | B02 |
|---|---|---|---|---|
| r1 | 1 | 1 | 1 | 0 |
| r2 | 1 | 1 | 0 | 0 |
| r3 | 1 | 0 | 1 | 1 |
| r4 | 0 | 1 | 1 | 1 |

Planner's arithmetic (verify): u = (3, 3, 3, 2); off-diagonal C: A01–A02 2, A01–B01 2, A01–B02 1, A02–B01 2, A02–B02 1, B01–B02 2; Φ = 2/3, 2/3, 1/3, 2/3, 1/3, 2/3; τ from build_space (type 7, q = 0.75, positives [1/3, 1/3, 2/3, 2/3, 2/3, 2/3]) = 2/3.
- **§5 check:** build a C6 `states` table for one window whose present cells give this M (any n/rca consistent with state `present`/`absent`), call `build_space()`, compare `C`, `u`, `Phi`, `tau`, `section_eq`.
- **§6 check:** `fixture_space()` is this C7 but with `tau = 0.6` set by hand (so pruning keeps φ⁻ ≥ 0.6). Planner's worked examples (verify, then compute all 16 cells):
  - r1: φ⁻ = 0.5 everywhere except B01–B02 = 1. A01: no strong neighbours → ω NA, K = 0. B01: only B02 (absent) → ω = 0, K = 0. B02: only B01 (present) → ω = 1, K = 1, Spread = 0, coh NA, σ = 1; ω_full = 1; ω_tail = 1.
  - r2: φ⁻ A01–A02 .5, A01–B01 2/3, A01–B02 .5, A02–B01 2/3, A02–B02 .5, B01–B02 2/3. B01: strong A01, A02 (present), B02 (absent) → K = 2, P = (.5, .5), HHI = .5, Spread = log 2, coh = 0 (A01–A02 pruned), σ = 0. B02: only B01 (absent) → K = 0, ω = 0.
