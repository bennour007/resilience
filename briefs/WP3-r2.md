# Brief WP3 — round 2
Agent: S5
Files you may write: `R/space.R`, `R/structure.R`, `handoffs/WP3-r2.md`. Nothing else.
plan.md sections, functions, contracts: unchanged (`briefs/WP3-r1.md`).
Relevant decisions: D-13, D-16 (copied):
> No clamp; values stay as computed. The C8 range check in `structure_window()` allows a tolerance: `coh`, `sigma`, `omega*` ≤ 1 + 1e-9 (and ≥ −1e-9 where bounded below by 0).
Log ID prefix: L-WP3-
Depends on (PASS): WP0
To address (round 2): `reviews/WP3-r1.md`, F1–F5. For F1, apply D-16 (no FLAG L-WP3-03 needed). For F3, drop L-WP3-02.
Deliver: `handoffs/WP3-r2.md`
