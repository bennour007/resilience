# Review WP2 — round 1
Verdict: PASS

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| F1 | Minor | `R/measure.R:74-79`; `handoffs/WP2-r1.md:20` | REVIEWER §5 E; SWARM §6 | Flag L-WP2-01 is in the handoff but has no `# FLAG [L-WP2-01]` marker in the code. The handoff entry also gives no line number. D-12 has since settled the question: plain comparisons, no tolerance. The code already does this (`rca > params$tau1`, `n >= params$c_min`, `rca >= params$tau0`), so no code change is needed. | No code change. The Planner should log L-WP2-01 as resolved (D-12) at `R/measure.R:74-79`. If there is a later round, the handoff should note that the flag is closed by D-12. |
| F2 | Minor | `R/measure.R:47`; `handoffs/WP2-r1.md:16` | SWARM §2, §4; LESSONS 5 | In `complete_grid()`, `isTRUE(all.equal(sum(out$n), sum(counts$n)))` cannot fail. The left join on the unique key (C4) plus `coalesce(n, 0)` only adds zeros, so this is a check that the code did what it just did. The handoff also lists the added checks under "Choices (presentation only)", but checks are not presentation choices. The matching check in `fractional_counts()` (line 21) is acceptable: it tests the plan §4.1 property "each patent adds exactly 1" directly, at the step that creates it. | If there is a later round, drop the sum check in `complete_grid()` and list checks under "Contract compliance" rather than "Choices". |

Checked and in order:
- **§4.1.** `w = 1 / (n_distinct(region) * n_distinct(tech))` is computed per `patent` and summed per (`region`, `tech`, `window`). C2's key (`patent`, `region`, `tech`) is unique and the §3.1 cross product survives cleaning: steps 1–2 remove whole regions of a patent, and steps 4–5 remove whole patents, because `year` is constant within a patent. So each patent has |R_p|·|I_p| rows and adds exactly 1. The `group_by(region, tech, window)` replaces the `patent` grouping, and `summarise(.groups = "drop")` returns exactly `region, tech, window, n`. `n` is double and > 0.
- **§4.2.** Active regions and techs per window are taken from C4. Every C4 row has n > 0, so every listed region and tech has a positive total. The window-wise many-to-many inner join gives R_t × I_t, and the left join plus `coalesce(n, 0)` fills zeros only inside each window's grid. Column order matches C5.
- **§4.3.** N_t, N_rt and N_it are each grouped within `window`, and `rca = (n / N_rt) / (N_it / N_t)` matches the formula. The denominators are positive by §4.2, so RCA is finite and ≥ 0.
- **§4.4.** The case order gives present = RCA > τ1 and n ≥ c_min; undefined = RCA > τ1 and n < c_min; intermediate = τ0 ≤ RCA ≤ τ1; absent = RCA < τ0. Inequality directions match the plan, and the comparisons are plain, as D-12 requires. No NA can reach the `TRUE ~ "absent"` fallback, because `rca` is checked non-NA.
- **§4.5.** `M = as.integer(state == "present")`.
- **Contracts.** The signatures `fractional_counts(patents_clean)`, `complete_grid(counts)` and `assign_states(grid, params)` are exact. C4, C5 and C6 have the exact columns in the exact order, with the contracted types. Helper columns (`w`, `N_t`, `N_rt`, `N_it`) are dropped. Inputs are used only through contracted columns.
- **Checks.** Each function ends with one `stopifnot()` on its output contract. No checks run inside a loop.
- **Roxygen.** All three headers are complete: title, a one-sentence `@description` with the plan section, `@param` for every argument, and an `@return` that names the contract. Each `# plan §x.y` marker cites the section that follows it.
- **Parameters and data.** Thresholds come only from `params` (`tau1`, `tau0`, `c_min`). No column names, region codes or class codes are hard-coded.
- **Style and packages.** Only `dplyr` is used, with the native pipe and no global state. The handoff lists the non-routine calls (`inner_join(relationship = "many-to-many")`, `coalesce`, `all.equal` tolerance). The remaining calls are standard dplyr verbs, which is consistent with the WP0 reviews.
- **Cross-WP fit.** C6 provides `region`, `tech`, `window` and `M` for WP3 `build_space()`, and `n`, `rca` and `state` for WP4 `build_panel()`.
- **Scope.** The handoff names only `R/measure.R` and `handoffs/WP2-r1.md`. The code was reviewed by reading only; nothing outside these files was found to have been written.

## Previous findings (round N > 1)
| ID | Resolved? | Note |
|---|---|---|
| — | — | Round 1 |

## New log issues
- L-REV-03 — `R/measure.R:10-12` — plan §3.2, §4.1 — Patent weights w_p use the regions that remain after cleaning steps 1–2 (extra-regio pattern, `keep_prefixes`). This follows the plan: cleaning comes before §4.1, and "each patent adds exactly 1" only holds if R_p is computed after cleaning. — Once real data sets `keep_prefixes`, a patent with inventors both inside and outside the kept prefixes gives its whole weight to the kept regions. A kept region with 1 of 2 inventors then gets n = 1 instead of 1/2. This changes n, RCA and the c_min floor. — Current behaviour: R_p is computed after cleaning (no effect on the mock while `keep_prefixes` is empty). No change for WP2; recorded so the Planner can confirm the reading before real data is used.
