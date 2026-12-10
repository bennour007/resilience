#' Make the parameter list
#'
#' @description Returns every parameter of the analysis in one named list (plan §2). Each
#'   parameter's reason is in `writing/method_note.qmd`, which shows the evidence for it.
#' @return Named list with exactly the elements of DIVISION.md §3 (plan v3 additions marked).
make_params <- function() {
  # plan §2 — parameters
  params <- list(
    cols = list(patent = "patent", region = "region", tech = "tech", year = "year"),
    paths = list(input = here::here("data", "raw", "patents.parquet")),
    input_format = "parquet",
    use_mock = FALSE,
    drop_region_pattern = "ZZ$",
    region_prefix_chars = 2L,
    keep_prefixes = c(
      "AT", "BE", "BG", "CH", "CY", "CZ", "DE", "DK", "EE", "EL", "ES",
      "FI", "FR", "HR", "HU", "IE", "IS", "IT", "LT", "LU", "LV", "MT",
      "NL", "NO", "PL", "PT", "RO", "SE", "SI", "SK", "UK"
    ),
    lag_trim_years = 3L,
    window_length = 3L,
    window_anchor = 2008L,
    tau1 = 1,
    tau0 = 0.1,
    c_min = 3,
    # [Claude] plan v3: links are kept when two technologies co-specialise more often than chance
    # (hypergeometric test, plan §5.4 v3). "quartile" (v1) and "unpruned" remain as checks.
    link_rule = "significance",
    p_link = 0.05,
    # [Claude] kept only for the v1 "quartile" check rule
    q_link = 0.75,
    quantile_type = 7L,
    section_chars = 1L,
    n_bins = 10L,
    n_terciles = 3L,
    n_quintiles = 5L,
    boundary_band = c(0.8, 1.0),
    h2_switch = 0.25,
    # [Claude] plan v3: values each justification target sweeps (R/justify.R); the main value
    # of each parameter is the one above, the others are the alternatives shown next to it
    sweep = list(
      c_min = c(0, 1, 2, 3, 5),
      link_rule = c("quartile", "significance", "unpruned"),
      n_bins = c(10L, 20L, 50L, 100L),
      # [Claude] plan v3 (review): the significance level is shown, not assumed
      p_link = c(0.01, 0.05, 0.10)
    ),
    store_format = "qs",
    seed = 1L,
    outputs = list(
      gate1_dir = here::here("output", "gate1"),
      table1 = here::here("output", "tables", "table1.csv"),
      table2 = here::here("output", "tables", "table2.csv"),
      h2 = here::here("output", "tables", "h2.csv"),
      # [Claude] plan v3: the ratios output (plan §9.5) is dropped: no standard error and a
      # different specification from every other model, so it supports no sentence in the paper
      figure1 = here::here("output", "figures", "figure1.pdf")
    ),
    fig_size = c(width = 8, height = 4)
  )

  stopifnot(
    identical(
      names(params),
      c(
        "cols", "paths", "input_format", "use_mock", "drop_region_pattern",
        "region_prefix_chars", "keep_prefixes", "lag_trim_years", "window_length",
        "window_anchor", "tau1", "tau0", "c_min", "link_rule", "p_link", "q_link",
        "quantile_type", "section_chars", "n_bins", "n_terciles", "n_quintiles",
        "boundary_band", "h2_switch", "sweep", "store_format", "seed", "outputs", "fig_size"
      )
    ),
    params$link_rule %in% params$sweep$link_rule,
    params$c_min %in% params$sweep$c_min,
    params$n_bins %in% params$sweep$n_bins,
    params$p_link %in% params$sweep$p_link
  )
  params
}
