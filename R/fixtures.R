# Hand-computed fixtures (WP8). All expected values are worked out by hand; the arithmetic is in the
# comments. Two pairs: (1) plan §4 measurement; (2) plan §5 space and §6 structure.

# ---------------------------------------------------------------------------------------------
# Pair 1 — plan §4: patents -> counts -> grid -> RCA -> states
# ---------------------------------------------------------------------------------------------

#' Fixture patents
#'
#' @description Builds a small C2 `patents_clean` table with known fractional counts (plan §4.1).
#' @return C2 `patents_clean`: `patent`, `region`, `tech`, `year`, `window`.
#' @details Window 0 = years 2008-2010, window 1 = 2011-2013. Single-region single-tech patents
#'   give the integer counts; patent `P99` has regions {XA11, XB11} x techs {A01, A02}, so it adds
#'   1/4 to each of its four cells.
fixture_patents <- function() {
  single <- data.frame(
    region = c("XA11", "XB11", "XB11", "XC11", "XC11", "XC11", "XA11", "XB11", "XB11"),
    tech   = c("A01", "A02", "B01", "A01", "A02", "B01", "A01", "A01", "B01"),
    count  = c(4L, 2L, 2L, 2L, 1L, 5L, 3L, 1L, 3L),
    window = c(rep(0L, 6), rep(1L, 3)),
    year   = c(rep(2009L, 6), rep(2012L, 3)),
    stringsAsFactors = FALSE
  )
  single <- single[rep(seq_len(nrow(single)), single$count), ]
  single$patent <- sprintf("P%02d", seq_len(nrow(single)))
  multi <- data.frame(
    patent = "P99",
    expand.grid(region = c("XA11", "XB11"), tech = c("A01", "A02"), stringsAsFactors = FALSE),
    year = 2010L, window = 0L, stringsAsFactors = FALSE
  )
  rbind(single[c("patent", "region", "tech", "year", "window")], multi)
}

#' Expected measurement results for the fixture patents
#'
#' @description Hand-computed C4 `counts`, C5 `grid` and C6 `states` for `fixture_patents()`
#'   (plan §4.1-4.4).
#' @return List with `counts` (C4), `grid` (C5), `states` (C6), each sorted by window, region, tech.
#' @details
#' Window 0, n per cell (single-cell patents plus 1/4 from P99):
#'
#' |      | A01  | A02  | B01 |
#' |------|------|------|-----|
#' | XA11 | 4.25 | 0.25 | 0   |
#' | XB11 | 0.25 | 2.25 | 2   |
#' | XC11 | 2    | 1    | 5   |
#'
#' N_r = (4.5, 4.5, 8); N_i = (6.5, 3.5, 7); N_t = 17 (= 17 patents, each adds exactly 1).
#' RCA = n * N_t / (N_r * N_i).
#'
#' Window 1 (XA11, XB11 x A01, B01; XC11 and A02 are absent): n = (3, 0 / 1, 3);
#' N_r = (3, 4); N_i = (4, 3); N_t = 7.
expected_measure <- function() {
  grid <- data.frame(
    region = c(rep(c("XA11", "XB11", "XC11"), each = 3), rep(c("XA11", "XB11"), each = 2)),
    tech   = c(rep(c("A01", "A02", "B01"), 3), rep(c("A01", "B01"), 2)),
    window = c(rep(0L, 9), rep(1L, 4)),
    n      = c(4.25, 0.25, 0,
               0.25, 2.25, 2,
               2,    1,    5,
               3, 0,
               1, 3),
    stringsAsFactors = FALSE
  )
  grid$rca <- c(
    # window 0: n * 17 / (N_r * N_i)
    4.25 * 17 / (4.5 * 6.5), # 72.25 / 29.25 = 2.470 -> RCA > 1, n >= 3: present
    0.25 * 17 / (4.5 * 3.5), # 4.25 / 15.75 = 0.270  -> intermediate
    0,                       # zero-filled cell      -> absent
    0.25 * 17 / (4.5 * 6.5), # 4.25 / 29.25 = 0.145  -> intermediate
    2.25 * 17 / (4.5 * 3.5), # 38.25 / 15.75 = 2.429 -> RCA > 1, n < 3: undefined
    2    * 17 / (4.5 * 7),   # 34 / 31.5 = 1.079     -> RCA > 1, n < 3: undefined
    2    * 17 / (8 * 6.5),   # 34 / 52 = 0.654       -> intermediate
    1    * 17 / (8 * 3.5),   # 17 / 28 = 0.607       -> intermediate
    5    * 17 / (8 * 7),     # 85 / 56 = 1.518       -> present
    # window 1: n * 7 / (N_r * N_i)
    3 * 7 / (3 * 4),         # 21 / 12 = 1.75        -> present (n = 3 meets c_min)
    0,                       # zero-filled cell      -> absent
    1 * 7 / (4 * 4),         # 7 / 16 = 0.4375       -> intermediate
    3 * 7 / (4 * 3)          # 21 / 12 = 1.75        -> present
  )
  grid$state <- c("present", "intermediate", "absent",
                  "intermediate", "undefined", "undefined",
                  "intermediate", "intermediate", "present",
                  "present", "absent",
                  "intermediate", "present")
  states <- grid[c("region", "tech", "window", "n", "rca", "state")]
  states$M <- as.integer(states$state == "present")
  list(
    counts = grid[grid$n > 0, c("region", "tech", "window", "n")],
    grid   = grid[c("region", "tech", "window", "n")],
    states = states
  )
}

# ---------------------------------------------------------------------------------------------
# Pair 2 — plan §5 / §6: hand-built space -> structure measures
# ---------------------------------------------------------------------------------------------

#' Fixture presence matrix
#'
#' @description Dense 0/1 presence matrix M of the structure fixture (plan §4.5, §5): rows
#'   r1-r4 = XA11, XA21, XB11, XB21; columns A01, A02, B01, B02. Used by `fixture_states()`,
#'   `expected_space()` and `fixture_space()`.
#' @return Base numeric 4 x 4 matrix with dimnames (regions, techs).
fixture_M_dense <- function() {
  matrix(c(1, 1, 1, 0,
           1, 1, 0, 0,
           1, 0, 1, 1,
           0, 1, 1, 1),
         nrow = 4, byrow = TRUE,
         dimnames = list(c("XA11", "XA21", "XB11", "XB21"), c("A01", "A02", "B01", "B02")))
}

#' Fixture states for the space check
#'
#' @description Builds a C6 `states` table for window 0 whose present cells give the fixture
#'   presence matrix (plan §4.4 -> §5).
#' @return C6 `states`: 4 regions x 4 techs. Present cells have n = 3, rca = 2; absent cells have
#'   n = 0, rca = 0.
fixture_states <- function() {
  M <- fixture_M_dense()
  st <- expand.grid(region = rownames(M), tech = colnames(M), stringsAsFactors = FALSE)
  st <- st[order(st$region, st$tech), ]
  st$window <- 0L
  st$M <- as.integer(M[cbind(st$region, st$tech)])
  st$n <- ifelse(st$M == 1L, 3, 0)
  st$rca <- ifelse(st$M == 1L, 2, 0)
  st$state <- ifelse(st$M == 1L, "present", "absent")
  rownames(st) <- NULL
  st[c("region", "tech", "window", "n", "rca", "state", "M")]
}

#' Expected space for the fixture states
#'
#' @description Hand-computed C, u, Phi, tau and section_eq for `fixture_states()`
#'   (plan §5.1-5.2, §6.5).
#' @return List with `window`, `regions`, `techs`, `C`, `u`, `Phi`, `tau`, `section_eq`.
#' @details
#' Techs (A01, A02, B01, B02); M columns: A01 = r1,r2,r3; A02 = r1,r2,r4; B01 = r1,r3,r4;
#' B02 = r3,r4. So u = (3, 3, 3, 2) and C_ii = u_i.
#' Off-diagonal C (regions holding both): A01-A02 = {r1,r2} = 2; A01-B01 = {r1,r3} = 2;
#' A01-B02 = {r3} = 1; A02-B01 = {r1,r4} = 2; A02-B02 = {r4} = 1; B01-B02 = {r3,r4} = 2.
#' Phi_ij = C_ij / max(u_i, u_j): A01-A02 2/3; A01-B01 2/3; A01-B02 1/max(3,2) = 1/3;
#' A02-B01 2/3; A02-B02 1/3; B01-B02 2/max(3,2) = 2/3. Diagonal 0.
#' tau: positive upper-triangle values sorted = (1/3, 1/3, 2/3, 2/3, 2/3, 2/3); type 7 position
#' 1 + 5 * 0.75 = 4.75, between the 4th and 5th value, both 2/3, so tau = 2/3.
#' section_eq: sections (A, A, B, B); 1 where equal, diagonal included.
expected_space <- function() {
  techs <- c("A01", "A02", "B01", "B02")
  # No dimnames, like the real C7 (D-17); the order is carried by `techs`.
  C <- matrix(c(3, 2, 2, 1,
                2, 3, 2, 1,
                2, 2, 3, 2,
                1, 1, 2, 2), nrow = 4, byrow = TRUE)
  Phi <- matrix(c(0,   2/3, 2/3, 1/3,
                  2/3, 0,   2/3, 1/3,
                  2/3, 2/3, 0,   2/3,
                  1/3, 1/3, 2/3, 0), nrow = 4, byrow = TRUE)
  section_eq <- matrix(c(1, 1, 0, 0,
                         1, 1, 0, 0,
                         0, 0, 1, 1,
                         0, 0, 1, 1), nrow = 4, byrow = TRUE)
  # [Claude] plan v3 — significance mask, by hand. R = 4 regions, u = (3, 3, 3, 2). Every pair
  # whose overlap is forced by the margins has P(overlap >= C) = 1 (A01-A02, A01-B01, A02-B01:
  # u = 3, 3, overlap >= 2; A01-B02, A02-B02: u = 3, 2, overlap >= 1). B01-B02 (C = 2, u = 3, 2):
  # P(X >= 2) = C(2,2) C(2,1) / C(4,3) = 2 / 4 = 0.5. No p < 0.05, so the mask is all zero.
  sig <- matrix(0, 4, 4)
  list(window = 0L, regions = rownames(fixture_M_dense()), techs = techs,
       C = C, u = c(3, 3, 3, 2), Phi = Phi, tau = 2/3, sig = sig, section_eq = section_eq)
}

#' Fixture space (C7)
#'
#' @description Builds a hand-made C7 `space` for window 0 with tau set by hand to 0.6, so that
#'   pruning keeps phi^- >= 0.6 (plan §5.4, §6).
#' @return C7 `space` list. `C`, `u`, `Phi`, `section_eq` are those of `expected_space()`; `M` is a
#'   `Matrix::dgCMatrix`; `tau = 0.6` (not derived). `M`, `C`, `Phi` and `section_eq` carry no
#'   dimnames, like the real C7 (D-17); order is given by `regions` and `techs`.
fixture_space <- function() {
  M <- fixture_M_dense()
  ex <- expected_space()
  ij <- which(M == 1, arr.ind = TRUE)
  list(
    window = 0L,
    regions = rownames(M),
    techs = colnames(M),
    M = Matrix::sparseMatrix(i = ij[, 1], j = ij[, 2], x = 1, dims = dim(M)),
    C = ex$C,
    u = ex$u,
    Phi = ex$Phi,
    tau = 0.6,
    # [Claude] plan v3: C7 carries the significance mask and the link rule; the hand-made
    # fixture tests the v1 quartile rule (tau set by hand), as before
    sig = ex$sig,
    rule = "quartile",
    p_link = 0.05,
    section_eq = ex$section_eq
  )
}

#' Expected structure measures for the fixture space
#'
#' @description Hand-computed C8 `structure` for `fixture_space()` (tau = 0.6), all 16 cells
#'   (plan §6.1-6.5).
#' @return C8 `structure`, sorted by region, tech.
#' @details
#' Method per region r with m = row r of M: C^- = C - m m', u^- = u - m,
#' phi^-_ij = C^-_ij / max(u^-_i, u^-_j), diagonal 0. Pruned phi~ keeps phi^- >= 0.6; tail
#' T = phi^- - phi~. omega = sum_j phi~_ij m_j / sum_j phi~_ij (NA if the sum is 0); likewise
#' omega_full with phi^- and omega_tail with T. K = number of j with m_j = 1 and phi~_ij > 0.
#' Techs are ordered (A01, A02, B01, B02); sections (A, A, B, B).
expected_structure <- function() {
  techs <- c("A01", "A02", "B01", "B02")
  # [Claude] plan v3: omega_tail removed from C8, so from the fixtures too
  blk <- function(region, omega, omega_full, K, spread, coh, sigma) {
    data.frame(region = region, tech = techs, window = 0L, omega = omega,
               omega_full = omega_full, K = as.integer(K),
               spread = spread, coh = coh, sigma = sigma, stringsAsFactors = FALSE)
  }
  # r1 = XA11, m = (1,1,1,0).
  # C^-: A01-A02 1, A01-B01 1, A02-B01 1, A01-B02 1, A02-B02 1, B01-B02 2; u^- = (2,2,2,2).
  # phi^-: 1/2 everywhere except B01-B02 = 2/2 = 1. Kept (>= 0.6): only B01-B02.
  # A01: phi~ row = 0 -> omega NA, K = 0. omega_full = (1/2 + 1/2 + 0)/(3/2) = 2/3.
  #      tail = phi^- row, so omega_tail = 2/3.
  # A02: as A01 (rows are symmetric): omega NA, K = 0, omega_full = 2/3, omega_tail = 2/3.
  # B01: phi~ row = (0,0,0,1); B02 absent -> omega = 0, K = 0.
  #      omega_full = (1/2 + 1/2 + 1*0)/2 = 1/2. tail row = (1/2,1/2,0,0) -> omega_tail = 1.
  # B02: phi~ row = (0,0,1,0); B01 present -> omega = 1, K = 1, HHI = 1, Spread = 0, coh NA,
  #      sigma = 1 (B01 in section B). omega_full = (1/2 + 1/2 + 1)/2 = 1.
  #      tail row = (1/2,1/2,0,0) -> omega_tail = 1.
  r1 <- blk("XA11",
            omega      = c(NA, NA, 0, 1),
            omega_full = c(2/3, 2/3, 1/2, 1),
            K          = c(0, 0, 0, 1),
            spread     = c(NA, NA, NA, 0),
            coh        = c(NA, NA, NA, NA),
            sigma      = c(NA, NA, NA, 1))
  # r2 = XA21, m = (1,1,0,0).
  # C^-: A01-A02 1, rest unchanged (A01-B01 2, A01-B02 1, A02-B01 2, A02-B02 1, B01-B02 2);
  # u^- = (2,2,3,2). phi^-: A01-A02 1/2, A01-B01 2/3, A01-B02 1/2, A02-B01 2/3, A02-B02 1/2,
  # B01-B02 2/3. Kept: A01-B01, A02-B01, B01-B02 (all 2/3).
  # A01: phi~ row = (0,0,2/3,0); B01 absent -> omega = 0, K = 0.
  #      omega_full = (1/2*1 + 2/3*0 + 1/2*0)/(5/3) = 3/10. tail row = (0,1/2,0,1/2)
  #      -> omega_tail = (1/2)/1 = 1/2.
  # A02: same by symmetry: omega = 0, K = 0, omega_full = 3/10, omega_tail = 1/2.
  # B01: phi~ row = (2/3,2/3,0,2/3) = phi^- row. Supporters A01, A02 -> K = 2;
  #      omega = (2/3 + 2/3)/2 = 2/3 = omega_full. Tail row = 0 -> omega_tail NA.
  #      P = (1/2,1/2,0,0), HHI = 1/2, Spread = log 2. coh: phi~(A01,A02) = 0 -> 0.
  #      sigma: B01 is section B, supporters are both A -> 0.
  # B02: phi~ row = (0,0,2/3,0); B01 absent -> omega = 0, K = 0.
  #      omega_full = (1/2 + 1/2 + 0)/(5/3) = 3/5. tail row = (1/2,1/2,0,0) -> omega_tail = 1.
  r2 <- blk("XA21",
            omega      = c(0, 0, 2/3, 0),
            omega_full = c(3/10, 3/10, 2/3, 3/5),
            K          = c(0, 0, 2, 0),
            spread     = c(NA, NA, log(2), NA),
            coh        = c(NA, NA, 0, NA),
            sigma      = c(NA, NA, 0, NA))
  # r3 = XB11, m = (1,0,1,1).
  # C^-: A01-A02 2, A01-B01 1, A01-B02 0, A02-B01 2, A02-B02 1, B01-B02 1; u^- = (2,3,2,1).
  # phi^-: A01-A02 2/3, A01-B01 1/2, A01-B02 0, A02-B01 2/3, A02-B02 1/3, B01-B02 1/2.
  # Kept: A01-A02, A02-B01 (2/3).
  # A01: phi~ row = (0,2/3,0,0); A02 absent -> omega = 0, K = 0.
  #      omega_full = (0 + 1/2 + 0)/(7/6) = 3/7. tail row = (0,0,1/2,0) -> omega_tail = 1.
  # A02: phi~ row = (2/3,0,2/3,0); A01, B01 present -> omega = 1, K = 2. P = (1/2,0,1/2,0),
  #      HHI = 1/2, Spread = log 2. coh: phi~(A01,B01) = 0 -> 0. sigma = 1/2 (A01 in A, B01 in B).
  #      omega_full = (2/3 + 2/3 + 1/3)/(5/3) = 1. tail row = (0,0,0,1/3) -> omega_tail = 1.
  # B01: phi~ row = (0,2/3,0,0); A02 absent -> omega = 0, K = 0.
  #      omega_full = (1/2 + 0 + 1/2)/(5/3) = 3/5. tail row = (1/2,0,0,1/2) -> omega_tail = 1.
  # B02: phi~ row = 0 (1/3 and 1/2 pruned) -> omega NA, K = 0.
  #      omega_full = (0 + 0 + 1/2)/(5/6) = 3/5. tail = phi^- row -> omega_tail = 3/5.
  r3 <- blk("XB11",
            omega      = c(0, 1, 0, NA),
            omega_full = c(3/7, 1, 3/5, 3/5),
            K          = c(0, 2, 0, 0),
            spread     = c(NA, log(2), NA, NA),
            coh        = c(NA, 0, NA, NA),
            sigma      = c(NA, 1/2, NA, NA))
  # r4 = XB21, m = (0,1,1,1).
  # C^-: A01-A02 2, A01-B01 2, A01-B02 1, A02-B01 1, A02-B02 0, B01-B02 1; u^- = (3,2,2,1).
  # phi^-: A01-A02 2/3, A01-B01 2/3, A01-B02 1/3, A02-B01 1/2, A02-B02 0, B01-B02 1/2.
  # Kept: A01-A02, A01-B01 (2/3).
  # A01: phi~ row = (0,2/3,2/3,0); A02, B01 present -> omega = 1, K = 2. P = (0,1/2,1/2,0),
  #      HHI = 1/2, Spread = log 2. coh: phi~(A02,B01) = 0 -> 0. sigma = 1/2.
  #      omega_full = (2/3 + 2/3 + 1/3)/(5/3) = 1. tail row = (0,0,0,1/3) -> omega_tail = 1.
  # A02: phi~ row = (2/3,0,0,0); A01 absent -> omega = 0, K = 0.
  #      omega_full = (0 + 1/2 + 0)/(7/6) = 3/7. tail row = (0,0,1/2,0) -> omega_tail = 1.
  # B01: phi~ row = (2/3,0,0,0); A01 absent -> omega = 0, K = 0.
  #      omega_full = (0 + 1/2 + 1/2)/(5/3) = 3/5. tail row = (0,1/2,0,1/2) -> omega_tail = 1.
  # B02: phi~ row = 0 -> omega NA, K = 0.
  #      omega_full = (0 + 0 + 1/2)/(5/6) = 3/5. tail = phi^- row -> omega_tail = 3/5.
  r4 <- blk("XB21",
            omega      = c(1, 0, 0, NA),
            omega_full = c(1, 3/7, 3/5, 3/5),
            K          = c(2, 0, 0, 0),
            spread     = c(log(2), NA, NA, NA),
            coh        = c(0, NA, NA, NA),
            sigma      = c(1/2, NA, NA, NA))
  rbind(r1, r2, r3, r4)
}

#' Expected structure of region r1 with tau = 0.4
#'
#' @description Hand-computed C8 rows for r1 (XA11) of `fixture_space()` with `tau` set to 0.4,
#'   so every link is kept; tests coh > 0 and unequal weights (plan §6.3-6.5, D-17).
#' @return C8 `structure` rows for region XA11 (4 rows, tech order A01, A02, B01, B02).
#' @details
#' r1: m = (1,1,1,0); phi^- = 1/2 everywhere except B01-B02 = 1. 0.4 lies on no phi^- value, so
#' phi~ = phi^- (nothing pruned) and the tail T = 0: omega_tail is NA in all four cells.
#' A01: phi~ row = (0, 1/2, 1/2, 1/2); omega = (1/2 + 1/2 + 0)/(3/2) = 2/3 = omega_full.
#'   Supporters A02, B01: K = 2, P = (0, 1/2, 1/2, 0), HHI = 1/2, Spread = log 2.
#'   coh = (2 * 1/2 * 1/2 * phi~(A02,B01)) / (1 - 1/2) = (2 * 1/4 * 1/2) / (1/2) = 1/2.
#'   sigma = 1/2 (A02 same section, B01 not).
#' A02: phi~ row = (1/2, 0, 1/2, 1/2); supporters A01, B01; omega = omega_full = 2/3; K = 2;
#'   Spread = log 2; coh = (2 * 1/4 * phi~(A01,B01) = 1/2) / (1/2) = 1/2; sigma = 1/2.
#' B01: phi~ row = (1/2, 1/2, 0, 1), sum 2; B02 is absent: omega = omega_full = (1/2 + 1/2)/2
#'   = 1/2. Supporters A01, A02: K = 2, P = (1/2, 1/2, 0, 0), HHI = 1/2, Spread = log 2.
#'   coh = (2 * 1/4 * phi~(A01,A02) = 1/2) / (1/2) = 1/2. sigma = 0 (both supporters in A).
#' B02: phi~ row = (1/2, 1/2, 1, 0), sum 2; omega = omega_full = (1/2 + 1/2 + 1)/2 = 1.
#'   Supporters A01, A02, B01: K = 3, P = (1/4, 1/4, 1/2, 0). HHI = 1/16 + 1/16 + 1/4 = 3/8,
#'   Spread = log(8/3). Numerator of coh (ordered pairs) = 2 * (1/4*1/4*1/2 + 1/4*1/2*1/2 +
#'   1/4*1/2*1/2) = 2 * (1/32 + 1/16 + 1/16) = 5/16 = 0.3125; 1 - HHI = 5/8 = 0.625; coh = 1/2.
#'   sigma = p(B01) = 1/2 (A01, A02 are in section A, B01 in section B like B02).
expected_structure_r1_tau04 <- function() {
  data.frame(
    region = "XA11", tech = c("A01", "A02", "B01", "B02"), window = 0L,
    omega = c(2/3, 2/3, 1/2, 1),
    omega_full = c(2/3, 2/3, 1/2, 1),
    K = c(2L, 2L, 2L, 3L),
    spread = c(log(2), log(2), log(2), log(8/3)),
    coh = c(1/2, 1/2, 1/2, 1/2),
    sigma = c(1/2, 1/2, 0, 1/2),
    stringsAsFactors = FALSE
  )
}

# [Claude] plan v3 (review) — a non-empty significance mask, by hand, and its leave-one-out version.
#' Fixture states with one significant link
#'
#' @description 10 regions, techs T01 and T02 (same section); XR01 and XR02 hold both, the other
#'   eight hold neither (plan §5.4 v3).
#' @details Full sample: R = 10, u = (2, 2), C = 2: P(X >= 2) = C(2,2) C(8,0) / C(10,2) = 1/45
#'   = 0.022 < 0.05, so the link is significant. Leaving out XR01 (holds both): C- = 1, u- = (1, 1),
#'   R - 1 = 9: P(X >= 1) = 1/9 = 0.111, link dropped, so T01 has no kept link (omega NA, K = 0).
#'   Leaving out XR03 (holds neither): C- = 2, u- = (2, 2), R - 1 = 9: P(X >= 2) = 1/C(9,2) = 1/36
#'   = 0.028, link kept; T02 is absent in XR03, so omega = 0, K = 0. A lower-tail error gives
#'   P(X <= C) = 1 and fails the first check.
#' @return C6 `states`.
fixture_sig_states <- function() {
  st <- expand.grid(region = sprintf("XR%02d", 1:10), tech = c("T01", "T02"),
                    stringsAsFactors = FALSE)
  st <- st[order(st$region, st$tech), ]
  st$window <- 0L
  st$M <- as.integer(st$region %in% c("XR01", "XR02"))
  st$n <- ifelse(st$M == 1L, 3, 0)
  st$rca <- ifelse(st$M == 1L, 2, 0)
  st$state <- ifelse(st$M == 1L, "present", "absent")
  rownames(st) <- NULL
  st[c("region", "tech", "window", "n", "rca", "state", "M")]
}
