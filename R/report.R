#' Coefficient table of a model list
#'
#' @description One row per model x term from `fixest::coeftable()` (plan §9.7).
#' @param models Named list of C13 models, names `<outcome>_c<column>`.
#' @param table Character(1), `"table1"` or `"table2"`.
#' @return C14 tibble.
coef_table <- function(models, table) {
  dplyr::bind_rows(purrr::imap(models, \(m, name) {
    ct <- fixest::coeftable(m$fit)
    dplyr::tibble(
      table = table, model = name, outcome = sub("_c[0-9]+$", "", name),
      column = as.integer(sub(".*_c", "", name)), term = rownames(ct),
      estimate = ct[, 1], std_error = ct[, 2], t_value = ct[, 3], p_value = ct[, 4],
      nobs = stats::nobs(m$fit), nobs_removed = m$n_input - stats::nobs(m$fit)
    )
  }))
}

#' Write Table 1
#'
#' @description Writes the coefficient table of the survival models as CSV (plan §9.7).
#' @param models_A C13 `models_A`.
#' @param params Parameter list from `make_params()`.
#' @return Character(1), path of the file written.
write_table1 <- function(models_A, params) {
  # plan §9.7 — coefficient table
  tab <- coef_table(models_A, "table1")
  dir.create(dirname(params$outputs$table1), recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(tab, params$outputs$table1, row.names = FALSE)

  stopifnot(
    identical(names(tab), c("table", "model", "outcome", "column", "term", "estimate",
                            "std_error", "t_value", "p_value", "nobs", "nobs_removed")),
    file.exists(params$outputs$table1)
  )
  params$outputs$table1
}

#' Write Table 2, the H2 table and the ratios
#'
#' @description Writes the entry coefficient table, the H2 Wald tests and the structure-to-density
#'   ratios as CSV (plan §9.7).
#' @param models_B C13 `models_B`.
#' @param h2 C13 `h2`.
#' @param ratios C13 `ratios`.
#' @param params Parameter list from `make_params()`.
#' @return Character(3), paths of the files written (table 2, H2, ratios).
write_table2 <- function(models_B, h2, ratios, params) {
  # plan §9.7 — Table 2, H2 table (primary flag), ratios
  tab <- coef_table(models_B, "table2")
  h2_tab <- dplyr::transmute(h2$wald, version, statistic = stat, df, p_value,
                             primary = version == h2$primary)
  out <- unlist(params$outputs[c("table2", "h2", "ratios")])
  for (d in unique(dirname(out))) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(tab, out[["table2"]], row.names = FALSE)
  utils::write.csv(h2_tab, out[["h2"]], row.names = FALSE)
  utils::write.csv(ratios, out[["ratios"]], row.names = FALSE)

  stopifnot(
    identical(names(tab), c("table", "model", "outcome", "column", "term", "estimate",
                            "std_error", "t_value", "p_value", "nobs", "nobs_removed")),
    identical(names(h2_tab), c("version", "statistic", "df", "p_value", "primary")),
    sum(h2_tab$primary) == 1L, all(file.exists(out))
  )
  unname(out)
}

#' Write Figure 1
#'
#' @description Plots the bin coefficients with 95 % intervals against each bin's mean regressor,
#'   one facet per panel x tercile, quintile 1 as reference at 0 (plan §9.6).
#' @param fig1 C13 `fig1`.
#' @param params Parameter list from `make_params()`.
#' @return Character(1), path of the PDF written.
write_figure1 <- function(fig1, params) {
  # plan §9.6 — bin coefficients joined to bin means; reference bins at 0
  coefs <- dplyr::bind_rows(purrr::imap(fig1[c("spread", "coh")], \(m, panel) {
    ct <- fixest::coeftable(m$fit)
    ct <- ct[grepl("^bin_t[0-9]+_q[0-9]+$", rownames(ct)), , drop = FALSE]
    dplyr::tibble(panel = panel, tercile = as.integer(sub("^bin_t([0-9]+)_q.*", "\\1", rownames(ct))),
                  quintile = as.integer(sub(".*_q([0-9]+)$", "\\1", rownames(ct))),
                  estimate = ct[, 1], std_error = ct[, 2])
  }))
  d <- dplyr::left_join(fig1$bins, coefs, by = c("panel", "tercile", "quintile")) |>
    dplyr::mutate(panel = factor(panel, levels = c("spread", "coh")),
                  estimate = dplyr::if_else(quintile == 1L, 0, estimate),
                  std_error = dplyr::if_else(quintile == 1L, 0, std_error))

  # plan §9.6 — plot and caption
  p <- ggplot2::ggplot(d, ggplot2::aes(mean_x, estimate,
                                       ymin = estimate - 1.96 * std_error,
                                       ymax = estimate + 1.96 * std_error)) +
    ggplot2::geom_pointrange() +
    ggplot2::facet_wrap(~ panel + tercile, nrow = 2, scales = "free", labeller = "label_both") +
    ggplot2::labs(x = "Bin mean of the measure", y = "Quintile effect on exit (vs. quintile 1)",
                  caption = paste("Each panel shows a slope within its tercile;",
                                  "levels are not comparable across panels."))
  dir.create(dirname(params$outputs$figure1), recursive = TRUE, showWarnings = FALSE)
  ggplot2::ggsave(params$outputs$figure1, p, width = params$fig_size[["width"]],
                  height = params$fig_size[["height"]])

  stopifnot(file.exists(params$outputs$figure1))
  params$outputs$figure1
}
