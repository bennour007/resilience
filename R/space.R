#' Build the technology space of one window
#'
#' @description Computes the presence matrix, co-occurrence counts, full-sample proximity, link
#'   threshold and same-section indicator of one window (plan §5.1-5.2, §6.5).
#' @param states C6 `states`.
#' @param window_id Integer(1), the window to build.
#' @param params Parameter list from `make_params()`.
#' @return C7 `space` for this window.
build_space <- function(states, window_id, params) {
  # plan §5.1 — full-sample counts
  s <- states[states$window == window_id, ]
  regions <- sort(unique(s$region))
  techs <- sort(unique(s$tech))
  on <- s[s$M == 1L, ]
  M <- Matrix::sparseMatrix(
    i = match(on$region, regions), j = match(on$tech, techs), x = rep(1, nrow(on)),
    dims = c(length(regions), length(techs))
  )
  C <- as.matrix(Matrix::crossprod(M))
  u <- as.numeric(Matrix::colSums(M))

  # plan §5.2 — full-sample proximity and link threshold
  # counts are integers, so pmax(den, 1) only changes the 0/0 cells, where C = 0 (D-04)
  Phi <- C / pmax(outer(u, u, pmax), 1)
  diag(Phi) <- 0
  pos <- Phi[upper.tri(Phi)]
  pos <- pos[pos > 0]
  # FLAG [L-WP3-01]: no positive proximity in the window gives tau = Inf (no link survives pruning)
  tau <- if (length(pos) == 0) Inf else
    unname(stats::quantile(pos, params$q_link, type = params$quantile_type))

  # plan §6.5 — same-section indicator
  sec <- substr(techs, 1, params$section_chars)
  section_eq <- 1 * outer(sec, sec, "==")

  out <- list(
    window = as.integer(window_id), regions = regions, techs = techs, M = M, C = C, u = u,
    Phi = Phi, tau = tau, section_eq = section_eq
  )
  I <- length(techs)
  stopifnot(
    identical(names(out), c("window", "regions", "techs", "M", "C", "u", "Phi", "tau", "section_eq")),
    inherits(M, "dgCMatrix"), identical(dim(M), c(length(regions), I)),
    all(M@x == 1),
    identical(dim(C), c(I, I)), length(u) == I, isSymmetric(Phi), all(diag(Phi) == 0),
    all(Phi >= 0 & Phi <= 1), length(tau) == 1, !is.na(tau), identical(dim(section_eq), c(I, I))
  )
  out
}

