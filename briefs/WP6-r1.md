# Brief WP6 — round 1
Agent: S4
Files you may write: `R/models.R`, `handoffs/WP6-r1.md`. Nothing else.
plan.md sections: §9.1–9.6 (verbatim below); §7.3–7.6 for regressors
Functions to write: `fit_table1(risk_present)`; `fit_table2(risk_absent)`; `fit_h2(risk_present, risk_absent, decisions)`; `fit_ratios(risk_present, risk_absent)`; `fit_figure1(risk_present, params)` → C13
Input/Output contracts: C11, C12 (`decisions`), C13 (below). Read `R/samples.R` for exact C11 columns.
Relevant decisions: D-06 (terciles/quintiles assignment), D-08, D-09 (below)
Log ID prefix: L-WP6-
Depends on (PASS): WP5
Deliver: `handoffs/WP6-r1.md`

Read first: SWARM.md (all), LESSONS.md. Never run anything. File tools only; no MCP tools. The Planner runs the code on the mock and returns errors as a new round, so do not simulate fixest output in your head; list unverified calls instead.

## Notes from the Planner (pointers only)
- Regressors use the standardised columns (`spread_z`, `coh_z`; `omega_z` only in §9.5), raw `sigma` in column 6, `ell`, `h`; FE `fe_rw + fe_tw + omega_bin` (column 7: `omega_full_bin`); `cluster = ~ region + tech`.
- Samples: K ≥ 1 → `k_ge1`; K ≥ 2 → `k_ge2`. Column 7 uses the rows of column 5.
- `n_input` = rows passed to `feols`.
- H2: stack `lose` (D = 1, from `risk_present`) and `enter` (D = 0, from `risk_absent`) on the version's sample; scale by each outcome's mean over its stacked rows; FE combined with D as explicit character columns; Wald on the θ coefficients (`spread_z_x_D`, `coh_z_x_D`) from `coef()`/`vcov()`; `primary` = `decisions$h2_primary`.
- Figure 1: terciles of ω and quintiles within tercile per D-06 (`cut`, type 7); bins `bin_t{g}_q{q}`; `bins` tibble with `mean_x` = mean of the raw measure (Spread or coh) per bin.

## Decisions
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


## DIVISION.md
Keys are unique. Types are exact. NA is forbidden unless stated.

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
## 5. Packages

`dplyr`, `tidyr`, `purrr`, `readr`, `arrow`, `Matrix` (WP3 only), `fixest`, `ggplot2`, `targets`.
Nothing else without a decision in `decisions.md`.
| WP | Scope | plan | Functions | Depends on |
|---|---|---|---|---|
| **WP6** Models | Tables 1–2, H2 with Wald, ratios, Figure 1 models | §9.1–9.6 | `fit_table1(risk_present)`; `fit_table2(risk_absent)`; `fit_h2(risk_present, risk_absent, decisions)`; `fit_ratios(risk_present, risk_absent)`; `fit_figure1(risk_present, params)` → C13 | WP5 |

**WP6 — explicit columns.** All interactions (H2: `spread_z_x_D`, `coh_z_x_D`, `ell_d1`, `ell_d0`,
`h_d1`, `h_d0`; FE combined with D; Figure 1 bin dummies) are built as columns. Density bins enter
as a fixed-effect factor. The H2 Wald statistic is computed from `coef()` and `vcov()` of the fit
(plan §9.4). Means for H2 scaling are taken over the rows passed to `feols`.
