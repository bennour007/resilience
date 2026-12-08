# Lessons from round 1

Round 1 (archived in `archive/round1/`) wrote the code against an earlier plan. Every agent reads
this file before starting. Do not read the round 1 log for instructions: it refers to an obsolete
plan.

1. **Most problems were gaps in the plan, not coding errors.** Grid completion, matrix rows and
   columns, quantile definitions, zero denominators and standardisation samples were all left open.
   `plan.md` v1 now answers them. If you find a new gap, it is a question, not a choice.

2. **"Literal reading" spread wrong choices silently.** Ambiguities were flagged and the work went
   on; later files were built on readings that turned out to be methodologically wrong. An
   ambiguity that can change results stops the work (`SWARM.md` §5).

3. **Decisions made mid-round never reached the plan.** Decisions live in `decisions.md` and, if
   they change the design, in a new version of `plan.md` — before the next task starts.

4. **Agents guessed API behaviour they could not run.** Use few, well-known functions; build
   interactions as explicit columns so coefficient names are fixed; list every call you could not
   verify in your handoff.

5. **The code was too heavy.** Checks after every block, read-back checks after every write and
   long comments made it slow and hard to review. Now: one output check per function, roxygen
   headers, short comments, no checks that duplicate a contract already checked upstream.

6. **Expensive checks inside loops made the slow step slower.** Full-matrix checks (e.g.
   `isSymmetric()`) run once per window, never inside the region loop.

7. **Memory and runtime were not planned.** A full grid over every year and one leave-one-out space
   per region-year without checkpoints risked hours of lost work. Now: 3-year windows, a grid per
   window, and `targets` branches per window.

8. **The log mixed real risks with presentation choices.** The log is for issues that can change
   results or break a run. Presentation choices go in the handoff.

9. **The first test run came too late.** The user now runs the fixture check right after the core
   measurement code, and a mock run up to Gate 1 before any modelling code exists.

# Lessons from round 2 (session 1, 2026-12-01) — for the next Planner

Full report: `handoffs/PLANNER-2026-12-01.md`. Decisions D-01 … D-26 in `decisions.md`.

10. **Agents stall when asked to design and compute at once.** Two WP8 agents wrote nothing and
    burned tokens. Put fixed designs and numbers in the brief, require a first file write early,
    and stop any agent that has written nothing for a long stretch. Ask it why, fix the cause and
    restart it.
11. **Runs find what reviews miss.** After wave B, every real defect was found by running the code:
    the storage format, the D5 singleton crash and the thin mock. Reviews are for plan fidelity;
    runs are for "does it work".
12. **Don't loop on handoff bookkeeping.** Most review findings were missing entries in the
    unverified-call list. Once a run has exercised the calls, log them as minors instead of
    opening a new round.
13. **Check the environment first.** One R call listing the installed packages (`arrow` missing;
    `targets` accepts "qs", not "qs2") would have saved two rounds.
14. **Mock data needs measurable targets:** eligible rows per risk set and outcome rates. "Covers
    every path" gave a mock with enter = 0.
15. **Working rules now in force:**
    - The Planner is the main session and is the only one who runs code, in R only, with no bash
      (D-18).
    - All files stay inside the project; paths are built with `here::here()` (D-26).
    - Inspect results with `targets::tar_read()`.
    - The Planner decides gaps with the simplest option (D-08, D-09).
    - Models: swarm agents sonnet at high effort; Reviewer opus at medium; small edits haiku, or
      sonnet at medium.
    - No MCP tools.
    - Agents keep trying Bash `ls`, so list the existing files in the brief instead.
