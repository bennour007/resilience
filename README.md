# Link structure and the survival of regional specialisations

At the same relatedness density, does the *arrangement* of a technology's supporting links in a
region predict whether a regional specialisation is kept, lost or gained?

This repository builds the MVP pipeline in R. The code is written by a swarm of agents, coordinated
by a Planner and checked by a Reviewer, and run by the author. Development uses mock data with four
generic columns (patent, region, technology, year); real data comes later.

## Documents

| File | Purpose | Written by |
|---|---|---|
| `plan.md` | The design, v1 (locked). Every code block cites a section of it | Author |
| `DIVISION.md` | Work packages, file ownership, data contracts, order | Author |
| `LESSONS.md` | What went wrong in round 1 and how round 2 avoids it | Author |
| `PLANNER.md`, `REVIEWER.md`, `SWARM.md` | Instructions per role | Author |
| `STATUS.md`, `briefs/`, `log.md`, `decisions.md` | Coordination, issues, decisions | Planner |
| `reviews/` | Review reports | Reviewer |
| `handoffs/` | Handoff reports | Swarm agents |
| `archive/round1/` | Previous round, for reference only | — |

## Two rules above all

1. Only swarm agents write code; the Planner and the Reviewer never do.
2. No agent runs anything; the author runs all code.

## Structure

```
R/                   functions, one file per work package
scripts/             check_fixtures.R
_targets.R           the pipeline
data/raw/            input data (not tracked)
output/gate1/        Gate 1 diagnostics (CSV)
output/tables/       regression tables (CSV)
output/figures/      Figure 1 (PDF)
```

## Run order (author)

1. `source("scripts/check_fixtures.R")`
2. `targets::tar_make(names = gate1)`, then read `output/gate1/`
3. `targets::tar_make()`
