# Figure builder functions sourced by writing/report/summary.qmd

#' Compute points along a quadratic Bezier curve
bezier_arc <- function(x0, y0, x1, y1, xc, yc, id, n = 45L) {
  s <- seq(0, 1, length.out = n)
  tibble(
    arc_id = id,
    s = s,
    x = (1 - s)^2 * x0 + 2 * (1 - s) * s * xc + s^2 * x1,
    y = (1 - s)^2 * y0 + 2 * (1 - s) * s * yc + s^2 * y1
  )
}

#' Build matched-density real specialisation ego networks and proximity threshold
make_fig_ego_real <- function(risk_present, space_list, params, fmt_win, pal) {
  cand <- risk_present |>
    filter(K >= 4L, K <= 10L)
  if (nrow(cand) < 40L) {
    cand <- filter(risk_present, K >= 3L, K <= 12L)
  }

  hi_coh <- filter(cand, coh >= quantile(coh, 0.78), spread <= quantile(spread, 0.45))
  hi_spr <- filter(cand, spread >= quantile(spread, 0.70), coh <= 0.08)
  if (nrow(hi_coh) == 0L || nrow(hi_spr) == 0L) {
    hi_coh <- slice_max(cand, coh - spread_z, n = 20)
    hi_spr <- slice_max(cand, spread_z - 2 * coh, n = 20)
  }

  # Match on both density and supporter count (|K_A - K_B| <= 1, relaxing to <= 2 if needed)
  pair_all <- expand_grid(
    i1 = seq_len(nrow(hi_coh)),
    i2 = seq_len(nrow(hi_spr))
  ) |>
    mutate(
      d_omega = abs(hi_coh$omega[i1] - hi_spr$omega[i2]),
      d_k = abs(hi_coh$K[i1] - hi_spr$K[i2]),
      same_w = hi_coh$window[i1] == hi_spr$window[i2],
      score = d_omega + if_else(same_w, 0, 0.04) + 0.002 * d_k
    )

  k_relaxed <- FALSE
  pair_cand <- filter(pair_all, d_k <= 1L)
  if (nrow(pair_cand) == 0L) {
    pair_cand <- filter(pair_all, d_k <= 2L)
    k_relaxed <- TRUE
  }
  if (nrow(pair_cand) == 0L) {
    pair_cand <- pair_all
    k_relaxed <- TRUE
  }

  pair_best <- pair_cand |>
    arrange(score) |>
    slice(1L)

  cell_cluster <- hi_coh[pair_best$i1, ]
  cell_bridge <- hi_spr[pair_best$i2, ]

  sec_levels <- c("Same IPC section as focal (\u03c3)", "Other IPC section")
  sec_pal <- c(
    "Same IPC section as focal (\u03c3)" = pal[["ink"]],
    "Other IPC section" = pal[["grey"]]
  )

  build_ego <- function(cell_row, title_txt) {
    sp <- keep(space_list, \(x) x$window == cell_row$window)[[1L]]
    r_idx <- match(cell_row$region, sp$regions)
    t_idx <- match(cell_row$tech, sp$techs)
    m <- as.numeric(sp$M[r_idx, ])
    um <- sp$u - m
    Phi_m <- (sp$C - tcrossprod(m)) / pmax(outer(um, um, pmax), 1)
    diag(Phi_m) <- 0
    Phit <- Phi_m * (Phi_m >= sp$tau)

    w_vec <- Phit[t_idx, ] * m
    s_idx <- which(w_vec > 0)
    p_vec <- w_vec[s_idx] / sum(w_vec[s_idx])

    s_techs <- sp$techs[s_idx]
    s_sec <- substr(s_techs, 1L, params$section_chars)
    focal_sec <- substr(cell_row$tech, 1L, params$section_chars)
    same_sec <- s_sec == focal_sec
    ord <- order(!same_sec, s_sec, s_techs)
    s_idx <- s_idx[ord]
    s_techs <- s_techs[ord]
    same_sec <- same_sec[ord]
    p_vec <- p_vec[ord]

    k_n <- length(s_idx)
    ang <- seq(pi / 2, pi / 2 - 2 * pi * (1 - 1 / k_n), length.out = k_n)
    nodes <- tibble(
      tech = s_techs,
      sec_grp = factor(if_else(same_sec, sec_levels[1L], sec_levels[2L]), levels = sec_levels),
      p_wt = p_vec,
      x = cos(ang),
      y = sin(ang),
      xlab = 1.29 * cos(ang),
      ylab = 1.29 * sin(ang)
    )

    sub_phi <- Phit[s_idx, s_idx, drop = FALSE]
    ij <- which(upper.tri(sub_phi) & sub_phi > 0, arr.ind = TRUE)
    chords <- if (nrow(ij) > 0L) {
      tibble(
        x = nodes$x[ij[, 1]],
        y = nodes$y[ij[, 1]],
        xend = nodes$x[ij[, 2]],
        yend = nodes$y[ij[, 2]],
        phi = sub_phi[ij]
      )
    } else {
      tibble(x = numeric(), y = numeric(), xend = numeric(), yend = numeric(), phi = numeric())
    }

    n_pairs <- as.integer(choose(k_n, 2L))
    sub_txt <- sprintf(
      "%s \u00d7 %s (%s)\n\u03c9 = %.2f \u00b7 K = %d \u00b7 N_eff = %.1f \u00b7 coh = %.2f \u00b7 \u03c3 = %.2f\nlinks among supporters: %d of %d pairs",
      cell_row$region,
      cell_row$tech,
      fmt_win(cell_row$window),
      cell_row$omega,
      cell_row$K,
      exp(cell_row$spread),
      cell_row$coh,
      cell_row$sigma,
      nrow(chords),
      n_pairs
    )

    ggplot() +
      annotate(
        "path",
        x = cos(seq(0, 2 * pi, length.out = 120)),
        y = sin(seq(0, 2 * pi, length.out = 120)),
        linetype = "dotted",
        colour = pal[["light"]],
        linewidth = 0.45
      ) +
      {
        if (nrow(chords) > 0L) {
          geom_curve(
            data = chords,
            aes(x = x, y = y, xend = xend, yend = yend, linewidth = phi),
            curvature = 0.22,
            colour = pal[["coh"]],
            alpha = 0.72
          )
        }
      } +
      geom_segment(
        data = nodes,
        aes(x = 0, y = 0, xend = x, yend = y, linewidth = p_wt),
        colour = pal[["grey"]],
        alpha = 0.65
      ) +
      geom_point(
        data = nodes,
        aes(x = x, y = y, fill = sec_grp, size = p_wt),
        shape = 21,
        colour = "white",
        stroke = 0.7,
        show.legend = c(fill = TRUE, size = FALSE)
      ) +
      geom_text(
        data = nodes,
        aes(x = xlab, y = ylab, label = tech),
        family = "Adwaita Sans",
        size = 2.75,
        colour = pal[["ink"]]
      ) +
      geom_point(
        aes(x = 0, y = 0),
        shape = 23,
        size = 4.6,
        fill = pal[["ink"]],
        colour = "white",
        stroke = 0.85
      ) +
      annotate(
        "label",
        x = 0,
        y = -0.27,
        label = cell_row$tech,
        family = "Adwaita Sans",
        size = 2.6,
        fill = pal[["bg"]],
        colour = pal[["ink"]],
        label.size = 0.18
      ) +
      scale_linewidth_continuous(range = c(0.45, 1.9), guide = "none") +
      scale_size_continuous(range = c(3.2, 5.4), guide = "none") +
      scale_fill_manual(
        values = sec_pal,
        limits = sec_levels,
        drop = FALSE,
        name = NULL
      ) +
      guides(fill = guide_legend(nrow = 1, override.aes = list(size = 3.6))) +
      coord_equal(xlim = c(-1.62, 1.62), ylim = c(-1.55, 1.55)) +
      labs(title = title_txt, subtitle = sub_txt) +
      theme_void_ed(base_size = 10)
  }

  p_a <- build_ego(cell_cluster, "A. Cohesive cluster") +
    theme(legend.position = "none")
  p_b <- build_ego(cell_bridge, "B. Multi-domain bridge")

  sp_ref <- keep(space_list, \(x) x$window == cell_cluster$window)[[1L]]
  pos_phi <- sp_ref$Phi[upper.tri(sp_ref$Phi)]
  pos_phi <- pos_phi[pos_phi > 0]
  phi_range <- range(pos_phi)
  phi_df <- tibble(
    phi = pos_phi,
    kept = if_else(
      pos_phi >= sp_ref$tau,
      "Strong links (\u03c6 \u2265 \u03c4)",
      "Pruned tail (\u03c6 < \u03c4)"
    )
  )

  p_c <- ggplot(phi_df, aes(x = phi, fill = kept)) +
    geom_histogram(
      bins = 34,
      colour = pal[["bg"]],
      linewidth = 0.2,
      boundary = sp_ref$tau
    ) +
    geom_vline(
      xintercept = sp_ref$tau,
      linetype = "dashed",
      colour = pal[["ink"]],
      linewidth = 0.6
    ) +
    annotate(
      "text",
      x = sp_ref$tau + 0.02,
      y = Inf,
      vjust = 1.6,
      hjust = 0,
      family = "Adwaita Sans",
      size = 2.9,
      colour = pal[["ink"]],
      label = sprintf("Top-quartile threshold \u03c4 = %.2f (%s)", sp_ref$tau, fmt_win(sp_ref$window))
    ) +
    scale_fill_manual(
      values = c(
        "Pruned tail (\u03c6 < \u03c4)" = pal[["light"]],
        "Strong links (\u03c6 \u2265 \u03c4)" = pal[["spread"]]
      ),
      name = NULL
    ) +
    scale_x_continuous(expand = expansion(mult = c(0.01, 0.02))) +
    scale_y_continuous(labels = label_comma()) +
    coord_cartesian(xlim = phi_range) +
    labs(
      title = "C. How strong links are selected: full-sample pairwise proximity distribution",
      x = "Full-sample proximity \u03a6_ij (positive pairs)",
      y = "Tech pairs"
    ) +
    theme_editorial(base_size = 10) +
    theme(legend.position = "right")

  top_row <- (p_a | p_b) +
    plot_layout(guides = "collect") &
    theme(legend.position = "bottom")

  k_match_note <- if (k_relaxed) {
    sprintf(" (matched on density and relaxed supporter count |\u0394K| = %d)", pair_best$d_k)
  } else {
    ""
  }

  p <- (top_row / p_c) +
    plot_layout(heights = c(2.15, 1.05)) +
    plot_annotation(
      title = sprintf(
        "Two real European specialisations at matched density (\u03c9 \u2248 %.2f) and supporter count",
        0.5 * (cell_cluster$omega + cell_bridge$omega)
      ),
      subtitle = paste0(
        "Grey spokes show supporter weight p_ij; amber interior chords show strong links among supporters",
        k_match_note
      ),
      caption = "Leave-region-out pruned proximities on European patent portfolios [targets: space, risk_present].",
      theme = theme_editorial(base_size = 10)
    )

  list(plot = p, cluster = cell_cluster, bridge = cell_bridge, tau = sp_ref$tau, k_relaxed = k_relaxed)
}

#' Build four-state transition ladder and baseline relatedness-density profile
make_fig_ladder_density <- function(risk_present, risk_absent, models_A, models_B, params, pal) {
  shares_p <- risk_present |>
    count(state_next) |>
    mutate(share = n / sum(n))
  shares_a <- risk_absent |>
    count(state_next) |>
    mutate(share = n / sum(n))
  get_sh <- function(tbl, st) {
    v <- tbl$share[tbl$state_next == st]
    if (length(v) == 0L) 0 else v[[1L]]
  }

  y_tau0 <- log10(params$tau0)
  y_tau1 <- log10(params$tau1)
  y_top <- y_tau1 + 1.00

  # Undefined shares RCA > 1 with Present (differs by count n < 3), so draw beside Present
  bands <- tibble(
    state = c("Absent", "Intermediate", "Present", "Undefined"),
    sub_lab = c(
      sprintf("RCA < %s", params$tau0),
      sprintf("%s \u2264 RCA \u2264 %s", params$tau0, params$tau1),
      sprintf("RCA > %s, n \u2265 %s", params$tau1, params$c_min),
      sprintf("RCA > %s, n < %s", params$tau1, params$c_min)
    ),
    xmin = c(2.75, 2.75, 2.75, 8.20),
    xmax = c(5.55, 5.55, 5.55, 10.90),
    ymin = c(-2.00, y_tau0, y_tau1, y_tau1),
    ymax = c(y_tau0, y_tau1, y_top, y_top),
    fill_col = c(pal[["faint"]], "white", pal[["faint"]], pal[["light"]]),
    border_col = c(pal[["light"]], pal[["light"]], pal[["ink"]], pal[["grey"]]),
    border_lwd = c(0.55, 0.55, 0.85, 0.65)
  ) |>
    mutate(
      xmid = 0.5 * (xmin + xmax),
      ymid = 0.5 * (ymin + ymax)
    )

  thresholds <- tibble(
    y = c(y_tau0, y_tau1),
    label = c(
      sprintf("RCA = %s", params$tau0),
      sprintf("RCA = %s", params$tau1)
    )
  )

  y_pres <- bands$ymid[bands$state == "Present"]
  y_inter <- bands$ymid[bands$state == "Intermediate"]
  y_abs <- bands$ymid[bands$state == "Absent"]

  arcs <- bind_rows(
    bezier_arc(5.55, y_pres - 0.30, 5.55, y_inter, 6.75, 0.5 * (y_pres - 0.30 + y_inter), "inter"),
    bezier_arc(5.55, y_pres - 0.42, 5.55, y_abs, 7.65, 0.5 * (y_pres - 0.42 + y_abs), "absent"),
    bezier_arc(2.75, y_abs - 0.10, 2.75, y_pres + 0.10, -2.55, 0.5 * (y_abs + y_pres), "enter")
  )

  arc_labels <- tibble(
    x = c(6.58, 6.95, -0.35),
    y = c(-0.34, -1.25, -0.50),
    label = c(
      sprintf("%.1f%%", 100 * get_sh(shares_p, "intermediate")),
      sprintf("%.1f%%", 100 * get_sh(shares_p, "absent")),
      sprintf("enter\n%.1f%%", 100 * get_sh(shares_a, "present"))
    )
  )

  brackets <- tibble(
    name = c("lose", "exit_bound", "exit"),
    x = c(8.05, 9.55, 12.40),
    ymin = rep(-1.92, 3),
    ymax = c(y_tau0 - 0.08, y_tau1 - 0.08, y_top - 0.08)
  ) |>
    mutate(ymid = 0.5 * (ymin + ymax))

  p_ladder <- ggplot() +
    geom_segment(
      data = thresholds,
      aes(x = 2.45, xend = 2.75, y = y, yend = y),
      colour = pal[["light"]],
      linetype = "dotted",
      linewidth = 0.5
    ) +
    geom_rect(
      data = bands,
      aes(
        xmin = xmin,
        xmax = xmax,
        ymin = ymin,
        ymax = ymax,
        fill = fill_col,
        colour = border_col,
        linewidth = border_lwd
      )
    ) +
    scale_fill_identity() +
    scale_colour_identity() +
    scale_linewidth_identity() +
    geom_text(
      data = thresholds,
      aes(x = 2.38, y = y, label = label),
      hjust = 1,
      family = "Adwaita Sans",
      size = 2.45,
      colour = pal[["muted"]]
    ) +
    geom_text(
      data = bands,
      aes(x = xmid, y = ymid + 0.13, label = state),
      family = "Adwaita Sans",
      size = 2.85,
      colour = pal[["ink"]]
    ) +
    geom_text(
      data = bands,
      aes(x = xmid, y = ymid - 0.16, label = sub_lab),
      family = "Adwaita Sans",
      size = 2.25,
      colour = pal[["muted"]]
    ) +
    annotate(
      "segment",
      x = 5.58,
      xend = 8.15,
      y = y_pres,
      yend = y_pres,
      colour = pal[["ink"]],
      linewidth = 0.65,
      arrow = arrow(length = unit(0.14, "cm"), type = "closed")
    ) +
    annotate(
      "text",
      x = 6.86,
      y = y_pres + 0.34,
      label = sprintf(
        "falls below\nn = %s (%.1f%%)",
        params$c_min,
        100 * get_sh(shares_p, "undefined")
      ),
      family = "Adwaita Sans",
      size = 2.35,
      lineheight = 0.95,
      colour = pal[["ink"]]
    ) +
    geom_path(
      data = filter(arcs, arc_id != "enter"),
      aes(x = x, y = y, group = arc_id),
      colour = pal[["ink"]],
      linewidth = 0.65,
      arrow = arrow(length = unit(0.14, "cm"), type = "closed")
    ) +
    geom_path(
      data = filter(arcs, arc_id == "enter"),
      aes(x = x, y = y, group = arc_id),
      colour = pal[["spread"]],
      linewidth = 0.65,
      arrow = arrow(length = unit(0.14, "cm"), type = "closed")
    ) +
    geom_label(
      data = arc_labels,
      aes(x = x, y = y, label = label),
      family = "Adwaita Sans",
      size = 2.55,
      fill = pal[["bg"]],
      label.size = 0,
      label.padding = unit(0.08, "lines"),
      colour = pal[["ink"]]
    ) +
    geom_segment(
      data = brackets,
      aes(x = x, xend = x, y = ymin, yend = ymax),
      colour = pal[["ink"]],
      linewidth = 0.55
    ) +
    geom_segment(
      data = brackets,
      aes(x = x - 0.14, xend = x, y = ymin, yend = ymin),
      colour = pal[["ink"]],
      linewidth = 0.55
    ) +
    geom_segment(
      data = brackets,
      aes(x = x - 0.14, xend = x, y = ymax, yend = ymax),
      colour = pal[["ink"]],
      linewidth = 0.55
    ) +
    geom_text(
      data = brackets,
      aes(x = x + 0.14, y = ymid, label = name),
      hjust = 0,
      family = "Adwaita Sans",
      size = 2.55,
      colour = pal[["ink"]]
    ) +
    coord_cartesian(xlim = c(-1.25, 13.75), ylim = c(-2.12, y_top + 0.28)) +
    labs(title = "A. Four-state ladder & transition shares") +
    theme_void_ed(base_size = 10)

  bin_levels <- c("bin_0", sprintf("d%02d", 1:10))
  bin_short <- c("0", paste0("d", 1:10))

  build_bin_prof <- function(df, y_col, fit_c1, panel_lab) {
    raw_b <- df |>
      summarise(
        n = n(),
        rate = mean(.data[[y_col]]),
        se = sqrt(pmax(rate * (1 - rate), 0) / n),
        .by = omega_bin
      )
    fe_vec <- fixef(fit_c1)$omega_bin
    ref_bin <- if ("d05" %in% names(fe_vec)) "d05" else names(fe_vec)[ceiling(length(fe_vec) / 2)]
    ref_rate <- raw_b$rate[raw_b$omega_bin == ref_bin]
    fe_tbl <- tibble(
      omega_bin = names(fe_vec),
      fe_adj = as.numeric(fe_vec - fe_vec[[ref_bin]] + ref_rate)
    )
    raw_b |>
      left_join(fe_tbl, by = "omega_bin") |>
      mutate(
        bin_f = factor(omega_bin, levels = bin_levels, labels = bin_short),
        panel = panel_lab
      ) |>
      arrange(bin_f)
  }

  prof_df <- bind_rows(
    build_bin_prof(risk_present, "exit", models_A$exit_c1$fit, "Present: P(exit)"),
    build_bin_prof(risk_absent, "enter", models_B$enter_c1$fit, "Absent: P(enter)")
  ) |>
    mutate(panel = factor(panel, levels = c("Present: P(exit)", "Absent: P(enter)")))

  p_bins <- ggplot(prof_df, aes(x = bin_f)) +
    geom_linerange(
      aes(ymin = pmax(0, rate - 1.96 * se), ymax = pmin(1, rate + 1.96 * se)),
      colour = pal[["light"]],
      linewidth = 0.7
    ) +
    geom_point(aes(y = rate, colour = "Raw bin rate"), size = 1.9) +
    geom_line(aes(y = fe_adj, group = 1, colour = "Within-FE f(\u03c9) (anchored at d5)"), linewidth = 0.8) +
    geom_point(aes(y = fe_adj, colour = "Within-FE f(\u03c9) (anchored at d5)"), size = 1.8) +
    scale_colour_manual(
      values = c(
        "Raw bin rate" = pal[["grey"]],
        "Within-FE f(\u03c9) (anchored at d5)" = pal[["spread"]]
      ),
      name = NULL
    ) +
    scale_y_continuous(labels = percent_format(accuracy = 1)) +
    facet_wrap(~ panel, ncol = 1, scales = "free_y") +
    labs(
      title = "B. Baseline relatedness-density curve f(\u03c9)",
      subtitle = "Within-FE curve shifted to match raw rate at d5\nso levels can be compared directly",
      x = "Density bin (0 = zero supporters; d1\u2013d10 = positive deciles)",
      y = "Transition probability"
    ) +
    theme_editorial(base_size = 10)

  (p_ladder | p_bins) +
    plot_layout(widths = c(1.22, 1.10)) +
    plot_annotation(
      title = "Specialisation transitions and the baseline density gradient",
      subtitle = "Exit and entry rates by density bin, raw and after fixed effects",
      caption = "Transition shares and baseline density profiles; within-FE curve anchored at bin d5 [targets: risk_present, risk_absent, models_A, models_B].",
      theme = theme_editorial(base_size = 10)
    )
}

#' Build Spread versus log supporter count and column-5 residual identifying space
make_fig_ident_space <- function(d5x, fwl_s, fwl_c, r_fwl, pct_s, pct_c, pal) {
  x_max <- max(d5x$log_k, na.rm = TRUE)
  y_max <- max(d5x$spread, na.rm = TRUE)
  lab_x <- 0.36 * x_max
  lab_y <- min(lab_x + 0.72, y_max)

  p_k <- ggplot(d5x, aes(x = log_k, y = spread)) +
    geom_bin2d(bins = 50) +
    geom_abline(
      slope = 1,
      intercept = 0,
      linetype = "dashed",
      colour = pal[["ink"]],
      linewidth = 0.55
    ) +
    annotate(
      "text",
      x = lab_x,
      y = lab_y,
      label = "N_eff = K (even weights)",
      family = "Adwaita Sans",
      size = 2.85,
      colour = pal[["ink"]]
    ) +
    scale_fill_gradient(
      low = pal[["faint"]],
      high = pal[["spread"]],
      transform = "log10",
      name = "Cells",
      labels = label_comma()
    ) +
    labs(
      title = "A. Spread vs. supporter count",
      subtitle = sprintf("Raw r = %.2f; gap below line = unevenness", cor(d5x$log_k, d5x$spread)),
      x = "Log supporters (log K)",
      y = "Spread (log N_eff)"
    ) +
    theme_editorial(base_size = 10)

  df_fwl <- tibble(res_s = fwl_s, res_c = fwl_c) |>
    drop_na()
  qx <- quantile(df_fwl$res_s, c(0.005, 0.995))
  qy <- quantile(df_fwl$res_c, c(0.005, 0.995))

  p_fwl <- ggplot(df_fwl, aes(x = res_s, y = res_c)) +
    geom_hline(yintercept = 0, linetype = "dotted", colour = pal[["grey"]], linewidth = 0.45) +
    geom_vline(xintercept = 0, linetype = "dotted", colour = pal[["grey"]], linewidth = 0.45) +
    stat_bin_2d(bins = 45, aes(fill = after_stat(count))) +
    geom_smooth(method = "lm", se = FALSE, colour = pal[["coh"]], linewidth = 0.75) +
    scale_fill_gradient(
      low = pal[["faint"]],
      high = pal[["ink"]],
      transform = "log10",
      name = "Cells",
      labels = label_comma()
    ) +
    coord_cartesian(xlim = qx * 1.12, ylim = qy * 1.12) +
    labs(
      title = "B. Variation left after fixed effects and controls",
      subtitle = sprintf(
        "Residual r = %.2f \u00b7 Retained var: %.0f%% Spread, %.0f%% coh",
        r_fwl,
        100 * pct_s,
        100 * pct_c
      ),
      x = "Residualised Spread (pooled SD)",
      y = "Residualised cohesion (pooled SD)"
    ) +
    theme_editorial(base_size = 10)

  (p_k | p_fwl) +
    plot_annotation(
      title = "How much independent variation identifies Spread and cohesion?",
      subtitle = "Spread tracks log K closely before fixed effects and retains very little within-FE variance compared with cohesion",
      caption = "Present cells with K >= 2; Panel B zooms to [0.5%, 99.5%] quantiles after fe_rw, fe_tw, omega_bin, depth, and history [target: risk_present].",
      theme = theme_editorial(base_size = 10)
    )
}

#' Build Spread coefficient stability across specifications and density checks
make_fig_fr1 <- function(models_A, density_checks, risk_present, d5, d5x, s_step, within_sd_model, pal) {
  d_ge1 <- filter(risk_present, k_ge1)

  specs <- tibble::tribble(
    ~group, ~label, ~fit, ~dat,
    "Table 1 survival specifications", "(2) Spread, K \u2265 1", models_A$exit_c2$fit, d_ge1,
    "Table 1 survival specifications", "(3) Spread, K \u2265 2", models_A$exit_c3$fit, d5,
    "Table 1 survival specifications", "(5) Primary: + cohesion", models_A$exit_c5$fit, d5,
    "Table 1 survival specifications", "(6) + same-section share", models_A$exit_c6$fit, d5,
    "Table 1 survival specifications", "(7) Unpruned density", models_A$exit_c7$fit, d5,
    "Table 1 survival specifications", "(5b) Exit bound", models_A$exit_bound_c5$fit, d5,
    "Exploratory finer-density and supporter-count checks", "(a) As column 5", density_checks[["(a) as column 5"]], d5x,
    "Exploratory finer-density and supporter-count checks", "(b) 50 density bins", density_checks[["(b) 50 density bins"]], d5x,
    "Exploratory finer-density and supporter-count checks", "(c) + supporter count K", density_checks[["(c) + number of supporters"]], d5x,
    "Exploratory finer-density and supporter-count checks", "(d) Density bin \u00d7 K", density_checks[["(d) density bin \u00d7 number"]], d5x
  )

  df <- specs |>
    mutate(
      base_rate = map_dbl(fit, \(m) mean(fitted(m) + resid(m))),
      own_step = map2_dbl(fit, dat, \(m, d) within_sd_model(m, d, var = "spread_z")),
      res = pmap(list(fit, own_step), \(m, os) {
        bind_rows(
          hypotheses(m, hypothesis = sprintf("%.8f * spread_z = 0", s_step)) |>
            as_tibble() |>
            transmute(step_type = "Common step (Col. 5 within-SD)", estimate, conf.low, conf.high),
          hypotheses(m, hypothesis = sprintf("%.8f * spread_z = 0", os)) |>
            as_tibble() |>
            transmute(step_type = "Model's own within-SD step", estimate, conf.low, conf.high)
        )
      })
    ) |>
    select(-fit, -dat) |>
    unnest(res) |>
    mutate(
      rel_est = 100 * estimate / base_rate,
      rel_lo = 100 * conf.low / base_rate,
      rel_hi = 100 * conf.high / base_rate,
      step_type = factor(
        step_type,
        levels = c("Common step (Col. 5 within-SD)", "Model's own within-SD step")
      ),
      group = fct_inorder(group),
      label = fct_rev(fct_inorder(label))
    )

  x_lim <- range(c(0, df$rel_lo, df$rel_hi), na.rm = TRUE) * 1.12
  dodge <- position_dodge(width = 0.44)

  build_block <- function(grp, show_x = TRUE) {
    d_blk <- filter(df, group == grp)
    p_blk <- ggplot(d_blk, aes(x = rel_est, y = label, group = fct_rev(step_type))) +
      geom_vline(
        xintercept = 0,
        linetype = "dashed",
        colour = pal[["ink"]],
        linewidth = 0.5
      ) +
      geom_linerange(
        aes(xmin = rel_lo, xmax = rel_hi),
        position = dodge,
        colour = pal[["spread"]],
        linewidth = 0.65
      ) +
      geom_point(
        aes(fill = step_type),
        shape = 21,
        position = dodge,
        colour = pal[["spread"]],
        size = 2.4,
        stroke = 0.9
      ) +
      scale_fill_manual(
        values = c(
          "Common step (Col. 5 within-SD)" = pal[["spread"]],
          "Model's own within-SD step" = pal[["bg"]]
        ),
        name = NULL
      ) +
      scale_y_discrete(expand = expansion(add = c(0.55, 0.55))) +
      coord_cartesian(xlim = x_lim) +
      labs(
        subtitle = grp,
        x = if (show_x) "Change in exit probability (% of base rate)" else NULL,
        y = NULL
      ) +
      theme_editorial(base_size = 10)

    if (!show_x) {
      p_blk <- p_blk + theme(axis.text.x = element_blank(), axis.ticks.x = element_blank())
    }
    p_blk
  }

  p_t1 <- build_block("Table 1 survival specifications", show_x = FALSE)
  p_dc <- build_block("Exploratory finer-density and supporter-count checks", show_x = TRUE)

  (p_t1 / p_dc) +
    plot_layout(heights = c(6, 4), guides = "collect") +
    plot_annotation(
      title = "Spread coefficient across specifications and density checks",
      subtitle = sprintf(
        "Filled = common Col. 5 within-SD step (%.3f pooled SD); hollow = each model's own within-SD step",
        s_step
      ),
      caption = paste(
        "Filled circles apply the same Col. 5 step to compare slope stability; hollow circles use each model's own residual SD (shrinking rows c and d).",
        "Table 1 survival regressions and Section 7 exploratory checks; 95% intervals clustered by region and technology [target: models_A].",
        sep = "\n"
      ),
      theme = theme_editorial(base_size = 10)
    ) &
    theme(legend.position = "bottom")
}

#' Build effect sizes for within-SD and cross-sectional interquartile moves
make_fig_fr2 <- function(effects, pal) {
  outcome_levels <- c(
    "Exit (primary)",
    "Exit bound",
    "Lose (collapse)",
    "Enter (absent set)"
  )

  df <- effects |>
    mutate(
      rel_est = 100 * estimate / base_rate,
      rel_lo = 100 * conf.low / base_rate,
      rel_hi = 100 * conf.high / base_rate,
      outcome_lab = case_match(
        outcome,
        "exit" ~ "Exit (primary)",
        "exit_bound" ~ "Exit bound",
        "lose" ~ "Lose (collapse)",
        "enter" ~ "Enter (absent set)"
      ),
      outcome_lab = fct_rev(factor(outcome_lab, levels = outcome_levels)),
      measure_lab = factor(
        if_else(term == "spread_z", "Spread", "Cohesion"),
        levels = c("Spread", "Cohesion")
      ),
      fill_col = case_when(
        outcome == "enter" ~ pal[["bg"]],
        term == "spread_z" ~ pal[["spread"]],
        TRUE ~ pal[["coh"]]
      )
    )

  dodge <- position_dodge(width = 0.52)

  build_move_panel <- function(move_val, panel_title, show_y = TRUE, show_minus100 = FALSE) {
    d_sub <- filter(df, move == move_val)
    p <- ggplot(d_sub, aes(y = outcome_lab, group = fct_rev(measure_lab))) +
      geom_vline(
        xintercept = 0,
        linetype = "dashed",
        colour = pal[["ink"]],
        linewidth = 0.5
      ) +
      {
        if (show_minus100) {
          geom_vline(
            xintercept = -100,
            linetype = "dotted",
            colour = pal[["grey"]],
            linewidth = 0.5
          )
        }
      } +
      geom_linerange(
        aes(xmin = rel_lo, xmax = rel_hi, colour = measure_lab),
        position = dodge,
        linewidth = 0.65
      ) +
      geom_point(
        aes(x = rel_est, colour = measure_lab, fill = fill_col),
        shape = 21,
        position = dodge,
        size = 2.6,
        stroke = 0.95
      ) +
      scale_colour_manual(
        values = c(Spread = pal[["spread"]], Cohesion = pal[["coh"]]),
        name = NULL
      ) +
      scale_fill_identity(guide = "none") +
      guides(colour = guide_legend(override.aes = list(shape = 16, size = 2.6))) +
      labs(
        subtitle = panel_title,
        x = "% change relative to base rate",
        y = NULL
      ) +
      theme_editorial(base_size = 10)

    if (!show_y) {
      p <- p + theme(axis.text.y = element_blank(), axis.ticks.y = element_blank())
    }
    p
  }

  p_wsd <- build_move_panel(
    "within SD",
    "A. Within-SD move (identifying variation)",
    show_y = TRUE,
    show_minus100 = FALSE
  )
  p_iqr <- build_move_panel(
    "IQR",
    "B. Interquartile move (cross-sectional range)",
    show_y = FALSE,
    show_minus100 = TRUE
  )

  (p_wsd | p_iqr) +
    plot_layout(guides = "collect") +
    plot_annotation(
      title = "Effect sizes for within-SD and interquartile moves",
      subtitle = "Filled circles = keeping outcomes (present set); hollow circles = entry (absent set)",
      caption = paste(
        "Column-5 estimates on K >= 2 cells; enter is estimated on the absent set [targets: models_A, models_B].",
        "95% intervals are two-way clustered by region and technology.",
        sep = "\n"
      ),
      theme = theme_editorial(base_size = 10)
    ) &
    theme(legend.position = "bottom")
}

#' Build H2 center-spine chart comparing proportional gaining and keeping responses
make_fig_fr3 <- function(h2, d5, d5_absent, models_A, models_B, within_sd, fmt_p_clause, pal) {
  d_pres <- d5[fixest::obs(models_A$lose_c5$fit), ]
  d_abs <- d5_absent[fixest::obs(models_B$enter_c5$fit), ]

  df <- map(c("spread_z", "coh_z"), \(v) {
    s_pres <- within_sd(d_pres, v)
    s_abs <- within_sd(d_abs, v)
    eqs <- c(
      gain = sprintf("%.8f * %s = 0", 100 * s_abs, v),
      keep = sprintf("%.8f * (%s + %s_x_D) = 0", 100 * s_pres, v, v)
    )
    imap(eqs, \(eq, side) {
      hypotheses(h2$joint$fit, hypothesis = eq) |>
        as_tibble() |>
        transmute(
          term = v,
          side = side,
          estimate = estimate,
          conf.low = conf.low,
          conf.high = conf.high
        )
    }) |>
      bind_rows()
  }) |>
    bind_rows() |>
    mutate(
      measure_lab = factor(
        if_else(term == "spread_z", "Spread", "Cohesion"),
        levels = c("Cohesion", "Spread")
      ),
      est_lab = if_else(abs(estimate) < 0.5, "0%", sprintf("%+.0f%%", estimate))
    )

  x_hi <- max(0, max(df$conf.high)) * 1.22
  x_lo <- min(-0.04 * x_hi, min(df$conf.low) * 1.22)
  col_map <- c(Spread = pal[["spread"]], Cohesion = pal[["coh"]])
  y_expand <- expansion(mult = c(0.45, 0.55))

  df_gain <- filter(df, side == "gain")
  df_keep <- filter(df, side == "keep")
  fmt_axis_pct <- function(x) {
    if_else(x == 0, "0%", sprintf("%+.0f%%", x))
  }

  p_left <- ggplot(df_gain, aes(x = estimate, y = measure_lab, colour = measure_lab)) +
    geom_vline(xintercept = 0, linetype = "dashed", colour = pal[["ink"]], linewidth = 0.5) +
    geom_linerange(aes(xmin = conf.low, xmax = conf.high), linewidth = 0.75) +
    geom_point(shape = 21, fill = pal[["bg"]], size = 2.8, stroke = 1.0) +
    geom_label(
      aes(label = est_lab),
      nudge_y = 0.28,
      family = "Adwaita Sans",
      size = 2.9,
      fill = pal[["bg"]],
      label.size = 0,
      label.padding = unit(0.08, "lines"),
      colour = pal[["ink"]]
    ) +
    scale_x_reverse(limits = c(x_hi, x_lo), labels = fmt_axis_pct) +
    scale_y_discrete(expand = y_expand) +
    scale_colour_manual(values = col_map) +
    labs(subtitle = "Gaining (absent set)", x = "\u2190 more likely to gain", y = NULL) +
    theme_editorial(base_size = 10) +
    theme(
      legend.position = "none",
      axis.text.y = element_blank(),
      axis.ticks.y = element_blank()
    )

  spine_df <- tibble(
    measure_lab = factor(c("Cohesion", "Spread"), levels = c("Cohesion", "Spread")),
    label = c("Cohesion", "Spread")
  )

  p_center <- ggplot(spine_df, aes(x = 0, y = measure_lab, label = label)) +
    geom_text(family = "Adwaita Sans", size = 3.2, colour = pal[["ink"]]) +
    scale_x_continuous(breaks = 0, labels = "0") +
    scale_y_discrete(limits = c("Cohesion", "Spread"), expand = y_expand) +
    labs(subtitle = " ", x = " ", y = NULL) +
    theme_void_ed(base_size = 10) +
    theme(
      axis.title.x = element_text(size = 9.0, colour = pal[["bg"]]),
      axis.text.x = element_text(size = 8.5, colour = pal[["bg"]])
    )

  p_right <- ggplot(
    df_keep,
    aes(x = estimate, y = measure_lab, colour = measure_lab, fill = measure_lab)
  ) +
    geom_vline(xintercept = 0, linetype = "dashed", colour = pal[["ink"]], linewidth = 0.5) +
    geom_linerange(aes(xmin = conf.low, xmax = conf.high), linewidth = 0.75) +
    geom_point(shape = 21, size = 2.8, stroke = 1.0) +
    geom_label(
      aes(label = est_lab),
      nudge_y = 0.28,
      family = "Adwaita Sans",
      size = 2.9,
      fill = pal[["bg"]],
      label.size = 0,
      label.padding = unit(0.08, "lines"),
      colour = pal[["ink"]]
    ) +
    scale_x_continuous(limits = c(x_lo, x_hi), labels = fmt_axis_pct) +
    scale_y_discrete(expand = y_expand) +
    scale_colour_manual(values = col_map) +
    scale_fill_manual(values = col_map) +
    labs(subtitle = "Keeping (present set)", x = "less likely to collapse \u2192", y = NULL) +
    theme_editorial(base_size = 10) +
    theme(
      legend.position = "none",
      axis.text.y = element_blank(),
      axis.ticks.y = element_blank()
    )

  w_joint <- filter(h2$wald, version == "joint")
  cap <- sprintf(
    paste(
      "Stacked model for H2, Spread and cohesion together (K >= 2); joint Wald chi2(%d) = %.2f, %s [target: h2].",
      "95%% intervals are two-way clustered by region and technology.",
      sep = "\n"
    ),
    as.integer(w_joint$df),
    w_joint$stat,
    fmt_p_clause(w_joint$p_value)
  )

  p <- (p_left | p_center | p_right) +
    plot_layout(widths = c(1, 0.34, 1)) +
    plot_annotation(
      title = "Proportional response of gaining and keeping to Spread and cohesion",
      subtitle = "Proportional response to one sample-specific within-SD move (% change relative to outcome mean)",
      caption = cap,
      theme = theme_editorial(base_size = 10)
    )

  list(plot = p, data = df)
}

#' Build exit across Spread and cohesion quintiles by density tercile
make_fig_fr4 <- function(
  fig1,
  refit,
  d5,
  params,
  pal,
  version_labs = c("Stored", "Refit"),
  subtitle_txt = "Exploratory: stored model (hollow) vs. tercile-intercept refit (filled); diamond = Q1 reference (0 pp)",
  caption_txt = paste(
    "Exploratory quintile profiles on present cells (K >= 2) [targets: fig1, risk_present].",
    "95% intervals are two-way clustered by region and technology.",
    sep = "\n"
  )
) {
  breaks <- unique(stats::quantile(
    d5$omega,
    probs = seq(0, 1, length.out = params$n_terciles + 1L),
    type = params$quantile_type,
    names = FALSE
  ))
  terc_labs <- c(
    sprintf("Low density\n\u03c9 \u2208 [%.2f, %.2f]", breaks[1L], breaks[2L]),
    sprintf("Mid density\n\u03c9 \u2208 (%.2f, %.2f]", breaks[2L], breaks[3L]),
    sprintf("High density\n\u03c9 \u2208 (%.2f, %.2f]", breaks[3L], breaks[4L])
  )

  extract_bins <- function(fit, panel_key, version) {
    tidy(fit, conf.int = TRUE) |>
      filter(str_detect(term, "t\\d_q\\d")) |>
      transmute(
        panel_key = panel_key,
        version = version,
        tercile = as.integer(str_extract(term, "(?<=t)\\d")),
        quintile = as.integer(str_extract(term, "(?<=_q)\\d")),
        estimate = estimate,
        conf.low = conf.low,
        conf.high = conf.high
      )
  }

  raw <- bind_rows(
    extract_bins(fig1$spread$fit, "spread", version_labs[1L]),
    extract_bins(fig1$coh$fit, "coh", version_labs[1L]),
    extract_bins(refit$spread, "spread", version_labs[2L]),
    extract_bins(refit$coh, "coh", version_labs[2L])
  )

  ref_rows <- raw |>
    distinct(panel_key, version, tercile) |>
    mutate(quintile = 1L, estimate = 0, conf.low = 0, conf.high = 0)

  df <- bind_rows(ref_rows, raw) |>
    left_join(fig1$bins, by = c("panel_key" = "panel", "tercile", "quintile")) |>
    mutate(
      estimate = 100 * estimate,
      conf.low = 100 * conf.low,
      conf.high = 100 * conf.high,
      terc_lab = factor(terc_labs[tercile], levels = terc_labs),
      version = factor(version, levels = version_labs)
    ) |>
    group_by(panel_key, tercile) |>
    mutate(
      dx = 0.018 * diff(range(mean_x)),
      x_plot = mean_x + if_else(version == version_labs[1L], -dx, dx)
    ) |>
    ungroup()

  y_lim <- range(c(df$conf.low, df$conf.high), na.rm = TRUE) * 1.06

  build_row <- function(panel_name, col_hex, x_lab, add_neff = FALSE, hide_strips = FALSE) {
    d_row <- filter(df, panel_key == panel_name)
    x_scale <- if (add_neff) {
      scale_x_continuous(
        breaks = breaks_pretty(n = 4),
        sec.axis = sec_axis(
          ~ exp(.),
          breaks = c(3, 6, 12, 25, 50),
          labels = \(b) paste0(b),
          name = "Effective supporters (N_eff)"
        )
      )
    } else {
      scale_x_continuous(breaks = breaks_pretty(n = 4))
    }

    p <- ggplot(d_row, aes(x = x_plot, y = estimate)) +
      geom_hline(yintercept = 0, linetype = "dashed", colour = pal[["ink"]], linewidth = 0.5) +
      geom_line(
        data = filter(d_row, version == version_labs[2L]),
        colour = col_hex,
        alpha = 0.35,
        linewidth = 0.55
      ) +
      geom_linerange(aes(ymin = conf.low, ymax = conf.high), colour = col_hex, linewidth = 0.65) +
      geom_point(
        data = filter(d_row, quintile > 1L),
        aes(shape = version),
        colour = col_hex,
        fill = pal[["bg"]],
        size = 2.4,
        stroke = 0.85
      ) +
      geom_point(
        data = filter(d_row, quintile == 1L),
        aes(fill = version),
        shape = 23,
        colour = col_hex,
        size = 2.7,
        stroke = 0.85,
        show.legend = FALSE
      ) +
      scale_shape_manual(name = NULL, values = setNames(c(21, 19), version_labs)) +
      scale_fill_manual(
        values = setNames(c(pal[["bg"]], col_hex), version_labs),
        guide = "none"
      ) +
      guides(
        shape = guide_legend(
          override.aes = list(colour = pal[["ink"]], fill = pal[["bg"]], size = 2.5)
        )
      ) +
      x_scale +
      facet_wrap(~ terc_lab, nrow = 1, scales = "free_x") +
      coord_cartesian(ylim = y_lim) +
      labs(x = x_lab, y = "Exit vs. Q1 (pp)") +
      theme_editorial(base_size = 10) +
      theme(
        panel.spacing.x = unit(1.0, "lines"),
        axis.title.x.top = element_text(size = 8.6, colour = pal[["muted"]], margin = margin(b = 4)),
        axis.text.x.top = element_text(size = 8.0, colour = pal[["muted"]])
      )

    if (hide_strips) {
      p <- p + theme(strip.text = element_blank())
    }
    p
  }

  p_spread <- build_row(
    panel_name = "spread",
    col_hex = pal[["spread"]],
    x_lab = "Quintile mean of Spread (\u2248 number of supporters)",
    add_neff = TRUE,
    hide_strips = FALSE
  )
  p_coh <- build_row(
    panel_name = "coh",
    col_hex = pal[["coh"]],
    x_lab = "Quintile mean of cohesion",
    add_neff = FALSE,
    hide_strips = TRUE
  )

  p <- (p_spread / p_coh) +
    plot_layout(guides = "collect") +
    plot_annotation(
      title = "Exit across Spread and cohesion quintiles, by density tercile",
      subtitle = subtitle_txt,
      caption = caption_txt,
      theme = theme_editorial(base_size = 10)
    ) &
    theme(legend.position = "bottom")

  list(plot = p, data = df)
}

#' Build joint 5x5 Spread-by-cohesion exit surface in low versus high density
make_fig_topography <- function(fig_base, d5, params, pal, dens_fe = "omega_bin", subtitle_tag = NULL) {
  breaks <- unique(stats::quantile(
    d5$omega,
    probs = seq(0, 1, length.out = params$n_terciles + 1L),
    type = params$quantile_type,
    names = FALSE
  ))

  fb <- fig_base |>
    mutate(tsc = paste0("t", tercile, "_s", q_spread, "_c", q_coh))

  f_2d <- as.formula(paste(
    'exit ~ i(tsc, ref = c("t1_s3_c3", "t2_s3_c3", "t3_s3_c3")) + ell + h | fe_rw + fe_tw +',
    dens_fe,
    "+ tercile"
  ))

  fit_2d <- feols(
    f_2d,
    data = fb,
    cluster = ~ region + tech
  )

  est_2d <- tidy(fit_2d, conf.int = TRUE) |>
    filter(str_detect(term, "^tsc::")) |>
    transmute(
      tercile = as.integer(str_extract(term, "(?<=t)\\d")),
      qs = as.integer(str_extract(term, "(?<=_s)\\d")),
      qc = as.integer(str_extract(term, "(?<=_c)\\d")),
      pp = 100 * estimate,
      pp_lo = 100 * conf.low,
      pp_hi = 100 * conf.high,
      p_val = p.value
    ) |>
    bind_rows(tibble(
      tercile = 1:3,
      qs = 3L,
      qc = 3L,
      pp = 0,
      pp_lo = 0,
      pp_hi = 0,
      p_val = NA_real_
    )) |>
    filter(tercile %in% c(1L, 3L)) |>
    mutate(
      terc_lab = factor(
        if_else(
          tercile == 1L,
          sprintf("A. Low density \u00b7 \u03c9 \u2208 [%.2f, %.2f]", breaks[1L], breaks[2L]),
          sprintf("B. High density \u00b7 \u03c9 \u2208 (%.2f, %.2f]", breaks[3L], breaks[4L])
        ),
        levels = c(
          sprintf("A. Low density \u00b7 \u03c9 \u2208 [%.2f, %.2f]", breaks[1L], breaks[2L]),
          sprintf("B. High density \u00b7 \u03c9 \u2208 (%.2f, %.2f]", breaks[3L], breaks[4L])
        )
      ),
      is_ref = qs == 3L & qc == 3L,
      is_sig = !is_ref & p_val < 0.05,
      qs_f = factor(qs, levels = 1:5, labels = paste0("Q", 1:5)),
      qc_f = factor(qc, levels = 1:5, labels = paste0("Q", 1:5)),
      tile_lab = case_when(
        is_ref ~ "0.0\n(ref)",
        abs(pp) < 0.05 ~ "0.0",
        TRUE ~ sprintf("%+.1f", pp)
      ),
      txt_col = if_else(abs(pp) > 5.2, "white", pal[["ink"]])
    )

  lim_abs <- max(abs(est_2d$pp), na.rm = TRUE) * 1.05
  min_cell_n <- min(count(fb, tercile, q_spread, q_coh)$n)
  t3_tl_row <- filter(est_2d, tercile == 3L, qs == 1L, qc == 5L)
  t3_br_row <- filter(est_2d, tercile == 3L, qs == 5L, qc == 1L)
  t3_tl <- t3_tl_row$pp[[1L]]
  t3_br <- t3_br_row$pp[[1L]]
  t3_gap <- t3_tl - t3_br

  # Neutral diverging palette distinct from Spread (teal) and cohesion (amber)
  col_low <- "#3A5A78"
  col_high <- "#8C3B56"

  sub_prefix <- if (is.null(subtitle_tag)) {
    "Exploratory 5\u00d75 feols exit contrasts (pp vs. Q3,Q3)"
  } else {
    sprintf("Exploratory (%s): 5\u00d75 feols exit contrasts (pp vs. Q3,Q3)", subtitle_tag)
  }

  p <- ggplot(est_2d, aes(x = qs_f, y = qc_f)) +
    geom_tile(aes(fill = pp), colour = pal[["bg"]], linewidth = 0.9) +
    geom_tile(
      data = filter(est_2d, is_ref),
      fill = NA,
      colour = pal[["ink"]],
      linewidth = 0.75
    ) +
    geom_text(
      aes(label = tile_lab, colour = txt_col, fontface = if_else(is_sig | is_ref, "bold", "plain")),
      family = "Adwaita Sans",
      size = 2.85,
      lineheight = 0.92
    ) +
    scale_colour_identity() +
    scale_fill_gradient2(
      low = col_low,
      mid = pal[["bg"]],
      high = col_high,
      midpoint = 0,
      limits = c(-lim_abs, lim_abs),
      name = "lower exit \u2190  \u0394 P(exit) vs. Q3,Q3 (pp)  \u2192 higher exit",
      guide = guide_colourbar(
        barwidth = 14,
        barheight = 0.48,
        title.position = "top",
        title.hjust = 0.5
      )
    ) +
    facet_wrap(~ terc_lab, nrow = 1) +
    coord_equal() +
    labs(
      title = "Exit across joint Spread and cohesion quintiles, low vs. high density",
      subtitle = sprintf(
        "%s; bold tiles differ from zero at the 5%% level",
        sub_prefix
      ),
      x = "Spread (\u2248 number of supporters) quintile: Q1 \u2192 Q5",
      y = "Cohesion quintile: low (Q1) \u2192 tight (Q5)",
      caption = str_wrap(
        sprintf(
          "Exploratory joint quintile regression on present cells (K >= 2) absorbing fe_rw, fe_tw, %s, tercile, depth, and history [target: risk_present]. Mid-density tercile is estimated in the same regression but not shown; top-left = few cohesive supporters, bottom-right = many weakly linked. Every tile holds at least %s observations; SEs clustered by region and technology.",
          dens_fe,
          format(as.integer(min_cell_n), big.mark = ",", trim = TRUE)
        ),
        width = 86
      )
    ) +
    theme_editorial(base_size = 10) +
    theme(
      panel.grid = element_blank(),
      panel.spacing.x = unit(1.3, "lines"),
      strip.text = element_text(size = 9.2, margin = margin(b = 6)),
      legend.title = element_text(size = 8.4, colour = pal[["muted"]])
    )

  list(
    plot = p,
    fit = fit_2d,
    est = est_2d,
    t3_tl = t3_tl,
    t3_tl_row = t3_tl_row,
    t3_br = t3_br,
    t3_br_row = t3_br_row,
    t3_gap = t3_gap,
    min_n = min_cell_n
  )
}
