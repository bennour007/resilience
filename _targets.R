library(targets)

# plan §11 — complete pipeline (plan v3: changes marked [Claude])
tar_source()
params <- make_params()
tar_option_set(
  packages = c("dplyr", "tidyr", "purrr", "Matrix", "ggplot2", "fixest"),
  format = params$store_format
)

input_targets <- if (params$use_mock) {
  list(tar_target(patents_raw, make_mock_patents(params)))
} else {
  list(
    tar_target(input_file, params$paths$input, format = "file"),
    tar_target(patents_raw, read_patents(input_file, params))
  )
}

c(
  input_targets,
  list(
    # plan §3 — input and cleaning
    tar_target(patents_std, check_input(standardise_columns(patents_raw, params))),
    tar_target(clean, clean_patents(patents_std, params)),
    tar_target(patents_clean, clean$data),
    tar_target(clean_audit, clean$audit),

    # plan §4 — measurement
    tar_target(counts, fractional_counts(patents_clean)),
    tar_target(grid, complete_grid(counts)),
    tar_target(states, assign_states(grid, params)),

    # plan §5, §6 — space and structure, one branch per window
    tar_target(windows, sort(unique(states$window))),
    tar_target(space, build_space(states, windows, params), pattern = map(windows), iteration = "list"),
    tar_target(structure, structure_window(space), pattern = map(space)),

    # plan §7 — panel and risk sets
    tar_target(panel, build_panel(states, structure)),
    tar_target(scale_params, pooled_scale(panel)),
    tar_target(risk_present, make_risk_set(panel, "present", scale_params, params)),
    tar_target(risk_absent, make_risk_set(panel, "absent", scale_params, params)),

    # plan §8 — Gate 1; the CSVs are written here so that tar_make(names = gate1) produces them
    tar_target(gate1, {
      out <- gate1_diagnostics(clean_audit, states, panel, risk_present, risk_absent, params)
      write_gate1(out, params)
      out
    }),

    # plan §9 — models
    # [Claude] plan v3: the `ratios` target (plan §9.5) is removed
    tar_target(models_A, fit_table1(risk_present)),
    tar_target(models_B, fit_table2(risk_absent)),
    tar_target(h2, fit_h2(risk_present, risk_absent, gate1$decisions)),
    tar_target(fig1, fit_figure1(risk_present, params)),

    # [Claude] plan v3 — justification targets (R/justify.R): the evidence for each parameter,
    # rebuilt with the data and read by writing/method_note.qmd
    tar_target(j_floor, just_floor(grid, params)),
    tar_target(j_links, just_links(space, params)),
    tar_target(j_rules, just_rules(space, params)),
    tar_target(j_spread, just_spread(risk_present)),
    tar_target(j_density, just_density(risk_present, params)),
    # [Claude] tests by construction: fail the pipeline if a justification no longer describes
    # the results it is meant to justify
    tar_target(j_checks, check_justifications(j_floor, j_rules, j_density, j_spread, states,
                                              structure, models_A, params)),

    # plan §9.7 — outputs
    tar_target(table1_file, write_table1(models_A, params), format = "file"),
    tar_target(table2_files, write_table2(models_B, h2, params), format = "file"),
    tar_target(figure1_file, write_figure1(fig1, params), format = "file")
  )
)
