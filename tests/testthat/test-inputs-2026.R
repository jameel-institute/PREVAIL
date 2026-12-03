test_that("packaged introduction years: DNK gets no MCV1 before 1987", {
  intro <- as.data.frame(vaccination_introduction_years)
  expect_equal(intro$introduction_year[intro$iso3 == "DNK" & intro$disease == "measles" & intro$dose == 1], 1987)
  p <- custom_data_process_wrapper("DNK", "measles", R0 = 15, year_end = 1995, aggregate_age = FALSE)
  cov <- p$history$routine_coverage[, 1]
  yrs <- as.numeric(names(cov))
  expect_true(all(cov[yrs < 1987] == 0))
  expect_gt(cov[yrs == 1987], 0.5)
  expect_match(intro$source[intro$iso3 == "NAM" & intro$dose == 1], "10.3390/vaccines12090957", fixed = TRUE)
})

test_that("cases run to 2025 and campaigns to 2025", {
  expect_equal(max(WHO_disease_reports$year), 2025)
  expect_gt(sum(WHO_disease_reports$year == 2025 & WHO_disease_reports$disease_short == "measles" &
                  !is.na(WHO_disease_reports$cases)), 150)
  sia <- as.data.frame(VIMC_vaccination_sia)
  expect_equal(max(sia$year), 2025)
  expect_true(any(sia$disease == "measles" & sia$year == 2024))
})

test_that("documented diphtheria booster years are used; 'at or before' years only move the default earlier", {
  b <- data.frame(dose = 4:5, age = c(1.5, 6), pertussis = FALSE, coverage_dose = 4:5, vaccine_codes = "DT",
                  coverage_reported = TRUE)
  h <- data.frame(disease = "diphtheria", iso3 = "XXX", age_min = c(1, 3), age_max = c(2.99, 9.99),
                  from_year = c(1995, 2002), source = "", note = "", year_type = c("introduction", "at_or_before"))
  # a high-income default of 1980 is earlier than "by 2002", so it stays
  expect_equal(PREVAIL:::booster_start_years(b, "GBR", "diphtheria", history = transform(h, iso3 = "GBR")),
               c(1995, 1980))
  hist <- as.data.frame(dtp_booster_history)
  expect_true(any(hist$disease == "diphtheria"))
  expect_true(all(hist$year_type %in% c("introduction", "at_or_before")))
})

test_that("documented acellular switch years are in pertussis_ap_history", {
  ap <- as.data.frame(pertussis_ap_history)
  expect_equal(ap$ap_from[ap$iso3 == "HRV"], 2008)
  expect_equal(ap$ap_from[ap$iso3 == "DNK"], 1997)
  expect_false(any(c("CHE", "LUX", "RUS", "ARM") %in% ap$iso3))
  # Greece: documented separately (Makis et al. 2017), so its whole-cell-primed cohorts wane as whole-cell
  expect_equal(ap$ap_from[ap$iso3 == "GRC"], 1997)
})
