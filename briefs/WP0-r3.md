# Brief WP0 — round 3
Agent: S7
Files you may write: `R/mock.R`, `handoffs/WP0-r3.md`. Nothing else.
plan.md sections, functions, contracts: unchanged (`briefs/WP0-r1.md`, `briefs/WP0-r2.md`); keep everything D-10 requires (duplicates, FR21 gap, C04A gap).
Relevant decisions: D-08, D-10, D-21 (2).
To address: L-PLN-01 (log.md) and Planner run R-02 (STATUS.md): on the current mock, eligible rows = 272 (present 157, absent 115); enter mean = 0, lose mean = 0.006.
Targets (eligible rows, i.e. after all §7.1 drops): enter ≥ 3 %, lose ≥ 2 %, ≥ 300 eligible rows per risk set; all four states and K = 0, 1, ≥ 2 still occur.
Hints (Planner): "absent" needs RCA < 0.1 (mostly zero cells); "enter" needs an absent cell to become present (n ≥ 3, RCA > 1) one window later, so some region × group pairs must switch on abruptly (0 → several patents per tech per window); "lose" needs present → absent, i.e. abrupt switch-off. More regions raise eligible counts. Eligible rows also need ≥ 1 strong neighbour (ω not NA).
Deliver: `handoffs/WP0-r3.md` (Planner will run and verify the targets; say which knobs to turn if they miss).
