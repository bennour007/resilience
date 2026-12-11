# [Claude] plan v3 — figures and tables of the paper (writing/paper.qmd).
# They only read pipeline targets and draw; no model is estimated here (estimates come from
# models_A, models_B and h2). Sizes fit the PDF text block (6.3 in; 3.3 in for one column),
# smallest text 7 pt. Colours are bound to measures: Spread blue, cohesion ochre, states grey.
# Table text avoids characters missing from the default LaTeX font (no >=, <=, minus sign).

paper_pal <- c(ink = "#1F2328", spread = "#2F5D8A", coh = "#B0642A", grey = "#8C959F",
               light = "#D0D7DE")
paper_theme <- function(base_size = 9) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   panel.grid.major = ggplot2::element_line(colour = "#EAEEF2", linewidth = 0.3),
                   strip.text = ggplot2::element_text(hjust = 0, size = base_size),
                   axis.text = ggplot2::element_text(size = base_size - 2, colour = paper_pal[["ink"]]),
                   legend.text = ggplot2::element_text(size = base_size - 1),
                   legend.position = "bottom")
}
state_levels <- c("present", "undefined", "intermediate", "absent")
measure_cols <- c(Spread = "#2F5D8A", Cohesion = "#B0642A")

#' Window index to a year label (window 0 = anchor, length `window_length`)
win_label <- function(w, params) {
  y0 <- params$window_anchor + params$window_length * w
  sprintf("%d-%02d", y0, (y0 + params$window_length - 1L) %% 100L)
}

#' Mean of a model's dependent variable on its estimation sample
mean_y <- function(fit) mean(stats::fitted(fit) + stats::resid(fit))

#' Table 1: the sample, from grid cells to the two risk sets
#' Rows 6-9, 11, 13 are sub-rows (indented in the document).
tab_sample <- function(states, risk_present, risk_absent, params) {
  w <- sort(unique(states$window))
  st <- dplyr::count(states, state) |> dplyr::mutate(share = n / sum(n))
  cell <- \(s) sprintf("%s (%s)", scales::comma(st$n[st$state == s]),
                       scales::percent(st$share[st$state == s], accuracy = 0.1))
  cm <- scales::comma
  pc <- \(x) scales::percent(x, accuracy = 0.1)
  dplyr::tibble(
    Quantity = c("Windows", "Windows with a previous and a next window", "Regions (NUTS2)",
                 "Technologies (IPC4)", "Region x technology x window cells",
                 "present", "undefined", "intermediate", "absent",
                 "Exit risk set (present at t, eligible)", "with two or more supporters",
                 "Entry risk set (absent at t, eligible)", "with two or more supporters",
                 "Exit rate (all eligible present cells)", "Collapse rate (all eligible present cells)",
                 "Entry rate (all eligible absent cells)"),
    Value = c(sprintf("%d (%s to %s)", length(w), win_label(min(w), params), win_label(max(w), params)),
              as.character(length(w) - 2L),
              cm(dplyr::n_distinct(states$region)), cm(dplyr::n_distinct(states$tech)), cm(nrow(states)),
              cell("present"), cell("undefined"), cell("intermediate"), cell("absent"),
              cm(nrow(risk_present)), cm(sum(risk_present$k_ge2)),
              cm(nrow(risk_absent)), cm(sum(risk_absent$k_ge2)),
              pc(mean(risk_present$exit)), pc(mean(risk_present$lose)), pc(mean(risk_absent$enter)))
  ) |>
    dplyr::mutate(Quantity = gsub(" x ", " × ", Quantity, fixed = TRUE))
}

#' Figure 1: where cells go from one window to the next (pooled transition matrix)
fig_transitions <- function(gate1) {
  d <- gate1$d2 |>
    dplyr::filter(is.na(window)) |>
    dplyr::mutate(state = factor(state, rev(state_levels)),
                  state_next = factor(state_next, state_levels),
                  lab = sprintf("%s\n%s", scales::percent(share, accuracy = 0.1), scales::comma(n)))
  ggplot2::ggplot(d, ggplot2::aes(state_next, state, fill = share)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.8) +
    ggplot2::geom_text(ggplot2::aes(label = lab, colour = share > 0.5), size = 2.5, lineheight = 0.9) +
    ggplot2::scale_fill_gradient(low = "white", high = paper_pal[["ink"]], limits = c(0, 1), guide = "none") +
    ggplot2::scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = paper_pal[["ink"]]), guide = "none") +
    ggplot2::scale_x_discrete(guide = ggplot2::guide_axis(n.dodge = 2)) +
    ggplot2::labs(x = "State in the next window", y = "State in this window") +
    paper_theme() + ggplot2::theme(panel.grid = ggplot2::element_blank())
}

#' Table 2: the measures on the two estimation samples (K >= 2)
tab_measures <- function(risk_present, risk_absent) {
  vars <- c(omega = "Density", K = "Supporters (K)", spread = "Spread", coh = "Cohesion",
            sigma = "Same-section share")
  one <- function(d, set) {
    d <- d[d$k_ge2, ]
    purrr::imap(vars, \(lab, v) {
      x <- d[[v]]
      f <- \(z) sprintf(if (v == "K") "%.1f" else "%.3f", z)
      dplyr::tibble(Sample = set, Measure = lab, Mean = f(mean(x)), SD = f(stats::sd(x)),
                    P10 = f(stats::quantile(x, 0.1)), Median = f(stats::median(x)),
                    P90 = f(stats::quantile(x, 0.9)))
    }) |> dplyr::bind_rows()
  }
  dplyr::bind_rows(one(risk_present, "Exit risk set"), one(risk_absent, "Entry risk set"))
}

#' Coefficient labels and model lists for the tables
coef_labels <- c(omega_z = "Density", spread_z = "Spread", coh_z = "Cohesion",
                 spread_x_omega = "Spread × density", coh_x_omega = "Cohesion × density",
                 sigma = "Same-section share", ell = "Depth (log RCA)", h = "Specialised in the previous window")
fits <- function(models, names) stats::setNames(purrr::map(names, \(n) models[[n]]$fit), names)

#' Conditional slopes of exit on Spread and cohesion across density (column 5), percentage points
#' slope = 100 * (beta + gamma * (omega_z - b)), b the centring point used in make_risk_set()
slopes_across_density <- function(models_A, risk_present, scale_params) {
  fit <- models_A$exit_c5$fit
  b <- stats::coef(fit)
  V <- stats::vcov(fit)
  d <- risk_present[risk_present$k_ge2, ]
  centre <- mean(d$omega_z, na.rm = TRUE)
  grid <- seq(stats::quantile(d$omega_z, 0.05), stats::quantile(d$omega_z, 0.95), length.out = 60)
  mu <- scale_params$mean[scale_params$measure == "omega"]
  sdv <- scale_params$sd[scale_params$measure == "omega"]
  purrr::map(c(Spread = "spread", Cohesion = "coh"), \(m) {
    bt <- paste0(m, "_z")
    gt <- paste0(m, "_x_omega")
    dz <- grid - centre
    dplyr::tibble(omega = mu + sdv * grid,
                  slope = 100 * (b[[bt]] + b[[gt]] * dz),
                  se = 100 * sqrt(V[bt, bt] + dz^2 * V[gt, gt] + 2 * dz * V[bt, gt]))
  }) |>
    dplyr::bind_rows(.id = "measure") |>
    dplyr::mutate(measure = factor(measure, c("Spread", "Cohesion")))
}

#' Ventiles of density on the column-5 sample (rug under Figure 2)
density_ventiles <- function(risk_present) {
  dplyr::tibble(omega = stats::quantile(risk_present$omega[risk_present$k_ge2], seq(0.05, 0.95, 0.05)))
}

#' Figure 2: association of Spread and cohesion with exit across density
fig_slopes <- function(slopes, rug) {
  ggplot2::ggplot(slopes, ggplot2::aes(omega, slope, colour = measure, fill = measure)) +
    ggplot2::geom_hline(yintercept = 0, colour = paper_pal[["grey"]], linewidth = 0.4) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = slope - 1.96 * se, ymax = slope + 1.96 * se),
                         alpha = 0.18, colour = NA) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_rug(data = rug, ggplot2::aes(x = omega), inherit.aes = FALSE, sides = "b",
                      colour = paper_pal[["grey"]], length = grid::unit(0.03, "npc")) +
    ggplot2::facet_wrap(~ measure) +
    ggplot2::scale_colour_manual(values = measure_cols, guide = "none") +
    ggplot2::scale_fill_manual(values = measure_cols, guide = "none") +
    ggplot2::labs(x = "Relatedness density", y = "Exit probability, points per SD") +
    paper_theme()
}

#' H2 on its primary version: proportional effects on the two sides and theta
#' Keeping side: y = -lose / mean(lose), so 100 * (beta + theta) is the % REDUCTION in the collapse
#' rate, relative to the mean collapse rate. Gaining side: 100 * beta is the % increase in the entry
#' rate, relative to the mean entry rate. theta = keeping - gaining.
h2_effects <- function(h2) {
  fit <- h2[[h2$primary]]$fit
  b <- stats::coef(fit)
  V <- stats::vcov(fit)
  xs <- c(Spread = "spread_z", Cohesion = "coh_z")
  xs <- xs[xs %in% names(b)]
  purrr::map(xs, \(x) {
    th <- paste0(x, "_x_D")
    dplyr::tibble(side = c("Entry: % increase", "Collapse: % reduction"),
                  est = 100 * c(b[[x]], b[[x]] + b[[th]]),
                  se = 100 * sqrt(c(V[x, x], V[x, x] + V[th, th] + 2 * V[x, th])))
  }) |>
    dplyr::bind_rows(.id = "measure") |>
    dplyr::mutate(measure = factor(measure, c("Spread", "Cohesion")),
                  side = factor(side, c("Collapse: % reduction", "Entry: % increase")))
}

#' Table: theta and the Wald test for both H2 versions
h2_table <- function(h2) {
  purrr::map(c("joint", "spread"), \(v) {
    fit <- h2[[v]]$fit
    b <- stats::coef(fit)
    V <- stats::vcov(fit)
    th <- grep("_x_D$", names(b), value = TRUE)
    th <- th[th %in% c("spread_z_x_D", "coh_z_x_D")]
    w <- h2$wald[h2$wald$version == v, ]
    first <- seq_along(th) == 1
    dplyr::tibble(Version = ifelse(first, if (v == "joint") "Spread and Cohesion" else "Spread only", ""),
                  Sample = ifelse(first, if (v == "joint") "two or more supporters" else "one or more supporters", ""),
                  Measure = ifelse(th == "spread_z_x_D", "Spread", "Cohesion"),
                  `theta, % of mean rate (SE)` = sprintf("%.1f (%.1f)", 100 * b[th], 100 * sqrt(diag(V)[th])),
                  `Wald chi2 (df)` = ifelse(first, sprintf("%.2f (%d)", w$stat, as.integer(w$df)), ""),
                  p = ifelse(first, formatC(w$p_value, digits = 3, format = "f"), ""),
                  Primary = ifelse(first & v == h2$primary, "yes", ""))
  }) |> dplyr::bind_rows()
}

#' Figure 3: keeping versus gaining
fig_h2 <- function(eff) {
  ggplot2::ggplot(eff, ggplot2::aes(est, side, colour = measure, shape = side)) +
    ggplot2::geom_vline(xintercept = 0, colour = paper_pal[["grey"]], linewidth = 0.4) +
    ggplot2::geom_pointrange(ggplot2::aes(xmin = est - 1.96 * se, xmax = est + 1.96 * se),
                             fill = "white", size = 0.4, linewidth = 0.6) +
    ggplot2::facet_wrap(~ measure, scales = "free_x") +
    ggplot2::scale_colour_manual(values = measure_cols, guide = "none") +
    ggplot2::scale_shape_manual(values = c(`Collapse: % reduction` = 16, `Entry: % increase` = 21), guide = "none") +
    ggplot2::labs(x = "% of the outcome's mean rate, per SD", y = NULL) +
    paper_theme()
}

#' Number of regions and technologies behind each model (the two clustering dimensions)
#' `datas` are the data frames passed to each model, in the same order as `models`.
add_clusters <- function(models, datas) {
  used <- purrr::map2(models, datas, \(m, d) d[fixest::obs(m), ])
  rbind(
    as.data.frame(c(list(term = "Regions (clusters)"), lapply(used, \(d) scales::comma(dplyr::n_distinct(d$region)))), check.names = FALSE),
    as.data.frame(c(list(term = "Technologies (clusters)"), lapply(used, \(d) scales::comma(dplyr::n_distinct(d$tech)))), check.names = FALSE)
  )
}

#' A number for inline text with a true minus sign (math in PDF, U+2212 in HTML)
num_txt <- function(x, digits = 1) {
  v <- sprintf(paste0("%.", digits, "f"), x)
  if (knitr::is_latex_output()) paste0("$", v, "$") else sub("^-", "−", v)
}
