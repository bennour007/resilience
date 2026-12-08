#' Make the parameter list
#'
#' @description Returns every parameter of the analysis in one named list (plan §2).
#' @return Named list with exactly the elements of DIVISION.md §3.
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
    q_link = 0.75,
    quantile_type = 7L,
    section_chars = 1L,
    n_bins = 10L,
    n_terciles = 3L,
    n_quintiles = 5L,
    boundary_band = c(0.8, 1.0),
    h2_switch = 0.25,
    store_format = "qs",
    seed = 1L,
    outputs = list(
      gate1_dir = here::here("output", "gate1"),
      table1 = here::here("output", "tables", "table1.csv"),
      table2 = here::here("output", "tables", "table2.csv"),
      h2 = here::here("output", "tables", "h2.csv"),
      ratios = here::here("output", "tables", "ratios.csv"),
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
        "window_anchor", "tau1", "tau0", "c_min", "q_link", "quantile_type",
        "section_chars", "n_bins", "n_terciles", "n_quintiles", "boundary_band",
        "h2_switch", "store_format", "seed", "outputs", "fig_size"
      )
    )
  )
  params
}
