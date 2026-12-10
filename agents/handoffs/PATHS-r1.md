# PATHS-r1 (S9, decision D-26)

## Changed lines
- R/config.R:9 `paths$input` now `here::here("data", "raw", "patents.parquet")`.
- R/config.R:32 `outputs$gate1_dir` now `here::here("output", "gate1")`.
- R/config.R:33 `outputs$table1` now `here::here("output", "tables", "table1.csv")`.
- R/config.R:34 `outputs$table2` now `here::here("output", "tables", "table2.csv")`.
- R/config.R:35 `outputs$h2` now `here::here("output", "tables", "h2.csv")`.
- R/config.R:36 `outputs$ratios` now `here::here("output", "tables", "ratios.csv")`.
- R/config.R:37 `outputs$figure1` now `here::here("output", "figures", "figure1.pdf")`.
- scripts/check_fixtures.R:5 sources `here::here("R", f)` for the five R files.

## Checked, no change needed
- R/report.R:28, 29 (table1), 53-57 (table2/h2/ratios), 97-98 (figure1): paths come only from
  `params$outputs`; directories are created from `dirname()` of those paths.
- R/gate1.R:130-133: `write_gate1()` uses `params$outputs$gate1_dir`. The directory itself is
  created, so `dir.create(dir)` is kept (`dirname(dir)` would create only its parent).
- R/report.R:54 `dir.create(unique(dirname(out)), ...)` is kept. `dir.create()` is not vectorised,
  but all three files share one directory, and changing it would be a logic change.
- _targets.R: no change. Only `R/config.R` calls `here::here()`, always with the `here::` prefix,
  so `here` need not be in `tar_option_set(packages = ...)`. `here` must be installed.
- R/mock.R, R/measure.R, R/fixtures.R (first 40 lines) and the read_patents/standardise/check
  file: no file paths (`read_patents(path, params)` takes the path as an argument).

## Not reviewed
R/space.R, R/structure.R, and the panel, model and cleaning files were not read (no file listing
was available, since Bash was not allowed). Please grep them for `"output`, `"data`,
`file.path(`, `dir.create(`, `write` and `read`.
