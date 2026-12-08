# Working Paper v1 Closing Follow-Up: Continuous Cohesion × Density Test

**Pre-Run Lock Reference:** `decisions.md` (`2026-12-07 — Working Paper v1 Closing Follow-Up (Pre-Run Lock)`)

## 1. Sample, Conventions, and `omega_z` Support Check

- **Pipeline Conventions Matched (`writing/report/summary.qmd` Section 7):**
  - Input target: `risk_present` filtered to `K >= 2` (`d5x`), no missing `exit`, `coh_z`, `spread_z`, or `omega`.
  - `omega_b50`: `dplyr::ntile(omega, 50L)` computed **after** filtering to `K >= 2` (matching `d5x` in `writing/report/summary.qmd`).
  - `omega_z` source: Pre-existing in risk_present (from pooled scale_params across eligible present + absent cells).
  - Fixed effects & clustering: `fe_rw + fe_tw + omega_b50` (`:`-joined region×window and tech×window IDs from `risk_present`), two-way clustered by `region` and `tech`.
- **Input Sample (`d5x`, `K >= 2`):** $N_{\text{input}} = 72,787$
- **FE Singletons Dropped by `fixest`:** 52 (0.07%)
- **Estimation Sample:** $N = 72,735$
- **Baseline `exit` Rate (post-singleton estimation sample):** 0.3501 (**35.01%**)
- **Pooled Standardization Constants (`scale_params`):**
  - `omega`: $\mu_{\omega} = 0.037070$, $\sigma_{\omega} = 0.089092$
  - `coh`: $\sigma_{\text{coh}} = 0.105429$; `spread`: $\sigma_{\text{spread}} = 1.287134$

### `omega_z` and Raw `omega` Distribution on Estimation Sample

| Sample / Variable | Mean | SD | Min | 5th Pct | Median | 95th Pct | Max |
|---|---:|---:|---:|---:|---:|---:|---:|
| `omega_z` on `d5x` ($N = 72,787$) | +2.6098 | 1.4706 | -0.3214 | +0.2734 | +2.5645 | +5.0710 | +10.8083 |
| `omega_z` on estimation sample ($N = 72,735$) | +2.6110 | 1.4696 | -0.3214 | +0.2758 | +2.5655 | +5.0708 | +10.8083 |
| Raw `omega` on estimation sample ($N = 72,735$) | 0.2697 | 0.1309 | 0.0084 | 0.0616 | 0.2656 | 0.4888 | 1.0000 |

- **Evaluation points (`omega_z` = `-1`, `0`, `+1`) mapped to raw $\omega = \mu_{\omega} + z \cdot \sigma_{\omega}$:** `-1 SD` $\rightarrow \omega = -0.0520$ (outside observed support [min omega_z = -0.3214, min raw omega = 0.0084]), `0 SD` $\rightarrow \omega = 0.0371$ (inside observed support), `+1 SD` $\rightarrow \omega = 0.1262$ (inside observed support).

## 2. Locked Model Coefficient Table

**Specification:** `exit ~ coh_z + spread_z + coh_z:omega_z + spread_z:omega_z + ell + h | fe_rw + fe_tw + omega_b50` (two-way clustered SEs: `region` and `tech`).

| Term | Estimate | Std. Error | 95% CI | p-value (two-sided) | Effect (pp) | % of Baseline Exit |
|---|---:|---:|---:|---:|---:|---:|
| `coh_z` | -0.0112 | 0.0054 | [-0.0217, -0.0007] | 0.0374 | -1.12 pp | -3.2% |
| `spread_z` | +0.2541 | 0.0282 | [0.1989, 0.3092] | < 0.001 | +25.41 pp | +72.6% |
| `coh_z:omega_z` | +0.0131 | 0.0027 | [0.0077, 0.0185] | < 0.001 | +1.31 pp | +3.7% |
| `spread_z:omega_z` | -0.0310 | 0.0043 | [-0.0394, -0.0226] | < 0.001 | -3.10 pp | -8.9% |
| `ell` | -0.2332 | 0.0047 | [-0.2424, -0.2239] | < 0.001 | -23.32 pp | -66.6% |
| `h` | -0.1859 | 0.0055 | [-0.1966, -0.1752] | < 0.001 | -18.59 pp | -53.1% |

## 3. Implied Coherence Slopes Across Density (`omega_z`) & Benchmark Scale

| Density Evaluation Point | Raw $\omega$ | Support Check | Implied `coh_z` Slope | Std. Error | 95% CI (Slope) | p-value | Magnitude (pp) [95% CI] | % of Baseline Exit |
|---|---:|---|---:|---:|---:|---:|---:|---:|
| -1 SD (`omega_z = -1`) | -0.0520 | No (below min) | -0.0242 | 0.0071 | [-0.0382, -0.0103] | < 0.001 | -2.42 pp [-3.82, -1.03] | -6.9% |
| 0 SD (`omega_z = 0`) | 0.0371 | Yes (in support) | -0.0112 | 0.0054 | [-0.0217, -0.0007] | 0.0374 | -1.12 pp [-2.17, -0.07] | -3.2% |
| +1 SD (`omega_z = +1`) | 0.1262 | Yes (in support) | +0.0019 | 0.0047 | [-0.0072, 0.0111] | 0.6786 | +0.19 pp [-0.72, +1.11] | +0.6% |

- **Benchmark Scale — Incumbency (`h`, present at $t-1$):** `-0.1859` (**-18.59 pp**, 95% CI `[-19.66, -17.52]` pp, $p < 0.001$, **-53.1%** of baseline exit rate).

## 4. Pre-Committed Mechanical Verdict

- **Verdict:** **Support (Symmetrical Density-Dependent Crowding)**
- **Primary Test (`coh_z:omega_z > 0`):** Estimate = `+0.0131` (`+1.31 pp` per pooled SD of cohesion per pooled SD of density), 95% CI `[0.0077, 0.0185]`, two-sided $p < 0.001$.
- **Rule Application:** `coh_z:omega_z > 0` at the 5% level with a positive coherence slope at `+1` SD of `omega_z` and a statistically significant negative coherence slope at `-1` SD of `omega_z`.
