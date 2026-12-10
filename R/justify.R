# [Claude] plan v3 — justification targets.
# Each function shows the evidence for one parameter as list(data = <tibble>, plot = <ggplot>).
# writing/method_note.qmd reads these targets, so the evidence is rebuilt with the data.
# check_justifications() then ties them back to the main pipeline (tests by construction).

# shared look: one ink colour, one highlight for the value the pipeline uses
j_pal <- c(ink = "#1F2328", main = "#B0642A", grey = "#8C959F", light = "#D0D7DE")
j_theme <- function() {
  ggplot2::theme_minimal(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   plot.title.position = "plot", legend.position = "bottom")
}

#' Count floor: how stable is presence under each floor? (plan §4.4)
#'
#' @description For each floor in `params$sweep$c_min`: number of present cells and the share
#'   of them with RCA > 1 one window later (one criterion for every floor).
#' @param grid C5 `grid`. @param params Parameter list.
#' @return list(data, plot).
just_floor <- function(grid, params) {
  floors <- params$sweep$c_min
  st <- dplyr::bind_rows(purrr::map(floors, \(f) {
    dplyr::mutate(assign_states(grid, utils::modifyList(params, list(c_min = f))), c_min = f)
  }))
  # RCA does not depend on the floor, so RCA at t+1 comes from any one run
  nxt <- st |>
    dplyr::filter(c_min == floors[1]) |>
    dplyr::transmute(region, tech, window = window - 1L, rca_next = rca)
  n_rca1 <- sum(st$rca > 1 & st$c_min == floors[1])
  data <- st |>
    dplyr::filter(state == "present") |>
    dplyr::inner_join(nxt, by = c("region", "tech", "window")) |>
    dplyr::summarise(cells = dplyr::n(), keep_rca = mean(rca_next > 1), .by = c_min) |>
    dplyr::left_join(dplyr::count(dplyr::filter(st, state == "present"), c_min, name = "present"),
                     by = "c_min") |>
    dplyr::mutate(share_of_rca1 = present / n_rca1, main = c_min == params$c_min)
  plot <- ggplot2::ggplot(data, ggplot2::aes(c_min, keep_rca)) +
    ggplot2::geom_line(colour = j_pal[["grey"]]) +
    ggplot2::geom_point(ggplot2::aes(colour = main), size = 3, show.legend = FALSE) +
    ggplot2::geom_text(ggplot2::aes(label = sprintf("%s%% of RCA > 1 cells", round(100 * share_of_rca1))),
                       vjust = -1, size = 3, colour = j_pal[["ink"]]) +
    ggplot2::scale_colour_manual(values = c(`TRUE` = j_pal[["main"]], `FALSE` = j_pal[["ink"]])) +
    ggplot2::scale_y_continuous(labels = scales::percent, expand = ggplot2::expansion(mult = c(0.05, 0.15))) +
    ggplot2::labs(x = "Count floor (fractional patents)", y = "Present cells with RCA > 1 at t+1",
                  title = "Present cells and their stability by count floor") +
    j_theme()
  list(data = data, plot = plot)
}

#' Link rule: are weak links chance co-specialisation? (plan §5.4)
#'
#' @description For every window: share of positive pairs that beat chance (hypergeometric,
#'   p < p_link), separately above and below the v1 quartile threshold; links kept by each rule.
#' @param space C7 list (all windows). @param params Parameter list.
#' @return list(data, kept, plot).
just_links <- function(space, params) {
  # full-sample p-values (descriptive; the measures use the leave-one-out test)
  pairs <- dplyr::bind_rows(purrr::map(space, \(s) {
    I <- length(s$techs)
    R <- length(s$regions)
    Ui <- matrix(s$u, I, I)
    p <- matrix(stats::phyper(s$C - 1, t(Ui), R - t(Ui), Ui, lower.tail = FALSE), I, I)
    up <- upper.tri(s$Phi) & s$Phi > 0
    dplyr::tibble(window = s$window, above_tau = s$Phi[up] >= s$tau, p = p[up])
  }))
  data <- pairs |>
    dplyr::summarise(share_sig = mean(p < params$p_link), pairs = dplyr::n(), .by = c(window, above_tau)) |>
    dplyr::mutate(link = ifelse(above_tau, "Strong (above v1 quartile)", "Weak (below v1 quartile)"))
  kept <- dplyr::bind_cols(
    pairs |> dplyr::summarise(positive = dplyr::n(), quartile = sum(above_tau), .by = window),
    purrr::map_dfc(params$sweep$p_link, \(pp) {
      pairs |> dplyr::summarise(k = sum(p < pp), .by = window) |>
        dplyr::transmute(!!paste0("p < ", pp) := k)
    })
  )
  plot <- ggplot2::ggplot(data, ggplot2::aes(window, share_sig, colour = link)) +
    ggplot2::geom_hline(yintercept = params$p_link, linetype = "dashed", colour = j_pal[["grey"]]) +
    ggplot2::annotate("text", x = min(data$window), y = params$p_link, label = "expected by chance alone",
                      hjust = 0, vjust = -0.5, size = 3, colour = j_pal[["grey"]]) +
    ggplot2::geom_line() + ggplot2::geom_point() +
    ggplot2::scale_colour_manual(values = c(j_pal[["main"]], j_pal[["ink"]]), name = NULL) +
    ggplot2::scale_y_continuous(labels = scales::percent, limits = c(0, 1)) +
    ggplot2::labs(x = "Window", y = "Links more frequent than chance",
                  title = "Links that beat chance, above and below the v1 quartile cut") +
    j_theme()
  list(data = data, kept = kept, plot = plot)
}

#' Link rule: what each rule does to the measures, last estimation window (plan §5.4, §6.3)
#'
#' @description Recomputes the structure of the last window under every rule in
#'   `params$sweep$link_rule`; keeps present cells with K >= 2 (the main sample).
#' @param space C7 list. @param params Parameter list.
#' @return list(data, summary, plot).
just_rules <- function(space, params) {
  # [Claude] review: the last window is dropped from the panel, so use the last estimation window
  w <- purrr::map_int(space, "window")
  s <- space[[which(w == sort(w, decreasing = TRUE)[2])]]
  pres <- dplyr::tibble(region = rep(s$regions, times = length(s$techs)),
                        tech = rep(s$techs, each = length(s$regions)),
                        present = as.vector(as.matrix(s$M)) == 1)
  data <- dplyr::bind_rows(purrr::map(params$sweep$link_rule, \(r) {
    s$rule <- r
    dplyr::mutate(structure_window(s), rule = r)
  })) |>
    dplyr::inner_join(pres, by = c("region", "tech")) |>
    dplyr::filter(present, K >= 2) |>
    dplyr::mutate(log_k = log(K), evenness = spread - log_k)
  summary <- data |>
    dplyr::summarise(cells = dplyr::n(), cor_spread_logk = stats::cor(spread, log_k),
                     sd_log_k = stats::sd(log_k), sd_evenness = stats::sd(evenness),
                     mean_coh = mean(coh), .by = rule) |>
    dplyr::mutate(main = rule == params$link_rule)
  plot <- ggplot2::ggplot(data, ggplot2::aes(log_k, spread)) +
    ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed", colour = j_pal[["grey"]]) +
    ggplot2::geom_bin2d(bins = 40, show.legend = FALSE) +
    ggplot2::scale_fill_gradient(low = j_pal[["light"]], high = j_pal[["ink"]], trans = "log10") +
    ggplot2::facet_wrap(~ rule) +
    ggplot2::labs(x = "log K (number of supporters)", y = "Spread (log effective number)",
                  title = "Spread against log K under each link rule") +
    j_theme()
  list(data = data, summary = summary, plot = plot)
}

#' Spread as variety: how much of it is count, how much evenness? (plan §6.3)
#'
#' @description Identity Spread = log K - log(1 + CV^2), CV the coefficient of variation of the
#'   supporters' link weights. On the main sample (present, K >= 2) it splits Spread's variance.
#' @param risk_present C11 `risk_present`.
#' @return list(data, plot).
just_spread <- function(risk_present) {
  d <- risk_present |>
    dplyr::filter(k_ge2) |>
    dplyr::transmute(log_k = log(K), evenness = spread - log_k, spread)
  data <- dplyr::tibble(
    cells = nrow(d), var_spread = stats::var(d$spread), var_log_k = stats::var(d$log_k),
    var_evenness = stats::var(d$evenness), cor_spread_logk = stats::cor(d$spread, d$log_k)
  )
  long <- tidyr::pivot_longer(d, c(log_k, evenness), names_to = "part", values_to = "value") |>
    dplyr::mutate(part = factor(part, c("log_k", "evenness"),
                                c("log K: how many supporters", "-log(1 + CV²): how even their weights")))
  plot <- ggplot2::ggplot(long, ggplot2::aes(value)) +
    ggplot2::geom_histogram(bins = 60, fill = j_pal[["ink"]]) +
    ggplot2::facet_wrap(~ part, ncol = 1, scales = "free_y") +
    ggplot2::labs(x = "Contribution to Spread (same scale in both panels)", y = "Cells",
                  title = "The two parts of Spread: log K and -log(1 + CV²)") +
    j_theme()
  list(data = data, plot = plot)
}

#' Density control: linear term, and what other forms would do (plan §7.4 v3)
#'
#' @description (a) exit against density after removing the fixed effects and controls
#'   (20 equal-count bins), with straight-line and quadratic fits; (b) the Spread and cohesion
#'   coefficients (no interactions) under no density term, linear (used), quadratic, a natural
#'   spline, and `params$sweep$n_bins` bins. The `n_bins` row is Table 1 column 7.
#' @param risk_present C11 `risk_present`. @param params Parameter list.
#' @return list(curve, data, plot).
just_density <- function(risk_present, params) {
  # bins are built on the whole present risk set, as in make_risk_set(), then K >= 2 is kept
  rp <- purrr::reduce(params$sweep$n_bins, \(acc, b) {
    acc[[paste0("bin_", b)]] <- density_bins(acc$omega, utils::modifyList(params, list(n_bins = b)))
    acc
  }, .init = risk_present)
  rp$omega_z2 <- rp$omega_z^2
  d <- rp[rp$k_ge2, ]
  x <- c("spread_z", "coh_z", "ell", "h")
  terms <- c("spread_z", "coh_z")
  fe <- c("fe_rw", "fe_tw")
  specs <- c(list(none = list(x = x, fe = fe),
                  `linear (main effects)` = list(x = c("omega_z", x), fe = fe),
                  quadratic = list(x = c("omega_z", "omega_z2", x), fe = fe),
                  spline = list(x = c("splines::ns(omega, df = 4)", x), fe = fe)),
             stats::setNames(purrr::map(params$sweep$n_bins, \(b)
               list(x = x, fe = c(fe, paste0("bin_", b)))),
               paste0(params$sweep$n_bins, " bins")))
  data <- dplyr::bind_rows(purrr::imap(specs, \(sp, nm) {
    ct <- fixest::coeftable(fit_one(d, "exit", sp$x, sp$fe)$fit)
    dplyr::tibble(control = nm, term = terms, estimate = ct[terms, 1], se = ct[terms, 2])
  })) |>
    dplyr::mutate(control = factor(control, names(specs)),
                  measure = factor(term, terms, c("Spread", "Cohesion")),
                  main = control == "linear (main effects)")
  # Frisch-Waugh: both sides net of the fixed effects and controls
  res <- \(v) stats::resid(fixest::feols(stats::as.formula(paste(v, "~ ell + h | fe_rw + fe_tw")),
                                         data = d), na.rm = FALSE)
  pts <- tidyr::drop_na(dplyr::tibble(e = res("exit"), w = res("omega")))
  curve <- pts |>
    dplyr::mutate(q = dplyr::ntile(w, 20)) |>
    dplyr::summarise(omega_res = mean(w), exit_res = mean(e), cells = dplyr::n(), .by = q)
  nd <- data.frame(w = curve$omega_res)
  curve$linear <- stats::predict(stats::lm(e ~ w, data = pts), newdata = nd)
  curve$quadratic <- stats::predict(stats::lm(e ~ w + I(w^2), data = pts), newdata = nd)
  p_curve <- ggplot2::ggplot(curve, ggplot2::aes(omega_res)) +
    ggplot2::geom_line(ggplot2::aes(y = linear), linetype = "dashed", colour = j_pal[["main"]]) +
    ggplot2::geom_line(ggplot2::aes(y = quadratic), linetype = "dotted", colour = j_pal[["grey"]]) +
    ggplot2::geom_point(ggplot2::aes(y = exit_res), colour = j_pal[["ink"]]) +
    ggplot2::labs(x = "Density, net of fixed effects and controls", y = "Exit, net of fixed effects and controls",
                  title = "A. Exit against density within regions and technologies") +
    j_theme()
  p_coef <- ggplot2::ggplot(data, ggplot2::aes(control, estimate, colour = main)) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = j_pal[["grey"]]) +
    ggplot2::geom_pointrange(ggplot2::aes(ymin = estimate - 1.96 * se, ymax = estimate + 1.96 * se),
                             show.legend = FALSE) +
    ggplot2::scale_colour_manual(values = c(`TRUE` = j_pal[["main"]], `FALSE` = j_pal[["ink"]])) +
    ggplot2::facet_wrap(~ measure, scales = "free_y") +
    ggplot2::labs(x = "Density control", y = "Coefficient on exit (95% CI)",
                  title = "B. Spread and cohesion under each form of the density control") +
    j_theme() + ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 30, hjust = 1))
  list(curve = curve, data = data, plot = patchwork::wrap_plots(p_curve, p_coef, ncol = 1))
}

#' Tests by construction: the justifications describe the pipeline that produced the results
#'
#' @description Stops unless (1) the floor sweep counts the same present cells as `states`;
#'   (2) the rule comparison, under the main rule, reproduces `structure` in its window (and is
#'   not empty); (3) the density sweep at `n_bins` reproduces Table 1 column 7; (4) the Spread
#'   decomposition uses the rows of Table 1 column 3. These catch drift between a justification
#'   and the specification it justifies; they do not test the measures themselves (fixtures do).
#' @return Tibble of checks, all TRUE.
check_justifications <- function(j_floor, j_rules, j_density, j_spread, states, structure,
                                 models_A, params) {
  stopifnot(sum(j_floor$data$main) == 1, sum(j_density$data$main) == 2)
  main_rows <- j_rules$data |>
    dplyr::filter(rule == params$link_rule) |>
    dplyr::select(region, tech, window, spread, coh)
  both <- structure |>
    dplyr::select(region, tech, window, spread_p = spread, coh_p = coh) |>
    dplyr::inner_join(main_rows, by = c("region", "tech", "window"))
  bins7 <- j_density$data |> dplyr::filter(control == paste(params$n_bins, "bins"))
  out <- dplyr::tibble(
    check = c("floor sweep counts the pipeline's present cells",
              "rule comparison reproduces the pipeline's structure (main rule)",
              "density sweep at n_bins reproduces Table 1 column 7",
              "Spread decomposition uses the rows of Table 1 column 3"),
    pass = c(
      j_floor$data$present[j_floor$data$main] == sum(states$state == "present"),
      nrow(main_rows) > 0 && nrow(both) == nrow(main_rows) &&
        isTRUE(all.equal(both$spread, both$spread_p)) && isTRUE(all.equal(both$coh, both$coh_p)),
      isTRUE(all.equal(unname(bins7$estimate),
                       unname(stats::coef(models_A$exit_c7$fit)[c("spread_z", "coh_z")]))),
      j_spread$data$cells == models_A$exit_c3$n_input
    )
  )
  stopifnot(all(out$pass))
  out
}
