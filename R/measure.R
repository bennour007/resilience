#' Fractional patent counts
#'
#' @description Splits each patent equally over its distinct regions and classes and sums per
#'   region, tech and window (plan §4.1).
#' @param patents_clean C2 `patents_clean`: `patent`, `region`, `tech`, `year`, `window`; key
#'   (`patent`, `region`, `tech`).
#' @return C4 `counts`.
fractional_counts <- function(patents_clean) {
  # plan §4.1 — fractional counts
  out <- patents_clean |>
    dplyr::group_by(patent) |>
    dplyr::mutate(w = 1 / (dplyr::n_distinct(region) * dplyr::n_distinct(tech))) |>
    dplyr::group_by(region, tech, window) |>
    dplyr::summarise(n = sum(w), .groups = "drop") |>
    dplyr::arrange(window, region, tech)

  stopifnot(
    identical(names(out), c("region", "tech", "window", "n")),
    !anyDuplicated(out[c("region", "tech", "window")]),
    is.double(out$n), all(out$n > 0),
    isTRUE(all.equal(sum(out$n), dplyr::n_distinct(patents_clean$patent)))
  )
  out
}

#' Complete the active grid
#'
#' @description Adds zero counts inside each window's active regions x active techs
#'   (plan §4.2).
#' @param counts C4 `counts`.
#' @return C5 `grid`.
complete_grid <- function(counts) {
  # plan §4.2 — active grid
  regions <- dplyr::distinct(counts, window, region)
  techs <- dplyr::distinct(counts, window, tech)
  out <- regions |>
    dplyr::inner_join(techs, by = "window", relationship = "many-to-many") |>
    dplyr::left_join(counts, by = c("window", "region", "tech")) |>
    dplyr::mutate(n = dplyr::coalesce(n, 0)) |>
    dplyr::select(region, tech, window, n) |>
    dplyr::arrange(window, region, tech)

  stopifnot(
    identical(names(out), c("region", "tech", "window", "n")),
    !anyDuplicated(out[c("region", "tech", "window")]),
    is.double(out$n), !anyNA(out$n), all(out$n >= 0),
    isTRUE(all.equal(sum(out$n), sum(counts$n)))
  )
  out
}

#' Assign specialisation states
#'
#' @description Computes RCA per window and classifies each cell as present, undefined,
#'   intermediate or absent (plan §4.3-§4.5).
#' @param grid C5 `grid`: one row per region x tech x window, with `n`.
#' @param params Parameter list from `make_params()`.
#' @return C6 `states`.
assign_states <- function(grid, params) {
  # plan §4.3 — RCA
  out <- grid |>
    dplyr::group_by(window) |>
    dplyr::mutate(N_t = sum(n)) |>
    dplyr::group_by(window, region) |>
    dplyr::mutate(N_rt = sum(n)) |>
    dplyr::group_by(window, tech) |>
    dplyr::mutate(N_it = sum(n)) |>
    dplyr::ungroup() |>
    dplyr::mutate(rca = (n / N_rt) / (N_it / N_t))

  # plan §4.4 — states
  out <- out |>
    dplyr::mutate(
      state = dplyr::case_when(
        rca > params$tau1 & n >= params$c_min ~ "present",
        rca > params$tau1 ~ "undefined",
        rca >= params$tau0 ~ "intermediate",
        TRUE ~ "absent"
      ),
      # plan §4.5 — presence
      M = as.integer(state == "present")
    ) |>
    dplyr::select(region, tech, window, n, rca, state, M)

  stopifnot(
    identical(names(out), c("region", "tech", "window", "n", "rca", "state", "M")),
    !anyDuplicated(out[c("region", "tech", "window")]),
    !anyNA(out$rca), all(out$rca >= 0),
    all(out$state %in% c("present", "intermediate", "absent", "undefined")),
    all(out$M %in% 0:1)
  )
  out
}
