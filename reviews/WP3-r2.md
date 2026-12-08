# Review WP3 — round 2
Verdict: PASS

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| — | — | — | — | No new findings. | — |

## Previous findings (round N > 1)
| ID | Resolved? | Note |
|---|---|---|
| F1 | Yes | Both clamps are gone. `coh` (`R/structure.R:39`) and `sigma` (`:42`) are computed exactly as in §6.6 steps 7–8. `in01()` (`:62`) allows [−1e-9, 1 + 1e-9] in the range check only, and the spread check (`:70`) allows ≥ −1e-9, both as D-16 and its addendum specify. Stored values are not changed. The comment cites D-16. No FLAG L-WP3-03 is needed, per the brief. |
| F2 | Yes | `nrow(on) == sum(s$M)` has been removed from `build_space()`. `structure_region()` keeps only the cheap `length(m) == I` (`:49`). |
| F3 | Yes | L-WP3-02 has been removed. L-WP3-01 now cites `R/space.R:28`, which matches the code marker, and refers to D-13. |
| F4 | Yes | `R/structure.R:60` uses `\(r) structure_region(space, r)`. |
| F5 | Yes | The `build_space()` description now cites §6.5. The handoff cites DIVISION §4. `M@x` and `stats::quantile` are on the unverified list. The equivalences are under "Implementation notes". |

### Whole-WP re-review
- **`R/space.R`:** unchanged apart from F2 and F5.
  - M is R × I.
  - C = MᵀM and u = Mᵀ1.
  - Φ uses `C / pmax(den, 1)`. This is equivalent to D-04 because counts are integers and C_ij ≤ min(u_i, u_j).
  - The diagonal is 0.
  - τ is the type-7 `q_link` quantile of the positive upper triangle, or Inf under D-13.
  - `section_eq` is in `techs` order.
  - The full-matrix checks run once per window.
- **`R/structure.R`:** unchanged apart from F1, F2 and F4.
  - Leave-region-out uses full-sample C and u minus m mᵀ and m.
  - Pruning is `>=` against the window τ.
  - The NA rules are unchanged and correct: ω, ω_full and ω_tail are NA on a zero denominator; spread and σ are NA iff K = 0; coh is NA iff K < 2.
  - K excludes i, because diag(Φ̃) = 0.
  - Only the cheap check runs in the region loop.
  - The full C8 checks run once, in `structure_window()`.
- **Contracts, scope and style:**
  - Signatures and C7/C8 are as in DIVISION §4 and §6.
  - Only the briefed files were written.
  - Packages are `Matrix`, `dplyr`, `purrr` and `stats`.
  - No hard-coded codes.
  - Every function has a roxygen header.
  - The code FLAGs and the handoff FLAGs match: L-WP3-01 only.

## New log issues
- none
