#!/usr/bin/env Rscript
# Working Paper v1 Closing Follow-Up Test: Continuous Cohesion x Density Interaction
# Pre-specified in decisions.md (2026-12-07). Standalone script; does not touch R/ or _targets.R.

suppressPackageStartupMessages({
  library(here)
  library(targets)
  library(dplyr)
  library(fixest)
  library(marginaleffects)
  library(readr)
})

store_path <- here::here("_targets")
out_dir <- here::here("output", "v1_followup")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# 1. Load cached targets (read-only from _targets store)
rp <- targets::tar_read(risk_present, store = store_path)
sp <- targets::tar_read(scale_params, store = store_path)

# 2. Construct estimation frame matching writing/report/summary.qmd Section 7 (`d5x`)
#    - summary.qmd filters `d5 <- filter(risk_present, k_ge2)` first, then computes
#      `omega_b50 = ntile(omega, 50L)` on `d5`.
#    - `omega_z`, `fe_rw`, and `fe_tw` already exist in `risk_present` (from R/samples.R).
has_precomputed_omega_z <- "omega_z" %in% names(rp)

d5x <- rp |>
  dplyr::filter(
    K >= 2L,
    !is.na(exit),
    !is.na(coh_z),
    !is.na(spread_z),
    !is.na(omega)
  ) |>
  dplyr::mutate(
    omega_b50 = dplyr::ntile(omega, 50L)
  )

if (!has_precomputed_omega_z) {
  omega_mu_used <- mean(d5x$omega)
  omega_sd_used <- stats::sd(d5x$omega)
  d5x <- d5x |>
    dplyr::mutate(omega_z = (omega - omega_mu_used) / omega_sd_used)
  omega_z_source <- "Computed on d5x (K >= 2 present sample)"
} else {
  omega_row <- sp[sp$measure == "omega", ]
  omega_mu_used <- omega_row$mean[[1L]]
  omega_sd_used <- omega_row$sd[[1L]]
  omega_z_source <- "Pre-existing in risk_present (from pooled scale_params across eligible present + absent cells)"
}

if (!("fe_rw" %in% names(d5x))) {
  d5x <- d5x |> dplyr::mutate(fe_rw = paste0(region, "_", window))
}
if (!("fe_tw" %in% names(d5x))) {
  d5x <- d5x |> dplyr::mutate(fe_tw = paste0(tech, "_", window))
}

# 3. Estimate the single locked model
m_cont <- fixest::feols(
  exit ~ coh_z + spread_z + coh_z:omega_z + spread_z:omega_z + ell + h |
    fe_rw + fe_tw + omega_b50,
  data = d5x,
  cluster = ~ region + tech
)

# Actual estimation sample after any FE singleton removal
obs_removed <- m_cont$obs_selection$obsRemoved
d_est <- if (!is.null(obs_removed)) d5x[obs_removed, ] else d5x
stopifnot(
  nrow(d_est) == stats::nobs(m_cont),
  identical(d_est$exit, d5x$exit[fixest::obs(m_cont)])
)

n_input <- nrow(d5x)
n_est <- nrow(d_est)
n_singletons <- n_input - n_est
baseline_exit <- mean(d_est$exit)

# Log omega_z distribution & support checks on d5x and post-singleton estimation sample
oz_stats <- function(x) {
  qs <- stats::quantile(x, probs = c(0.05, 0.50, 0.95), names = FALSE)
  list(
    mean = mean(x),
    sd = stats::sd(x),
    min = min(x),
    p05 = qs[[1L]],
    p50 = qs[[2L]],
    p95 = qs[[3L]],
    max = max(x)
  )
}
oz_d5x <- oz_stats(d5x$omega_z)
oz_est <- oz_stats(d_est$omega_z)
om_est <- oz_stats(d_est$omega)

eval_pts <- c(-1, 0, 1)
raw_omega_at_pts <- omega_mu_used + eval_pts * omega_sd_used
in_support_est <- eval_pts >= oz_est$min & eval_pts <= oz_est$max

# 4. Extract coefficients, interactions, and implied slopes via marginaleffects::hypotheses()
coef_names <- names(stats::coef(m_cont))
coh_int_name <- grep("^coh_z:omega_z$|^omega_z:coh_z$", coef_names, value = TRUE)
spr_int_name <- grep("^spread_z:omega_z$|^omega_z:spread_z$", coef_names, value = TRUE)
stopifnot(length(coh_int_name) == 1L, length(spr_int_name) == 1L)

run_hyp <- function(label, hyp_str, expected_val) {
  res <- marginaleffects::hypotheses(m_cont, hypothesis = hyp_str) |>
    dplyr::as_tibble()
  stopifnot(nrow(res) == 1L, abs(res$estimate[[1L]] - expected_val) < 1e-10)
  dplyr::tibble(
    term = label,
    estimate = res$estimate[[1L]],
    std.error = res$std.error[[1L]],
    conf.low = res$conf.low[[1L]],
    conf.high = res$conf.high[[1L]],
    p.value = res$p.value[[1L]],
    estimate_pp = res$estimate[[1L]] * 100,
    pct_of_baseline_exit = 100 * res$estimate[[1L]] / baseline_exit
  )
}

b <- stats::coef(m_cont)

# Full regression coefficients via hypotheses() (ensures identical two-way clustered inference)
reg_rows <- dplyr::bind_rows(
  run_hyp("coh_z", "coh_z = 0", b[["coh_z"]]),
  run_hyp("spread_z", "spread_z = 0", b[["spread_z"]]),
  run_hyp(coh_int_name, sprintf("`%s` = 0", coh_int_name), b[[coh_int_name]]),
  run_hyp(spr_int_name, sprintf("`%s` = 0", spr_int_name), b[[spr_int_name]]),
  run_hyp("ell", "ell = 0", b[["ell"]]),
  run_hyp("h", "h = 0", b[["h"]])
)

# Implied coherence slopes at -1, 0, +1 SD of omega_z
slope_rows <- dplyr::bind_rows(
  run_hyp(
    "coh_slope_omega_z_minus1",
    sprintf("coh_z - `%s` = 0", coh_int_name),
    b[["coh_z"]] - b[[coh_int_name]]
  ),
  run_hyp(
    "coh_slope_omega_z_0",
    "coh_z = 0",
    b[["coh_z"]]
  ),
  run_hyp(
    "coh_slope_omega_z_plus1",
    sprintf("coh_z + `%s` = 0", coh_int_name),
    b[["coh_z"]] + b[[coh_int_name]]
  )
)

summary_tbl <- dplyr::bind_rows(reg_rows, slope_rows)

# 5. Mechanical verdict under decisions.md pre-committed rule
row_inter <- reg_rows[reg_rows$term == coh_int_name, ]
row_m1 <- slope_rows[slope_rows$term == "coh_slope_omega_z_minus1", ]
row_0 <- slope_rows[slope_rows$term == "coh_slope_omega_z_0", ]
row_p1 <- slope_rows[slope_rows$term == "coh_slope_omega_z_plus1", ]
row_h <- reg_rows[reg_rows$term == "h", ]

support_crowding <- (row_inter$estimate > 0) &&
  (row_inter$p.value < 0.05) &&
  (row_p1$estimate > 0)

if (support_crowding) {
  minus1_sig_neg <- (row_m1$estimate < 0) && (row_m1$p.value < 0.05)
  if (minus1_sig_neg) {
    verdict_label <- "Support (Symmetrical Density-Dependent Crowding)"
    verdict_detail <- paste(
      "`coh_z:omega_z > 0` at the 5% level with a positive coherence slope at `+1` SD of `omega_z`",
      "and a statistically significant negative coherence slope at `-1` SD of `omega_z`."
    )
  } else {
    verdict_label <- "Crowding-Threshold (Support for High-Density Crowding; Drop Symmetrical Framing)"
    verdict_detail <- paste(
      "`coh_z:omega_z > 0` (p < 0.05) with a positive coherence slope at `+1` SD of `omega_z`,",
      "while the `-1` SD coherence slope is flat / not significantly negative.",
      "Per Pre-Committed Rule 1, drop the symmetrical 'huddle vs. monoculture' framing and report",
      "a crowding-threshold interpretation (coherence is benign at low/moderate density and raises exit risk only in dense neighborhoods)."
    )
  }
} else {
  verdict_label <- "Null (No Support)"
  verdict_detail <- paste(
    "`coh_z:omega_z` fails the pre-committed `> 0` (p < 0.05) criterion (95% CI includes 0 or estimate <= 0).",
    "Per Pre-Committed Rule 2, conclude that the Section 7 grid-corner pattern does not generalize as a continuous density interaction,",
    "retain only the established 50-bin `Spread` sign flip as the v1 structural finding, and report this null transparently as a labeled follow-up."
  )
}

# 6. Save outputs (exactly three files in output/v1_followup/)
saveRDS(m_cont, file = file.path(out_dir, "coh_omega_model.rds"))
readr::write_csv(summary_tbl, file = file.path(out_dir, "coh_omega_summary.csv"))

fmt_p <- function(p) ifelse(p < 0.001, "< 0.001", sprintf("%.4f", p))
fmt_ci <- function(lo, hi, digits = 4) sprintf(paste0("[%.", digits, "f, %.", digits, "f]"), lo, hi)
fmt_ci_pp <- function(lo, hi) sprintf("[%+0.2f, %+0.2f]", lo * 100, hi * 100)

reg_md_lines <- vapply(seq_len(nrow(reg_rows)), function(i) {
  r <- reg_rows[i, ]
  sprintf(
    "| `%s` | %+.4f | %.4f | %s | %s | %+.2f pp | %+.1f%% |",
    r$term, r$estimate, r$std.error,
    fmt_ci(r$conf.low, r$conf.high, 4),
    fmt_p(r$p.value),
    r$estimate_pp,
    r$pct_of_baseline_exit
  )
}, character(1))

pt_labels <- c("-1 SD (`omega_z = -1`)", "0 SD (`omega_z = 0`)", "+1 SD (`omega_z = +1`)")
slope_md_lines <- vapply(seq_len(nrow(slope_rows)), function(i) {
  r <- slope_rows[i, ]
  supp_flag <- if (in_support_est[[i]]) {
    "Yes (in support)"
  } else if (eval_pts[[i]] < oz_est$min) {
    "No (below min)"
  } else {
    "No (above max)"
  }
  sprintf(
    "| %s | %.4f | %s | %+.4f | %.4f | %s | %s | %+.2f pp %s | %+.1f%% |",
    pt_labels[[i]],
    raw_omega_at_pts[[i]],
    supp_flag,
    r$estimate,
    r$std.error,
    fmt_ci(r$conf.low, r$conf.high, 4),
    fmt_p(r$p.value),
    r$estimate_pp,
    fmt_ci_pp(r$conf.low, r$conf.high),
    r$pct_of_baseline_exit
  )
}, character(1))

coh_sd <- sp$sd[sp$measure == "coh"][[1L]]
spread_sd <- sp$sd[sp$measure == "spread"][[1L]]

report_lines <- c(
  "# Working Paper v1 Closing Follow-Up: Continuous Cohesion × Density Test",
  "",
  "**Pre-Run Lock Reference:** `decisions.md` (`2026-12-07 — Working Paper v1 Closing Follow-Up (Pre-Run Lock)`)",
  "",
  "## 1. Sample, Conventions, and `omega_z` Support Check",
  "",
  sprintf("- **Pipeline Conventions Matched (`writing/report/summary.qmd` Section 7):**"),
  sprintf("  - Input target: `risk_present` filtered to `K >= 2` (`d5x`), no missing `exit`, `coh_z`, `spread_z`, or `omega`."),
  sprintf("  - `omega_b50`: `dplyr::ntile(omega, 50L)` computed **after** filtering to `K >= 2` (matching `d5x` in `writing/report/summary.qmd`)."),
  sprintf("  - `omega_z` source: %s.", omega_z_source),
  sprintf("  - Fixed effects & clustering: `fe_rw + fe_tw + omega_b50` (`:`-joined region×window and tech×window IDs from `risk_present`), two-way clustered by `region` and `tech`."),
  sprintf("- **Input Sample (`d5x`, `K >= 2`):** $N_{\\text{input}} = %s$", format(n_input, big.mark = ",")),
  sprintf("- **FE Singletons Dropped by `fixest`:** %s (%.2f%%)", format(n_singletons, big.mark = ","), 100 * n_singletons / n_input),
  sprintf("- **Estimation Sample:** $N = %s$", format(n_est, big.mark = ",")),
  sprintf("- **Baseline `exit` Rate (post-singleton estimation sample):** %.4f (**%.2f%%**)", baseline_exit, 100 * baseline_exit),
  sprintf("- **Pooled Standardization Constants (`scale_params`):**"),
  sprintf("  - `omega`: $\\mu_{\\omega} = %.6f$, $\\sigma_{\\omega} = %.6f$", omega_mu_used, omega_sd_used),
  sprintf("  - `coh`: $\\sigma_{\\text{coh}} = %.6f$; `spread`: $\\sigma_{\\text{spread}} = %.6f$", coh_sd, spread_sd),
  "",
  "### `omega_z` and Raw `omega` Distribution on Estimation Sample",
  "",
  "| Sample / Variable | Mean | SD | Min | 5th Pct | Median | 95th Pct | Max |",
  "|---|---:|---:|---:|---:|---:|---:|---:|",
  sprintf(
    "| `omega_z` on `d5x` ($N = %s$) | %+.4f | %.4f | %+.4f | %+.4f | %+.4f | %+.4f | %+.4f |",
    format(n_input, big.mark = ","), oz_d5x$mean, oz_d5x$sd, oz_d5x$min, oz_d5x$p05, oz_d5x$p50, oz_d5x$p95, oz_d5x$max
  ),
  sprintf(
    "| `omega_z` on estimation sample ($N = %s$) | %+.4f | %.4f | %+.4f | %+.4f | %+.4f | %+.4f | %+.4f |",
    format(n_est, big.mark = ","), oz_est$mean, oz_est$sd, oz_est$min, oz_est$p05, oz_est$p50, oz_est$p95, oz_est$max
  ),
  sprintf(
    "| Raw `omega` on estimation sample ($N = %s$) | %.4f | %.4f | %.4f | %.4f | %.4f | %.4f | %.4f |",
    format(n_est, big.mark = ","), om_est$mean, om_est$sd, om_est$min, om_est$p05, om_est$p50, om_est$p95, om_est$max
  ),
  "",
  sprintf(
    "- **Evaluation points (`omega_z` = `-1`, `0`, `+1`) mapped to raw $\\omega = \\mu_{\\omega} + z \\cdot \\sigma_{\\omega}$:** `-1 SD` $\\rightarrow \\omega = %.4f$ (%s), `0 SD` $\\rightarrow \\omega = %.4f$ (%s), `+1 SD` $\\rightarrow \\omega = %.4f$ (%s).",
    raw_omega_at_pts[[1L]], ifelse(in_support_est[[1L]], "inside observed support", sprintf("outside observed support [min omega_z = %+.4f, min raw omega = %.4f]", oz_est$min, om_est$min)),
    raw_omega_at_pts[[2L]], ifelse(in_support_est[[2L]], "inside observed support", "outside observed support"),
    raw_omega_at_pts[[3L]], ifelse(in_support_est[[3L]], "inside observed support", "outside observed support")
  ),
  "",
  "## 2. Locked Model Coefficient Table",
  "",
  "**Specification:** `exit ~ coh_z + spread_z + coh_z:omega_z + spread_z:omega_z + ell + h | fe_rw + fe_tw + omega_b50` (two-way clustered SEs: `region` and `tech`).",
  "",
  "| Term | Estimate | Std. Error | 95% CI | p-value (two-sided) | Effect (pp) | % of Baseline Exit |",
  "|---|---:|---:|---:|---:|---:|---:|",
  reg_md_lines,
  "",
  "## 3. Implied Coherence Slopes Across Density (`omega_z`) & Benchmark Scale",
  "",
  "| Density Evaluation Point | Raw $\\omega$ | Support Check | Implied `coh_z` Slope | Std. Error | 95% CI (Slope) | p-value | Magnitude (pp) [95% CI] | % of Baseline Exit |",
  "|---|---:|---|---:|---:|---:|---:|---:|---:|",
  slope_md_lines,
  "",
  sprintf(
    "- **Benchmark Scale — Incumbency (`h`, present at $t-1$):** `%+.4f` (**%+.2f pp**, 95%% CI `[%+.2f, %+.2f]` pp, $p %s$, **%+.1f%%** of baseline exit rate).",
    row_h$estimate, row_h$estimate_pp, row_h$conf.low * 100, row_h$conf.high * 100,
    ifelse(row_h$p.value < 0.001, "< 0.001", paste0("= ", sprintf("%.4f", row_h$p.value))),
    row_h$pct_of_baseline_exit
  ),
  "",
  "## 4. Pre-Committed Mechanical Verdict",
  "",
  sprintf("- **Verdict:** **%s**", verdict_label),
  sprintf("- **Primary Test (`%s > 0`):** Estimate = `%+.4f` (`%+.2f pp` per pooled SD of cohesion per pooled SD of density), 95%% CI `%s`, two-sided $p %s$.",
          coh_int_name, row_inter$estimate, row_inter$estimate_pp,
          fmt_ci(row_inter$conf.low, row_inter$conf.high, 4),
          ifelse(row_inter$p.value < 0.001, "< 0.001", paste0("= ", sprintf("%.4f", row_inter$p.value)))),
  sprintf("- **Rule Application:** %s", verdict_detail)
)

writeLines(report_lines, con = file.path(out_dir, "coh_omega_report.md"))
cat("Saved outputs to:", out_dir, "\n")
