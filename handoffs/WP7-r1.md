# Handoff WP7 — round 1
Files written: `_targets.R`; `handoffs/WP7-r1.md`; one change in `R/config.R` (`store_format = "qs2"`, D-19)
Plan sections implemented: §11 (pipeline, up to and including `gate1`) → `_targets.R`

Contract compliance:
- Target names follow the contracts: `patents_raw`, `patents_std`, `clean` (list), `patents_clean`, `clean_audit`, `counts`, `grid`, `states`, `windows`, `space`, `structure`, `panel`, `scale_params`, `risk_present`, `risk_absent`, `gate1`.
- Function calls use the DIVISION.md §6 signatures. For WP1–WP3 I checked them against the code in `R/`. `R/panel.R`, `R/samples.R` and `R/gate1.R` did not exist yet, so `build_panel`, `pooled_scale`, `make_risk_set`, `gate1_diagnostics` and `write_gate1` are called as in DIVISION.md only.
- `R/config.R`: only `store_format` changed to `"qs2"`; nothing else touched.
- No `gate1_files` target (see L-WP7-01).

Addressed (round N > 1): n/a

## Pipeline notes
- `tar_source()` sources every `R/*.R`; `params <- make_params()` is a global object, and `format = params$store_format` is set with `tar_option_set()`, so all targets, tables and lists included, use `"qs2"` (D-19, no parquet). `arrow` is not in `packages`; it is used only inside `read_patents()` for real data.
- `use_mock = TRUE`: `patents_raw = make_mock_patents(params)`. Otherwise: file target `input_file` on `params$paths$input` (`format = "file"`), then `patents_raw = read_patents(input_file, params)`.
- `patents_std = check_input(standardise_columns(patents_raw, params))`.
- `clean = clean_patents(patents_std, params)`, then `patents_clean = clean$data` and `clean_audit = clean$audit`.
- `windows = sort(unique(states$window))`. `space` maps over `windows` with `iteration = "list"`, so it is a list of C7 lists. `structure` maps over `space` with the default `"vector"` iteration, so the C8 branches are row-bound into one table.
- `packages = c("dplyr", "tidyr", "purrr", "Matrix")`. `Matrix` is listed so that the S4 methods for the `dgCMatrix` inside `space` are loaded in each worker. `readr` is not listed; it is only called with `::` in the CSV branch.

## Unverified calls
- `targets::tar_source()` with no arguments — assumed to source all `.R` files in `R/`.
- `targets::tar_option_set(packages = ..., format = "qs2")` — assumed to accept `"qs2"` as a storage format (needs a recent `targets`; `qs2` 0.2.1 is installed per D-19).
- `tar_target(space, ..., pattern = map(windows), iteration = "list")` — assumed to store one list per branch and to aggregate branches into a list of C7 lists.
- `tar_target(structure, structure_window(space), pattern = map(space))` — assumed to slice `space` one list element per branch, and to combine branch tibbles by row-binding (default `"vector"` iteration, via `vctrs`).
- `tar_target(input_file, params$paths$input, format = "file")` — assumed to track the file by its hash (real-data branch only).
- A multi-statement `{ ... }` command in `tar_target(gate1, ...)` — assumed to return its last value.
- A target named `structure` — assumed not to clash with `base::structure()`, since R skips non-function objects when looking up a function call.
- `build_panel`, `pooled_scale`, `make_risk_set`, `gate1_diagnostics`, `write_gate1` — not yet seen; assumed to follow DIVISION.md §6.

## Choices (presentation only)
- `params` is a global object in `_targets.R`, not a target; `targets` hashes it as a dependency of every target that uses it.
- `windows` is a target (an integer vector) so that `space` can use `map(windows)`.

## Flags
- L-WP7-01 — `_targets.R` (target `gate1`) — plan §11, Planner note — the Planner's target list has a separate `gate1_files` target (`write_gate1()`), but the user runs `tar_make(names = gate1)`, which builds only `gate1` and its upstream targets, so a downstream `gate1_files` would not run and no CSV would be written — the diagnostics could not be read from files after the Gate 1 mock run — current behaviour (D-08, simplest): `write_gate1(out, params)` is called inside the `gate1` target, which returns the C12 list; there is no `gate1_files` target. The cost is that the CSV writing is a side effect that `targets` does not track as a file.

## Questions for the Planner
- Is writing the Gate 1 CSVs inside the `gate1` target acceptable? — Options: (a) as now; (b) a separate `gate1_files` target with `format = "file"`, which the user then builds with `tar_make(names = c(gate1, gate1_files))` or `tar_make(names = starts_with("gate1"))` — (a) keeps the command in §11 working but untracked files; (b) tracks the files but changes the command in §11.
