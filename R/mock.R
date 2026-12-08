#' Make mock patent data
#'
#' @description Builds a raw patent table (C0) that exercises every code path of the pipeline;
#'   it is built for coverage, not realism (plan §3.1, §3.2, §3.3, §4.4, §7.1; D-10).
#' @param params Parameter list from `make_params()`.
#' @param n_patents Number of patents.
#' @param seed Random seed; `set.seed()` is called, so the global RNG state changes.
#' @return C0 `patents_raw`: a tibble with the four columns named by `params$cols`
#'   (patent chr, region chr, tech chr, year int). Includes a few exact duplicate rows.
#' @details Design: 30 regions (6 prefixes x 5 sizes) plus 3 extra-regio codes; 24 technologies in
#'   6 groups of 4 whose members straddle two sections. Each region x group is "on" or "off" per
#'   window, switching abruptly (two-state Markov chain; stationary share on = 1/3; at least one
#'   group on per region), so that present, undefined, intermediate and absent states and enter /
#'   lose moves occur. A patent draws its technologies from one group of its home region (weight 10
#'   if on, 0.02 if off; 3 % noise: any technology); co-inventor regions are drawn where that group
#'   is on. One region has no patents before the fourth window index (2008 window) and one
#'   technology has none in the fifth.
make_mock_patents <- function(params, n_patents = 20000L, seed = params$seed) {
  set.seed(seed)
  cols <- unlist(params$cols[c("patent", "region", "tech", "year")])
  pcol <- cols[["patent"]]
  rcol <- cols[["region"]]
  tcol <- cols[["tech"]]
  ycol <- cols[["year"]]
  a <- params$window_anchor
  len <- params$window_length

  # coverage: plan §3.2 — several region prefixes, extra-regio codes
  prefixes <- c("DE", "FR", "IT", "ES", "EL", "UK")
  regions <- paste0(rep(prefixes, each = 5L), c("11", "21", "31", "41", "51"))
  r_size <- rep(c(3, 2, 1.5, 2, 1.5), times = length(prefixes))
  extra <- paste0(c("DE", "FR", "IT"), "ZZ")
  n_r <- length(regions)

  # coverage: plan §6.5 — 6 sections x 4 classes; groups of 4 shifted by 2 so they mix sections
  techs <- paste0(rep(c("A", "B", "C", "F", "G", "H"), each = 4L), sprintf("%02d", 1:4), "A")
  rotated <- techs[(seq_along(techs) + 1L) %% length(techs) + 1L]
  groups <- split(rotated, rep(seq_len(6L), each = 4L))

  # coverage: plan §3.3 — incomplete windows at both ends (start; end after the trim)
  years <- (a - 2L * len - 2L):(a + 5L * len + 1L)
  year <- rep_len(years, n_patents)
  t_all <- (years - a) %/% len
  n_t <- length(unique(t_all))
  t_idx <- (year - a) %/% len - min(t_all) + 1L

  # coverage: plan §7.1 — active grid changes: region 5 has no patents in window indices 1-3
  # (enters at index 4, the 2008 window); tech 12 has none at index 5 (an interior window)
  new_r <- 5L
  gap_tech <- techs[12L]

  # coverage: plan §4.4, §7.2 — each region x group switches abruptly on/off (Markov chain), so
  # absent -> present (enter) and present -> absent (lose) occur; every region keeps >= 1 group on
  # FLAG [L-WP0-01]: coverage of present -> undefined and of K = 0, 1, >= 2 is by design, not verified
  p_off <- 0.25
  p_on <- 0.125
  w_on <- 10
  w_off <- 0.02
  on <- matrix(runif(n_r * 6L) < p_on / (p_on + p_off), n_r)
  prof <- array(0, c(n_r, 6L, n_t))
  for (w in seq_len(n_t)) {
    if (w > 1L) on <- ifelse(on, runif(n_r * 6L) > p_off, runif(n_r * 6L) < p_on)
    none <- which(rowSums(on) == 0L)
    on[cbind(none, sample.int(6L, length(none), replace = TRUE))] <- TRUE
    prof[, , w] <- ifelse(on, w_on, w_off)
  }

  # coverage: plan §3.1 — one patent: its regions and classes (the table is their cross product)
  one_patent <- \(w) {
    open <- if (w < 4L) setdiff(seq_len(n_r), new_r) else seq_len(n_r)
    r <- open[sample.int(length(open), 1L, prob = r_size[open])]
    g <- sample.int(6L, 1L, prob = prof[r, , w])
    k <- sample.int(3L, 1L, prob = c(0.70, 0.20, 0.10))
    m <- sample.int(3L, 1L, prob = c(0.50, 0.30, 0.20))
    pool <- if (runif(1L) < 0.03) techs else groups[[g]]
    if (w == 5L) pool <- setdiff(pool, gap_tech)
    # co-inventor regions are drawn where group g is on, so they do not blur absence elsewhere
    others <- setdiff(open, r)
    co <- others[sample.int(length(others), k - 1L, prob = r_size[others] * prof[others, g, w])]
    regs <- regions[c(r, co)]
    u <- runif(2L)
    if (u[1L] < 0.06) regs <- c(regs, sample(extra, 1L))
    if (u[2L] < 0.02) regs <- sample(extra, 1L)
    list(region = regs, tech = sample(pool, m))
  }
  draws <- purrr::map(t_idx, one_patent)

  out <- dplyr::tibble(
    patent = sprintf("P%05d", seq_len(n_patents)),
    year = year,
    region = purrr::map(draws, "region"),
    tech = purrr::map(draws, "tech")
  ) |>
    tidyr::unnest(region) |>
    tidyr::unnest(tech)
  out <- out[c("patent", "region", "tech", "year")]
  names(out) <- unname(cols)

  # coverage: plan §3.2 step 3 — 100 exact duplicate rows (copies, so `year` stays constant)
  out <- dplyr::bind_rows(out, out[sample.int(nrow(out), 100L), ])

  per_patent <- dplyr::summarise(
    out,
    .by = dplyr::all_of(pcol),
    n_year = dplyr::n_distinct(.data[[ycol]]),
    n_pair = dplyr::n_distinct(.data[[rcol]], .data[[tcol]]),
    n_cross = dplyr::n_distinct(.data[[rcol]]) * dplyr::n_distinct(.data[[tcol]])
  )
  stopifnot(
    identical(names(out), unname(cols)),
    is.character(out[[pcol]]),
    is.character(out[[rcol]]),
    is.character(out[[tcol]]),
    is.integer(out[[ycol]]),
    !anyNA(out),
    anyDuplicated(out) > 0L,
    nrow(per_patent) == n_patents,
    all(per_patent$n_year == 1L),
    all(per_patent$n_pair == per_patent$n_cross),
    any(grepl(params$drop_region_pattern, out[[rcol]])),
    dplyr::n_distinct(substr(out[[rcol]], 1L, params$region_prefix_chars)) > 1L
  )
  out
}
