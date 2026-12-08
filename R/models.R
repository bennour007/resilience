# Column specifications of Tables 1 and 2 (plan §9.2): regressors, sample flag, density-bin FE.
col_spec <- list(
  list(x = character(0), s = NA_character_, bin = "omega_bin"),
  list(x = "spread_z", s = "k_ge1", bin = "omega_bin"),
  list(x = "spread_z", s = "k_ge2", bin = "omega_bin"),
  list(x = "coh_z", s = "k_ge2", bin = "omega_bin"),
  list(x = c("spread_z", "coh_z"), s = "k_ge2", bin = "omega_bin"),
  list(x = c("spread_z", "coh_z", "sigma"), s = "k_ge2", bin = "omega_bin"),
  list(x = c("spread_z", "coh_z"), s = "k_ge2", bin = "omega_full_bin")
)

#' Fit one linear probability model
#'
#' @description Runs `fixest::feols` with two-way clustering on region and tech (plan §9.1).
#' @param data Data frame holding every column named in `y`, `x`, `fe`, plus `region`, `tech`.
#' @param y Character(1), outcome column.
#' @param x Character, regressor columns (complete list).
#' @param fe Character, fixed-effect columns.
#' @return C13 model: `list(fit = <fixest>, n_input = <int>)`.
fit_one <- function(data, y, x, fe) {
  f <- stats::as.formula(paste0(y, " ~ ", paste(x, collapse = " + "), " | ",
                                paste(fe, collapse = " + ")))
  list(fit = fixest::feols(f, data = data, cluster = ~ region + tech), n_input = nrow(data))
}

#' Fit the columns of Table 1 / Table 2
#'
#' @description Fits the requested columns of `col_spec` for one outcome (plan §9.2-§9.3).
#' @param data C11 risk set.
#' @param y Character(1), outcome column.
#' @param ids Integer, column numbers in `col_spec`.
#' @return Named list `<y>_c<id>` of C13 models.
fit_cols <- function(data, y, ids) {
  fits <- purrr::map(ids, \(i) {
    sp <- col_spec[[i]]
    d <- if (is.na(sp$s)) data else data[data[[sp$s]], ]
    fit_one(d, y, c(sp$x, "ell", "h"), c("fe_rw", "fe_tw", sp$bin))
  })
  purrr::set_names(fits, paste0(y, "_c", ids))
}

#' Table 1 models
#'
#' @description Survival models on the present risk set: `exit` and `lose` columns 1-7, and
#'   `exit_bound` column 5 (plan §9.2).
#' @param risk_present C11 `risk_present`.
#' @return C13 `models_A`.
fit_table1 <- function(risk_present) {
  # plan §9.2 — Table 1
  out <- c(fit_cols(risk_present, "exit", 1:7), fit_cols(risk_present, "lose", 1:7),
           fit_cols(risk_present, "exit_bound", 5))

  stopifnot(
    identical(names(out), c(paste0("exit_c", 1:7), paste0("lose_c", 1:7), "exit_bound_c5")),
    all(vapply(out, \(m) inherits(m$fit, "fixest") && m$n_input > 0, logical(1)))
  )
  out
}

#' Table 2 models
#'
#' @description Entry models on the absent risk set: `enter` columns 1-5 (plan §9.3).
#' @param risk_absent C11 `risk_absent`.
#' @return C13 `models_B`.
fit_table2 <- function(risk_absent) {
  # plan §9.3 — Table 2
  out <- fit_cols(risk_absent, "enter", 1:5)

  stopifnot(
    identical(names(out), paste0("enter_c", 1:5)),
    all(vapply(out, \(m) inherits(m$fit, "fixest") && m$n_input > 0, logical(1)))
  )
  out
}

#' H2 stacked test
#'
#' @description Stacks the scaled `lose` (D = 1) and `enter` (D = 0) samples, fits the joint and
#'   spread-only versions and computes the Wald test of theta = 0 (plan §9.4).
#' @param risk_present C11 `risk_present`.
#' @param risk_absent C11 `risk_absent`.
#' @param decisions `gate1$decisions` (C12), with `h2_primary`.
#' @return C13 `h2`.
fit_h2 <- function(risk_present, risk_absent, decisions) {
  # plan §9.4 — stacked samples, scaling, explicit interaction columns
  versions <- list(joint = list(x = c("spread_z", "coh_z"), s = "k_ge2"),
                   spread = list(x = "spread_z", s = "k_ge1"))
  keep <- c("region", "tech", "spread_z", "coh_z", "ell", "h", "fe_rw", "fe_tw", "omega_bin")
  fits <- purrr::map(versions, \(v) {
    p <- risk_present[risk_present[[v$s]], ]
    e <- risk_absent[risk_absent[[v$s]], ]
    d <- dplyr::bind_rows(
      dplyr::mutate(p[keep], D = 1L, y_t = -p$lose / mean(p$lose)),
      dplyr::mutate(e[keep], D = 0L, y_t = e$enter / mean(e$enter))
    ) |>
      dplyr::mutate(
        spread_z_x_D = spread_z * D, coh_z_x_D = coh_z * D,
        ell_d1 = ell * D, ell_d0 = ell * (1L - D), h_d1 = h * D, h_d0 = h * (1L - D),
        fe_rw_D = paste(fe_rw, D, sep = ":"), fe_tw_D = paste(fe_tw, D, sep = ":"),
        omega_bin_D = paste(omega_bin, D, sep = ":")
      )
    fit_one(d, "y_t", c(v$x, paste0(v$x, "_x_D"), "ell_d1", "ell_d0", "h_d1", "h_d0"),
            c("fe_rw_D", "fe_tw_D", "omega_bin_D"))
  })

  # plan §9.4 — Wald statistic on theta from coef() and vcov()
  wald <- dplyr::bind_rows(purrr::imap(fits, \(m, name) {
    theta <- paste0(versions[[name]]$x, "_x_D")
    b <- stats::coef(m$fit)[theta]
    V <- stats::vcov(m$fit)[theta, theta, drop = FALSE]
    stat <- drop(crossprod(b, solve(V, b)))
    dplyr::tibble(version = name, stat = stat, df = length(theta),
                  p_value = stats::pchisq(stat, df = length(theta), lower.tail = FALSE))
  }))
  out <- list(joint = fits$joint, spread = fits$spread, wald = wald,
              primary = decisions$h2_primary)

  stopifnot(
    identical(names(out), c("joint", "spread", "wald", "primary")),
    identical(wald$version, c("joint", "spread")), all(wald$stat >= 0),
    out$primary %in% c("joint", "spread")
  )
  out
}

#' Structure-to-density ratios
#'
#' @description Column 5 for `lose` and `enter` with standardised linear omega, and the ratios
#'   beta_S / beta_omega and beta_C / beta_omega (plan §9.5).
#' @param risk_present C11 `risk_present`.
#' @param risk_absent C11 `risk_absent`.
#' @return C13 `ratios`: `outcome`, `measure`, `beta`, `beta_omega`, `ratio`.
fit_ratios <- function(risk_present, risk_absent) {
  # plan §9.5 — ratios
  out <- dplyr::bind_rows(purrr::imap(list(lose = risk_present, enter = risk_absent), \(d, y) {
    m <- fit_one(d[d$k_ge2, ], y, c("spread_z", "coh_z", "omega_z", "ell", "h"),
                 c("fe_rw", "fe_tw"))
    b <- stats::coef(m$fit)
    dplyr::tibble(outcome = y, measure = c("spread", "coh"),
                  beta = unname(b[c("spread_z", "coh_z")]), beta_omega = unname(b[["omega_z"]]),
                  ratio = beta / beta_omega)
  }))

  stopifnot(
    identical(names(out), c("outcome", "measure", "beta", "beta_omega", "ratio")),
    nrow(out) == 4L
  )
  out
}

#' Quantile bin index
#'
#' @description Assigns `x` to `k` quantile bins by `cut(include.lowest = TRUE, right = TRUE)`
#'   on the unique type-7 breaks, numbered consecutively (D-06).
#' @param x Numeric vector, no NA.
#' @param k Integer(1), number of bins.
#' @param params Parameter list from `make_params()`.
#' @return Integer vector, same length as `x`.
quantile_index <- function(x, k, params) {
  breaks <- unique(stats::quantile(x, probs = seq(0, 1, length.out = k + 1),
                                   type = params$quantile_type, names = FALSE))
  # FLAG [L-WP6-01]: ties can leave fewer than k bins; unique breaks are used (one bin if only one)
  if (length(breaks) < 2) return(rep(1L, length(x)))
  as.integer(cut(x, breaks, include.lowest = TRUE, right = TRUE))
}

#' Figure 1 models
#'
#' @description Within omega terciles, quintile-bin regressions of `exit` on Spread (control coh)
#'   and on coh (control Spread), present risk set, K >= 2 (plan §9.6).
#' @param risk_present C11 `risk_present`.
#' @param params Parameter list from `make_params()`.
#' @return C13 `fig1`: `spread`, `coh`, `bins`.
fit_figure1 <- function(risk_present, params) {
  # plan §9.6 — terciles of omega, quintiles of the measure within tercile
  base <- risk_present[risk_present$k_ge2, ]
  base$tercile <- quantile_index(base$omega, params$n_terciles, params)
  res <- purrr::imap(c(spread = "coh_z", coh = "spread_z"), \(ctrl, m) {
    d <- dplyr::mutate(dplyr::group_by(base, tercile),
                       quintile = quantile_index(.data[[m]], params$n_quintiles, params))
    d <- dplyr::ungroup(d)
    cells <- dplyr::filter(dplyr::distinct(d, tercile, quintile), quintile >= 2L)
    for (k in seq_len(nrow(cells))) {
      d[[sprintf("bin_t%d_q%d", cells$tercile[k], cells$quintile[k])]] <-
        as.integer(d$tercile == cells$tercile[k] & d$quintile == cells$quintile[k])
    }
    dummies <- sprintf("bin_t%d_q%d", cells$tercile, cells$quintile)
    list(
      model = fit_one(d, "exit", c(dummies, ctrl, "ell", "h"), c("fe_rw", "fe_tw", "omega_bin")),
      bins = dplyr::summarise(dplyr::group_by(d, tercile, quintile), mean_x = mean(.data[[m]]),
                              .groups = "drop") |> dplyr::mutate(panel = m, .before = 1)
    )
  })
  out <- list(spread = res$spread$model, coh = res$coh$model,
              bins = dplyr::bind_rows(res$spread$bins, res$coh$bins))

  stopifnot(
    identical(names(out), c("spread", "coh", "bins")),
    identical(names(out$bins), c("panel", "tercile", "quintile", "mean_x")),
    inherits(out$spread$fit, "fixest"), inherits(out$coh$fit, "fixest")
  )
  out
}
