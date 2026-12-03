test_that("the never-reached share mixes 7.7% with the cohort's 1 - DTP1", {
  rv <- data.frame(iso3 = "XXX", vaccine = "DTPCV1", year = c(2000, 2010), coverage = c(60, 90),
                   coverage_category = "WUENIC")
  h0 <- PREVAIL:::never_reached_by_cohort("XXX", 2000:2010, mix = 0, routine_vaccination = rv)
  h1 <- PREVAIL:::never_reached_by_cohort("XXX", 2000:2010, mix = 1, routine_vaccination = rv)
  hh <- PREVAIL:::never_reached_by_cohort("XXX", 2000:2010, mix = 0.5, routine_vaccination = rv)
  expect_equal(unname(h0), rep(0.077, 11))
  expect_equal(unname(h1[c("2000", "2005", "2010")]), c(0.4, 0.25, 0.1))
  expect_equal(hh, (h0 + h1) / 2)
})

test_that("campaign reach of unvaccinated and vaccinated children follows each cohort's never-reached share", {
  sia <- data.frame(year = 2010, age = c(1, 2), coverage = 0.6)
  never <- c("2008" = 0.3, "2009" = 0.1)
  out <- PREVAIL:::sia_stratum_coverage(sia, never_reached = never, routine_first = c("2009" = 0.5, "2010" = 0.5),
                                        first_dose_age = 0.75)
  # cohort 2009 (age 1): z = 0.5, h = 0.1; cohort 2008 (age 2): z = 0.5, h = 0.3
  expect_equal(out$coverage_vaccinated[out$age == 1], 0.6 / 0.9)
  expect_equal(out$coverage_zero_dose[out$age == 1], 0.6 / 0.9 * (0.5 - 0.1) / 0.5)
  expect_equal(out$coverage_vaccinated[out$age == 2], min(0.6 / 0.7, 1))
  expect_equal(out$coverage_zero_dose[out$age == 2], 0.6 / 0.7 * (0.5 - 0.3) / 0.5)
})

test_that("the never-reached mix is an argument of the wrappers", {
  p0 <- custom_data_process_wrapper("NGA", "measles", R0 = 15, year_end = 2015, aggregate_age = FALSE)
  p1 <- custom_data_process_wrapper("NGA", "measles", R0 = 15, year_end = 2015, aggregate_age = FALSE,
                                    sia_never_reached_mix = 1)
  expect_equal(p1$input_data$sia_never_reached_mix, 1)
  # Nigeria's zero-dose share is far above 7.7%, so campaigns reach fewer unvaccinated and more vaccinated children
  expect_lt(mean(p1$history$sia$coverage_zero_dose), mean(p0$history$sia$coverage_zero_dose))
  expect_gt(mean(p1$history$sia$coverage_vaccinated), mean(p0$history$sia$coverage_vaccinated))
})
