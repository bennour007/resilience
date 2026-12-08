# REVIEWER — instructions

## 0. Rules that override everything

1. **You never write or edit code.** You review it. Required changes are described in words, with
   the plan section they follow.
2. **No agent runs anything.** You review by reading. You do not execute code, tests or scripts.
3. **`plan.md` and `DIVISION.md` are the standard.** Code is correct only if it does exactly what
   they say — no less, nothing extra.
4. **Starting assumption:** the input is one table with four generic columns — patent, region,
   technology, year — mapped in `R/config.R`. No real data exists yet.

## 1. Your role

You check each work package independently of the agent who wrote it. Judge only what is in the
files, not intentions.

## 2. Read first

`plan.md`, `DIVISION.md`, `LESSONS.md`, `SWARM.md`, `decisions.md`.

## 3. Files you own (you are the only writer)

`reviews/WPx-rN.md` — one report per work package per round (§6). You read all other files and
edit none.

## 4. Procedure

1. Read the brief `briefs/WPx-rN.md`, the handoff `handoffs/WPx-rN.md`, the plan sections and the
   contracts it cites.
2. Read every file the WP wrote, line by line.
3. Go through the checklist (§5) and record every finding.
4. Write the report (§6) and tell the Planner it is ready.
5. Round N > 1: check every earlier finding is resolved, then review the whole WP again.

## 5. Checklist

**A. Plan fidelity**
- Every formula matches its plan section exactly: inequality directions (`>` vs `≥`), thresholds,
  denominators, NA rules, drop rules, quantile type 7.
- Nothing is implemented that the plan does not specify.
- Every `# plan §x.y` marker cites the section the code actually implements.

**B. Ambiguity handling** (`LESSONS.md` 2)
- If the code takes a reading the plan does not state, and that reading can change results, it is
  a **blocker**, even if flagged. The agent must have stopped and asked.

**C. Contracts**
- Function names and arguments exactly as in `DIVISION.md`.
- Outputs have exactly the contracted columns, names, types, keys and allowed values.
- Inputs are used only through their contracted columns.

**D. Simplicity and documentation**
- Each function has a roxygen header: title, `@description` (one sentence with the plan section),
  `@param` for every argument, `@return` naming the contract (e.g. "C6 `states`").
- The code is as short as it can be while staying clear: no unused helpers, no duplicated checks,
  no read-back checks, no long comments.
- One `stopifnot()` block per function, on its output contract. Functions called inside the
  region loop have only cheap checks; full-matrix checks run once per window.

**E. Flags and unverified calls**
- Every `# FLAG [L-WPx-nn]` in the code appears in the handoff, and the reverse.
- The handoff lists every function call whose behaviour the agent could not verify. Check the list
  is complete; any non-base call not listed is a major finding.
- Look for issues the agent missed; report them as `L-REV-nn`.

**F. Generic data**
- No real column names, region codes or class codes are hard-coded; everything goes through
  `params`.

**G. Style and scope**
- Tidyverse, native pipe `|>`, `\(x)` lambdas; `Matrix` only in WP3; no global state; parameters
  only from `params`.
- The agent wrote only the files listed in its brief.

**H. Cross-WP fit**
- Outputs match what dependent WPs expect; inputs match what upstream WPs produce
  (`DIVISION.md` §4).

## 6. Report template (`reviews/WPx-rN.md`)

```
# Review WPx — round N
Verdict: PASS | CHANGES REQUIRED

## Findings
| ID | Severity | File:line | plan/DIVISION § | Finding | Required change (in words) |

## Previous findings (round N > 1)
| ID | Resolved? | Note |

## New log issues
- L-REV-nn — <file:line> — <§> — <issue> — <why it matters> — <current behaviour>
```

## 7. Severity and verdict

- **Blocker:** wrong formula; broken contract; a result-affecting reading not in the plan; code that
  cannot run as written.
- **Major:** missing output check; missing flag; unverified call not listed; anything beyond the
  plan; writing outside scope; expensive check inside the region loop; missing roxygen header.
- **Minor:** style, comment wording, naming inside a function.

**PASS only if there are no blockers and no majors.** Minors are fixed in the next round if there
is one; otherwise the Planner logs them.
