#' Start a Historical Run from Endemic Immunity
#'
#' The historical runs start in 1950 (the first year of demographic data). Without a burn-in everyone alive then
#' starts susceptible, as if the disease had never circulated, and the first years are one epidemic through every
#' age that overshoots the endemic state: for diphtheria in the United Kingdom at an R0 of 4, 98% of every age group
#' has been infected by 1951, against 37% of under-fives and 91% of 40-44 year olds after a burn-in. This
#' function runs the model for `years` years before 1950 with the 1950 population, births and deaths, no migration,
#' no vaccination and transmission at `R0`, with one infection a day so that the disease cannot fade out, and starts
#' the historical run from the result: the share of each age group that is susceptible, infected and recovered at the
#' end of the burn-in is applied to the 1950 population of that age group.
#'
#' Nobody is vaccinated in the burn-in. Vaccination before 1950 (for example diphtheria in the United Kingdom from
#' 1941) is not represented; those cohorts start with the immunity endemic transmission would have given them.
#'
#' For measles the burn-in is not needed: at an R0 of 10 or more nearly everyone is infected as a child at endemic
#' equilibrium, so the overshoot of an all-susceptible start gives almost the same state (everyone past early
#' childhood immune) within a few years, decades before the first serosurvey. It matters where R0 is low
#' (diphtheria), where the overshoot makes children in 1950 far more immune than endemic transmission would, and where
#' immunity wanes (pertussis), where the cohorts infected together in the first epidemic also lose immunity
#' together.
#'
#' With annual cohort ageing (`params$input_data$annual_ageing`) the burn-in ages cohorts once a year too, ending on
#' the last day of its final year, before that year's step.
#'
#' Nobody leaves the unvaccinated stratum during the burn-in, so it runs with five vaccination strata (as measles
#' does) rather than the 7 to 13 of diphtheria and pertussis, which roughly halves its cost. (With a single stratum
#' the compiled model writes outside its arrays.)
#'
#' @param params Parameter list from [custom_data_process_wrapper()].
#' @param R0 Basic reproduction number during the burn-in.
#' @param years Length of the burn-in in years. Default 100, so that everyone alive in 1950 was born during it.
#' @param seed Seed for the model's random number stream.
#'
#' @return `params` with `S0`, `I0` (exposed and infectious) and `Rpop0` replaced (in the unvaccinated stratum).
#' @keywords internal
endemic_burn_in <- function(params, R0, years = 100, seed = 1) {
  if (years <= 0) return(params)
  n_age <- params$n_age
  n_risk <- params$n_risk
  first <- function(x, dims) array(x[seq_len(prod(dims))], dim = dims)
  b <- params
  n_vacc <- min(params$n_vacc, 5)
  b$n_vacc <- n_vacc
  dims_3d <- c(n_age, n_vacc, n_risk)
  # the vaccination stratum is the second dimension: keep the first strata
  for (nm in c("S0", "I0", "Rpop0", "prop_severe", "prop_complications", "age_vaccination_beta_modifier",
               "cfr_normal", "cfr_severe", "cfr_normal_real", "cfr_severe_real")) {
    b[[nm]] <- array(params[[nm]][, seq_len(n_vacc), , drop = FALSE], dim = dims_3d)
  }
  total <- apply(params$S0 + params$I0 + params$Rpop0, 1, sum)
  b$S0 <- array(0, dim = dims_3d)
  b$S0[, 1, 1] <- round(total)
  b$I0 <- array(0, dim = dims_3d)
  b$Rpop0 <- array(0, dim = dims_3d)
  b$age_vaccination_beta_modifier[] <- 0
  b$short_term_waning <- array(0, dim = c(n_age, n_vacc))
  b$long_term_waning <- array(0, dim = c(n_age, n_vacc))
  b$vaccination_coverage <- array(0, dim = c(n_age, n_vacc, n_risk, 1))
  b$tt_vaccination_coverage <- 0
  b$no_vacc_changes <- 1
  b$R0 <- R0
  b$tt_R0 <- 0
  b$no_R0_changes <- 1
  b$seeded <- array(0, dim = c(n_age, n_vacc, n_risk, 1))
  b$seeded[1, 1, 1, 1] <- 1
  b$tt_seeded <- 0
  b$no_seeded_changes <- 1
  b$crude_birth <- first(params$crude_birth, c(n_age, 1))
  b$crude_death <- first(params$crude_death, c(n_age, n_risk, 1))
  b$population <- first(params$population, c(n_age, 1))
  b$female_population <- first(params$female_population, c(n_age, 1))
  b$repro_weight <- first(params$repro_weight, c(n_age, 1))
  b$tt_birth_changes <- 0
  b$no_birth_changes <- 1
  b$tt_death_changes <- 0
  b$no_death_changes <- 1
  b$migration_in_number <- array(0, dim = c(n_age, n_vacc, n_risk, 1))
  b$migration_distribution_values <- first(params$migration_distribution_values, c(6, 1)) * 0
  b$tt_migration <- 0
  b$no_migration_changes <- 1
  b$input_data <- NULL
  b$history <- NULL

  sys <- dust2::dust_system_create(transmission_model(), b, n_particles = 1, seed = seed)
  dust2::dust_system_set_state_initial(sys)
  if (isTRUE(params$input_data$annual_ageing)) {
    index <- dust2::dust_unpack_index(sys)
    age_cohorts(sys, index)
    for (y in seq_len(years)) {
      dust2::dust_system_run_to_time(sys, y * 365)
      if (y < years) age_cohorts(sys, index)
    }
  } else {
    dust2::dust_system_run_to_time(sys, years * 365)
  }
  st <- dust2::dust_unpack_state(sys, dust2::dust_system_state(sys))
  # everyone is in the unvaccinated stratum
  a <- function(x) matrix(array(x, dim = c(n_age, n_vacc, n_risk))[, 1, ], n_age, n_risk)
  S <- a(st$S)
  infected <- a(st$E) + a(st$I) + a(st$Is)
  recovered <- a(st$R) + a(st$Rc)
  now <- rowSums(S + infected + recovered)
  f <- ifelse(now > 0, total / now, 0)

  place <- function(x) {
    out <- array(0, dim = c(n_age, params$n_vacc, n_risk))
    out[, 1, ] <- round(x * f)
    out
  }
  params$S0 <- place(S)
  params$I0 <- place(infected)
  params$Rpop0 <- place(recovered)
  # keep each age group's 1950 total despite rounding
  params$S0[, 1, 1] <- pmax(params$S0[, 1, 1] + round(total) - apply(params$S0 + params$I0 + params$Rpop0, 1, sum), 0)
  params
}

#' Length of the Endemic Burn-In
#'
#' Resolves the `burn_in_years` argument of the wrappers: `"default"` is no burn-in for measles and 100 years for
#' diphtheria and pertussis (see [endemic_burn_in()]).
#'
#' @param burn_in_years `"default"` or a number of years (0 for none).
#' @param disease Disease name.
#' @return Number of years.
#' @keywords internal
resolve_burn_in_years <- function(burn_in_years, disease) {
  if (identical(burn_in_years, "default")) {
    return(if (tolower(disease) %in% c("diphtheria", "pertussis")) 100 else 0)
  }
  if (!is.numeric(burn_in_years) || length(burn_in_years) != 1 || is.na(burn_in_years) || burn_in_years < 0) {
    stop("burn_in_years must be \"default\" or a non-negative number of years")
  }
  burn_in_years
}
