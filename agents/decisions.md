# Decisions

Only the Planner writes this file, recording decisions taken by the user. A decision is recorded
here before any brief relies on it. Decisions that change the design also require a new version of
`plan.md` or `DIVISION.md`.

## Entry format

```
## D-nn — YYYY-MM-DD
- Question: <what was open; link to Q-nn in STATUS.md or L-… in log.md>
- Decision: <what the user decided>
- Affects: <plan §, DIVISION §, WPs>
- Version: <plan.md / DIVISION.md version after the change, if any>
```

## Entries

## D-01 — 2026-12-01
- Question: how to start the coding round.
- Decision: start round 2 from scratch on `plan.md` v1 and `DIVISION.md`; round 1 files move to
  `archive/round1/` and are not instructions for any agent.
- Affects: all WPs.
- Version: plan.md v1.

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

## D-07 — 2026-12-01
- Question: Q-06: denominator of D3 (plan §8.1).
- Decision: all eligible present rows.
- Affects: plan §8.1 D3; WP5.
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

## D-11 — 2026-12-01
- Question: WP8 round 1 stalled (no files after a long run).
- Decision: restart WP8 with a new agent S3 (S2 retired; S3 must never take WP2 or WP3). Fixtures may be smaller than "about 5 × 6 × 2" as long as every path in the WP8 brief's coverage note is hit; choose counts that give simple fractions. Write files incrementally.
- Affects: DIVISION §6 WP8 note; WP8.
- Version: —

## D-12 — 2026-12-01
- Question: L-WP2-01: tolerance in state threshold comparisons (plan §4.4).
- Decision: plain comparisons as written in the plan, no tolerance (D-08). Fixtures avoid values exactly on a threshold.
- Affects: plan §4.4; WP2, WP8.
- Version: —

## D-13 — 2026-12-01
- Question: L-WP3-01: τ when a window has no positive upper-triangle proximity (plan §5.2).
- Decision: accept τ = Inf (no link survives; ω NA, K = 0). Edge case only; D-08.
- Affects: plan §5.2; WP3.
- Version: —

## D-14 — 2026-12-01
- Question: L-REV-03: fractional weights use regions remaining after cleaning (extra-regio drop, keep_prefixes).
- Decision: keep the plan's reading (count on `patents_clean`, each patent adds exactly 1; plan §3.2, §4.1). Accepted as a known property (dropped co-inventor regions shift weight to kept regions).
- Affects: plan §4.1; WP2.
- Version: —

## D-15 — 2026-12-01
- Question: WP8 stalled twice in silent design (S3 report: searching for one fixture covering everything).
- Decision: the Planner fixes the fixture design in the brief (two pairs: §4 patent fixture; §5/§6 hand-built C7 with given M and a hand-set τ = 0.6). The agent writes files part by part. `fixture_space()`'s τ is set by hand, not derived; `build_space()` is checked separately on states giving the same M.
- Affects: DIVISION §6 WP8 note; WP8.
- Version: —

## D-16 — 2026-12-01
- Question: L-REV-05 / WP3-r1 F1: coh and σ may exceed 1 by floating-point rounding.
- Decision: no clamp; values stay as computed. The C8 range check in `structure_window()` allows a tolerance: `coh`, `sigma`, `omega*` ≤ 1 + 1e-9 (and ≥ −1e-9 where bounded below by 0). Addendum: the same −1e-9 tolerance applies to `spread ≥ 0`.
- Affects: plan §6.4–6.5; DIVISION §4 C8 checks; WP3.
- Version: —

## D-17 — 2026-12-01
- Question: review WP8-r1 F1, F2, F4.
- Decision: (1) add one structure item: same `fixture_space()` with τ set by hand to 0.4, checked with `structure_region(space, 1)` on r1 (tests coh > 0, unequal weights). (2) `fixture_space()` carries no dimnames (C7 does not specify them; matches `build_space()`). (3) Exact integer n = 3 at c_min in window 1 is accepted: D-12 excludes only values that land on a threshold through floating-point arithmetic.
- Affects: WP8; DIVISION §4 C7.
- Version: —

## D-18 — 2026-12-01
- Question: who runs code.
- Decision: the Planner (main session) alone may run R scripts and tests and orders next steps; swarm agents and the Reviewer still never run anything. Small tasks may use haiku (high) or sonnet (medium). When usage becomes critical, the Planner wraps up and leaves handover instructions in STATUS.md.
- Affects: PLANNER §0.2, §7; README rule 2.
- Version: —

## D-19 — 2026-12-01
- Question: installed packages (checked by the Planner): `arrow` is NOT installed; `qs2` 0.2.1 is; `qs` is not. Open item plan §14.3.
- Decision: `store_format = "qs2"` (WP0 config change when WP7 starts). Targets store tables with `params$store_format` as well (no parquet) while `arrow` is absent; parquet input (`read_patents`) is needed only for real data, at which point `arrow` must be installed by the user.
- Affects: plan §2 storage, §14.3; DIVISION §3 `store_format`, §6 WP7 note; WP0, WP7.
- Version: —

## D-20 — 2026-12-01
- Question: WP8 round 2 acceptance.
- Decision: WP8 PASS on run evidence: Planner ran `scripts/check_fixtures.R` (23/23 PASS), which covers review r1 F1–F2; F3–F5 are documentation fixes reported done. No further review round (token economy, D-18).
- Affects: WP8.
- Version: —

## D-21 — 2026-12-01
- Question: L-WP7-01 (separate `gate1_files` target vs writing inside `gate1`); L-PLN-01 (mock too thin for Table 2 / H2).
- Decision: (1) accept `write_gate1()` inside the `gate1` target (simplest; `tar_make(names = gate1)` writes the CSVs). (2) WP0 round 3: enlarge/sharpen the mock so that, among eligible rows, enter > 0 and lose > 0 clearly (targets: enter ≥ 3 %, lose ≥ 2 %, each risk set ≥ 300 eligible rows), keeping all previous coverage. The `make_mock_patents()` signature is unchanged; internals may scale with `n_patents` or use fixed larger sizes.
- Affects: WP0, WP7.
- Version: —

## D-22 — 2026-12-01
- Question: Planner run R-03: `tar_make()` fails, "unsupported format: qs2" (targets 1.12.0 accepts "qs", which it implements with the qs2 package; `qs` is not installed).
- Decision: `store_format = "qs"` (supersedes the value in D-19).
- Affects: R/config.R; WP0, WP7.
- Version: —

## D-23 — 2026-12-01
- Question: Planner run R-04: `tar_make(names = gate1)` → gate1 errors in D5 (absent risk set, omega): fixest "All observations are fixed-effects singletons".
- Decision: D5 is a diagnostic; when a within-FE regression cannot be estimated, the within-FE correlations and VIFs for that risk set are NA (with a note column), and the run continues. Raw correlations are still reported. (Mock enrichment, WP0 r3, addresses the thin sample separately.)
- Affects: plan §8.1 D5, §8.2; WP5.
- Version: —

## D-24 — 2026-12-01
- Question: closing wave C with run evidence (token economy, D-18).
- Decision: (1) WP0 r3 PASS on run R-05: eligible present 1055 / absent 1362; exit 0.30, lose 0.20, enter 0.16; present→undefined 1.4 % (D7) — L-WP0-01 and L-PLN-01 resolved. The default `n_patents = 20000L` (was 5000L in DIVISION §6) is accepted. (2) WP4 PASS: review r1 found no blocker; F1 (two `stats` calls missing from the handoff list) and minors F2–F4 are logged, not reworked. (3) WP5 PASS and WP7 r1 PASS on run R-05 (`tar_make(names = gate1)` completes; all Gate 1 CSVs written). R2 on mock: D8 = 0.72 → H2-Joint primary.
- Affects: WP0, WP4, WP5, WP7; DIVISION §6 (n_patents default).
- Version: —

## D-25 — 2026-12-01
- Question: closing wave D.
- Decision: WP6 PASS (review r1: no blocker/major; minors R6-01, R6-02 logged). WP7 r2 PASS on run R-07 (`tar_make()` completes; table1/table2/h2/ratios CSVs and Figure 1 PDF written; figure checked visually).
- Affects: WP6, WP7.
- Version: —

## D-26 — 2026-12-01
- Question: outputs must always land inside the project directory, whatever R's working directory.
- Decision: all file paths in `params` (`paths$input`, every `outputs` entry) are built with `here::here()`; writers use these paths as given. `here` is added to the allowed packages (DIVISION §5). Pipeline objects are inspected with `targets::tar_read()`, not extra files.
- Affects: R/config.R, R/report.R, R/gate1.R, _targets.R; DIVISION §3, §5.
- Version: —

## D-27 — 2026-12-01
- Question: post-session audit findings L-REV-08 and L-REV-09, owed verification R-08, and mock results/visualisation write-up.
- Decision: (1) apply fixes in `R/gate1.R` (`frac()` scalar-denominator fix for D2, `complete()` on D4, §7.1 factor order + `.drop = FALSE` on D6, sum-to-1 checks on D2/D4), `R/report.R` (`panel` factor order `c("spread", "coh")`, vector-safe `dir.create()` loop), `_targets.R` (`format = "file"` on `table1_file`, `table2_files`, `figure1_file`), and `R/load.R` (`as.integer()` guard on `window`); (2) verify with `scripts/check_fixtures.R` and `targets::tar_make()` (R-08 PASS); (3) create `writing/mock_summary.qmd` (and rendered `writing/mock_summary.html`) summarising mock results, critiquing baseline aesthetics, and proposing 4 figures.
- Affects: R/gate1.R, R/report.R, _targets.R, R/load.R, writing/mock_summary.qmd; WP1, WP5, WP7.
- Version: —

## Open items carried from plan.md §14

- `year`: priority or application year.
- `keep_prefixes`: to be set once real data exists.
- `store_format`: depends on installed packages.



## 2026-12-07 — Working Paper v1 Closing Follow-Up (Pre-Run Lock)

**Purpose:** Test whether the inductively observed high-density coherence gradient from Section 7 holds continuously without ad-hoc tercile or quintile cutoffs.

**Locked Specification:**
- **Sample:** `risk_present` target, restricted to `K >= 2` (same estimation sample as Table 1 Column 5 / Section 7 `d5x`).
- **Outcome:** `exit` (binary LPM).
- **Model:** `exit ~ coh_z + spread_z + coh_z:omega_z + spread_z:omega_z + ell + h | fe_rw + fe_tw + omega_b50`
- **Density controls:** `omega_b50` (50 equal-sized quantile bins of `omega` on the estimation sample) absorbed as fixed effects; `omega_z` enters interactions only.
- **Standard errors:** Two-way clustered by `region` and `tech`.
- **Primary test:** `coh_z:omega_z > 0` at the 5% level (report 95% CI and two-sided p-value), alongside implied coherence slopes and percentage-point exit-risk magnitudes at `-1`, `0`, and `+1` SD of `omega_z`.

**Pre-Committed Interpretation Rule:**
1. **Support for density-dependent crowding:** `coh_z:omega_z > 0` (p < 0.05) with a positive coherence slope at `+1` SD of density. If the `-1` SD slope is flat rather than negative, drop the symmetrical "huddle vs. monoculture" framing and report a crowding-threshold interpretation (coherence is benign at low/moderate density and raises exit risk only in dense neighborhoods).
2. **No support (null):** If `coh_z:omega_z` is statistically indistinguishable from zero (95% CI includes 0) or negative, conclude that the Section 7 grid-corner pattern does not generalize as a continuous density interaction, retain only the established 50-bin `Spread` sign flip as the v1 structural finding, and report this null transparently as a labeled follow-up.

## Plan v3 — 2026-12-10 (branch `plan-v3`)

Evidence for every entry is rebuilt by the pipeline (targets `j_*`, `R/justify.R`) and shown in
`writing/method_note.qmd`. Code changes carry `# [Claude] plan v3` comments.

## D-28 — 2026-12-10
- Question: plan §5.4 prunes links below the top quartile of strength because weak links are chance co-specialisation; is that true, and is a strength cut the right tool?
- Decision: keep a link when its overlap is unlikely under independence (hypergeometric, p < 0.05, tested per region on the leave-one-out counts, D-35: `link_rule = "significance"`, `p_link = 0.05`). The quartile rule and the unpruned space are checks (`j_links`, `j_rules`).
- Affects: plan §5.4, §6; R/config.R, R/space.R, R/structure.R.
- Version: plan v3.

## D-29 — 2026-12-10
- Question: `omega_tail` only checked the quartile cut.
- Decision: removed from C8, the panel, Gate 1 D5 and the fixtures.
- Affects: plan §6.1, §8.1 D5; R/structure.R, R/panel.R, R/gate1.R, R/fixtures.R.
- Version: plan v3.

## D-30 — 2026-12-10
- Question: Spread ≈ log K (r ≈ 1) under every link rule; what does Spread measure?
- Decision: keep Spread, read as variety (Rényi-2 entropy, log effective number of supporters). Identity Spread = log K − log(1 + CV²) reported with its variance split (`j_spread`). Contract check 0 ≤ Spread ≤ log K added.
- Affects: plan §6.3; R/structure.R, R/justify.R.
- Version: plan v3.

## D-31 — 2026-12-10
- Question: the Spread coefficient drifts with the number of density bins.
- Decision: density is a standardised regressor (`omega_z`) with interactions `spread_x_omega`, `coh_x_omega` in columns 5-6; bins kept as robustness column 7 (replacing the unpruned-density column). H2 and Figure 1 hold density by the linear term. Reason: omega = K × mean strength / D, so finer bins redefine Spread's comparison as "more but weaker supporters"; no bin count is correct. Linearity checked against a quadratic (`j_density`). This choice followed the observed drift of the Spread coefficient with the number of bins; it is not pre-specified. It supersedes the 2026-12-07 pre-run lock (50 bins); that lock's cohesion × density test is now γ_C in column 5, centred on the column-5 sample (D-35).
- Affects: plan §7.4, §9.1-9.6; R/samples.R, R/models.R, R/justify.R.
- Version: plan v3.

## D-32 — 2026-12-10
- Question: count floor n ≥ 3 had a reason but no evidence.
- Decision: keep n ≥ 3; evidence: share of present cells with RCA > 1 at t+1 by floor (`j_floor`), floors 0, 1, 2, 3 and 5 shown.
- Affects: plan §4.4; R/justify.R.
- Version: plan v3.

## D-33 — 2026-12-10
- Question: Figure 1 plotted quintile 1 as the reference in each tercile, but the model had no tercile intercepts; the ratios (plan §9.5) had no standard error.
- Decision: tercile intercepts added to Figure 1's fixed effects; ratios removed.
- Affects: plan §9.5, §9.6; R/models.R, R/report.R, _targets.R.
- Version: plan v3.

## D-34 — 2026-12-10
- Question: how do justifications stay true to the results?
- Decision: target `j_checks` fails the pipeline unless the floor sweep counts the pipeline's present cells, the rule comparison reproduces `structure` under the main rule, the density sweep at n_bins reproduces Table 1 column 7, and the Spread decomposition uses the rows of column 3 (as amended by D-35). Fixtures add the hand-computed significance mask and three identities between link rules.
- Affects: _targets.R, R/justify.R, scripts/check_fixtures.R.
- Version: plan v3.

## D-35 — 2026-12-10
- Question: independent review of plan v3 (findings 1-9).
- Decision: (1) the significance test is run per region on C-, u-, R - 1; the full-sample mask is descriptive only. (2) Fixtures add a hand-computed significant link and its leave-one-out versions; the main rule is verified on real data before results are read. (3) Interactions are centred on the column-5 sample of each risk set. (4) The density figure shows exit against density net of the fixed effects, and Spread/cohesion under none, linear, quadratic, spline and bins; the bins row at n_bins must equal column 7. (5) p_link swept (0.01, 0.05, 0.10); the note states the test's limits (per-link error rate, power, exchangeable regions). (6) j_checks guarded against empty or ambiguous inputs and extended to column 3's rows; j_rules uses the last estimation window. (7) Interpretive sentences and plot titles made neutral or computed.
- Affects: R/space.R, R/structure.R, R/samples.R, R/justify.R, R/fixtures.R, R/config.R, _targets.R, scripts/check_fixtures.R, writing/method_note.qmd.
- Version: plan v3.

## D-36 — 2026-12-10
- Question: review round 2 (verdict GO; minor items N1-N5).
- Decision: (N1) the leave-one-out test skips pairs with no overlap (p = 1); time one window before the full run. (N2) panel B's highlighted row is labelled "linear (main effects)". (N3) D-32 and D-34 amended. (N4) p_link = 0.05 stated as a convention; link counts at 0.01 and 0.10 shown. (N5) the first real-data run is the first run of the main rule: before reading coefficients, check Gate 1 D6 `no_strong_neighbours` and D4 K shares against the quartile rule, all four `j_checks`, and `j_links$kept`.
- Affects: R/structure.R, R/justify.R, writing/method_note.qmd, agents/decisions.md.
- Version: plan v3.
