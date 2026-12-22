# A short history keeps these quick: Palestine measles from the start of the record to 2000 takes a few seconds.
short_history <- function(...) {
  run_immunity_history("PSE", "measles", R0 = 15, year_end = 2000, seed = 1, keep_params = TRUE, ...)
}

short_draws <- function() {
  key <- "short_draws"
  if (is.null(.cache[[key]])) {
    draws <- data.frame(R0 = c(12, 18), weight = c(1, 3))
    # measles first-dose take is two numbers (9 to 11 months, 12 months or more), so it goes in a list column
    draws$measles_mcv1_efficacy <- list(c(0.8, 0.9), c(0.85, 0.93))
    .cache[[key]] <- run_immunity_draws("PSE", "measles", draws, year_end = 2000, keep_params = TRUE)
  }
  .cache[[key]]
}

test_that("run_immunity_draws checks the draws before running anything", {
  expect_error(run_immunity_draws("PSE", "measles", data.frame(R0 = numeric(0), weight = numeric(0))), "no rows")
  expect_error(run_immunity_draws("PSE", "measles", data.frame(R0 = 15)), "R0 column and a weight column")
  expect_error(run_immunity_draws("PSE", "measles", data.frame(weight = 1)), "R0 column and a weight column")
  expect_error(run_immunity_draws("PSE", "measles", data.frame(R0 = c(12, 15), weight = c(1, -1))), "non-negative")
  expect_error(run_immunity_draws("PSE", "measles", data.frame(R0 = 15, weight = NA_real_)), "non-negative")
  expect_error(run_immunity_draws("PSE", "measles", data.frame(R0 = 15, weight = 0)), "not all zero")
  expect_error(run_immunity_draws("PSE", "measles", data.frame(R0 = 15, weight = 1), R0 = 12), "both in draws and in")
})

test_that("each draw is one world carrying its normalised weight and its own parameters", {
  skip_if_slow()
  ens <- short_draws()
  expect_s3_class(ens, "prevail_immunity_ensemble")
  expect_length(ens$worlds, 2)
  expect_equal(nrow(ens$grid), 2)

  # weights 1 and 3 are 0.25 and 0.75 once normalised
  expect_equal(ens$grid$weight, c(0.25, 0.75))
  expect_equal(vapply(ens$worlds, function(w) w$weight, numeric(1)), c(0.25, 0.75))

  # every world was run with its own R0, and the list column reached the model as two numbers
  expect_equal(vapply(ens$worlds, function(w) w$R0, numeric(1)), c(12, 18))
  expect_equal(ens$worlds[[1]]$params$input_data$mcv1_efficacy_9_11m, 0.8)
  expect_equal(ens$worlds[[1]]$params$input_data$mcv1_efficacy_12m, 0.9)
  expect_equal(ens$worlds[[2]]$params$input_data$mcv1_efficacy_9_11m, 0.85)
  expect_equal(ens$worlds[[2]]$params$input_data$mcv1_efficacy_12m, 0.93)

  # the grid carries the draws together with each world's headline summary
  expect_true(all(c("R0", "weight", "reff", "susceptible", "vaccinated", "population", "infected") %in% names(ens$grid)))
  expect_equal(ens$grid$reff, vapply(ens$worlds, function(w) w$summary$reff, numeric(1)))
})

test_that("a world from run_immunity_draws is the same run as run_immunity_history with those arguments", {
  skip_if_slow()
  ens <- short_draws()
  direct <- run_immunity_history("PSE", "measles", R0 = 12, year_end = 2000, seed = 1,
                                 measles_mcv1_efficacy = c(0.8, 0.9))
  expect_equal(ens$worlds[[1]]$state$S0, direct$state$S0)
  expect_equal(ens$worlds[[1]]$summary$reff, direct$summary$reff)
})

test_that("summarise_immunity shares add up and rebuild the reproduction number", {
  skip_if_slow()
  h <- short_history()
  state <- h$state$compartments
  s <- summarise_immunity(state, h$params, 15)

  expect_named(s, c("reff", "population", "susceptible", "vaccinated", "infected", "by_age"), ignore.order = TRUE)
  expect_equal(nrow(s$by_age), h$dims$n_age)

  # the four groups of people sum to one in every age group
  by_age <- s$by_age
  four <- by_age$susceptible_unvaccinated + by_age$susceptible_vaccinated + by_age$immune_vaccine + by_age$immune_infection
  expect_equal(four, rep(1, nrow(by_age)), tolerance = 1e-8)
  expect_equal(by_age$susceptible, by_age$susceptible_unvaccinated + by_age$susceptible_vaccinated)

  # protection squared can only take away from the plain susceptible share, and cannot go below the unvaccinated
  expect_true(all(by_age$susceptible_effective_sq <= by_age$susceptible + 1e-12))
  expect_true(all(by_age$susceptible_effective_sq >= by_age$susceptible_unvaccinated - 1e-12))

  # the population is the sum of every compartment, and the same state gives the summary the history stored
  expect_equal(s$population, sum(vapply(state, sum, numeric(1))))
  expect_equal(s$reff, h$summary$reff)
  expect_equal(s$population, h$summary$population)

  # the reproduction number is effective_reproduction_number() of the state with the model's own protection,
  # contact matrix and maternal protection
  S <- state$S
  N <- rowSums(Reduce(`+`, lapply(state, PREVAIL:::collapse_risk)))
  by_hand <- effective_reproduction_number(S, N, h$params$age_vaccination_beta_modifier, h$params$contact_matrix, 15,
                                           maternal = PREVAIL:::maternal_protection(state, h$params))
  expect_equal(s$reff, by_hand, tolerance = 1e-10)
})
