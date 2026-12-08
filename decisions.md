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
