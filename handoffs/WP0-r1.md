# Handoff WP0 — round 1
Files written: `R/config.R`, `R/mock.R`, `handoffs/WP0-r1.md`
Plan sections implemented:
- §2, DIVISION.md §3 → `make_params()` → `R/config.R`
- §3.1 (C0), §3.2, §3.3, §4.4 (coverage only) → `make_mock_patents()` → `R/mock.R`

Contract compliance:
- `make_params()`: matches DIVISION.md §3 exactly (25 elements, same names, types and values, in table order, nothing else). `tau1`, `tau0`, `c_min`, `q_link`, `h2_switch` are doubles; the other numerics in the table are integers (`L` suffix).
- `make_mock_patents()`: matches C0. Columns are named through `params$cols`; types match C1 (patent chr, region chr, tech chr, year int); returns a tibble. Signature is exactly `make_mock_patents(params, n_patents = 5000L, seed = params$seed)`.

Addressed (round N > 1): n/a

## Mock coverage by code path
Nothing was run, so every statement below is by construction. Verify through the Gate 1 diagnostics (see L-WP0-01).

| Code path | How the mock covers it |
|---|---|
| Multi-region, multi-class patents as full cross products | Each patent has 1–3 regions (p = .65/.25/.10) and 1–3 techs (p = .50/.30/.20). Rows come from sequential `tidyr::unnest()` of a region list and a tech list, so the table is the cross product. The output `stopifnot()` checks it: rows per patent = distinct regions × distinct techs, with a unique key. |
| Regions matching `drop_region_pattern` | Extra-regio codes `DEZZ`, `FRZZ`, `ITZZ`. About 6 % of patents get one as an extra inventor region, and about 2 % have only an extra-regio region (the whole patent is dropped in cleaning). The output check asserts that at least one region matches `params$drop_region_pattern`. |
| Several region prefixes | 18 regions with prefixes DE, FR, IT, ES, EL, UK (3 each), so `keep_prefixes` can be tested, including the NUTS codes `EL` and `UK`. The output check asserts more than one prefix. |
| Years spanning several windows, incomplete windows at both ends | Years `a - 2L - 2 .. a + 5L + 1` = 2000–2024, evenly spread (200 patents per year). Start: 2000–2001 fall in window 1999–2001, which is incomplete. End: after the trim (y_max − 3 = 2021), the window 2020–2022 is incomplete. Complete windows are t = −2 … 3 (six windows, two negative indices). Years 2022–2024 are removed by the lag trim. |
| K = 0, 1 and ≥ 2 | 24 techs in 6 groups of 4. Each region concentrates on two focus groups, so techs of one group co-specialise across about 6 regions and have strong links. Absent cells in other groups give K = 0. Regions that hold only 1 or 2 techs of a group (small regions, count noise) give K = 1 and K = 0 for present cells. Regions that hold 3 or more techs of a group give K ≥ 2. 10 % of patents draw their techs from anywhere, which creates isolated specialisations. |
| Present → undefined | Small and medium regions have fractional counts of about 1–3 per tech and window. Each region's first focus group fades with a logistic switch (midpoint window varies from 3 to 6), so counts fall by about half per window. A tech at n ≥ 3 then falls to n below 3 with RCA still above 1, which is "undefined". |
| Other transitions (not in the brief, cheap) | The same fade gives present → intermediate and present → absent. A rising group per region gives absent → intermediate → present (entries). A stable second focus group gives present → present. |
| Different sections within groups | Groups are shifted by 2 in the tech list, so each group has 2 techs from one section and 2 from the next. Same-section share (σ) therefore takes values other than 0 and 1. |
| Cleaning step `distinct` | **Not covered**, see the question below. |

## Unverified calls
- `tidyr::unnest(region)` then `tidyr::unnest(tech)` on list columns of character vectors — assumed to replicate the row once per element, giving a cross product with columns `region` and `tech` as character.
- `purrr::map(draws, "region")` — assumed to extract the named element of each list.
- `dplyr::tibble()`, `dplyr::distinct(df[c(a, b)])`, `dplyr::n_distinct(x)` — assumed standard.
- `anyDuplicated(tibble[c(...)])` — assumed to work row-wise on a data frame.
- `table()` on three character vectors with the same set of patents — assumed to return the same names in the same sorted order, so that `n_rows == n_regs * n_techs` compares like with like.
- `(years - a) %/% len` with a negative numerator — assumed to floor (R's `%/%` does) and to stay integer for integer inputs.
- `stats::plogis(outer(mid, seq_len(n_t), "-"))` — assumed to return an `n_r × n_t` matrix.
- `sample.int(n, 1L, prob = p)` with `p` not summing to 1 — assumed to normalise; `sample(x, 0L)` — assumed to return an empty vector (used when k = 1).
- The code calls `set.seed(seed)`, so the global RNG state changes.

## Choices (presentation only)
- Mock vocabulary: region codes `XX11/21/31` (`XX` = prefix), techs `A01A` … `H04A` (section letter + 2 digits + a letter, IPC-like), patents `P00001` … — the plan fixes none of them.
- The years are derived from `window_anchor` and `window_length` (`a − 2L − 2` to `a + 5L + 1`), not hard-coded. This gives the intended incomplete windows only with `lag_trim_years` of 3 or more.
- The output `stopifnot()` also asserts the coverage features that are cheap to check: an extra-regio region and more than one prefix.
- `make_params()` returns a plain list; the output check covers names, integer types, `boundary_band` length and the `fig_size` names.

## Flags
- L-WP0-01 — `R/mock.R:41` — plan §4.4, DIVISION.md §6 WP0 — the mock coverage of present → undefined transitions and of K = 0, 1, ≥ 2 comes from the generative design and was not checked by running it — if one of these cases turns out to have zero rows, the mock fails its coverage requirement and the Gate 1 mock run would not exercise that path — current behaviour: no fallback. The user should confirm with the D2 transition matrix (present → undefined > 0), D4 (K = 0, 1, ≥ 2 all > 0) and D7 on the mock run. If a count is 0, the fade rate or region sizes in `R/mock.R` need adjusting in round 2.

## Questions for the Planner
- Should the mock contain exact duplicate rows (patent, region, tech), so that cleaning step 3 (distinct, plan §3.2) has something to remove? — Options: (a) no duplicates, as now; (b) add a few duplicates — (a) keeps C0 consistent with the §3.1 check "rows form the full cross product", which a duplicate row may break depending on how WP1 writes it; (b) covers the `distinct` step but needs WP1's `check_input()` to tolerate duplicates, or duplicates only after the check. Plan §3.1 and §3.2 do not say where duplicates would come from.
- Is the fixed size of the mock (18 regions, 24 techs, 25 years) acceptable for the default `n_patents = 5000L`? — The plan gives no size. If later WPs need more regions for stable quantiles (the link threshold uses positive proximities among 24 techs), the sizes are the first thing to change.
