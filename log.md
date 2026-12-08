# Issue log

Only the Planner writes this file. Agents report issues in their handoffs (`L-WPx-nn`) and the
Reviewer in its reviews (`L-REV-nn`); the Planner copies them here and adds its own (`L-PLN-nn`).
IDs are kept as reported. Entries are never renumbered or deleted.

Only issues that can change results or break a run belong here.

## Entry format

```
## L-<owner>-nn — YYYY-MM-DD
- File / line: <file>, <function or line>
- plan: §x.y
- Issue: <what is unclear or risky>
- Why it matters: <effect on results or on running the code>
- Current behaviour: <what the code does now>
- Status: open | resolved (D-nn) | accepted (D-nn)
```

## Entries

## L-WP0-01 — 2026-12-01
- File / line: R/mock.R:51
- plan: §4.4; DIVISION §6 (WP0)
- Issue: coverage of present → undefined and K = 0, 1, ≥ 2 is by construction only.
- Why it matters: an uncovered path is not exercised by the mock runs.
- Current behaviour: no fallback; verify with D2, D4, D7 on the Gate 1 mock run.
- Status: resolved (D-24; D4, D7 > 0 on R-05)

## L-REV-01 — 2026-12-01
- File / line: R/load.R (WP1), check_input()
- plan: §3.1, §3.2
- Issue: cross-product check must use distinct (region, tech) pairs because input may contain duplicates.
- Why it matters: a raw-row check would reject valid input (the mock contains duplicates).
- Current behaviour: ruled in D-10; stated in the WP1 brief.
- Status: resolved (D-10)

## L-REV-02 — 2026-12-01
- File / line: R/mock.R
- plan: §7.1
- Issue: active grid did not change between windows, so some drop paths were not exercised.
- Why it matters: untested drop paths.
- Current behaviour: mock round 2 removes FR21 from early windows and C04A from one window.
- Status: resolved (D-10)


## L-WP2-01 — 2026-12-01
- File / line: R/measure.R:74-79, assign_states()
- plan: §4.4
- Issue: threshold comparisons have no floating-point tolerance.
- Why it matters: values exactly on a threshold may land either side.
- Current behaviour: plain comparisons. Minor (review F1): no `# FLAG` marker in code.
- Status: resolved (D-12)

## L-REV-03 — 2026-12-01
- File / line: R/measure.R, fractional_counts()
- plan: §3.2, §4.1
- Issue: weights split over regions remaining after cleaning, not all inventor regions.
- Why it matters: with keep_prefixes set on real data, kept regions gain weight (affects n, RCA, c_min floor).
- Current behaviour: follows plan order.
- Status: accepted (D-14)

## L-REV-04 — 2026-12-01 (Planner note of review WP2-r1 F2, minor)
- File / line: R/measure.R:47, complete_grid()
- plan: —
- Issue: sum check cannot fail (redundant).
- Why it matters: none for results; cleanup if WP2 reopens.
- Current behaviour: harmless.
- Status: accepted (D-08)

## L-WP1-01 — 2026-12-01
- File / line: R/load.R:101, clean_patents()
- plan: §3.2
- Issue: if steps 1–3 leave no rows, max(year) is -Inf (warning) and output is empty.
- Why it matters: run on degenerate input yields an empty pipeline.
- Current behaviour: no guard.
- Status: accepted (D-08)

## L-REV-05 — 2026-12-01
- File / line: R/structure.R, structure_window()
- plan: §6.4, §6.5
- Issue: coh or σ exactly 1 may compute as 1 + ε and fail the C8 range check.
- Why it matters: could break a run.
- Current behaviour (r1): clamped with pmin (not in plan); r2 replaces with a check tolerance.
- Status: resolved (D-16)

## L-WP3-01 — 2026-12-01
- File / line: R/space.R:28, build_space()
- plan: §5.2
- Issue: no positive upper-triangle proximity in a window.
- Why it matters: quantile of an empty set.
- Current behaviour: τ = Inf; no links survive.
- Status: accepted (D-13)

## L-REV-06 — 2026-12-01
- File / line: R/fixtures.R, fixture_space()
- plan: —; DIVISION §4 C7
- Issue: fixture matrices carry dimnames, build_space() output does not; named ω columns make all.equal() fail.
- Why it matters: spurious FAIL in the fixture check.
- Current behaviour (r1): dimnames set.
- Status: resolved (D-17)

## L-PLN-01 — 2026-12-01
- File / line: R/mock.R
- plan: §7.2, §9.3, §9.4; DIVISION §6 WP0
- Issue: on the mock, eligible absent rows never enter (enter = 0, 115 rows); lose ≈ 0.006; few eligible rows overall (272).
- Why it matters: Table 2 and H2 cannot be estimated (constant outcome; H2 scaling divides by mean 0); WP6 untestable.
- Current behaviour: mock too small / too few absent→present moves.
- Status: resolved (D-24)

## L-REV-07 — 2026-12-01
- File / line: handoffs/WP4-r1.md; R/panel.R:12-13, :87-88; R/samples.R:32-33
- plan: —
- Issue: review WP4-r1 F1–F4: `stats::sd`, `stats::setNames` missing from unverified list; unused `state_prev` column; flag L-WP4-02 lacks marker.
- Why it matters: documentation only; code verified by run R-05.
- Current behaviour: unchanged.
- Status: accepted (D-24)

## L-WP4-01, L-WP4-02, L-WP5-01 … L-WP5-04 — 2026-12-01
- File / line: R/samples.R (bins with ties); R/panel.R (pooled_scale stops on SD 0/NA); R/gate1.R (resid alignment; NA VIFs; D8 NA → joint; broad tryCatch in D5)
- plan: §7.4, §7.5, §8.1–8.3
- Issue / why: edge cases on small or degenerate data.
- Current behaviour: as described in handoffs WP4-r1, WP5-r1, WP5-r2.
- Status: accepted (D-24)

## L-REV-08 — 2026-12-01
- File / line: R/gate1.R:16, :33 (`gate1_diagnostics`)
- plan: §8.1 D2, D4, D6
- Issue: `frac <- function(num, den) ifelse(den > 0, num / den, NA_real_)` evaluates `length(den > 0) == 1` inside `d2`'s `group_by(window, state)`, returning only `(n / sum(n))[1]` (`state_next == "absent"`) and recycling it across all four destination states; `d4` and `d6` also omit zero-count categories (`d6` sorted alphabetically rather than §7.1 cascade order).
- Why it matters: 75 % of non-NA transition shares in `output/gate1/d2.csv` were wrong.
- Current behaviour: `frac()` fixed for scalar `den` with vector `num`; `d4` completed over all 6 `(risk, k_group)` cells; `d6` ordered per §7.1 with `.drop = FALSE`; `stopifnot()` checks row-sums = 1 on `d2` and `d4`.
- Status: resolved (D-27)

## L-REV-09 — 2026-12-01
- File / line: R/report.R:54, :85; _targets.R:60-62; R/load.R:107
- plan: §3.3, §9.6, §9.7, §11
- Issue: (1) `write_figure1()` kept `panel` as character, so `facet_wrap()` ordered `coh` above `spread` alphabetically; (2) `write_table2()` called non-vectorised `dir.create(unique(dirname(out)))`; (3) writer targets in `_targets.R` lacked `format = "file"`; (4) `window = (year - a) %/% len` in `clean_patents()` returned double if `a` or `len` was tweaked without `L`.
- Why it matters: inverted Figure 1 row order, untracked output files on disk, and brittle parameter tweaking.
- Current behaviour: `panel` factored `c("spread", "coh")`; `dir.create()` looped over unique dirs; `format = "file"` added on `table1_file`, `table2_files`, `figure1_file`; `as.integer()` cast added on `window`.
- Status: resolved (D-27)
