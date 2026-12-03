#' Annual Cohort Ageing
#'
#' Moves everyone up one single year of age, as on 1 January: age group 1 (age 0) empties, group `a` takes what was in
#' group `a - 1`, and the oldest group (100 and over) keeps its own people and takes group 99. Between steps births
#' enter age group 1 through the year, so during a calendar year group `a + 1` holds exactly the cohort born `a` years
#' earlier, and at the end of the year (before the step) it holds those aged `a` in completed years on 1 January.
#'
#' The model's own ageing is a daily exit from each age group at rate 1/365, which spreads a birth cohort over ages
#' (after `T` years the true age of a group has a standard deviation of about the square root of `T + 1`, 4.6 years
#' at age 20), so steps between cohorts in vaccine introduction, second doses and campaigns were blurred.
#' [run_immunity_history()] sets the model's ageing rate to zero and calls this at the end of every year.
#'
#' @param x Array with age as its first dimension.
#' @return `x` with every age moved up one group.
#' @keywords internal
shift_cohort_array <- function(x) {
  d <- dim(x)
  if (is.null(d)) d <- length(x)
  n <- d[1]
  x <- array(x, dim = c(n, prod(d) / n))
  y <- x
  if (n > 1) {
    y[2:n, ] <- x[1:(n - 1), , drop = FALSE]
    y[n, ] <- y[n, ] + x[n, ]
  }
  y[1, ] <- 0
  array(y, dim = d)
}

#' Age the Model's Cohorts by One Year
#'
#' Applies [shift_cohort_array()] to the six compartments of a running model.
#'
#' @param sys A dust2 system of [transmission_model()] with one particle.
#' @param index Its state index (`dust2::dust_unpack_index()`).
#' @return `NULL`, invisibly; the system's state is changed.
#' @keywords internal
age_cohorts <- function(sys, index) {
  state <- dust2::dust_system_state(sys)
  for (nm in c("S", "E", "I", "R", "Is", "Rc")) {
    idx <- index[[nm]]
    state[as.vector(idx)] <- as.vector(shift_cohort_array(array(state[as.vector(idx)], dim = dim(idx))))
  }
  dust2::dust_system_set_state(sys, state)
  invisible(NULL)
}

#' Rescale the Model Population to WPP by Age
#'
#' Multiplies the susceptible and recovered compartments of each age group by the same factor, so that the age
#' group's total matches `target` and the shares within it (vaccination strata, immunity) are unchanged. The
#' compartments of people infected now (exposed and infectious, a tiny share) are left in whole people. Age groups with
#' nobody in them are left empty.
#'
#' The model's population drifts from UN WPP: deaths, births and net migration are applied as rates to the model's own
#' population (net migration spread over all ages in proportion to their size), so errors build up over the 70-odd
#' years of a historical run (with single years of age by 2023: India +26\%, Nigeria +17\%, Ireland +17\%, Germany
#' -5\%; with five-year groups India +5\%, Ireland +11\%, Germany -8\%, Niue nine times WPP). [run_immunity_history()]
#' rescales each 1 January to WPP, interpolated from the 1 July estimates and projections of the years either side.
#'
#' @param sys A dust2 system of [transmission_model()] with one particle.
#' @param index Its state index (`dust2::dust_unpack_index()`).
#' @param target Population by age group.
#' @return The total population before rescaling over the target total, invisibly.
#' @keywords internal
rescale_population <- function(sys, index, target) {
  state <- dust2::dust_system_state(sys)
  dims <- dim(index$S)
  by_age <- function(nm) rowSums(matrix(state[as.vector(index[[nm]])], nrow = dims[1]))
  # the infected compartments (E, I, Is) stay as they are, in whole people, so that rescaling cannot leave fractions
  # of an infection that later incubate; the rest of the age group takes up the difference
  comps <- c("S", "R", "Rc")
  infected <- by_age("E") + by_age("I") + by_age("Is")
  rest <- by_age("S") + by_age("R") + by_age("Rc")
  total <- rest + infected
  f <- ifelse(rest > 0, pmax(target - infected, 0) / rest, 1)
  for (nm in comps) {
    idx <- as.vector(index[[nm]])
    state[idx] <- state[idx] * rep(f, length.out = length(idx))
  }
  dust2::dust_system_set_state(sys, state)
  invisible(sum(total) / sum(target))
}
