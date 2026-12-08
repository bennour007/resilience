# Link structure and the survival of regional specialisations — plan v1

Locked 2026-12-01. This file is the single source of truth. Every code block cites a section of
this file (`# plan §x.y`). Only the user changes it; any change is recorded in `decisions.md` and
raises the version number.

**Generic data.** The code never assumes real column names or codes. Four internal names are used
everywhere: `patent`, `region`, `tech`, `year` (plus `window`). In the intended application a
region is a NUTS2 region, a tech is an IPC 4-digit class, and the data are EPO patents (OECD
REGPAT). Code-specific rules (extra-regio codes, country prefixes, IPC sections) are parameters.
No real data exists yet; development uses mock data.

---

## §1 Questions and hypotheses

Relatedness density measures *how much* of a technology's related neighbourhood a region holds.
It does not say how that support is *arranged*: two regions with the same density can support a
technology through a few tightly interlinked supporters or through many supporters from separate
parts of the technology space.

**Q1 (survival).** At the same relatedness density, does the arrangement of a technology's
supporting links in a region predict whether an existing specialisation is kept or lost?

**Q2 (asymmetry).** Does the arrangement matter differently for keeping a specialisation than for
gaining one?

**H1 — spread support protects.** Many independent supporters cushion shocks. In the primary test
(§9.2, column 5, outcome `exit`): $\beta_S<0$ and $\beta_C>0$.

**H1′ — clustered support protects.** Tight clusters reflect deep shared capabilities; spread-out
links are shallow. Prediction: $\beta_S>0$ and $\beta_C<0$.

A mixed result (e.g. both negative) means more supporters help but redundancy among them does not
hurt.

**H2 — asymmetry.** Arrangement affects gaining and keeping differently: $\theta\neq 0$ in the
stacked test (§9.4). Motivation: gaining a specialisation means assembling capabilities (which may
favour tight clusters); keeping it means withstanding shocks (which may favour spread support).

---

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

---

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

---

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

---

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

---

## §9 Gate 2 — models

### §9.1 Conventions

All models: `fixest::feols`, fixed effects `fe_rw + fe_tw` (+ density bins as a fixed-effect
factor), `cluster = ~ region + tech`, `fixest` defaults otherwise. For each model, report
`nobs` and `nobs_removed` = rows passed in − `nobs(model)`. Interactions are built as explicit
columns, not formula operators, so coefficient names are fixed.

Base equation:

$$
y=f(\omega)+\beta_S\,\mathrm{Spread}+\beta_C\,\mathrm{coh}+\gamma_1\ell+\gamma_2h+\alpha_{rt}+\delta_{it}+\varepsilon
$$

### §9.2 Table 1 — survival (present risk set)

Outcomes `exit` (primary) and `lose`; columns:

| Col | Regressors beyond $f(\omega)$, ℓ, h, FE | Sample |
|---|---|---|
| 1 | — | all eligible |
| 2 | Spread | K ≥ 1 |
| 3 | Spread | K ≥ 2 |
| 4 | coh | K ≥ 2 |
| **5** | **Spread + coh** | **K ≥ 2** |
| 6 | (5) + σ | K ≥ 2 |
| 7 | (5) with $f(\omega^{\text{full}})$ instead of $f(\omega)$ | rows of (5) |
| 5b | (5) with outcome `exit_bound` | K ≥ 2 |

**Primary H1 test: column 5, `exit`.** Column 6 asks whether cohesion is only "same broad field";
column 7 whether results depend on pruning.

### §9.3 Table 2 — entry (absent risk set)

Columns 1–5 with outcome `enter`.

### §9.4 H2 — stacked test

Stack the `lose` sample (D = 1) and the `enter` sample (D = 0). Scale each outcome by its mean on
its rows in the stack, and flip the sign of `lose`:

$$
\tilde y=\begin{cases}-y^{lose}/\bar y^{lose}&D=1\\ \ \ y^{enter}/\bar y^{enter}&D=0\end{cases}
$$

$$
\tilde y=x^\top\beta+(D\,x)^\top\theta+\gamma_{1}\ell D+\gamma_{2}\ell(1-D)+\gamma_3hD+\gamma_4h(1-D)+\text{FE}_{D}+\varepsilon
$$

$\text{FE}_D$: `fe_rw`, `fe_tw` and the density bin, each combined with D. β is the proportional
effect on entry; β + θ the proportional effect on avoiding collapse. $H_0:\theta=0$ means structure
raises the chance of gaining a specialisation by the same percentage as it lowers the chance of
losing one.

- **H2-Joint:** $x=(\mathrm{Spread},\mathrm{coh})$, K ≥ 2.
- **H2-Spread:** $x=\mathrm{Spread}$, K ≥ 1.

Wald statistic from the clustered covariance: $W=\hat\theta^\top\hat V_\theta^{-1}\hat\theta\sim\chi^2_k$
($k$ = 2 or 1). R2 decides which is primary. H2 uses `lose` vs `enter` because both are two-step
moves on the state ladder.

### §9.5 Structure-to-density ratios (descriptive)

Column 5 for `lose` and for `enter`, with standardised linear ω instead of $f(\omega)$:
$\rho_S=\beta_S/\beta_\omega$, $\rho_C=\beta_C/\beta_\omega$. No inference.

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

---

## §10 How it connects

```
patents (patent, region, tech, year)
  → clean, trim, windows                              what counts as data
  → fractional counts → active grid → RCA             relative specialisation
  → states (dead band + floor) → M                    what counts as a capability
  → C, u → τ_t → leave-r-out φ⁻ → φ̃                   what counts as related, for r
  → ω, ω_full, ω_tail, K, Spread, coh, σ              how much support, how it is arranged
  → transitions t → t+1, controls at t                what happened next
  → Gate 1 (diagnostics, rules)                       can the data answer this?
  → LPM with region×window and tech×window FE         same region, same window, same density
  → β_S, β_C (Q1), θ (Q2), Figure 1
```

Three design points hold it together: leave-region-out keeps a region's own outcome out of its
regressors; one pruned neighbourhood feeds ω, Spread and coh; fixed effects plus density bins
leave only differences in arrangement for β_S and β_C.

---

## §11 Pipeline and run order

The pipeline is built with `targets` as specified in `DIVISION.md`. No agent runs code; the user
runs everything, in this order:

1. `scripts/check_fixtures.R` — hand-computed fixtures vs the code.
2. Mock-data run up to Gate 1: `tar_make(names = gate1)`; read the diagnostics; apply R2.
3. Full mock-data run: `tar_make()`.
4. Real data, once available: set `use_mock = FALSE`, the input path and `keep_prefixes`.

---

## §12 Out of scope (v1)

NUTS harmonisation; intermediate as a risk set (recovery); spells and hazard models; crisis and
complexity interactions; spatial spillovers; directed links (Eco Space); nonlinear estimators;
statistically validated links; grids of $q$ and $c_{\min}$; 5-year windows; NUTS3; splitting Spread
into count and evenness; permutation placebo; unit-test suites.

---

## §13 Assumptions and what they imply

**Data**
1. Inventor location is where the capability is; commuting inventors and multi-site firms blur it.
2. EPO filings lean towards high-value, export-oriented inventions.
3. Region codes are not harmonised over time: a recoded region looks new; the missing-cell rules
   drop its first window instead of creating fake transitions.
4. Patents are split equally across regions: a region with 3 of 4 inventors gets 1/2.
5. A 3-year trim is assumed to remove the filing lag; D1–D2 will show a spike of exits in the last
   window if it does not.

**Measurement**
6. RCA is relative: a region can lose RCA because others grew. Tech × window FE absorb Europe-wide
   trends, not shifts specific to some regions.
7. $c_{\min}=3$ favours large regions, which reach "present" more often.
8. The dead band protects `lose` and `enter`, not `exit` (handled by ℓ, checked by D3).
9. Anchoring windows on 2008 drops incomplete windows at both ends.

**Space and structure**
10. Co-specialisation is read as shared capabilities; it can also reflect common causes.
11. One global quantile threshold favours common technologies.
12. The space is built from the same window, so part of a change in structure is the space changing.
13. Only present technologies support; support is understated in declining regions.
14. Spread combines count and evenness and cannot say which matters.
15. coh needs K ≥ 2, so cohesion results describe technologies with at least two strong supporters.

**Sample and outcomes**
16. Undefined at t+1 is never dropped; `exit` coded 1 vs 0 gives bounds.
17. A non-present previous state gives h = 0, so small previous specialisations count as recent
    entrants.
18. The first window, missing cells and rows without strong neighbours are dropped (audited).
19. No recovery results: intermediate at t is not a risk set.

**Estimation**
20. LPM coefficients on rare outcomes are meaningful only relative to base rates (hence H2 scaling).
21. With few windows and no spatial clustering, standard errors may be somewhat too small.
22. Pooled standardisation is dominated by the larger absent risk set: one SD mostly reflects
    variation among absent cells.
23. Density bins differ by risk set, so a bin means different density ranges in Tables 1 and 2.
24. Many columns are reported; the primary test is fixed in advance (column 5, `exit`).

**H2 and interpretation**
25. H2's null (equal proportional effects, sign aligned) is a choice; ratios are reported as a
    second view.
26. The entry side is noisier: scaling a rarer outcome raises its variance.
27. Results are associations: the design rules out region-wide and Europe-wide technology shocks,
    not shocks to a region's particular group of technologies.

---

## §14 Open items (to be decided by the user)

1. Whether `year` is the priority or the application year.
2. The `keep_prefixes` list, once real data exists (built from prefixes present in the data).
3. The storage format for lists, depending on installed packages (`qs2`, `qs`, `rds`).

## Reference

O'Clery, N., Yıldırım, M. A. & Hausmann, R. (2021). Productive ecosystems and the arrow of
development. *Nature Communications*, 12, 1479.
