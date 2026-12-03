test_that("each dose takes whole-cell before the switch year and the booster's own product after", {
  expect_equal(PREVAIL:::pertussis_dose_type(1, 2000, 2007, character(0), "ap"), "wp")
  expect_equal(PREVAIL:::pertussis_dose_type(1, 2010, 2007, character(0), "ap"), "ap")
  expect_equal(PREVAIL:::pertussis_dose_type(4, 2010, NA, "TDAP_S", "wp"), "ap")
  expect_equal(PREVAIL:::pertussis_dose_type(4, 2010, NULL, "DTWP", "ap"), "wp")
})

test_that("CHN wP-primed cohorts get whole-cell protection and waning", {
  p <- custom_data_process_wrapper("CHN", "pertussis", R0 = 5.5, year_end = 2020, aggregate_age = FALSE,
                                   transmission_history = "reported_cases_only")
  cohort <- p$history$pertussis_cohort
  expect_equal(cohort$switch_year, 2007)
  a <- PREVAIL:::pertussis_cohort_arrays(cohort, 2015)
  years <- function(rate) 1 / (365 * rate)
  # dose 3 short-term stratum (7) and long-term stratum (6): age 3 in 2015 (born 2012) acellular, age 20 (born 1995)
  # whole-cell
  expect_equal(years(a$short_term_waning[4, 7]), 4)
  expect_equal(years(a$long_term_waning[4, 6]), 8)
  expect_equal(years(a$short_term_waning[21, 7]), 8)
  expect_equal(years(a$long_term_waning[21, 6]), 16)
  expect_equal(a$age_vaccination_beta_modifier[21, 7, 1], 0.90)
  expect_equal(a$age_vaccination_beta_modifier[4, 7, 1], 0.85)
  # the cohort born in 2006 is whole-cell, 2007 acellular
  expect_equal(years(a$short_term_waning[10, 7]), 8)
  expect_equal(years(a$short_term_waning[9, 7]), 4)
})

test_that("the acellular protection multiplier acts on the odds of acellular protection only", {
  p <- custom_data_process_wrapper("CHN", "pertussis", R0 = 5.5, year_end = 2020, aggregate_age = FALSE,
                                   ap_protection_odds = 0.5)
  a <- PREVAIL:::pertussis_cohort_arrays(p$history$pertussis_cohort, 2015)
  expect_equal(a$age_vaccination_beta_modifier[4, 7, 1], 0.5 * 0.85 / (0.15 + 0.5 * 0.85))
  expect_equal(a$age_vaccination_beta_modifier[21, 7, 1], 0.90)
})

test_that("a CHN run gives whole-cell waning to wP-primed cohorts", {
  skip_if_slow()
  h <- run_immunity_history("CHN", "pertussis", R0 = 5.5, transmission_history = "reported_cases_only",
                            reporting_fraction = 0.01, year_end = 2016, aggregate_age = FALSE, burn_in_years = 0,
                            keep_params = TRUE)
  p <- h$params
  # the final year simulated is 2015
  expect_equal(1 / (365 * p$short_term_waning[21, 7]), 8)
  expect_equal(1 / (365 * p$short_term_waning[4, 7]), 4)
})
