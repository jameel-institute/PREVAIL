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
