#' Structure measures of one region
#'
#' @description Computes densities, supporters, spread, cohesion and same-section share for all
#'   technologies of one region, leaving the region out of the space (plan §5.3-5.4, §6.6).
#' @param space C7 `space` of one window.
#' @param r_index Integer(1), row of `space$M` (position in `space$regions`).
#' @return C8 rows of this region: one per technology.
structure_region <- function(space, r_index) {
  I <- length(space$techs)
  m <- as.numeric(space$M[r_index, ])

  # plan §6.6 steps 1-2 — leave region out, proximity (0 where the denominator is 0)
  um <- space$u - m
  Phi <- (space$C - tcrossprod(m)) / pmax(outer(um, um, pmax), 1)
  diag(Phi) <- 0
  ratio <- function(num, den) ifelse(den > 0, num / den, NA_real_)
  mm <- rep(m, each = I)

  # plan §6.6 step 3 — unpruned density
  omega_full <- ratio(rowSums(Phi * mm), rowSums(Phi))

  # plan §6.6 step 4 — pruning, tail density
  Phit <- Phi * (Phi >= space$tau)
  Tl <- Phi - Phit
  omega_tail <- ratio(rowSums(Tl * mm), rowSums(Tl))

  # plan §6.6 step 5 — density, supporters
  W <- Phit * mm
  omega <- ratio(rowSums(W), rowSums(Phit))
  K <- as.integer(rowSums(W > 0))

  # plan §6.6 step 6 — spread
  P <- W / rowSums(W)
  P[K == 0, ] <- 0
  hhi <- rowSums(P * P)
  spread <- ifelse(K >= 1, -log(hhi), NA_real_)

  # plan §6.6 step 7 — cohesion
  coh <- ifelse(K >= 2, rowSums((P %*% Phit) * P) / (1 - hhi), NA_real_)

  # plan §6.6 step 8 — same-section share
  sigma <- ifelse(K >= 1, rowSums(P * space$section_eq), NA_real_)

  out <- dplyr::tibble(
    region = space$regions[r_index], tech = space$techs, window = space$window,
    omega = omega, omega_full = omega_full, omega_tail = omega_tail,
    K = K, spread = spread, coh = coh, sigma = sigma
  )
  stopifnot(length(m) == I)
  out
}

#' Structure measures of one window
#'
#' @description Applies `structure_region()` to every region of the window and checks the result
#'   once (plan §6).
#' @param space C7 `space` of one window.
#' @return C8 `structure`: one row per region × tech of the window.
structure_window <- function(space) {
  out <- dplyr::bind_rows(purrr::map(seq_along(space$regions), \(r) structure_region(space, r)))
  # D-16: tolerance for rounding noise just outside [0, 1]
  in01 <- function(x) all(x >= -1e-9 & x <= 1 + 1e-9, na.rm = TRUE)
  stopifnot(
    identical(names(out), c("region", "tech", "window", "omega", "omega_full", "omega_tail",
                            "K", "spread", "coh", "sigma")),
    nrow(out) == length(space$regions) * length(space$techs),
    !anyDuplicated(out[c("region", "tech", "window")]),
    is.integer(out$K), all(out$K >= 0),
    in01(out$omega), in01(out$omega_full), in01(out$omega_tail), in01(out$coh), in01(out$sigma),
    all(out$spread >= -1e-9, na.rm = TRUE),
    identical(is.na(out$spread), out$K == 0L),
    identical(is.na(out$coh), out$K < 2L),
    identical(is.na(out$sigma), out$K == 0L)
  )
  out
}
