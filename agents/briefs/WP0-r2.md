# Brief WP0 — round 2
Agent: S1
Files you may write: `R/config.R`, `R/mock.R`, `handoffs/WP0-r2.md`. Nothing else.
plan.md sections: as in `briefs/WP0-r1.md`, plus §7.1 (pairs and drops).
Functions to write: unchanged (`briefs/WP0-r1.md`).
Input/output contracts: unchanged (`briefs/WP0-r1.md`).
Relevant decisions: D-08 (simplest solution), D-10 (copied):
> (1) Input may contain exact duplicate (patent, region, tech) rows; the §3.1 cross-product check is on distinct (region, tech) pairs per patent; the mock includes some duplicates. (2) The mock includes one region absent from some early interior windows and one tech absent from one interior window, so every §7.1 drop path and "region in t−1, cell not → h = 0" occur.
Log ID prefix: L-WP0-
Depends on (PASS): —
To address (round 2): `reviews/WP0-r1.md`, all findings F1–F6.
Deliver: `handoffs/WP0-r2.md`
