# Brief WP5 — round 2
Agent: S5
Files you may write: `R/gate1.R`, `handoffs/WP5-r2.md`. Nothing else.
Unchanged otherwise (`briefs/WP5-r1.md`).
To address: run error R-04 (STATUS.md) at `R/gate1.R:61`: `fixest::feols(... ~ 1 | fe_rw + fe_tw)` stops with "All observations are fixed-effects singletons" for the absent risk set. Apply D-23 (copied): when a within-FE regression cannot be estimated, the within-FE correlations and VIFs for that risk set are NA (with a note column), and the run continues. Raw correlations are still reported.
Deliver: `handoffs/WP5-r2.md`
