## set up for the draft

# =============================================================================
# R/data_figures.R
# Descriptive figures and tables for the data section of the working paper.
#
# HOW TO USE
#   In the qmd setup chunk:  source(here::here("R", "data_figures.R"))
#   Then, in each chunk, call the object: fig_stages, kable(tbl_funnel), ...
#   Nothing is printed or saved here; every output is a named object.
#
# INPUTS (all read from the targets store, nothing recomputed from raw data)
#   panel         every region x technology x window grid cell (C9)
#   risk_present  eligible present cells used in the models (C11)
#   risk_absent   eligible absent cells used in the models (C11)
#   gate1         Gate 1 diagnostics; only the drop audit (d6) is used here
#
# THREE SAMPLES, NEVER MIXED WITHIN A FIGURE
#   S1 "grid"        all rows of panel: how many cells sit in each stage.
#   S2 "transitions" rows of panel with an observed next-window state
#                    (state_next not NA), all four origin stages: what moves
#                    where, and how the measures look at each stage.
#   S3 "model"       risk_present / risk_absent: exactly the rows the
#                    regressions use; outcomes vs explanatory variables.
#   Each figure's caption names its sample.
#
# GENERAL DECISIONS
#   - Everything here is RAW (no fixed effects, no density bins). These
#     figures show the data the models condition on; the models show what
#     survives the conditioning. The text should use that contrast.
#   - Stages are an ordered ladder (present > undefined > intermediate >
#     absent), so they get a single grey ramp, dark to light. Blue and ochre
#     stay reserved for Spread and coherence, as in FIGURES.md.
#   - Large data are summarised before plotting (count / summarise); no
#     figure draws raw rows.
#   - Simplifications versus the earlier draft are marked "SIMPLIFIED".
# =============================================================================

pacman::p_load(here, targets, tidyverse, scales, patchwork)

source(here("R", "config.R"))
params <- make_params()
store <- here("_targets")

panel <- tar_read(panel, store = store)
risk_present <- tar_read(risk_present, store = store)
risk_absent <- tar_read(risk_absent, store = store)
gate1 <- tar_read(gate1, store = store)


# -----------------------------------------------------------------------------
# 0. Shared conventions
# -----------------------------------------------------------------------------

# Ladder order, top to bottom; used for every axis, legend and facet
state_levels <- c("present", "undefined", "intermediate", "absent")

# Window index to a year label: window 0 = 2008-10 (anchor 2008, length 3)
win_lab <- function(w) {
  y0 <- params$window_anchor + params$window_length * w
  sprintf("%d-%02d", y0, (y0 + params$window_length - 1L) %% 100L)
}

# Derived measures, computed once and added to every sample.
# log_k: log number of supporters (defined for K >= 1).
# evenness: Spread - log K, the part of Spread NOT explained by the count
#   (0 = perfectly even weights; defined for K >= 2, as for coherence).
add_derived <- function(d) {
  d |>
    mutate(
      log_k = if_else(K > 0, log(K), NA_real_),
      evenness = if_else(K >= 2, spread - log(K), NA_real_)
    )
}

panel <- panel |>
  add_derived() |>
  mutate(
    state = factor(state, state_levels),
    state_next = factor(state_next, state_levels),
    win = factor(win_lab(window), levels = win_lab(sort(unique(window))))
  )
risk_present <- add_derived(risk_present)
risk_absent <- add_derived(risk_absent)

# S2: cells whose next-window state is observed (all four origins)
trans <- filter(panel, !is.na(state_next))

# Explanatory variables shown in every variable-level figure, in this order
var_labels <- c(
  omega = "Density (ω)",
  log_k = "log supporters (log K)",
  spread = "Spread",
  evenness = "Evenness",
  coh = "Coherence",
  sigma = "Same-section share (σ)"
)
vars <- names(var_labels)

# Palette: grey ramp for the ladder; blue / ochre reserved for Spread / coherence
pal <- c(
  ink = "#1F2328", spread = "#2F5D8A", coh = "#B0642A",
  grey = "#8C959F", light = "#D0D7DE", faint = "#EAEEF2"
)
state_pal <- c(
  present = "#1F2328", undefined = "#57606A",
  intermediate = "#8C959F", absent = "#D0D7DE"
)

# One theme for all figures. Set globally because this script is sourced once
# at render; every ggplot in the document inherits it.
theme_paper <- function(base_size = 11) {
  theme_minimal(base_size = base_size) +
    theme(
      plot.title = element_text(face = "bold"),
      plot.title.position = "plot",
      plot.caption = element_text(colour = "#6E7781", hjust = 0),
      plot.caption.position = "plot",
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = pal[["faint"]], linewidth = 0.3),
      strip.text = element_text(face = "bold", hjust = 0),
      legend.position = "bottom"
    )
}
theme_set(theme_paper())

# Rotated window labels, reused by the time-axis figures
rot_x <- theme(axis.text.x = element_text(angle = 45, hjust = 1))


# -----------------------------------------------------------------------------
# 1. tbl_funnel: from grid cells to estimation samples
#    WHAT: rows remaining after each panel filtering step (Gate 1 drop audit).
#    WHY:  the reader must see how S1 becomes S3 before any figure.
# -----------------------------------------------------------------------------

# Column names taken from the earlier report; stop loudly if they changed
stopifnot(all(c("part", "step", "n") %in% names(gate1$d6)))

tbl_funnel <- gate1$d6 |>
  filter(part == "panel") |>
  transmute(Step = step, Rows = comma(n))


# -----------------------------------------------------------------------------
# 2. fig_stages: distribution of cells across stages, by window   [S1]
#    WHAT: (A) share of grid cells in each stage per window;
#          (B) counts of the three non-absent stages per window.
#    WHY:  absent is the vast majority of cells, so in (A) the other stages
#          are thin bands; (B) puts them on their own scale.
# -----------------------------------------------------------------------------

stage_win <- panel |>
  count(win, state) |>
  mutate(share = n / sum(n), .by = win)

p_share <- ggplot(stage_win, aes(win, share, fill = state)) +
  geom_col(width = 0.8) +
  scale_fill_manual(values = state_pal, name = NULL) +
  scale_y_continuous(labels = percent) +
  labs(title = "A. Share of cells in each stage", x = NULL, y = NULL) +
  rot_x

p_count <- stage_win |>
  filter(state != "absent") |>
  ggplot(aes(win, n, colour = state, group = state)) +
  geom_line(linewidth = 0.8) +
  geom_point(size = 1.6) +
  scale_colour_manual(values = state_pal, name = NULL) +
  scale_y_continuous(labels = comma) +
  labs(title = "B. Cells in the non-absent stages", x = NULL, y = "Cells") +
  rot_x

fig_stages <- (p_share / p_count) +
  plot_annotation(caption = "Sample: all region × technology × window grid cells (target: panel).")


# -----------------------------------------------------------------------------
# 3. fig_transitions + tbl_transitions: each assessed transition   [S2]
#    WHAT: (A) pooled 4 x 4 matrix, share of each origin going to each
#              destination (rows sum to 100%), with cell counts;
#          (B) four rates over time: kept, below count floor, collapse, entry.
#    WHY:  (A) is the state ladder in numbers; (B) shows whether those rates
#          are stable or shift (e.g. around the 2008-10 window).
#    SIMPLIFIED: rates in (B) come from the same window x origin x
#          destination counts as (A), instead of four separate summaries.
#          A transition with zero cells in a window is simply absent there.
# -----------------------------------------------------------------------------

trans_win <- trans |>
  count(win, state, state_next) |>
  mutate(share = n / sum(n), .by = c(win, state))

tm <- trans |>
  count(state, state_next) |>
  mutate(share = n / sum(n), .by = state)

tbl_transitions <- tm |>
  transmute(From = state, To = state_next, Cells = comma(n), `Share of origin` = percent(share, 0.1))

p_matrix <- ggplot(tm, aes(state_next, fct_rev(state), fill = share)) +
  geom_tile(colour = "white", linewidth = 1) +
  geom_text(
    aes(label = sprintf("%.1f%%\n%s", 100 * share, comma(n)), colour = share > 0.5),
    size = 3.2, lineheight = 0.9
  ) +
  scale_fill_gradient(low = "white", high = pal[["ink"]], labels = percent, name = "Share of origin") +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = pal[["ink"]]), guide = "none") +
  labs(title = "A. From stage at t (rows) to stage at t+1 (columns)", x = "Stage at t+1", y = "Stage at t")

# The four moves the models are built on
key_moves <- tribble(
  ~state, ~state_next, ~rate,
  "present", "present", "Kept (present to present)",
  "present", "undefined", "Below count floor (present to undefined)",
  "present", "absent", "Collapse (present to absent)",
  "absent", "present", "Entry (absent to present)"
) |>
  mutate(across(c(state, state_next), \(x) factor(x, state_levels)))

key_rates <- trans_win |>
  inner_join(key_moves, by = c("state", "state_next"))

p_rates <- ggplot(key_rates, aes(win, share, group = rate)) +
  geom_line(colour = pal[["ink"]], linewidth = 0.7) +
  geom_point(colour = pal[["ink"]], size = 1.4) +
  facet_wrap(~ rate, scales = "free_y", ncol = 2) +
  scale_y_continuous(labels = percent) +
  labs(title = "B. Key transition rates by window", x = NULL, y = NULL) +
  theme(axis.text.x = element_text(angle = 60, hjust = 1, size = 7))

fig_transitions <- (p_matrix / p_rates) +
  plot_layout(heights = c(1, 1.1)) +
  plot_annotation(caption = "Sample: cells with an observed next-window state, all four origins (target: panel).")


# -----------------------------------------------------------------------------
# 4. fig_measures_stage: explanatory variables at each stage   [S2]
#    WHAT: (A) for each variable and stage at t: median (dot), interquartile
#              range (thick bar), 10th-90th percentiles (thin bar);
#          (B) share of cells with 0, 1 or at least 2 supporters per stage.
#    WHY:  (A) shows how different the stages look before any modelling;
#          (B) shows how much of each stage can carry Spread (K >= 1) and
#          coherence / evenness (K >= 2), i.e. who enters the K >= 2 models.
#    DECISION: quantiles instead of boxplots or densities: robust to the long
#          tails, readable on one page, no raw rows drawn.
# -----------------------------------------------------------------------------

meas_stage <- trans |>
  select(state, all_of(vars)) |>
  pivot_longer(-state, names_to = "measure", values_to = "x", values_drop_na = TRUE) |>
  summarise(
    n = n(),
    q10 = quantile(x, 0.10), q25 = quantile(x, 0.25), q50 = median(x),
    q75 = quantile(x, 0.75), q90 = quantile(x, 0.90),
    .by = c(measure, state)
  ) |>
  mutate(measure = factor(var_labels[measure], var_labels))

p_meas <- ggplot(meas_stage, aes(y = fct_rev(state))) +
  geom_linerange(aes(xmin = q10, xmax = q90), colour = pal[["light"]], linewidth = 1) +
  geom_linerange(aes(xmin = q25, xmax = q75), colour = pal[["grey"]], linewidth = 2.4) +
  geom_point(aes(x = q50), colour = pal[["ink"]], size = 2) +
  facet_wrap(~ measure, scales = "free_x", ncol = 3) +
  labs(title = "A. Distribution of each variable by stage at t", x = NULL, y = NULL)

k_stage <- trans |>
  mutate(k_class = factor(
    case_when(K == 0 ~ "K = 0", K == 1 ~ "K = 1", TRUE ~ "K ≥ 2"),
    c("K = 0", "K = 1", "K ≥ 2")
  )) |>
  count(state, k_class) |>
  mutate(share = n / sum(n), .by = state)

p_k <- ggplot(k_stage, aes(share, fct_rev(state), fill = k_class)) +
  geom_col(width = 0.7) +
  scale_fill_manual(values = c(pal[["light"]], pal[["grey"]], pal[["ink"]]), name = NULL) +
  scale_x_continuous(labels = percent) +
  labs(title = "B. Number of supporters by stage", x = NULL, y = NULL)

fig_measures_stage <- (p_meas / p_k) +
  plot_layout(heights = c(2.2, 1)) +
  plot_annotation(caption = "Sample: cells with an observed next-window state. Spread needs K ≥ 1; coherence and evenness need K ≥ 2.")


# -----------------------------------------------------------------------------
# 5. fig_outcome_binned + tbl_outcome_cor: outcomes vs variables   [S3]
#    WHAT: mean outcome within 20 equal-count bins of each variable (dots at
#          the bin's mean x), for exit / exit_bound / lose on the present risk
#          set and enter on the absent risk set; plus a table of raw
#          correlations.
#    WHY:  binned means show the SHAPE of each raw association (a correlation
#          alone hides curvature, e.g. the density gradient).
#    DECISION: 20 bins: enough to see shape, each bin still holds thousands
#          of cells. Raw on purpose: the models then show what is left after
#          fixed effects and density bins.
# -----------------------------------------------------------------------------

binned <- function(d, outcome) {
  d |>
    # filter()
    select(all_of(c(outcome, vars))) |>
    pivot_longer(all_of(vars), names_to = "measure", values_to = "x", values_drop_na = TRUE) |>
    mutate(bin = ntile(x, 20), .by = measure) |>
    summarise(x = mean(x), y = mean(.data[[outcome]]), n = n(), .by = c(measure, bin)) |>
    mutate(outcome = outcome)
}

bins_all <- bind_rows(
  binned(risk_present, "exit"),
  binned(risk_present, "exit_bound"),
  binned(risk_present, "lose"),
  binned(risk_absent, "enter")
) |>
  mutate(
    measure = factor(var_labels[measure], var_labels),
    outcome = factor(outcome, c("exit", "exit_bound", "lose", "enter"))
  )

fig_outcome_binned <- ggplot(bins_all, aes(x, y)) +
  geom_line(colour = pal[["grey"]], linewidth = 0.5) +
  geom_point(colour = pal[["ink"]], size = 1.3) +
  facet_grid(outcome ~ measure, scales = "free") +
  scale_y_continuous(labels = percent) +
  labs(
    x = NULL, y = "Outcome rate",
    caption = "Sample: risk_present (exit, exit_bound, lose) and risk_absent (enter). Raw, no fixed effects. Dots = 20 equal-count bins."
  ) +
  theme(strip.text.y = element_text(angle = 0), axis.text = element_text(size = 7))

# Correlation of each 0/1 outcome with each variable, on its own risk set
outcome_cor <- function(d, outcome) {
  map_dbl(vars, \(v) cor(d[[outcome]], d[[v]], use = "complete.obs")) |>
    set_names(var_labels[vars])
}

tbl_outcome_cor <- bind_rows(
  exit = outcome_cor(risk_present, "exit"),
  exit_bound = outcome_cor(risk_present, "exit_bound"),
  lose = outcome_cor(risk_present, "lose"),
  enter = outcome_cor(risk_absent, "enter"),
  .id = "Outcome"
)


# -----------------------------------------------------------------------------
# 6. fig_var_cor: how the explanatory variables relate to each other   [S3]
#    WHAT: correlation matrix of the six variables, present and absent cells
#          with K >= 2 (the samples of the main models).
#    WHY:  makes the measurement facts visible before the results:
#          Spread vs log K (near 1), density vs log K, coherence's
#          independence from both.
#    DECISION: K >= 2 so every variable is defined on the same rows.
# -----------------------------------------------------------------------------

cor_long <- function(d, set) {
  d |>
    filter(K >= 2) |>
    select(all_of(vars)) |>
    cor(use = "pairwise.complete.obs") |>
    as_tibble(rownames = "v1") |>
    pivot_longer(-v1, names_to = "v2", values_to = "r") |>
    mutate(set = set)
}

fig_var_cor <- bind_rows(
  cor_long(risk_present, "Present (K ≥ 2)"),
  cor_long(risk_absent, "Absent (K ≥ 2)")
) |>
  mutate(
    v1 = factor(var_labels[v1], var_labels),
    v2 = factor(var_labels[v2], rev(var_labels))
  ) |>
  ggplot(aes(v1, v2, fill = r)) +
  geom_tile(colour = "white") +
  geom_text(aes(label = sprintf("%.2f", r), colour = abs(r) > 0.6), size = 3) +
  scale_fill_gradient2(low = pal[["coh"]], mid = "white", high = pal[["spread"]], limits = c(-1, 1), name = "r") +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = pal[["ink"]]), guide = "none") +
  facet_wrap(~ set) +
  labs(x = NULL, y = NULL, caption = "Samples: risk_present and risk_absent, K ≥ 2.") +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))


# -----------------------------------------------------------------------------
# 7. fig_change_transition: how the variables change along each move   [S2]
#    WHAT: mean change from t to t+1 in density, log(1 + K) and coherence,
#          by transition, with 95% intervals (mean +/- 1.96 SE).
#    WHY:  shows whether, e.g., cells that collapse also lose supporters.
#    CAUTION: DESCRIPTIVE ONLY. The change happens in the same window as the
#          transition (the region's portfolio moves at the same time), so it
#          is not a cause of the transition. Say so in the reading guide.
#    DECISIONS:
#      - log(1 + K) instead of log K so cells with K = 0 are kept.
#      - SIMPLIFIED: only origins present and absent (the two risk sets the
#        models use): 8 transitions instead of 16, easier to read.
#      - Transitions with fewer than 30 cells are dropped (intervals unstable).
#      - Rows ordered explicitly by origin then destination (ladder order),
#        instead of fct_reorder2.
# -----------------------------------------------------------------------------

# The same cell's measures one window later
nxt <- panel |>
  transmute(region, tech, window = window - 1L, omega_next = omega, K_next = K, coh_next = coh)

move_levels <- as.vector(t(outer(state_levels, state_levels, paste, sep = " → ")))

chg <- trans |>
  filter(state %in% c("present", "absent")) |>
  inner_join(nxt, by = c("region", "tech", "window")) |>
  mutate(
    d_omega = omega_next - omega,
    d_logk = log1p(K_next) - log1p(K),
    d_coh = coh_next - coh,
    move = factor(paste(state, "→", state_next), move_levels)
  ) |>
  select(state_next, move, d_omega, d_logk, d_coh) |>
  pivot_longer(starts_with("d_"), names_to = "measure", values_to = "d", values_drop_na = TRUE) |>
  summarise(n = n(), m = mean(d), se = sd(d) / sqrt(n), .by = c(state_next, move, measure)) |>
  filter(n >= 30) |>
  mutate(
    measure = factor(
      recode(measure, d_omega = "Δ density", d_logk = "Δ log(1 + K)", d_coh = "Δ coherence"),
      c("Δ density", "Δ log(1 + K)", "Δ coherence")
    ),
    move = fct_drop(move)
  )

fig_change_transition <- ggplot(chg, aes(m, fct_rev(move), colour = state_next)) +
  geom_vline(xintercept = 0, linetype = "dashed", colour = pal[["ink"]]) +
  geom_pointrange(aes(xmin = m - 1.96 * se, xmax = m + 1.96 * se), size = 0.3) +
  facet_wrap(~ measure, scales = "free_x") +
  scale_colour_manual(values = state_pal, name = "Stage at t+1") +
  labs(
    x = "Mean change from t to t+1", y = NULL,
    caption = "Sample: cells starting present or absent with an observed next-window state (target: panel). Transitions with fewer than 30 cells omitted."
  )


# -----------------------------------------------------------------------------
# 8. tbl_model_map: what each model asks and how to read it
#    WHAT: question -> outcome -> sample -> key coefficient -> reading.
#    WHY:  bridges the data section to the models section.
# -----------------------------------------------------------------------------

tbl_model_map <- tribble(
  ~Question, ~Outcome, ~Sample, ~`Key coefficient`, ~Reading,
  "Does arrangement predict keeping a specialisation? (Q1, H1)", "exit", "present, K ≥ 2", "Spread, coherence (column 5)", "negative = associated with keeping",
  "Is it about the patent-count floor?", "exit_bound", "present, K ≥ 2", "same, column 5b", "compare with exit",
  "Does it predict full collapse?", "lose", "present, K ≥ 2", "same, column 5", "read against a ~2% base rate",
  "Does it predict gaining one?", "enter", "absent, K ≥ 2", "same, Table 2", "positive = associated with gaining",
  "Keeping vs. gaining (Q2, H2)", "lose / enter, mean-scaled", "stacked", "θ (interaction with keep)", "θ ≠ 0 = asymmetry",
  "Does coherence matter more where density is high? (follow-up)", "exit", "present, K ≥ 2, 50 density bins", "coherence × density", "> 0 = liability grows with density"
)


# -----------------------------------------------------------------------------
# 9. dsc: scalars for inline text, so no number is typed in the prose
# -----------------------------------------------------------------------------

dsc <- list(
  n_cells = nrow(panel),
  n_trans = nrow(trans),
  n_present_model = nrow(risk_present),
  n_absent_model = nrow(risk_absent),
  share_present_k2 = mean(risk_present$K >= 2),
  share_absent_k2 = mean(risk_absent$K >= 2),
  rate_exit = mean(risk_present$exit),
  rate_lose = mean(risk_present$lose),
  rate_enter = mean(risk_absent$enter),
  r_spread_logk = cor(
    risk_present$spread[risk_present$K >= 2],
    risk_present$log_k[risk_present$K >= 2]
  )
)

# Free memory: the self-join intermediates are no longer needed
rm(nxt, trans_win)