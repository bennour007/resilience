# Review WP0 — round 2
Verdict: PASS

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| F7 | Minor | `handoffs/WP0-r2.md:13`, `:35`, `:36` | D-10 (2) | The handoff names the gap technology `B04A`. The code uses `techs[12L]` (`R/mock.R:48`). `techs` is A01A–A04A (1–4), B01A–B04A (5–8), C01A–C04A (9–12), so tech 12 is `C04A`. Only the label is wrong: the coverage reasoning holds for whichever tech index 12 is, and the code is correct. | In the next round, if there is one, name the gap tech as `C04A` in the handoff. Otherwise the Planner should log the correct name so that whoever reads the D6 drop audit on the mock run looks for `C04A`. |

### Window mapping (checked in detail)
The years are 2000–2024, so `t_all` = −3 … 5 and `t_idx = t + 4`:

| index | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| t | −3 | −2 | −1 | 0 | 1 | 2 | 3 | 4 | 5 |
| years | 1999–2001 | 2002–04 | 2005–07 | 2008–10 | 2011–13 | 2014–16 | 2017–19 | 2020–22 | 2023–25 |
| kept | no (start) | first | yes | yes | yes | yes | last | no (trim) | no (trim) |

- **`region_missing_prev`:** produced. Region 5 is `FR21` (DE11, DE21, DE31, FR11, FR21). Line 67 removes it from `open` for indices 1–3, both as home region (line 68) and as co-inventor (line 74). Extra-regio codes are separate (`FRZZ`), and the extra-only overwrite (line 77) never adds `FR21`. So `FR21` has no rows in t = −2 or t = −1 and is absent from Grid_{−2} and Grid_{−1}. At t = 0 it is in Grid_0 and not in Grid_{−1}. t = 0 is neither the first nor the last complete window, so its cells get `region_missing_prev`, which comes third in the §7.1 order.
- **`missing_next` before the last window:** produced. At index 5 (t = 1, 2011–2013) line 73 removes the gap tech from every pool, whether a group draw or a noise draw. Techs enter rows only through `pool`, and the 100 duplicates are copies of existing rows, so no row in t = 1 carries tech 12. The tech is therefore absent from Grid_1. At t = 0 its cells (regions other than `FR21`) are in Grid_0 but not in Grid_1, so they get `missing_next`. For `FR21` × tech 12 at t = 0, `region_missing_prev` comes first in the order, which is correct.
- **"Region in Grid_{t−1}, cell not → h = 0":** produced. At t = 2 the cells of tech 12 are in Grid_2 (the tech returns at index 6). Their regions are in Grid_1, but the cells are not. t = 2 is not the last window, and the cells are in Grid_3, so these rows are not dropped by §7.1 rows 1–2 and carry h = 0.
- Every remaining pool still has at least 3 techs (4 − 1 for a group, 23 for noise), and m ≤ 3, so `sample(pool, m)` (line 78) cannot fail.

### Rest of the WP (re-reviewed in full)
- `make_params()` is unchanged in content and still matches DIVISION §3 exactly. Its check is now the top-level names only.
- Duplicates: 100 distinct rows are copied unchanged (line 94), so `year` stays constant per patent. A few copies may be extra-regio rows, which step 1 removes before step 3, or rows the trim removes after it. About 90 or more still reach step 3, so step 3 is exercised in practice.
- The output check (lines 96–116) covers types, NA, at least one duplicate, all `n_patents` patents present, one year per patent, distinct pairs = regions × techs, at least one extra-regio code and more than one prefix. All are consistent with D-10 (1). The `.by = all_of(pcol)` call and the `.data[[...]]` lookups are listed under unverified calls.
- Unverified calls are complete: `bind_rows`, `summarise(.by)`, `all_of`, two-argument `n_distinct`, `runif` and `plogis` are all listed.
- Flag L-WP0-01 is at `R/mock.R:51`, and the handoff matches.
- Roxygen headers are complete; `@details` describes the new gaps correctly.
- The agent wrote only the files in its brief. Packages used are only `dplyr`, `tidyr` and `purrr`.

## Previous findings (round N > 1)
| ID | Resolved? | Note |
|---|---|---|
| F1 | Yes | 100 exact copies are appended (line 94). The check now requires a duplicate (line 110) and tests the cross product on distinct pairs (lines 100–101, 113). |
| F2 | Yes | Region `FR21` is absent in t = −2 and −1, and tech index 12 (`C04A`) in t = 1. All three paths occur by construction (see the window mapping above). |
| F3 | Yes | `stats::runif(n)` is listed. |
| F4 | Yes | The markers now read `# coverage: plan §x.y — …`. |
| F5 | Yes | `config.R` checks the exact top-level names only. |
| F6 | Yes | A single `summarise(.by = patent)` replaces the three tables and the two separate checks. |

## New log issues
- none (F7 is a handoff label only and cannot change results or break a run)
