#' Place a Year's Case-Driven Infections by an Age-Specific Hazard
#'
#' Under `transmission_history = "reported_cases_only"`, after transmission is switched off each year's infections
#' are the reported cases divided by the reporting fraction, placed on 1 January. They are placed by an annual hazard
#' that follows the contact matrix: in age group `a` and vaccination stratum `v`
#' \deqn{x_{av} = S^{eff}_{av} (1 - e^{-\lambda f_a}), \quad S^{eff}_{av} = S_{av} (1 - m_{av}) (1 - p_a),}
#' with `m` vaccine protection, `p` maternal protection, and relative force of infection
#' \deqn{f_a = \sum_j C_{aj} S^{eff}_j / N_j,}
#' the contacts of age `a` weighted by the effective susceptible share of each age (where infection would be
#' circulating). \eqn{\lambda} is solved so that the infections add up to the number asked for. Where even
#' infecting every effective susceptible falls short, all of them are infected and the year is flagged as saturated.
#' Nobody protected by vaccine or maternal antibody is infected: the cap is \eqn{S (1 - m)(1 - p)}, not `S`.
#'
#' Up to 0.2.0.9000 the infections were placed in proportion to \eqn{S (1 - m)} in every age group (the same hazard at
#' every age, maternal protection ignored), each capped at `S`, so infections landed at the wrong ages (IND measles
#' 1995-2005: 40\% under five, against 86\% in the same model's own dynamics in the 1970s) and saturated years infected
#' vaccine-protected people.
#'
#' Fractional infections are rounded so that they add up to the rounded total (each cell is rounded up or down, and
#' never above its whole number of susceptibles), so a cell may take one more than its effective susceptibles.
#'
#' @param S Susceptibles by age group and stratum (matrix, or array with a third risk dimension).
#' @param protection Vaccine protection, the same shape as `S`.
#' @param maternal Maternal protection by age group (one value or one per age group).
#' @param contact_matrix The model's contact matrix.
#' @param N Population by age group.
#' @param requested Number of infections to place.
#'
#' @return A list with `infections` (whole numbers, the shape of `S`), `requested`, `placed`, `saturated` (logical)
#'   and `lambda` (`Inf` when saturated).
#' @keywords internal
seed_by_hazard <- function(S, protection, maternal, contact_matrix, N, requested) {
  d <- dim(S)
  n_age <- d[1]
  s_eff <- S * (1 - protection) * (1 - rep_len(maternal, n_age))
  s_eff[s_eff < 0] <- 0
  s_eff_age <- rowSums(matrix(s_eff, nrow = n_age))
  f <- as.vector(contact_matrix %*% ifelse(N > 0, s_eff_age / N, 0))
  f_cell <- array(f, dim = d)
  out <- list(infections = array(0, dim = d), requested = requested, placed = 0, saturated = FALSE, lambda = 0)
  if (requested <= 0) return(out)
  reachable <- sum(s_eff[f_cell > 0])
  if (reachable <= 0) {
    out$saturated <- TRUE
    out$lambda <- Inf
    return(out)
  }
  placed <- function(lambda) sum(s_eff * (1 - exp(-lambda * f_cell)))
  if (reachable <= requested) {
    x <- ifelse(f_cell > 0, s_eff, 0)
    out$saturated <- TRUE
    out$lambda <- Inf
  } else {
    hi <- 1 / max(f)
    while (placed(hi) < requested) hi <- hi * 4
    lambda <- stats::uniroot(function(l) placed(l) - requested, c(0, hi), tol = 1e-12 * hi)$root
    x <- s_eff * (1 - exp(-lambda * f_cell))
    out$lambda <- lambda
  }
  # whole people only, and never more than the whole susceptibles in a cell (births make S fractional)
  x <- pmin(x, floor(S))
  cum <- round(cumsum(as.vector(x)))
  out$infections <- array(diff(c(0, cum)), dim = d)
  out$placed <- sum(out$infections)
  out
}

#' Seed a Running Model by the Age-Specific Hazard
#'
#' Reads the state of a running model, places `requested` infections with [seed_by_hazard()] and moves them from the
#' susceptible to the exposed compartment.
#'
#' @param sys A dust2 system of [transmission_model()] with one particle.
#' @param index Its state index (`dust2::dust_unpack_index()`).
#' @param params The parameter list it runs with.
#' @param requested Number of infections to place.
#'
#' @return The result of [seed_by_hazard()].
#' @keywords internal
seed_model_by_hazard <- function(sys, index, params, requested) {
  state <- dust2::dust_system_state(sys)
  dims <- dim(index$S)
  get <- function(nm) array(state[as.vector(index[[nm]])], dim = dims)
  comp <- lapply(stats::setNames(nm = c("S", "E", "I", "R", "Is", "Rc")), get)
  N <- rowSums(matrix(Reduce(`+`, comp), nrow = dims[1]))
  protection <- array(params$age_vaccination_beta_modifier, dim = dims)
  maternal <- maternal_protection(comp, params)
  # with annual ageing, on 1 January (just after the step) the infants still protected by maternal antibody are in
  # age group 2, last year's births
  if (isTRUE(params$input_data$annual_ageing)) maternal <- shift_cohort_array(maternal)
  res <- seed_by_hazard(comp$S, protection, maternal, params$contact_matrix, N, requested)
  if (res$placed > 0) {
    state[as.vector(index$S)] <- as.vector(comp$S - res$infections)
    state[as.vector(index$E)] <- as.vector(comp$E + res$infections)
    dust2::dust_system_set_state(sys, state)
  }
  res
}
