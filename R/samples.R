#' Density bins
#'
#' @description Assigns `bin_0` to zero density and `d01`, `d02`, ... to the deciles of the
#'   positive values (unique type-7 breaks, `cut(include.lowest = TRUE, right = TRUE)`, plan §7.4,
#'   D-06).
#' @param x Numeric vector of densities in [0, 1], no NA.
#' @param params Parameter list from `make_params()`.
#' @return Character vector, same length as `x`.
density_bins <- function(x, params) {
  pos <- x > 0
  breaks <- unique(stats::quantile(x[pos], probs = seq(0, 1, length.out = params$n_bins + 1),
                                   type = params$quantile_type, names = FALSE))
  # FLAG [L-WP4-01]: ties give fewer than 11 breaks; unique breaks are used (one bin if only one)
  idx <- if (length(breaks) < 2) rep(1L, sum(pos)) else
    as.integer(cut(x[pos], breaks, include.lowest = TRUE, right = TRUE))
  out <- rep("bin_0", length(x))
  out[pos] <- sprintf("d%02d", idx)
  out
}

#' Risk-set sample
#'
#' @description Keeps the eligible rows of one risk set and adds the depth control, density bins,
#'   standardised measures, K indicators and fixed-effect identifiers (plan §7.3-§7.6).
#' @param panel C9 `panel`.
#' @param risk Character(1), `"present"` or `"absent"`.
#' @param scale_params C10 `scale_params`.
#' @param params Parameter list from `make_params()`.
#' @return C11 `risk_present` or `risk_absent`.
make_risk_set <- function(panel, risk, scale_params, params) {
  rs <- risk
  mu <- stats::setNames(scale_params$mean, scale_params$measure)
  sdv <- stats::setNames(scale_params$sd, scale_params$measure)

  ctr <- function(x, keep) x - mean(x[keep], na.rm = TRUE)

  # plan §7.3 — depth control; §7.4 — bins; §7.5 — standardisation; §7.6 — identifiers
  out <- panel |>
    dplyr::filter(is.na(drop_reason), risk == rs) |>
    dplyr::mutate(
      ell = if (rs == "present") log(rca) else log1p(rca),
      omega_bin = density_bins(omega, params),
      omega_full_bin = density_bins(omega_full, params),
      spread_z = (spread - mu[["spread"]]) / sdv[["spread"]],
      coh_z = (coh - mu[["coh"]]) / sdv[["coh"]],
      omega_z = (omega - mu[["omega"]]) / sdv[["omega"]],
      # [Claude] plan v3: density moderates arrangement; interactions built as explicit columns
      # (plan §9.1). Each factor is centred on this risk set's K >= 2 rows (the column-5 sample),
      # so the main effects are slopes at that sample's means, not at the pooled mean (review)
      spread_x_omega = ctr(spread_z, K >= 2L) * ctr(omega_z, K >= 2L),
      coh_x_omega = ctr(coh_z, K >= 2L) * ctr(omega_z, K >= 2L),
      k_ge1 = K >= 1L,
      k_ge2 = K >= 2L,
      fe_rw = paste(region, window, sep = ":"),
      fe_tw = paste(tech, window, sep = ":")
    )

  bins <- c("bin_0", sprintf("d%02d", seq_len(params$n_bins)))
  stopifnot(
    identical(names(out), c(names(panel), "ell", "omega_bin", "omega_full_bin", "spread_z",
                            "coh_z", "omega_z", "spread_x_omega", "coh_x_omega", "k_ge1", "k_ge2",
                            "fe_rw", "fe_tw")),
    !anyDuplicated(out[c("region", "tech", "window")]),
    all(out$risk == rs), all(is.na(out$drop_reason)),
    is.finite(out$ell) |> all(),
    all(out$omega_bin %in% bins), all(out$omega_full_bin %in% bins),
    identical(is.na(out$spread_z), is.na(out$spread)),
    identical(is.na(out$coh_z), is.na(out$coh)),
    !anyNA(out$omega_z)
  )
  out
}
