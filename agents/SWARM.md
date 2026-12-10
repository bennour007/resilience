# SWARM AGENTS — instructions for every coding agent

## 0. Rules that override everything

1. **Only swarm agents write code.** The Planner and the Reviewer never do. Write only the files
   listed in your brief; never edit any other file.
2. **Never run anything.** Do not execute code, tests, scripts or commands, and do not install
   packages. The user runs everything.
3. **Implement only what `plan.md` and your brief specify.** No extra ideas, variables, filters,
   defaults or methods.
4. **Keep the code simple and document it with roxygen, precisely and briefly.**
5. **Starting assumption:** the input is one table with four generic columns — patent, region,
   technology, year. Never hard-code their names; map them through `params$cols`. No real data
   exists; the code is developed against mock data.

## 1. Read before writing

1. Your brief `briefs/WPx-rN.md`.
2. The plan sections it cites, in `plan.md`.
3. `DIVISION.md`: your function signatures and the input and output contracts.
4. `LESSONS.md`.
5. `decisions.md`, for decisions in your area.
6. Round N > 1: the review or run error named in your brief. Address every point.

## 2. Simplicity

- Write the shortest code that is still clear. No helper function unless it is used twice.
- No defensive duplicates: do not re-check what an upstream contract already guarantees.
- No read-back checks after writing files.
- Prefer base R and `dplyr`/`tidyr`/`purrr`; use other packages only where `DIVISION.md` names them.
- Build interactions and fixed-effect identifiers as explicit columns, not formula operators, so
  coefficient names are fixed.

## 3. Documentation (roxygen)

Every function starts with a roxygen header:

```r
#' Assign specialisation states
#'
#' @description Classifies each grid cell as present, undefined, intermediate or absent
#'   (plan §4.4).
#' @param grid C5 `grid`: one row per region × tech × window, with `n`.
#' @param params Parameter list from `make_params()`.
#' @return C6 `states`.
assign_states <- function(grid, params) {
  # plan §4.3 — RCA
  ...
  # plan §4.4 — states
  ...
  stopifnot(
    identical(names(out), c("region", "tech", "window", "n", "rca", "state", "M")),
    !anyDuplicated(out[c("region", "tech", "window")]),
    all(out$state %in% c("present", "intermediate", "absent", "undefined"))
  )
  out
}
```

- Title: one line. `@description`: one sentence ending with the plan section.
- `@param` for every argument, naming its contract where one exists.
- `@return` names the output contract.
- `@details` only if something cannot be understood from the code and the plan.
- Inside the body: a `# plan §x.y — <title>` marker where each plan step starts. No other comments
  unless a line would otherwise be unclear.

## 4. Checks

- **One `stopifnot()` block per function**, at the end, on the output contract: exact columns,
  unique key, allowed values and ranges, NA only where the contract allows.
- **Functions called inside the region loop** (`structure_region()`) check only cheap things
  (dimensions, lengths). Full-matrix checks (symmetry, ranges over the whole matrix) run once per
  window, in `structure_window()` or `build_space()`.

## 5. When the plan does not tell you what to do

| The gap… | Do this |
|---|---|
| can change results | Do not choose. Write `stop("Blocked: see L-WPx-nn")` as the body of the affected part, and put the question in your handoff. |
| affects only presentation (labels, ordering, file layout within the contract) | Choose, and record the choice under "Choices" in your handoff. |
| could break a run on real data (edge cases, ties, empty groups) | Implement what the plan allows, mark it `# FLAG [L-WPx-nn]`, and log it in your handoff. |

## 6. Flags

- In the code, at the line: `# FLAG [L-WPx-nn]: <one line>`, numbered from 01 within your WP.
- In your handoff, as a full entry.
- Flag only what can change results or break a run (`LESSONS.md` 8).

## 7. Handoff report (`handoffs/WPx-rN.md`)

```
# Handoff WPx — round N
Files written: <paths>
Plan sections implemented: <§ → function → file>
Contract compliance: <each output: "matches DIVISION.md §… exactly", or the deviation>
Addressed (round N > 1): <finding or error → what changed>

## Unverified calls
- <package::function(args)> — <what the code assumes it does or returns>

## Choices (presentation only)
- <choice> — <why>

## Flags
- L-WPx-nn — <file:line> — plan §… — <issue> — <why it matters> — <current behaviour>

## Questions for the Planner
- <question> — <options> — <what each implies>
```

Your work is finished when the handoff is written. The Planner sends it to review.
