#' Gate 1 diagnostics
#'
#' @description Computes diagnostics D1-D8 and the H2 primary-test rule R2 (plan §8).
#' @param clean_audit C3 `clean_audit`.
#' @param states C6 `states`.
#' @param panel C9 `panel`.
#' @param risk_present,risk_absent C11 risk-set tables.
#' @param params Parameter list from `make_params()`.
#' @return C12 `gate1`.
#' @details Table layouts: D2 has `window = NA` for the pooled matrix; D5 is long, with
#'   `stat` in raw_cor, within_cor, vif (VIF rows have `var2 = NA`; `note` holds the
#'   error message when the within-FE step failed, and the within-FE values are then NA, D-23); D6 has `part` in cleaning,
#'   panel (cleaning rows carry `rows_before`/`rows_after`; `n` is rows removed).
gate1_diagnostics <- function(clean_audit, states, panel, risk_present, risk_absent, params) {
  sts <- c("present", "intermediate", "absent", "undefined")
  frac <- function(num, den) {
    if (length(den) == 1L) {
      if (den > 0) num / den else rep(NA_real_, length(num))
    } else {
      ifelse(den > 0, num / den, NA_real_)
    }
  }
  both <- dplyr::bind_rows(present = risk_present, absent = risk_absent, .id = "risk")

  # plan §8.1 D1 — state shares by window
  d1 <- states |>
    dplyr::count(window, state, name = "cells") |>
    tidyr::complete(window, state = sts, fill = list(cells = 0L)) |>
    dplyr::group_by(window) |>
    dplyr::mutate(share = cells / sum(cells)) |>
    dplyr::ungroup()

  # plan §8.1 D2 — transition matrix, pooled (window = NA) and by window
  tr <- panel[!is.na(panel$state_next), ]
  d2 <- dplyr::bind_rows(dplyr::mutate(tr, window = NA_integer_), tr) |>
    dplyr::count(window, state, state_next) |>
    tidyr::complete(window, state = sts, state_next = sts, fill = list(n = 0L)) |>
    dplyr::group_by(window, state) |>
    dplyr::mutate(share = frac(n, sum(n))) |>
    dplyr::ungroup()

  # plan §8.1 D3 — boundary exits (D-07: denominator is all eligible present rows)
  b <- params$boundary_band
  d3 <- dplyr::tibble(
    n_present = nrow(risk_present),
    n_boundary = sum(risk_present$state_next == "intermediate" &
                       risk_present$rca_next >= b[1] & risk_present$rca_next <= b[2]),
    share = frac(n_boundary, n_present)
  )

  # plan §8.1 D4 — K shares by risk set
  d4 <- both |>
    dplyr::mutate(k_group = dplyr::case_when(K == 0 ~ "0", K == 1 ~ "1", TRUE ~ ">=2")) |>
    dplyr::count(risk, k_group) |>
    tidyr::complete(risk = c("present", "absent"), k_group = c("0", "1", ">=2"),
                    fill = list(n = 0L)) |>
    dplyr::group_by(risk) |>
    dplyr::mutate(share = frac(n, sum(n))) |>
    dplyr::ungroup()

  # plan §8.1 D5, §8.2 — correlations and VIFs
  # [Claude] plan v3: omega_tail removed (it existed only for the quartile cut); keeping it
  # would also have dropped every row in drop_na() below, since it is no longer computed
  vars <- c("omega", "omega_full", "spread", "coh")
  upper <- function(R, stat) {
    ij <- which(upper.tri(R), arr.ind = TRUE)
    dplyr::tibble(stat = stat, var1 = vars[ij[, 1]], var2 = vars[ij[, 2]], value = R[ij])
  }
  d5_set <- function(d) {
    if (nrow(d) < 2) return(NULL)
    # FLAG [L-WP5-01]: feols may drop rows; na.rm = FALSE pads their residuals with NA, and cor() skips them
    # FLAG [L-WP5-04]: D-23, if any within-FE regression fails (e.g. all observations are singletons),
    # the within-FE correlations and VIFs are NA and the error message goes to `note`
    w <- tryCatch({
      res <- as.data.frame(purrr::map(stats::setNames(vars, vars), \(v) {
        fit <- fixest::feols(stats::as.formula(paste(v, "~ 1 | fe_rw + fe_tw")), data = d)
        stats::resid(fit, na.rm = FALSE)
      }))
      within <- stats::cor(res, use = "complete.obs")
      # FLAG [L-WP5-02]: a singular within-FE correlation matrix gives NA VIFs instead of an error
      vif <- tryCatch(unname(diag(solve(within))), error = \(e) rep(NA_real_, length(vars)))
      list(within = within, vif = vif, note = NA_character_)
    }, error = \(e) list(within = matrix(NA_real_, length(vars), length(vars)),
                         vif = rep(NA_real_, length(vars)), note = conditionMessage(e)))
    dplyr::bind_rows(
      upper(stats::cor(d[vars]), "raw_cor"), upper(w$within, "within_cor"),
      dplyr::tibble(stat = "vif", var1 = vars, var2 = NA_character_, value = w$vif)
    ) |>
      dplyr::mutate(n_rows = nrow(d), note = w$note)
  }
  d5_rows <- tidyr::drop_na(dplyr::filter(both, K >= 2), dplyr::all_of(vars))
  d5 <- dplyr::bind_rows(purrr::map(split(d5_rows, d5_rows$risk), d5_set), .id = "risk")

  # plan §8.1 D6 — drop audit
  panel_steps <- c("last_window", "first_window", "region_missing_prev", "missing_next",
                   "not_risk_set", "no_strong_neighbours", "eligible")
  d6 <- dplyr::bind_rows(
    dplyr::transmute(clean_audit, part = "cleaning", step, n = rows_before - rows_after,
                     rows_before, rows_after),
    panel |>
      dplyr::mutate(step = factor(dplyr::coalesce(drop_reason, "eligible"), levels = panel_steps)) |>
      dplyr::count(step, .drop = FALSE) |>
      dplyr::mutate(step = as.character(step), part = "panel",
                    rows_before = NA_integer_, rows_after = NA_integer_)
  )

  # plan §8.1 D7 — present -> undefined
  d7 <- dplyr::tibble(
    n_present = nrow(risk_present),
    n_undefined = sum(risk_present$state_next == "undefined"),
    share = frac(n_undefined, n_present)
  )

  # plan §8.1 D8 — K >= 2 among absent rows with K >= 1
  k1 <- risk_absent[risk_absent$K >= 1, ]
  d8 <- dplyr::tibble(n_k_ge1 = nrow(k1), n_k_ge2 = sum(k1$K >= 2),
                      share = frac(n_k_ge2, n_k_ge1))

  # plan §8.3 R2 — primary H2 test
  # FLAG [L-WP5-03]: D8 share NA (no absent rows with K >= 1) gives "joint"; neither H2 test is estimable then
  h2_primary <- if (isTRUE(d8$share < params$h2_switch)) "spread" else "joint"

  out <- list(d1 = d1, d2 = d2, d3 = d3, d4 = d4, d5 = d5, d6 = d6, d7 = d7, d8 = d8,
              decisions = list(h2_primary = h2_primary))
  d2_sums <- dplyr::summarise(d2, total = sum(n), s = sum(share),
                              all_na = all(is.na(share)), .by = c(window, state))
  d4_sums <- dplyr::summarise(d4, total = sum(n), s = sum(share), .by = risk)
  stopifnot(
    identical(names(out), c(paste0("d", 1:8), "decisions")),
    all(purrr::map_lgl(out[paste0("d", 1:8)], inherits, "tbl_df")),
    out$decisions$h2_primary %in% c("joint", "spread"),
    all(abs(tapply(d1$share, d1$window, sum) - 1) < 1e-9),
    all(abs(d2_sums$s[d2_sums$total > 0] - 1) < 1e-9),
    all(d2_sums$all_na[d2_sums$total == 0]),
    all(abs(d4_sums$s[d4_sums$total > 0] - 1) < 1e-9),
    all(c(d3$share, d7$share, d8$share, d2$share, d4$share) >= 0, na.rm = TRUE),
    all(c(d3$share, d7$share, d8$share, d2$share, d4$share) <= 1, na.rm = TRUE)
  )
  out
}

#' Write Gate 1 tables
#'
#' @description Writes one CSV per diagnostic D1-D8 and one for the R2 decision to
#'   `params$outputs$gate1_dir` (plan §8, §2 outputs).
#' @param gate1 C12 `gate1`.
#' @param params Parameter list from `make_params()`.
#' @return Character vector of the nine file paths (d1.csv ... d8.csv, decisions.csv).
write_gate1 <- function(gate1, params) {
  dir <- params$outputs$gate1_dir
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  tabs <- c(gate1[paste0("d", 1:8)], list(decisions = dplyr::tibble(h2_primary = gate1$decisions$h2_primary)))
  paths <- file.path(dir, paste0(names(tabs), ".csv"))
  purrr::walk2(tabs, paths, readr::write_csv)
  stopifnot(is.character(paths), length(paths) == 9, !anyDuplicated(paths))
  paths
}
