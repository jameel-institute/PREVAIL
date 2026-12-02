toy_params <- function(disease = "pertussis", iso = "GBR", sia = NULL, accuracy = 1, boosters = NULL) {
  years <- 1990:2010
  cov <- cbind(dose1 = rep(0.9, length(years)), dose2 = 0.9, dose3 = 0.8, dose4 = ifelse(years >= 2001, 0.6, 0))
  rownames(cov) <- years
  ages <- matrix(c(0.2, 0.3, 0.4, 3.3), nrow = length(years), ncol = 4, byrow = TRUE, dimnames = list(years, NULL))
  list(
    history = list(routine_coverage = cov, dose_ages = ages, boosters = boosters, sia = sia,
                   routine_coverage_true = PREVAIL:::adjust_routine_coverage(cov, years, disease,
                                                                             coverage_accuracy = accuracy)),
    input_data = list(disease = disease, iso = iso, coverage_accuracy = accuracy, pertussis_vaccine = "acellular")
  )
}

test_that("recent routine doses follow the schedule and the chain of doses", {
  r <- PREVAIL:::recent_doses(toy_params(), 2010, windows = c(1, 2), max_age = 6)
  # age 0 (0.5 years): the primary series, so the first dose's coverage
  expect_equal(r$dose_1y[r$age == 0], 0.9)
  # age 3 (3.5 years): the booster at 3.3, given in 2009, at the booster's coverage as the model gives it (DTP3 at
  # 0.8 times its odds among DTP1 recipients, the booster as reported among DTP3 recipients)
  booster <- 0.9 * (0.8 * 8 / 9) / (1 / 9 + 0.8 * 8 / 9) * 0.6 / 0.8
  expect_equal(r$dose_1y[r$age == 3], booster)
  expect_equal(r$dose_1y[r$age == 2], 0)
  expect_equal(r$dose_2y[r$age == 4], booster)
  expect_equal(r$dose_2y[r$age == 5], 0)
  # the United Kingdom switched to acellular vaccine for infants in 2004
  r2000 <- PREVAIL:::recent_doses(toy_params(), 2000, windows = 1, max_age = 2)
  expect_equal(r2000$wp_1y[1], 0.9)
  expect_equal(r2000$ap_1y[1], 0)
  expect_equal(r$ap_1y, r$dose_1y)
  expect_true(all(r$wp_1y == 0))
})

test_that("campaigns add to routine doses and the coverage accuracy applies to dose 1", {
  sia <- data.frame(year = 2009, age = 6, coverage = 0.5)
  r <- PREVAIL:::recent_doses(toy_params(sia = sia), 2010, windows = 1, max_age = 8)
  # aged 6 during the 2009 campaign, so 7 at the start of 2010
  expect_equal(r$dose_1y[r$age == 7], 0.5)
  expect_equal(r$dose_1y[r$age == 6], 0)
  r2 <- PREVAIL:::recent_doses(toy_params(accuracy = 2), 2010, windows = 1, max_age = 0)
  expect_equal(r2$dose_1y, 2 * 0.9 / (0.1 + 2 * 0.9))
  d <- PREVAIL:::recent_doses(toy_params(disease = "diphtheria"), 2010, windows = 5, max_age = 3)
  expect_equal(names(d), c("year", "age", "dose_5y"))
})

test_that("histories return recent doses and vaccine protection split by stratum", {
  skip_if_slow()
  h <- cached_history("GBR", "pertussis", 12, snapshot_years = c(2005, 2015))
  expect_equal(sort(unique(h$recent_doses$year)), c(2005, 2015))
  expect_true(all(c("ap_1y", "wp_2y", "dose_5y") %in% names(h$recent_doses)))
  s <- h$snapshots
  expect_equal(s$immune_vaccine_short + s$immune_vaccine_long, s$immune_vaccine, tolerance = 1e-10)
  expect_equal(s$vaccinated_short + s$vaccinated_long, s$vaccinated, tolerance = 1e-10)
  d <- cached_history("GBR", "diphtheria", 4)
  expect_equal(unique(d$recent_doses$year), d$year_end)
  expect_equal(d$by_age$immune_vaccine_short + d$by_age$immune_vaccine_long, d$by_age$immune_vaccine,
               tolerance = 1e-10)
})
