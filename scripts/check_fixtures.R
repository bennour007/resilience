# Compares the pipeline code with the hand-computed fixtures (R/fixtures.R).
# Run from the project root:  Rscript scripts/check_fixtures.R
# Prints PASS or FAIL per item. Does not use targets.

for (f in c("config.R", "measure.R", "space.R", "structure.R", "fixtures.R")) source(here::here("R", f))

params <- make_params()
results <- list()

#' Normalise a table for comparison
#'
#' @description Sorts rows by key and drops row names, so only values are compared.
#' @param x Data frame or tibble.
#' @param key Character vector of key columns to sort by.
#' @return Plain data frame.
norm <- function(x, key = c("window", "region", "tech")) {
  x <- as.data.frame(x)
  x <- x[do.call(order, unname(as.list(x[key]))), , drop = FALSE]
  rownames(x) <- NULL
  x
}

#' Record one check
#'
#' @description Evaluates `expr` lazily, prints PASS or FAIL (errors count as FAIL) and stores
#'   the result in `results`.
#' @param label Character(1) item name.
#' @param expr Expression returning `TRUE` or an `all.equal()` message.
#' @return Invisibly, logical(1).
check <- function(label, expr) {
  res <- tryCatch(expr, error = function(e) paste("error:", conditionMessage(e)))
  ok <- isTRUE(res)
  cat(if (ok) "PASS" else "FAIL", " ", label, "\n", sep = "")
  if (!ok) print(res)
  results[[label]] <<- ok
  invisible(ok)
}

#' Check a table against its expected values
#'
#' @description Two items: values (`all.equal()` after sorting) and exact column names and types.
#' @param label Character(1) item prefix.
#' @param current,expected Tables to compare.
#' @param key Key columns used for sorting.
#' @return Invisibly, NULL (results are recorded by `check()`).
check_table <- function(label, current, expected, key = c("window", "region", "tech")) {
  check(paste(label, "values"), all.equal(norm(expected, key), norm(current, key)))
  check(paste(label, "column names and types"),
        identical(vapply(as.data.frame(current), typeof, ""),
                  vapply(as.data.frame(expected), typeof, "")))
}

#' Check a matrix against its expected values
#'
#' @description Compares values without dimnames (order is checked through `techs`).
#' @param label Character(1) item name.
#' @param current,expected Matrices (base or `Matrix`).
#' @return Invisibly, logical(1), via `check()`.
check_mat <- function(label, current, expected) {
  check(label, all.equal(unname(as.matrix(expected)), unname(as.matrix(current))))
}

# --- Pair 1: plan §4 (each step is fed the hand-computed output of the previous one) ----------
exm <- expected_measure()
check_table("C4 counts", fractional_counts(fixture_patents()), exm$counts)
check_table("C5 grid", complete_grid(exm$counts), exm$grid)
check_table("C6 states", assign_states(exm$grid, params), exm$states)

# --- Pair 2a: plan §5 build_space on fixture states -------------------------------------------
exs <- expected_space()
sp <- tryCatch(build_space(fixture_states(), 0L, params), error = function(e) e)
if (inherits(sp, "error")) {
  check("build_space runs", paste("error:", conditionMessage(sp)))
} else {
  check("C7 window", identical(as.integer(sp$window), exs$window))
  check("C7 regions order", identical(as.character(sp$regions), exs$regions))
  check("C7 techs order", identical(as.character(sp$techs), exs$techs))
  check("C7 M is dgCMatrix", inherits(sp$M, "dgCMatrix"))
  check_mat("C7 M values", sp$M, as.matrix(fixture_space()$M))
  check_mat("C7 C", sp$C, exs$C)
  check("C7 u", all.equal(exs$u, as.numeric(sp$u)))
  check_mat("C7 Phi", sp$Phi, exs$Phi)
  check("C7 tau", all.equal(exs$tau, as.numeric(sp$tau)))
  check_mat("C7 section_eq", sp$section_eq, exs$section_eq)
}

# --- Pair 2b: plan §6 on the hand-built space (tau = 0.6) -------------------------------------
space <- fixture_space()
exst <- expected_structure()
check_table("C8 structure_window", structure_window(space), exst)
for (r in seq_along(space$regions)) {
  rows <- tryCatch(structure_region(space, r), error = function(e) e)
  check(paste0("C8 structure_region r_index = ", r, " (", space$regions[r], ")"),
        if (inherits(rows, "error")) paste("error:", conditionMessage(rows))
        else all.equal(norm(exst[exst$region == space$regions[r], ]), norm(rows)))
}

# --- Pair 2c: plan §6.3-6.5, same space with tau set by hand to 0.4, region r1 (coh > 0) ------
space04 <- space
space04$tau <- 0.4
rows04 <- tryCatch(structure_region(space04, 1), error = function(e) e)
check("C8 structure_region tau = 0.4, r_index = 1 (XA11)",
      if (inherits(rows04, "error")) paste("error:", conditionMessage(rows04))
      else all.equal(norm(expected_structure_r1_tau04()), norm(rows04)))

# --- Summary ----------------------------------------------------------------------------------
n_fail <- sum(!unlist(results))
cat(sprintf("\n%d checks: %d PASS, %d FAIL\n", length(results), length(results) - n_fail, n_fail))
