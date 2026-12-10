#' Structure measures of one region
#'
#' @description Computes densities, supporters, spread, cohesion and same-section share for all
#'   technologies of one region, leaving the region out of the space (plan §5.3-5.4, §6.6).
#' @param space C7 `space` of one window; `space$rule` picks the link rule (plan §5.4 v3).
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

  # [Claude] plan §5.4 v3 — the link rule is the only line that differs between rules.
  # significance (main): links that beat chance, tested on the leave-one-out counts C-, u-, R - 1,
  # so region r's own holdings never decide which of its links count (review finding 1);
  # quartile (v1 check): leave-one-out links >= tau; unpruned (check): every positive link.
  # omega_tail (v1) is removed: it only checked the quartile cut, which is no longer the main rule.
  loo_sig <- function() {
    Ui <- matrix(um, I, I)
    Uj <- t(Ui)
    R1 <- length(space$regions) - 1
    Cm <- space$C - tcrossprod(m)
    # [Claude] review N1: pairs with no overlap have p = 1, so only the others are tested
    p <- matrix(1, I, I)
    on <- Cm > 0
    p[on] <- stats::phyper(Cm[on] - 1, Uj[on], R1 - Uj[on], Ui[on], lower.tail = FALSE)
    out <- p < space$p_link
    diag(out) <- FALSE
    out
  }
  keep_link <- switch(
    space$rule,
    significance = loo_sig(),
    quartile = Phi >= space$tau,
    unpruned = Phi > 0
  )
  Phit <- Phi * keep_link

  # plan §6.6 step 5 — density, supporters
  W <- Phit * mm
  omega <- ratio(rowSums(W), rowSums(Phit))
  K <- as.integer(rowSums(W > 0))

  # plan §6.6 step 6 — spread (Renyi-2 entropy of the supporter weights = log effective number)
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
    omega = omega, omega_full = omega_full,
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
    identical(names(out), c("region", "tech", "window", "omega", "omega_full",
                            "K", "spread", "coh", "sigma")),
    nrow(out) == length(space$regions) * length(space$techs),
    !anyDuplicated(out[c("region", "tech", "window")]),
    is.integer(out$K), all(out$K >= 0),
    in01(out$omega), in01(out$omega_full), in01(out$coh), in01(out$sigma),
    all(out$spread >= -1e-9, na.rm = TRUE),
    # [Claude] test by construction: Spread is an entropy, so 0 <= Spread <= log K (equality iff
    # equal weights); this is the identity Spread = log K - log(1 + CV^2) with CV^2 >= 0
    all(out$spread <= log(pmax(out$K, 1)) + 1e-9, na.rm = TRUE),
    identical(is.na(out$spread), out$K == 0L),
    identical(is.na(out$coh), out$K < 2L),
    identical(is.na(out$sigma), out$K == 0L)
  )
  out
}
