#' Build the transition panel
#'
#' @description Pairs every grid cell with its t+1 and t-1 states, codes outcomes, the lagged
#'   presence `h` and the first applicable drop reason (plan §7.1-§7.2).
#' @param states C6 `states`.
#' @param structure C8 `structure`.
#' @return C9 `panel`.
build_panel <- function(states, structure) {
  # [Claude] plan v3: omega_tail is gone from C8, so it is gone from the selection below
  # plan §7.1 — pair each cell with t+1 and t-1
  nxt <- dplyr::transmute(states, region, tech, window = window - 1L,
                          state_next = state, rca_next = rca)
  prev <- dplyr::transmute(states, region, tech, window = window + 1L,
                           state_prev = state, M_prev = M)
  reg_prev <- dplyr::distinct(states, region, window = window + 1L) |>
    dplyr::mutate(in_prev = TRUE)
  first_w <- min(states$window)
  last_w <- max(states$window)

  out <- states |>
    dplyr::left_join(structure, by = c("region", "tech", "window")) |>
    dplyr::left_join(nxt, by = c("region", "tech", "window")) |>
    dplyr::left_join(prev, by = c("region", "tech", "window")) |>
    dplyr::left_join(reg_prev, by = c("region", "window")) |>
    dplyr::mutate(
      in_prev = dplyr::coalesce(in_prev, FALSE),
      has_next = !is.na(state_next),
      # plan §7.1 — h = 0 if the cell is missing at t-1 or not present then
      h = dplyr::if_else(in_prev, dplyr::coalesce(M_prev, 0L), NA_integer_),
      # plan §7.2 — risk sets and outcomes
      risk = dplyr::case_when(state == "present" ~ "present", state == "absent" ~ "absent",
                              TRUE ~ NA_character_),
      exit = dplyr::if_else(risk %in% "present" & has_next,
                            as.integer(state_next != "present"), NA_integer_),
      exit_bound = dplyr::if_else(risk %in% "present" & has_next,
                                  as.integer(state_next %in% c("intermediate", "absent")),
                                  NA_integer_),
      lose = dplyr::if_else(risk %in% "present" & has_next,
                            as.integer(state_next == "absent"), NA_integer_),
      enter = dplyr::if_else(risk %in% "absent" & has_next,
                             as.integer(state_next == "present"), NA_integer_),
      # plan §7.1 — first drop reason
      drop_reason = dplyr::case_when(
        window == last_w ~ "last_window",
        window == first_w ~ "first_window",
        !in_prev ~ "region_missing_prev",
        !has_next ~ "missing_next",
        is.na(risk) ~ "not_risk_set",
        is.na(omega) ~ "no_strong_neighbours",
        TRUE ~ NA_character_
      )
    ) |>
    dplyr::select(region, tech, window, state, state_next, n, rca, rca_next, h, risk,
                  exit, exit_bound, lose, enter, omega, omega_full, K, spread, coh,
                  sigma, drop_reason)

  elig <- is.na(out$drop_reason)
  stopifnot(
    identical(names(out), c("region", "tech", "window", "state", "state_next", "n", "rca",
                            "rca_next", "h", "risk", "exit", "exit_bound", "lose", "enter",
                            "omega", "omega_full", "K", "spread", "coh", "sigma",
                            "drop_reason")),
    nrow(out) == nrow(states),
    !anyDuplicated(out[c("region", "tech", "window")]),
    all(out$drop_reason %in% c(NA, "last_window", "first_window", "region_missing_prev",
                               "missing_next", "not_risk_set", "no_strong_neighbours")),
    !anyNA(out$h[elig]), !anyNA(out$risk[elig]), !anyNA(out$state_next[elig]),
    !anyNA(out$exit[elig & out$risk %in% "present"]),
    !anyNA(out$enter[elig & out$risk %in% "absent"]),
    all(out$h %in% c(NA, 0L, 1L))
  )
  out
}

#' Pooled standardisation constants
#'
#' @description Mean and sample SD of spread, coh and omega, pooled over both risk sets and all
#'   windows, on eligible rows where each is defined (plan §7.5, D-05).
#' @param panel C9 `panel`.
#' @return C10 `scale_params`.
pooled_scale <- function(panel) {
  # plan §7.5 — standardisation constants
  el <- panel[is.na(panel$drop_reason), ]
  out <- dplyr::tibble(
    measure = c("spread", "coh", "omega"),
    mean = c(mean(el$spread, na.rm = TRUE), mean(el$coh, na.rm = TRUE),
             mean(el$omega, na.rm = TRUE)),
    sd = c(stats::sd(el$spread, na.rm = TRUE), stats::sd(el$coh, na.rm = TRUE),
           stats::sd(el$omega, na.rm = TRUE))
  )

  stopifnot(
    identical(out$measure, c("spread", "coh", "omega")),
    !anyNA(out$mean), !anyNA(out$sd), all(out$sd > 0)
  )
  out
}
