# =============================================================================
# scripts/check_link_rule.R
# One-window check: how do the structure measures behave under three link rules?
#   quartile     = plan v1 (keep leave-one-out links >= tau)
#   significance = keep links that co-occur more than chance (full sample, p < 0.05)
#   unpruned     = keep every positive link
# Reads the targets store only. Writes nothing.
# =============================================================================

pacman::p_load(here, targets, tidyverse, Matrix)

store <- here("_targets")

# the window to check: 3 = 2017-19, the most recent
w <- 3L

# significance level for the significance rule
p_link <- 0.05

# number of regions to use; Inf = all (set e.g. 80 if it runs too slowly)
n_regions <- Inf


# -----------------------------------------------------------------------------
# 1. The space of window w, and the significance mask (once per window)
# -----------------------------------------------------------------------------

s <- tar_read(space, store = store) |>
  keep(\(x) x$window == w) |>
  pluck(1)

I <- length(s$techs)
R <- length(s$regions)

# probability of an overlap at least this large if specialisations were independent
Ui <- matrix(s$u, I, I)
Uj <- matrix(s$u, I, I, byrow = TRUE)
p_mat <- matrix(phyper(s$C - 1, Uj, R - Uj, Ui, lower.tail = FALSE), I, I)
sig <- 1 * (p_mat < p_link)
diag(sig) <- 0


# -----------------------------------------------------------------------------
# 2. Structure measures of one region under one rule
#    Same steps as structure_region(); only the link rule changes.
# -----------------------------------------------------------------------------

structure_rule <- function(s, r, rule, sig) {
  m <- as.numeric(s$M[r, ])
  um <- s$u - m
  
  # leave region r out, as in the pipeline
  Phi <- (s$C - tcrossprod(m)) / pmax(outer(um, um, pmax), 1)
  diag(Phi) <- 0
  
  # the only line that differs between rules
  keep_link <- switch(
    rule,
    quartile = Phi >= s$tau,
    significance = sig == 1,
    unpruned = Phi > 0
  )
  Phit <- Phi * keep_link
  
  # supporters, weights, spread, cohesion
  W <- Phit * rep(m, each = I)
  K <- rowSums(W > 0)
  P <- W / rowSums(W)
  P[K == 0, ] <- 0
  hhi <- rowSums(P * P)
  
  tibble(
    region = s$regions[r],
    tech = s$techs,
    focal_present = m == 1,
    omega = if_else(rowSums(Phit) > 0, rowSums(W) / rowSums(Phit), NA_real_),
    K = K,
    spread = if_else(K >= 1, -log(hhi), NA_real_),
    coh = if_else(K >= 2, rowSums((P %*% Phit) * P) / (1 - hhi), NA_real_)
  )
}


# -----------------------------------------------------------------------------
# 3. Run all three rules over the regions of window w
# -----------------------------------------------------------------------------

r_index <- seq_len(min(R, n_regions))
rules <- c("quartile", "significance", "unpruned")

res <- rules |>
  set_names() |>
  map(\(rule) {
    map(r_index, \(r) structure_rule(s, r, rule, sig), .progress = rule) |>
      list_rbind()
  }) |>
  list_rbind(names_to = "rule")


# -----------------------------------------------------------------------------
# 4. Output
# -----------------------------------------------------------------------------

# CHECK 0: the quartile rule must reproduce the pipeline exactly
pipe <- tar_read(structure, store = store) |>
  filter(window == w) |>
  select(region, tech, spread_pipe = spread, K_pipe = K)

res |>
  filter(rule == "quartile") |>
  inner_join(pipe, by = c("region", "tech")) |>
  summarise(
    max_diff_spread = max(abs(spread - spread_pipe), na.rm = TRUE),
    K_mismatch = sum(K != K_pipe)
  ) |>
  print()

# CHECK 1: how many links each rule keeps (full sample, pairs i < j)
up <- upper.tri(s$Phi)
tibble(
  rule = rules,
  links = c(sum(s$Phi[up] >= s$tau), sum(sig[up] == 1), sum(s$Phi[up] > 0))
) |>
  mutate(share_of_positive = links / sum(s$Phi[up] > 0)) |>
  print()

# CHECK 2: coverage, i.e. who gets measures at all
res |>
  summarise(
    no_neighbours = mean(is.na(omega)),
    k_ge2 = mean(K >= 2),
    median_K = median(K),
    .by = c(rule, focal_present)
  ) |>
  arrange(focal_present, rule) |>
  print()

# CHECK 3 (the decisive one): is Spread still just log K?
res |>
  filter(K >= 2) |>
  mutate(evenness = spread - log(K)) |>
  summarise(
    cells = n(),
    cor_spread_logK = cor(spread, log(K)),
    sd_evenness = sd(evenness),
    sd_logK = sd(log(K)),
    min_evenness = min(evenness),
    cor_spread_omega = cor(spread, omega),
    mean_coh = mean(coh),
    .by = c(rule, focal_present)
  ) |>
  arrange(focal_present, rule) |>
  print()
pacman::p_load(here, targets, tidyverse)

# source(here("R", "config.R"))
# source(here("R", "measure.R"))
# params <- make_params()
# 
# # read only: cell counts before states are assigned
# grid <- tar_read(grid, store = here("_targets"))
# 
# # the count floors to compare; 3 is the current choice
# floors <- c(0, 1, 2, 3, 5)
# 
# # states under each floor, nothing else changed
# sweep <- floors |>
#   set_names() |>
#   map(\(f) assign_states(grid, modifyList(params, list(c_min = f)))) |>
#   list_rbind(names_to = "c_min")
# 
# # 1. how many cells sit in each state under each floor
# sweep |>
#   count(c_min, state) |>
#   pivot_wider(names_from = state, values_from = n) |>
#   print()
# 
# # 2. which cells change state, compared with the current floor of 3
# base <- sweep |>
#   filter(c_min == "3") |>
#   select(region, tech, window, state_base = state)
# 
# sweep |>
#   filter(c_min != "3") |>
#   inner_join(base, by = c("region", "tech", "window")) |>
#   filter(state != state_base) |>
#   count(c_min, state_base, state) |>
#   print(n = Inf)
# 
# # 3. does the floor make presence more stable?
# # share of present cells still present in the next window
# sweep |>
#   left_join(
#     sweep |> transmute(c_min, region, tech, window = window - 1L, state_next = state),
#     by = c("c_min", "region", "tech", "window")
#   ) |>
#   filter(state == "present", !is.na(state_next)) |>
#   summarise(stay_present = mean(state_next == "present"), cells = n(), .by = c_min) |>
#   print()
# 
# 
# 
# # fair stability: one criterion for every floor
# # RCA at t+1 does not depend on the floor, so take it from the no-floor run
# rca_next <- sweep |>
#   filter(c_min == "0") |>
#   transmute(region, tech, window = window - 1L, rca_next = rca)
# 
# sweep |>
#   inner_join(rca_next, by = c("region", "tech", "window")) |>
#   filter(state == "present") |>
#   summarise(keep_rca = mean(rca_next > 1), cells = n(), .by = c_min) |>
#   print()
# 
# 
# 
# space <- tar_read(space, store = here("_targets"))
# 
# # co-specialisation relative to what independence predicts, per positive pair
# chance_check <- function(s) {
#   R <- length(s$regions)
#   E <- outer(s$u, s$u) / R
#   up <- upper.tri(s$Phi) & s$Phi > 0
#   tibble(
#     window = s$window,
#     lift = s$C[up] / E[up],
#     strong = s$Phi[up] >= s$tau
#   )
# }
# 
# map(space, chance_check) |>
#   list_rbind() |>
#   summarise(
#     share_above_chance = mean(lift > 1),
#     median_lift = median(lift),
#     pairs = n(),
#     .by = c(window, strong)
#   ) |>
#   arrange(window, strong) |>
#   print(n = Inf)
# 
# 
# # probability of an overlap at least this large if specialisations were independent
# chance_test <- function(s) {
#   R <- length(s$regions)
#   up <- upper.tri(s$Phi) & s$Phi > 0
#   ui <- s$u[row(s$Phi)[up]]
#   uj <- s$u[col(s$Phi)[up]]
#   C <- s$C[up]
#   tibble(
#     window = s$window,
#     strong = s$Phi[up] >= s$tau,
#     p = phyper(C - 1, uj, R - uj, ui, lower.tail = FALSE),
#     small = C <= 2
#   )
# }
# 
# map(space, chance_test) |>
#   list_rbind() |>
#   summarise(
#     share_sig = mean(p < 0.05),
#     share_c_le2 = mean(small),
#     pairs = n(),
#     .by = c(window, strong)
#   ) |>
#   arrange(window, strong) |>
#   print(n = Inf)
