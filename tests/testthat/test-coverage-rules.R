odds <- function(p, m) m * p / (1 - p + m * p)

test_that("accuracy acts on dose 1 from the first report, the back-fill multiplier before it, MCV2 as reported", {
  years <- 1975:1985
  cov <- cbind(rep(0.5, 11), rep(0.4, 11))
  out <- PREVAIL:::adjust_routine_coverage(cov, years, "measles", coverage_accuracy = 2, backfill_odds = 0.5,
                                           first_report_year = 1980)
  expect_equal(out[years < 1980, 1], rep(odds(0.5, 0.5), 5))
  expect_equal(out[years >= 1980, 1], rep(odds(0.5, 2), 6))
  # MCV2 keeps its reported coverage among those with MCV1
  expect_equal(out[, 2], out[, 1] * 0.8)
})

test_that("DTP3 takes the dose-1 multiplier and 0.8 on its own odds, capped at DTP1; DTP2 midway; boosters as reported", {
  years <- 2000:2002
  cov <- cbind(rep(0.9, 3), rep(0.85, 3), rep(0.8, 3), rep(0.7, 3))
  attr(cov, "interpolated_doses") <- 2
  out <- PREVAIL:::adjust_routine_coverage(cov, years, "diphtheria", coverage_accuracy = 1.5, first_report_year = 1980)
  c1 <- odds(0.9, 1.5)
  expect_equal(out[, 1], rep(c1, 3))
  expect_equal(out[, 3], rep(odds(0.8, 1.5 * 0.8), 3))
  expect_equal(out[, 2], (out[, 1] + out[, 3]) / 2)
  expect_equal(out[, 4], out[, 3] * 0.7 / 0.8)
  # where reported DTP3 equals DTP1 (GBR 2000-11) the 0.8 still lowers DTP3
  same <- cbind(rep(0.95, 3), rep(0.95, 3), rep(0.95, 3))
  attr(same, "interpolated_doses") <- 2
  o2 <- PREVAIL:::adjust_routine_coverage(same, years, "pertussis", first_report_year = 1980)
  expect_equal(o2[, 3], rep(odds(0.95, 0.8), 3))
  expect_lt(o2[1, 3], o2[1, 1])
  # and never above DTP1
  hi <- PREVAIL:::adjust_routine_coverage(cbind(0.5, 0.5, 0.5), 2000, "diphtheria", coverage_accuracy = 0.5,
                                          dtp3_odds = 10, first_report_year = 1980)
  expect_equal(hi[1, 3], hi[1, 1])
})

test_that("campaigns take no accuracy multiplier, and their rule sees adjusted routine coverage", {
  p1 <- custom_data_process_wrapper("NGA", "measles", R0 = 15, year_end = 2015, aggregate_age = FALSE,
                                    coverage_accuracy = 1)
  p4 <- custom_data_process_wrapper("NGA", "measles", R0 = 15, year_end = 2015, aggregate_age = FALSE,
                                    coverage_accuracy = 4)
  expect_equal(p1$history$sia$coverage, p4$history$sia$coverage)
  years <- as.numeric(rownames(p4$history$routine_coverage))
  expect_equal(p4$history$routine_coverage_true[, 1],
               odds(pmin(p4$history$routine_coverage[, 1], 0.99), ifelse(years >= p4$history$first_report_year, 4, 1)),
               ignore_attr = TRUE)
  rule <- PREVAIL:::sia_stratum_coverage(p4$history$sia[, c("year", "age", "coverage")],
                                         routine_first = setNames(p4$history$routine_coverage_true[, 1], years),
                                         first_dose_age = setNames(p4$history$dose_ages[, 1], years))
  expect_equal(p4$history$sia$coverage_zero_dose, rule$coverage_zero_dose)
  expect_false(isTRUE(all.equal(p1$history$sia$coverage_zero_dose, p4$history$sia$coverage_zero_dose)))
})

test_that("documented introduction years come from a replaceable table: DNK gets no MCV1 before 1987", {
  intro <- as.data.frame(vaccination_introduction_years)
  dnk <- intro[1, ]
  dnk[] <- NA
  dnk$iso3 <- "DNK"; dnk$disease <- "measles"; dnk$introduction_year <- 1987; dnk$confidence <- "high"
  dnk$dose <- 1; dnk$fell_before_first_report <- FALSE
  p <- custom_data_process_wrapper("DNK", "measles", R0 = 15, year_end = 1995, aggregate_age = FALSE,
                                   introduction_years = rbind(intro, dnk))
  cov <- p$history$routine_coverage[, 1]
  yrs <- as.numeric(names(cov))
  expect_true(all(cov[yrs < 1987] == 0))
  expect_gt(cov[yrs == 1987], 0.5)
})

test_that("a cohort's MCV1 coverage in a run is reported coverage times the accuracy multiplier", {
  skip_if_slow()
  h <- run_immunity_history("GBR", "measles", R0 = 15, transmission_history = "reported_cases_only",
                            reporting_fraction = 0.05, coverage_accuracy = 2, year_end = 2001, seed = 1,
                            aggregate_age = FALSE, snapshot_years = 2000)
  # the cohort born in 1994 (age 5 on 1 January 2000) had MCV1 at 13 months, almost all in 1995
  reported <- h$coverage$reported[h$coverage$dose == 1 & h$coverage$age == "5"]
  achieved <- h$snapshots$vaccinated[h$snapshots$age_group == 6]
  expect_equal(achieved, odds(reported, 2), tolerance = 0.01)
})

test_that("MCV2 before its first WUENIC report follows the 2026 overrides, by the cohort that got it", {
  skip_if_slow()
  ov <- PREVAIL::vaccination_overrides
  for (iso in c("FIN", "SWE", "NOR", "DNK")) {
    o <- ov[ov$iso3 == iso & ov$disease == "measles" & ov$dose_order == 2 & ov$year %in% 1985:1999, ]
    rc <- cached_params(iso, "measles", 15)$history$routine_coverage
    # MCV2 is held at or below MCV1 of the same year (DNK 1990: 0.84, not 0.85)
    expect_equal(unname(rc[as.character(o$year), 2]), pmin(o$coverage_percent / 100, unname(rc[as.character(o$year), 1])),
                 label = iso)
    expect_true(all(abs(rc[as.character(o$year), 2] - o$coverage_percent / 100) <= 0.011))
    # nothing before the first toddler cohorts reach the school-age dose
    expect_equal(unname(rc[as.character(1980:(min(o$year) - 1)), 2]), rep(0, min(o$year) - 1980), label = iso)
  }
  # Sweden's 12-year dose of 1993 went to the cohort born 1981, which reaches PREVAIL's MCV2 age (7) in 1988
  expect_equal(unname(cached_params("SWE", "measles", 15)$history$dose_ages["1988", 2]), 7)
  # the school-age dose reaches each cohort once: the MMR catch-up campaigns end with the cohort before the first one
  # MCV2 reaches (Finland 1976-80, Sweden 1970-80, Norway 1971-81)
  sia <- PREVAIL::VIMC_vaccination_sia
  for (iso in c("FIN", "SWE", "NOR")) {
    p <- cached_params(iso, "measles", 15)$history
    yrs <- as.character(1980:1999)
    on <- p$routine_coverage[yrs, 2] > 0
    mcv2_cohorts <- as.numeric(yrs)[on] - floor(p$dose_ages[yrs, 2][on])
    s <- sia[sia$area == iso & sia$disease == "measles" & sia$year < 2000, ]
    sia_cohorts <- s$year - s$age
    expect_equal(max(sia_cohorts) + 1, min(mcv2_cohorts), label = iso)
    expect_false(anyDuplicated(sia_cohorts) > 0, label = iso)
  }
  # German MCV1 in 1980-90 includes the East
  o <- ov[ov$iso3 == "DEU" & ov$disease == "measles" & ov$dose_order == 1, ]
  rc <- cached_params("DEU", "measles", 15)$history$routine_coverage
  expect_equal(unname(rc[as.character(1980:1990), 1]), o$coverage_percent / 100)
})
