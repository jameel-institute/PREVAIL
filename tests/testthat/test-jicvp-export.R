test_that("age bands have to be built out of whole age groups", {
  single <- paste(1:101, collapse = ";")
  bands <- PREVAIL:::jicvp_age_bands(single, 101, seq(0, 80, by = 5))
  expect_equal(bands$n_band, 17)
  expect_equal(bands$breaks, "0;5;10;15;20;25;30;35;40;45;50;55;60;65;70;75;80;Inf")
  # ages 0-4 in the first band, 80-100 in the last, and the last band runs to 101 as the model's age groups do
  expect_equal(bands$group[1:5], rep(1, 5))
  expect_equal(bands$group[81:101], rep(17, 21))
  expect_equal(bands$width[1], 5)
  expect_equal(bands$width[17], 21)
  expect_error(PREVAIL:::jicvp_age_bands(single, 101, seq(2, 80, by = 5)), "must start at the first age group")
  expect_error(PREVAIL:::jicvp_age_bands(single, 101, c(0, 2.5, 5)), "age groups begins")
})

test_that("collapsing a single-year state onto five-year bands keeps the people", {
  skip_if_slow()
  h <- cached_history("GBR", "measles", 15, transmission_history = "reported_cases_only", aggregate_age = FALSE)
  ens <- PREVAIL:::as_immunity_ensemble(h)
  agg <- PREVAIL:::collapse_jicvp_ages(ens, seq(0, 80, by = 5))[["worlds"]][[1]]

  expect_equal(agg$dims$n_age, 17)
  expect_equal(nrow(agg$state$compartments$S), 17)

  # every compartment holds the same number of people, so the population does too
  for (nm in names(h$state$compartments)) {
    expect_equal(sum(agg$state$compartments[[nm]]), sum(h$state$compartments[[nm]]))
  }
  people <- function(w) sum(Reduce(`+`, w$state$compartments))
  expect_equal(people(agg), people(h))
  for (nm in c("S0", "I0", "Rpop0")) expect_equal(sum(agg$state[[nm]]), sum(h$state[[nm]]))

  # effective susceptibility is a share of the whole population, so averaging within bands leaves it alone
  share <- function(w) {
    S <- PREVAIL:::collapse_risk(w$state$compartments$S)
    sum(S * (1 - w$inputs$protection)) / people(w)
  }
  expect_equal(share(agg), share(h), tolerance = 1e-10)
  expect_equal(sum(agg$inputs$age_distribution), 1, tolerance = 1e-10)

  # the reproductive population and the births and deaths it produces are weighted means, so they are kept too
  births <- function(w) {
    N <- rowSums(Reduce(`+`, lapply(w$state$compartments, PREVAIL:::collapse_risk)))
    in_range <- seq_along(N) >= w$form$repro_low & seq_along(N) <= w$form$repro_high
    sum(N * w$form$repro_weight * w$form$crude_birth * in_range)
  }
  deaths <- function(w) {
    sum(rowSums(Reduce(`+`, lapply(w$state$compartments, PREVAIL:::collapse_risk))) * w$form$crude_death)
  }
  expect_equal(births(agg), births(h), tolerance = 1e-8)
  expect_equal(deaths(agg), deaths(h), tolerance = 1e-8)

  # people leave a five-year band in five years, and the last band runs to 101
  expect_equal(agg$form$aging_rate[1], 1 / (365 * 5))
  expect_equal(agg$form$aging_rate[17], 1 / (365 * 21))
})

test_that("the files written on five-year bands have the shapes the JICVP tool reads", {
  skip_if_slow()
  h <- cached_history("GBR", "measles", 15, transmission_history = "reported_cases_only", aggregate_age = FALSE)
  bands <- seq(0, 80, by = 5)
  inputs <- jsonlite::fromJSON(write_jicvp_inputs(h, age_bands = bands), simplifyVector = FALSE)
  form <- jsonlite::fromJSON(write_jicvp_form_asset(h, age_bands = bands), simplifyVector = FALSE)

  n_age <- 17
  n_vacc <- h$dims$n_vacc
  expect_equal(form$n_age, n_age)
  expect_equal(inputs$dims$n_age, n_age)
  expect_equal(inputs$age_breaks, "0;5;10;15;20;25;30;35;40;45;50;55;60;65;70;75;80;Inf")
  expect_equal(length(form$contact_matrix), n_age * n_age)
  for (nm in c("prop_severe", "cfr_normal", "cfr_severe", "prop_complications",
               "age_vaccination_beta_modifier", "migration_in_number")) {
    expect_equal(length(form[[nm]]), n_age * n_vacc)
  }
  for (nm in c("crude_death", "crude_birth", "repro_weight", "aging_rate")) {
    expect_equal(length(form[[nm]]), n_age)
  }
  expect_equal(length(inputs$seed_age_weights), n_age)
  expect_equal(length(inputs$routine$later), n_age * n_vacc)
  for (nm in c("S0", "I0", "Rpop0")) expect_equal(length(inputs$worlds[[1]][[nm]]), n_age * n_vacc)

  # the whole-population numbers are the same in both files, so the tool shows the immunity that was fitted
  single <- jsonlite::fromJSON(write_jicvp_inputs(h), simplifyVector = FALSE)
  expect_equal(inputs$worlds[[1]]$population, single$worlds[[1]]$population)
  expect_equal(inputs$worlds[[1]]$susc, single$worlds[[1]]$susc)
  expect_equal(sum(unlist(inputs$worlds[[1]]$S0)), sum(unlist(single$worlds[[1]]$S0)))
  # the reproduction number is the run's own, maternal protection of infants included (the file holds six
  # significant figures), and collapsing onto bands keeps it: only a little is lost to averaging mixing and
  # protection within a band
  expect_equal(single$worlds[[1]]$reff, h$summary$reff, tolerance = 1e-5)
  expect_equal(inputs$worlds[[1]]$reff, h$summary$reff, tolerance = 0.01)

  # single years of age under five and five-year bands above: 21 groups, the same people, and a reproduction
  # number closer to the run's own, because the infants keep their own age groups
  under5 <- c(0:4, seq(5, 80, by = 5))
  fine <- jsonlite::fromJSON(write_jicvp_inputs(h, age_bands = under5), simplifyVector = FALSE)
  expect_equal(fine$dims$n_age, 21)
  expect_equal(fine$age_breaks, "0;1;2;3;4;5;10;15;20;25;30;35;40;45;50;55;60;65;70;75;80;Inf")
  expect_equal(fine$worlds[[1]]$population, single$worlds[[1]]$population)
  expect_equal(sum(unlist(fine$worlds[[1]]$S0)), sum(unlist(single$worlds[[1]]$S0)))
  expect_equal(fine$worlds[[1]]$reff, h$summary$reff, tolerance = 0.002)
})
