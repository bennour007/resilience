# Review WP3 — round 1
Verdict: CHANGES REQUIRED

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |
|---|---|---|---|---|---|
| F1 | Major | `R/structure.R:39`, `:42`; handoff "Choices" | plan §6.4, §6.5, §6.6 steps 7–8; SWARM §0.3, §5; REVIEWER §5 A, E | `coh` and `sigma` are wrapped in `pmin(., 1)`. The plan gives no clamp. The clamp also makes the upper bound of the C8 range check in `structure_window()` (`in01(out$coh)`, `in01(out$sigma)`) impossible to fail, so a real computing error above 1 would pass silently. The underlying risk is real: coh = 1 exactly when every pair of supporters has φ̃ = 1, which is likely on small mock data, and float noise can then give 1 + ε (L-REV-05). That is a run-breaking edge case, so under SWARM §5 it needed a `# FLAG` and a handoff entry, not a "presentation" choice. | Remove both `pmin` clamps so the code computes §6.6 steps 7–8 exactly as written. Add a `# FLAG [L-WP3-03]` at those lines and a handoff entry explaining the float-noise risk. Leave the fix to the Planner (D-09), who chooses between (a) a small tolerance on the upper bound in the `structure_window()` range check only, without changing stored values, and (b) a clamp recorded as a decision. |
| F2 | Minor | `R/space.R:44`; `R/structure.R:49` | LESSONS 5; SWARM §2, §4 | Two checks can never fail. `nrow(on) == sum(s$M)` is true by construction because C6 guarantees `M` ∈ {0, 1}. `nrow(out) == I` cannot fail because `tibble()` already errors if the column lengths differ. | Drop both. In `structure_region()`, keep only `length(m) == I`. |
| F3 | Minor | handoff Flags; `R/space.R`, `R/structure.R` | SWARM §6; REVIEWER §5 E | L-WP3-02 is in the handoff but has no `# FLAG` marker in the code. It is also unnecessary: C5 fills zeros over each window's active regions × techs, and C6 is built from C5, so the full grid per window is guaranteed upstream. L-WP3-01 gives "(tau line)" instead of a line number. | Remove L-WP3-02 from the handoff (or, if it is kept, add the code marker). Give L-WP3-01 as `R/space.R:28`. |
| F4 | Minor | `R/structure.R:60` | REVIEWER §5 G | `purrr::map()` uses a `~` formula lambda; the style rule is `\(x)`. | Use `\(r) structure_region(space, r)`. |
| F5 | Minor | `R/space.R:3-4`; handoff | SWARM §3, §7 | The `@description` of `build_space()` cites §5.1–5.2, but the function also builds `section_eq` (§6.5). The handoff cites the contracts as "DIVISION.md §3" (config); they are in §4. The unverified-calls list leaves out two assumptions: that `M@x` holds the stored non-zeros of a `dgCMatrix` (`space.R:44`), and that `stats::quantile(pos, q, type = 7)` returns a numeric(1) (named, hence `unname`). The handoff calls `pmax(den, 1)` and the density summation order "presentation" choices; they are computational equivalences. | Add §6.5 to the description and correct the contract section reference. Add the two calls to the unverified list. Move the two equivalences to a short "Implementation notes" line, or keep them under Choices but drop the word "presentation". |

### Points asked about (checked)
- **§6.6 step by step (`structure_region()`):**
  - Step 1 (lines 13–14): `C − tcrossprod(m)` and `u − m` use the full-sample `space$C` and `space$u` with row `r_index` of `M` removed. This is leave-region-out as in §5.3. `tcrossprod()` on a numeric vector gives the I × I outer product m mᵀ.
  - Step 2 (lines 14–15): the denominator is `max(u⁻_i, u⁻_j)`; the diagonal is set to 0.
  - Step 3 (line 20): `rowSums(Phi * rep(m, each = I))` equals Φ⁻m, because column-major recycling multiplies column j by m_j.
  - Step 4 (lines 23–25): `Phi >= space$tau` has the plan's direction, ≥. τ is the full-sample, window-level value from §5.2, not a leave-out value. T = Φ⁻ − Φ̃ is exact, since each entry is either 0 or Φ⁻.
  - Step 5 (lines 28–30): W = Φ̃ ∘ 1mᵀ, ω = rowSums(W)/rowSums(Φ̃) and K = rowSums(W > 0). **K excludes i:** diag(Φ⁻) = 0 and τ > 0 (a quantile of positive values, or Inf under D-13), so Φ̃_ii = 0 and W_ii = 0, matching S = {j ≠ i, …}.
  - Step 6 (lines 33–36): `W / rowSums(W)` divides row-wise through recycling. Rows with K = 0 are exactly the rows with rowSums(W) = 0 (W ≥ 0). Those NaN rows are set to 0, and Spread is NA iff K = 0.
  - Step 7 (line 39): `rowSums((P %*% Phit) * P)` = p_iᵀ Φ̃ p_i, divided by 1 − HHI, and NA iff K < 2. 1 − HHI > 0 whenever K ≥ 2. The only issue is the clamp (F1).
  - Step 8 (line 42): `rowSums(P * section_eq)` with Σ in `techs` order, NA iff K = 0. The only issue is the clamp (F1).
- **NA rules (§6.1):** `ratio()` returns NA where the denominator is 0 for ω, ω_full and ω_tail. All denominators are ≥ 0, so `den > 0` is the same test as `den ≠ 0`. With τ = Inf (D-13), Φ̃ = 0, so ω = NA and K = 0, as D-13 states.
- **`C / pmax(den, 1)` (space.R:24, structure.R:14):** plan-faithful, not extra.
  - Counts are integer-valued, and C_ij ≤ min(u_i, u_j). After leave-out, C⁻_ij ≤ min(u⁻_i, u⁻_j) still holds, because it counts the other regions specialised in both.
  - So `pmax(den, 1)` changes only cells with a zero denominator, where the numerator is 0. Those cells become exactly 0, as §5.3 and D-04 require.
  - `pmax()` keeps the `dim` of its first argument.
- **ω ≤ 1 without a clamp:** W ≤ Φ̃ elementwise, and both are summed in the same order. Floating-point addition is monotone, so rowSums(W) ≤ rowSums(Φ̃) exactly. The same holds for ω_full and ω_tail. No clamp is needed there, and none is used.
- **Dimensions and orientation vs C7:**
  - `M` is `sparseMatrix(i = region index, j = tech index)`, so it is R × I, with rows in `regions` order and columns in `techs` order.
  - C = `crossprod(M)` = MᵀM (I × I), and u = `colSums(M)` = Mᵀ1.
  - `m <- M[r_index, ]` has length I, so it is the plan's column vector m_r.
  - `section_eq` is in `techs` order.
  - All dimensions are asserted once in `build_space()`.
- **Threshold (§5.2):** the quantile is taken over the upper triangle with Φ > 0, using `params$q_link` and `params$quantile_type`. It has no leave-out. The τ = Inf fallback matches D-13, and its FLAG is at line 28.
- **Checks in the region loop:** `structure_region()` runs only `length(m) == I` and `nrow(out) == I` (cheap; the second is redundant, F2). Symmetry, the diagonal and the range of Φ run once in `build_space()`. The full C8 checks (names, key, row count, ranges, NA iff K) run once in `structure_window()`. This meets DIVISION §6 (WP3) and LESSONS 6.

### Rest of the WP
- **Signatures:** all three match DIVISION §6 exactly.
- **C8 columns:** in contract order, and `K` is integer.
- **Packages:** `Matrix` is used only here.
- **Generic data:** no hard-coded codes or columns. The section length comes from `params$section_chars`.
- **Roxygen:** a header on all three functions.
- **Scope:** only the briefed files were written.
- **Performance:** `P %*% Phit` is an I × I × I product per region. This is as specified in §6.6 step 7, and not a finding.

## Previous findings (round N > 1)
| ID | Resolved? | Note |
|---|---|---|
| — | — | Round 1 |

## New log issues
- L-REV-05 — `R/structure.R:39`, `:42` — plan §6.4, §6.5; DIVISION §4 C8 — coh and σ are ≤ 1 mathematically, but are computed as ratios or sums of separately rounded terms. When every supporter pair has φ̃ = 1 (coh = 1) or every supporter shares i's section (σ = 1), the result can be 1 + ε. — The strict `[0, 1]` check in `structure_window()` would then stop the run, and this case is plausible on mock data. — The code currently clamps with `pmin(., 1)` (not in the plan, unflagged; F1). This hides the risk and makes the upper-bound check vacuous.
