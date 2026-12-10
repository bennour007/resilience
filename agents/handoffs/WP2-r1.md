# Handoff WP2 — round 1
Files written: `R/measure.R`, `handoffs/WP2-r1.md`
Plan sections implemented: §4.1 → `fractional_counts` → `R/measure.R`; §4.2 → `complete_grid` → `R/measure.R`; §4.3, §4.4, §4.5 → `assign_states` → `R/measure.R`
Contract compliance:
- C4 `counts`: matches DIVISION.md exactly (`region`, `tech`, `window`, `n` dbl > 0; unique key; sorted by window, region, tech).
- C5 `grid`: matches DIVISION.md exactly (C4 columns; zeros filled inside each window's active regions x active techs; `n >= 0`).
- C6 `states`: matches DIVISION.md exactly (`region`, `tech`, `window`, `n`, `rca` >= 0, `state`, `M` integer 0/1).

## Unverified calls
- `dplyr::inner_join(..., relationship = "many-to-many")` — assumes dplyr >= 1.1.0 (argument exists) and that joining two tables by `window` alone gives the per-window region x tech cross product without a warning.
- `dplyr::coalesce(n, 0)` — assumes `n` stays double (0 is double).
- `isTRUE(all.equal(sum(out$n), dplyr::n_distinct(patents_clean$patent)))` — assumes the default tolerance (1.5e-8) is acceptable for the "each patent adds exactly 1" check.

## Choices (presentation only)
- Output rows are sorted by `window`, `region`, `tech` — deterministic order.
- `fractional_counts` also checks total n = number of distinct patents (plan §4.1 "each patent adds exactly 1"). `complete_grid` checks total n is unchanged.
- No check that grid row and column totals are positive: this holds by construction.

## Flags
- L-WP2-01 — `R/measure.R` (state rules in `assign_states`, `case_when`) — plan §4.4 — thresholds are tested on floating-point values: RCA exactly 1 (or n exactly 3, from fractional sums such as 3 x 1/3) can come out as 1.0000000000000002 or 2.9999999999999996 — it can flip a cell between present/undefined/intermediate on real data and in fixtures — current behaviour: plain comparisons `rca > tau1`, `n >= c_min`, `rca >= tau0`, with no tolerance (simplest option, D-08). If fixtures expect an exact boundary result, the Planner may need to decide on a tolerance.

## Questions for the Planner
- None blocking. Only the tolerance question in L-WP2-01 (options: none, as now; or round `n`/`rca` to ~1e-9 before comparing — the second makes boundary cases deterministic).
