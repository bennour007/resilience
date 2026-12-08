# Handoff WP0 — round 2
Files written: `R/config.R`, `R/mock.R`, `handoffs/WP0-r2.md`
Plan sections implemented:
- §2, DIVISION.md §3 → `make_params()` → `R/config.R`
- §3.1 (C0), with §3.2, §3.3, §4.4, §7.1 for coverage only (D-10) → `make_mock_patents()` → `R/mock.R`

Contract compliance:
- `make_params()`: matches DIVISION.md §3 exactly (unchanged values; 25 elements, same names, types and order).
- `make_mock_patents()`: matches C0. Signature unchanged; columns named through `params$cols`; types match C1; tibble. C0 now contains exact duplicate rows (D-10).

Addressed (round 2):
- F1 — 100 rows are sampled (without replacement) from the generated table and appended unchanged (`dplyr::bind_rows(out, out[sample.int(nrow(out), 100L), ])`), so `year` stays constant per patent. The no-duplicates assertion is replaced by `anyDuplicated(out) > 0L`. The cross-product assertion now uses distinct (region, tech) pairs per patent (see F6). The "not covered" row is removed from the coverage table.
- F2 — the active grid now changes, deterministically. Region 5 (`FR21`) gets no patents in window indices 1–3 (windows t = −3, −2, −1; it enters in the 2008 window t = 0). Tech 12 (`B04A`) gets no patents at window index 5 (t = 1, 2011–2013). Both are excluded for every role (home region, co-inventor, drawn class). Paths added to the coverage table below.
- F3 — `stats::runif(n)` added to the unverified calls.
- F4 — the `# plan §x.y` markers in `mock.R` are reworded as `# coverage: plan §x.y — …`.
- F5 — the `stopifnot()` in `make_params()` is reduced to the exact top-level names and order.
- F6 — the three `table()` objects and the separate patent-count and patent-year checks are replaced by one `dplyr::summarise(.by = patent)` giving, per patent, distinct years, distinct (region, tech) pairs and distinct regions × distinct techs; the checks are `nrow == n_patents`, years = 1 and pairs = regions × techs.

## Mock coverage by code path
Nothing was run; every statement is by construction.

| Code path | How the mock covers it |
|---|---|
| Multi-region, multi-class patents as full cross products | Each patent has 1–3 regions and 1–3 techs; rows come from sequential `tidyr::unnest()` of a region list and a tech list. The output check asserts, per patent, distinct (region, tech) pairs = distinct regions × distinct techs. |
| Exact duplicate rows (cleaning step 3, D-10 (1)) | 100 randomly chosen rows (out of about 15,000–20,000) are appended as exact copies. The output check asserts at least one duplicate. |
| Regions matching `drop_region_pattern` | `DEZZ`, `FRZZ`, `ITZZ`: about 6 % of patents get one as an extra inventor region, about 2 % have only an extra-regio region (whole patent dropped). Asserted in the output check. |
| Several region prefixes | 18 regions with prefixes DE, FR, IT, ES, EL, UK (3 each). Asserted in the output check. |
| Years spanning several windows, incomplete windows at both ends | Years 2000–2024, 200 patents per year. Window 1999–2001 is incomplete at the start; after the trim (y_max − 3 = 2021) window 2020–2022 is incomplete at the end. Complete windows are t = −2 … 3 (indices 2–7). Years 2022–2024 go in the lag trim. |
| K = 0, 1 and ≥ 2 | 6 groups of 4 techs; each region concentrates on two focus groups, so techs of a group co-specialise across about 6 regions. Absent cells in other groups give K = 0. Regions holding 1 or 2 techs of a group give K = 1. Regions holding 3 or more give K ≥ 2. 10 % noise draws give isolated specialisations. |
| Present → undefined | Small and medium regions have fractional counts of about 1–3 per tech and window. Each region's first focus group fades (logistic, switch window 3–6), so n falls from ≥ 3 to below 3 with RCA above 1. |
| Other transitions | The same fade gives present → intermediate and present → absent. The rising group gives absent → intermediate → present. The stable group gives present → present. |
| Mixed sections within groups | Groups are shifted by 2 in the tech list, so each has 2 techs from one section and 2 from the next. |
| §7.1 `first_window`, `last_window` | First and last complete windows (t = −2 and t = 3). |
| §7.1 `region_missing_prev` (D-10 (2)) | Region `FR21` is not in Grid_{−1} but is in Grid_0, so at t = 0 its cells have a region missing in t − 1. |
| §7.1 `missing_next` before the last window (D-10 (2)) | Tech `B04A` is not in Grid_1. At t = 0, its cells are not in Grid_{t+1}. |
| §7.1 "region in t − 1, cell not → h = 0" (D-10 (2)) | At t = 2 the cells of `B04A` are not in Grid_1 although their regions are. |
| §7.1 `not_risk_set`, `no_strong_neighbours` | Intermediate and undefined states occur naturally; techs held by one region only (noise draws) have no strong neighbours. Not forced; shown by Gate 1 D6. |

## Unverified calls
- `tidyr::unnest(region)` then `tidyr::unnest(tech)` on list columns of character vectors — assumed to replicate the row once per element (cross product), keeping `region` and `tech` as character columns.
- `purrr::map(draws, "region")` — assumed to extract the named element of each list.
- `dplyr::tibble()`, `dplyr::bind_rows(df, df[idx, ])`, `dplyr::n_distinct(x)` and `dplyr::n_distinct(x, y)` (distinct pairs) — assumed standard.
- `dplyr::summarise(df, .by = dplyr::all_of(name), ...)` — assumed to group by the named column (needs dplyr ≥ 1.1.0) and to see the columns through `.data[[name]]`.
- `anyDuplicated(tibble)` — assumed to return the index of the first duplicated row, or 0.
- `(years - a) %/% len` with negative numerators — assumed to floor and to stay integer for integer inputs.
- `stats::plogis(outer(mid, seq_len(n_t), "-"))` — assumed to return an `n_r × n_t` matrix.
- `stats::runif(n)` — assumed to return `n` independent U(0, 1) draws.
- `sample.int(n, 1L, prob = p)` with `p` not summing to 1 — assumed to normalise; `sample(x, 0L)` — assumed to return an empty vector (when k = 1).
- `set.seed(seed)` changes the global RNG state.

## Choices (presentation only)
- Mock vocabulary: region codes `XX11/21/31`, techs `A01A` … `H04A`, patents `P00001` … — the plan fixes none of them.
- The excluded region and tech are fixed (region 5, tech 12), with the window indices 1–3 and 5 written as constants in `one_patent()`; they follow the year range, which derives from `window_anchor` and `window_length` and gives the intended windows for `lag_trim_years` of 3 or more.
- The number of duplicate rows (100) is arbitrary.

## Flags
- L-WP0-01 — `R/mock.R:51` — plan §4.4, DIVISION.md §6 WP0 — coverage of present → undefined and of K = 0, 1, ≥ 2 comes from the generative design and was not run — if one has zero rows the mock fails its coverage requirement — current behaviour: no fallback. Verify with D2 (present → undefined > 0), D4 (K = 0, 1, ≥ 2 all > 0) and D7 on the mock run. The deterministic paths (duplicates, region and tech gaps) hold by construction, not by chance.

## Questions for the Planner
- none
