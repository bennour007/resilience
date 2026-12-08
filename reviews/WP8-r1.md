# Review WP8 — round 1
Verdict: CHANGES REQUIRED

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| F1 | Major | `R/fixtures.R:197-288`; handoff "Questions" | plan §6.3, §6.4; brief coverage note ("coh"); DIVISION §6 WP8 | **coh > 0 is never tested.** Every K = 2 cell has coh = 0 because its supporters' mutual link is pruned. Every K ≥ 1 cell also has equal weights (P = ½, ½, or 1). So the §6.4 numerator, the division by 1 − HHI and unequal-weight Spread are all untested. Code that returned 0 for every defined coh, or divided by HHI instead of 1 − HHI, would PASS. coh is a regressor in the primary H1 test (§9.2, column 5), so this gap matters. | Add **one** structure item, keeping the D-15 base design. Take `fixture_space()`, set `tau` by hand to **0.4**, and check `structure_region(space, 1)` (r1 = XA11) against hand-computed values for its four cells, with the arithmetic in comments. 0.4 lies on no φ⁻ value (D-12). r1's φ⁻ values are ½ everywhere except B01–B02 = 1, so every link is kept. My figures, which the agent must re-derive: A01: ω = ⅔, ω_full = ⅔, ω_tail NA, K = 2, Spread = log 2, coh = ½, σ = ½. A02: the same values as A01. B01: ω = ½, ω_full = ½, ω_tail NA, K = 2, Spread = log 2, coh = ½, σ = 0. B02: ω = 1, ω_full = 1, ω_tail NA, K = 3, P = (¼, ¼, ½), HHI = 3/8, Spread = log(8/3), coh = 0.3125/0.625 = ½, σ = ½. This tests coh > 0, the 1 − HHI denominator, K = 3 and unequal weights. Because it extends D-15, the Planner records it first. |
| F2 | Major | `R/fixtures.R:108`, `:150-158`, `:177`; `scripts/check_fixtures.R:68`, `:73` | DIVISION §4 C7, C8; REVIEWER §5 H | **Likely spurious FAIL.** `fixture_space()` gives `M`, `C`, `Phi` and `section_eq` dimnames, but `build_space()` returns them without any (WP3 handoff). With dimnamed matrices, WP3's `rowSums()` and `ifelse()` return named vectors, so `omega`, `omega_full` and `omega_tail` come back as **named** columns. The expected C8 columns are unnamed, and `all.equal()` reports "names for current but not for target". Both the `structure_window` check and the four `structure_region` checks would then FAIL even if every value is correct. Whether the names survive `tibble()` and `bind_rows()` is version-dependent, which is a reason to remove the risk rather than rely on it. | Build `fixture_space()`'s `M`, `C`, `Phi` and `section_eq` without dimnames, like the real C7; keep the order in `regions` and `techs`. Alternatively, strip names from every column in `norm()`. Do one of the two, and add the assumption to the unverified-calls list. |
| F3 | Major | `R/fixtures.R:100-109` | SWARM §3; REVIEWER §5 D, §7 | `fixture_M_dense()` has a plain comment instead of a roxygen header. | Add a title, an `@description` that cites plan §4.5/§5 and an `@return`. |
| F4 | Minor | `R/fixtures.R:51`, `:77`; handoff "Choices" | D-12 | Window 1 has n = 3 exactly at c_min (XA11 A01, XB11 B01). D-12 says fixtures avoid exact threshold values. The value is an exact integer sum, so there is no rounding risk, and it tests the `≥` direction, which is useful. | Keep it, but record it in the handoff as a deliberate boundary case, so the Planner can confirm it under D-12. |
| F5 | Minor | `scripts/check_fixtures.R:11-39`; handoff "Unverified calls" | SWARM §3, §7; REVIEWER §5 D, E | The script-local helpers `norm`, `check`, `check_table` and `check_mat` have one-line comments, not roxygen headers. The unverified list leaves out two things: `as.matrix()` on a `dgCMatrix` (lines 38 and 57), and the assumption that `as.data.frame()` of a tibble keeps column types and names. | Give each helper a short roxygen title and `@param`/`@return` lines. Add the two items to the unverified list. |

### Points asked about (checked)
- **(1) Hand values: all correct.** No expected value is wrong.
  - **Pair 1, window 0**
    - n = XA11 (4.25, 0.25, 0), XB11 (0.25, 2.25, 2), XC11 (2, 1, 5). P99 adds ¼ to each of its four cells.
    - N_r = (4.5, 4.5, 8), N_i = (6.5, 3.5, 7), N_t = 17.
    - RCA, in the order above: 2.470 present; 0.270 intermediate; 0 absent; 0.145 intermediate; 2.429 undefined; 1.079 undefined; 0.654 intermediate; 0.607 intermediate; 1.518 present.
    - No RCA lies on 1 or 0.1.
  - **Pair 1, window 1**
    - N_r = (3, 4), N_i = (4, 3), N_t = 7.
    - RCA = 1.75 present, 0 absent, 0.4375 intermediate, 1.75 present.
    - XC11 and A02 are not in window 1's grid.
  - **§5**
    - u = (3, 3, 3, 2), with C_ii = u_i.
    - Off-diagonal C: 2, 2, 1, 2, 1, 2.
    - Φ: ⅔, ⅔, ⅓, ⅔, ⅓, ⅔.
    - τ = ⅔: the type-7 position is 4.75, and both the 4th and 5th sorted positives are ⅔.
    - `section_eq` is a block matrix with diagonal 1.
  - **§6 (τ = 0.6), all 16 cells:** I recomputed C⁻, u⁻ and φ⁻ for r1–r4 and every ω, ω_full, ω_tail, K, Spread, coh and σ. All match `R/fixtures.R:215-286`. This covers:
    - ω NA: r1 A01, r1 A02, r3 B02, r4 B02.
    - ω = 0 with K = 0.
    - K = 1: r1 B02.
    - K = 2: r2 B01, r3 A02, r4 A01.
    - ω_tail NA: r2 B01.
    - σ ∈ {0, ½, 1}.
    - The worked examples in the brief.
  - No φ⁻ value lies on 0.6.
- **(2) Fit to WP2 and WP3 outputs** (I read `R/measure.R`, `R/space.R` and `R/structure.R`):
  - `crossprod(M)` keeps diag C = u, and `section_eq` = `1 * outer(sec, sec, "==")` has diagonal 1. The handoff's assumptions hold.
  - `build_space()` returns `regions` and `techs` sorted. That gives XA11 < XA21 < XB11 < XB21 and A01 < A02 < B01 < B02, the same order as `expected_space()`.
  - C4, C5 and C6 column order and types (chr, chr, int, dbl[, dbl, chr, int]) match `expected_measure()`.
  - C8 column order and types match `expected_structure()`. `rbind()` promotes r1's all-NA `coh` to double; WP3's `ifelse(..., NA_real_)` returns double; `K` is integer on both sides.
  - The only mismatch found is the dimnames/names issue (F2).
- **(3) coh > 0 untested:** judged **Major** (F1). The brief's coverage note lists coh among the §6 paths, and the current fixture exercises only coh's NA rule and a trivial 0. The smallest fix is one extra item with τ = 0.4 on r1, as described in F1.

### Rest of the WP
- **Check script:**
  - Each §4 step is fed the hand-computed output of the previous step.
  - Calls are evaluated lazily inside `tryCatch`, so an error in `structure_window()` or `build_space()` becomes a FAIL instead of aborting the run.
  - It prints PASS/FAIL per item and does not use `targets` (plan §11; DIVISION §6 WP8).
- **Extra helpers:** `fixture_states()` and `expected_space()` are needed by the brief's §5 check and are recorded under Choices, so they are not a finding.
- **Matrix use:** only `Matrix::sparseMatrix` in `fixture_space()`, as D-02 allows.
- **Independence:** the agent did not use WP2/WP3 internals; the handoff states its assumptions instead.
- **Scope:** only the briefed files were written.
- **Flags:** none in the code and none in the handoff, which is consistent.

## Previous findings (round N > 1)
| ID | Resolved? | Note |
|---|---|---|
| — | — | Round 1 |

## New log issues
- L-REV-06 — `R/fixtures.R:177`; `scripts/check_fixtures.R:68`, `:73` — DIVISION §4 C7/C8 — the hand-built C7 has dimnames, but the real C7 has none. WP3 then returns named ω columns, and `all.equal()` against unnamed expected columns fails. — The user's step-1 fixture run (plan §11) would report FAIL on correct code and block Wave C. — Current behaviour: the fixture keeps the dimnames, and `norm()` does not strip names (F2).
