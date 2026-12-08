#' Read the raw patent table
#'
#' @description Reads the input file in the format given by `params$input_format` (plan §3.1).
#' @param path File path.
#' @param params Parameter list from `make_params()`.
#' @return C0 `patents_raw`: data frame with the raw column names of `params$cols`. CSV columns
#'   are read as character; `standardise_columns()` sets the types.
read_patents <- function(path, params) {
  # plan §3.1 — input
  out <- switch(
    params$input_format,
    parquet = arrow::read_parquet(path),
    csv = readr::read_csv(path, col_types = readr::cols(.default = readr::col_character()))
  )

  stopifnot(
    is.data.frame(out),
    all(unlist(params$cols) %in% names(out))
  )
  out
}

#' Rename and type the input columns
#'
#' @description Keeps the four input columns, renames them to the internal names and sets their
#'   types (plan §3.1).
#' @param df C0 `patents_raw`.
#' @param params Parameter list from `make_params()`.
#' @return C1 `patents_std`: `patent` chr, `region` chr, `tech` chr, `year` int.
standardise_columns <- function(df, params) {
  # plan §3.1 — rename to internal names
  out <- df[unlist(params$cols[c("patent", "region", "tech", "year")])]
  names(out) <- c("patent", "region", "tech", "year")
  out <- dplyr::mutate(
    out,
    dplyr::across(c(patent, region, tech), as.character),
    year = as.integer(year)
  )

  stopifnot(
    identical(names(out), c("patent", "region", "tech", "year")),
    is.character(out$patent), is.character(out$region), is.character(out$tech),
    is.integer(out$year)
  )
  out
}

#' Check the standardised input
#'
#' @description Stops unless there are no missing values, `year` is constant within `patent`, and
#'   each patent's distinct (region, tech) pairs form the full cross product of its regions and
#'   classes (plan §3.1, D-10).
#' @param df C1 `patents_std`.
#' @return C1 `patents_std`, unchanged.
check_input <- function(df) {
  # plan §3.1 — checks
  per_patent <- dplyr::summarise(
    df,
    .by = patent,
    n_year = dplyr::n_distinct(year),
    n_pair = dplyr::n_distinct(region, tech),
    n_cross = dplyr::n_distinct(region) * dplyr::n_distinct(tech)
  )

  stopifnot(
    "input has missing values" = !anyNA(df),
    "year is not constant within patent" = all(per_patent$n_year == 1L),
    "a patent's rows are not the cross product of its regions and classes" =
      all(per_patent$n_pair == per_patent$n_cross)
  )
  df
}

#' Clean the patents and assign windows
#'
#' @description Applies the five cleaning steps in order and records the row counts of each
#'   (plan §3.2, §3.3).
#' @param df C1 `patents_std`, checked by `check_input()`.
#' @param params Parameter list from `make_params()`.
#' @return `list(data = C2 patents_clean, audit = C3 clean_audit)`.
#' @details Following D-03, y_max (step 4) is the last year of the data entering step 4, and the
#'   first year (step 5) is the first year of the data entering step 5.
clean_patents <- function(df, params) {
  a <- params$window_anchor
  len <- params$window_length

  # plan §3.2 — step 1: drop extra-regio regions
  s1 <- dplyr::filter(df, !grepl(params$drop_region_pattern, region))

  # plan §3.2 — step 2: keep region prefixes (all if empty)
  s2 <- if (length(params$keep_prefixes) == 0L) {
    s1
  } else {
    dplyr::filter(s1, substr(region, 1L, params$region_prefix_chars) %in% params$keep_prefixes)
  }

  # plan §3.2 — step 3: distinct rows (year is constant within patent, so all columns can be used)
  s3 <- dplyr::distinct(s2)

  # plan §3.2 — step 4: filing-lag trim
  # FLAG [L-WP1-01]: if steps 1-3 leave no rows, max() returns -Inf with a warning and the output is empty
  cutoff <- max(s3$year) - params$lag_trim_years
  s4 <- dplyr::filter(s3, year <= cutoff)

  # plan §3.3 — step 5: windows; keep a window only if all its years lie in [first year, cutoff]
  s5 <- s4 |>
    dplyr::mutate(window = as.integer((year - a) %/% len)) |>
    dplyr::filter(
      a + len * window >= min(year),
      a + len * window + len - 1L <= cutoff
    )

  audit <- dplyr::tibble(
    step = c("drop_region_pattern", "keep_prefixes", "distinct", "lag_trim", "incomplete_windows"),
    rows_before = c(nrow(df), nrow(s1), nrow(s2), nrow(s3), nrow(s4)),
    rows_after = c(nrow(s1), nrow(s2), nrow(s3), nrow(s4), nrow(s5))
  )

  stopifnot(
    identical(names(s5), c("patent", "region", "tech", "year", "window")),
    is.integer(s5$window),
    !anyNA(s5),
    !anyDuplicated(s5[c("patent", "region", "tech")]),
    is.integer(audit$rows_before), is.integer(audit$rows_after)
  )
  list(data = s5, audit = audit)
}
