# Handoff WP0 — round 3
Files written: `R/mock.R`, `handoffs/WP0-r3.md`
Plan sections implemented: §3.1–3.3, §4.4, §7.1, §7.2 coverage → `make_mock_patents()` → `R/mock.R` (design change only)
Contract compliance: C0 output matches DIVISION.md exactly (same columns, types, duplicates, FR21-type gap = region 5 absent before window index 4, tech 12 absent in window index 5). The argument list is unchanged. Only the default value of `n_patents` changed (5000L to 20000L), see Choices.
Not run (SWARM §0.2); the targets are unmeasured.

## What changed
- The fade / stable / rise profile is replaced by an abrupt on/off switch per region x tech group and window. It is a two-state Markov chain: P(on to off) = 0.25 (`p_off`), P(off to on) = 0.125 (`p_on`), so about 1/3 of groups are on. Every region keeps at least one group on per window.
- Weights are `w_on = 10` and `w_off = 0.02`. Noise (any technology) is cut from 10 % to 3 %, so off-group cells are mostly zero and RCA < 0.1 (absent).
- Co-inventor regions are now drawn where the patent's group is on (weights `r_size * prof`). Before, random co-inventors leaked off-group techs into regions and blurred absence.
- 30 regions (6 prefixes x 5), with flatter sizes `c(3, 2, 1.5, 2, 1.5)`, so small regions still reach n >= 3. `k` probabilities are now `c(0.70, 0.20, 0.10)`.

## Unverified calls
- `on[cbind(none, sample.int(...))] <- TRUE` with `none` empty — assumes a 0 x 2 index matrix is a no-op.
- `ifelse(on, runif(...) > p_off, runif(...) < p_on)` — assumes the logical matrix keeps its dim.

## Choices (presentation only)
- Default `n_patents` raised to 20000L. About 80 fractional units per region per window are needed to reach n >= 3 per tech in on-groups. `_targets.R` calls `make_mock_patents(params)`, so it picks this up. The DIVISION.md §6 signature text still shows 5000L and needs a one-word update.

## Flags
- L-WP0-01 — `R/mock.R`, profile block — plan §4.4 — coverage of present to undefined and of K = 0, 1, >= 2 is by design, not verified — a missing path would show in the Planner's run — kept as before.

## Knobs if a target is missed
- Eligible rows or risk sets < 300: raise `n_patents` (e.g. 40000L) or add regions (the `regions` and `r_size` lines).
- Enter too low: raise `p_on` (0.125; the stationary on-share becomes `p_on / (p_on + p_off)`).
- Lose too low: raise `p_off` (0.25).
- Many "undefined" states and too few present in on-groups: raise `n_patents`, or lower the on-count by lowering `p_on`. Flatten `r_size` further.
- Off cells not reaching RCA < 0.1 (absent too rare): lower `w_off` (0.02) and the noise 0.03 (in `one_patent`). Lower the co-inventor share by setting `k` probs to `c(0.85, 0.10, 0.05)`.
- Too few regions with ω defined (rows dropped as `no_strong_neighbours`): raise `m` probs towards 2 and 3 techs per patent, or make the on-groups last longer.

## Questions for the Planner
- None.
