toy_schedule <- function(codes, ages, iso = "XXX") {
  data.frame(iso3 = iso, year = 2023, vaccine_code = codes, schedulerounds = seq_along(codes),
             target_pop = NA, target_pop_description = "General/routine", age_administered = ages)
}

test_that("boosters are the scheduled ages after the primary series, and only pertussis-containing ones count for pertussis", {
  s <- toy_schedule(c("DTAPIPV", "DTAPIPV", "DTAPIPV", "DTAPIPV", "TDIPV_S"), c("W8", "W12", "W16", "Y3-Y4", "Y14"))
  d <- PREVAIL:::dtp_booster_schedule(s, "XXX", "diphtheria")
  expect_equal(d$dose, 4:5)
  expect_equal(d$age, c(3.5, 14))
  expect_equal(d$pertussis, c(TRUE, FALSE))
  expect_equal(d$coverage_dose, 4:5)

  p <- PREVAIL:::dtp_booster_schedule(s, "XXX", "pertussis")
  expect_equal(p$dose, 4L)
  expect_equal(p$coverage_dose, 4L)

  # a school-age Tdap after a Td still takes the third booster's coverage
  s2 <- toy_schedule(c("DTWP", "DTWP", "DTWP", "TD_S", "TDAP_S"), c("W6", "W10", "W14", "Y6", "Y12"))
  p2 <- PREVAIL:::dtp_booster_schedule(s2, "XXX", "pertussis")
  expect_equal(p2$dose, 4L)
  expect_equal(p2$coverage_dose, 5L)
})

test_that("boosters without WHO coverage data are flagged and adult doses are left out", {
  s <- toy_schedule(c("DTAP", "DTAP", "DTAP", "DTAP", "TDAP_S", "TD_S"), c("M2", "M4", "M6", "M15", "Y11", "Y25"))
  routine <- data.frame(iso3 = "XXX", vaccine = c("DIPHCV4", "DIPHCV5"), coverage = c(90, NA))
  d <- PREVAIL:::dtp_booster_schedule(s, "XXX", "diphtheria", routine)
  expect_equal(d$age, c(1.25, 11))
  expect_equal(d$coverage_reported, c(TRUE, FALSE))
  expect_equal(nrow(PREVAIL:::dtp_booster_schedule(s[1:3, ], "XXX", "diphtheria")), 0)
})

test_that("a booster without coverage data takes 0.95 of the coverage of the dose before it", {
  years <- 1995:2020
  cov <- cbind(dose1 = rep(0.95, length(years)), dose2 = 0.9, dose3 = 0.85, dose4 = 0, dose5 = 0)
  out <- PREVAIL:::backfill_booster_coverage(cov, years, booster_since = 2000, reported = c(FALSE, FALSE))
  expect_equal(unname(out[years >= 2000, 4]), rep(0.95 * 0.85, 21))
  expect_equal(unname(out[years >= 2000, 5]), rep(0.95^2 * 0.85, 21))
  expect_true(all(out[years < 2000, 4:5] == 0))
  # booster start years can differ by booster
  out2 <- PREVAIL:::backfill_booster_coverage(cov, years, booster_since = c(2000, 2010), reported = FALSE)
  expect_equal(unname(out2[years == 2005, 4:5]), c(0.95 * 0.85, 0))
})

test_that("France and Austria get their scheduled boosters at 0.95 of DTP3 coverage", {
  for (iso in c("FRA", "AUT")) {
    p <- cached_params(iso, "diphtheria", default_R0[["diphtheria"]])
    b <- p$history$boosters
    expect_gt(nrow(b), 0)
    expect_false(any(b$coverage_reported))
    rc <- p$history$routine_coverage
    expect_equal(unname(rc["2015", "dose4"]), 0.95 * unname(rc["2015", "dose3"]))
  }
})

test_that("Ireland's boosters, reported from 2024 in the WUENIC 2025 release, are backfilled at their reported share of DTP3", {
  p <- cached_params("IRL", "diphtheria", default_R0[["diphtheria"]])
  expect_true(any(p$history$boosters$coverage_reported))
  rc <- p$history$routine_coverage
  expect_gt(rc["2015", "dose4"], 0.5)
  expect_lte(rc["2015", "dose4"], rc["2015", "dose3"])
})

test_that("booster coverage before its data is the same share of DTP3, from booster_since", {
  years <- 1995:2020
  cov <- cbind(dose1 = 0.95, dose2 = 0.9, dose3 = 0.85, dose4 = ifelse(years >= 2018, 0.68, 0))
  out <- PREVAIL:::backfill_booster_coverage(cov, years, booster_since = 2000)
  expect_equal(unname(out[years %in% 2000:2017, 4]), rep(0.68, 18))
  expect_equal(unname(out[years < 2000, 4]), rep(0, 5))
  expect_equal(out[years >= 2018, ], cov[years >= 2018, ])
})

test_that("each dose takes its own row of the table, else the primary or the last booster row", {
  vp <- PREVAIL::vaccine_parameters[PREVAIL::vaccine_parameters$disease == "diphtheria", ]
  s <- PREVAIL:::vaccine_strata_parameters(vp, 13, vaccine_waning = TRUE, n_primary = 3)
  # doses 1-2 take the 1-2 dose row, dose 3 its own, the boosters theirs (dose 6 the 5+ row)
  expect_equal(s$table$table_dose, c(1, 1, 3, 4, 5, 5))
  expect_equal(s$protection, c(0, rep(c(0.25, 0.30), 2), rep(c(0.25, 0.40), 2), rep(c(0.30, 0.40), 2)))
  # diphtheria: median time above 0.1 IU/mL, and no return to the unvaccinated stratum
  expect_equal(s$table$short_term_waning_years, c(1, 1, 2.5, 10.3, 15, 15) / log(2))
  expect_true(all(s$long_term_waning == 0))
  expect_true(all(s$short_term_waning[c(3, 5, 7, 9, 11, 13)] > 0))

  pv <- PREVAIL::vaccine_parameters[PREVAIL::vaccine_parameters$disease == "pertussis" &
                                      PREVAIL::vaccine_parameters$vaccine == "DTP", ]
  sp <- PREVAIL:::vaccine_strata_parameters(pv, 11, vaccine_waning = TRUE, n_primary = 3)
  expect_equal(sp$table$table_dose, c(3, 3, 3, 5, 5))
})

test_that("waning durations and long-term protection can be scaled", {
  vp <- PREVAIL::vaccine_parameters[PREVAIL::vaccine_parameters$disease == "diphtheria", ]
  base <- PREVAIL:::vaccine_strata_parameters(vp, 11, n_primary = 3)
  s <- PREVAIL:::vaccine_strata_parameters(vp, 11, n_primary = 3, duration_scale = 2, long_term_protection_odds = 3)
  expect_equal(s$short_term_waning, base$short_term_waning / 2)
  expect_equal(s$table$long_term_protection[1], 0.25 * 3 / (0.75 + 0.25 * 3))
  expect_equal(s$table$long_term_protection[5], 0.3 * 3 / (0.7 + 0.3 * 3))
  expect_equal(s$table$short_term_protection, base$table$short_term_protection)
  expect_error(PREVAIL:::vaccine_strata_parameters(vp, 11, n_primary = 3, duration_scale = 0))
  expect_error(PREVAIL:::vaccine_strata_parameters(vp, 11, n_primary = 3, long_term_protection_odds = -1))
})

test_that("infection immunity lasts 50 years for diphtheria and 20 for pertussis by default and can be set", {
  d <- cached_params("GBR", "diphtheria", default_R0[["diphtheria"]])
  expect_equal(d$natural_immunity_waning, 1 / (50 * 365))
  expect_equal(d$input_data$infection_immunity_years, 50)
  p <- cached_params("GBR", "pertussis", default_R0[["pertussis"]])
  expect_equal(p$natural_immunity_waning, 1 / (20 * 365))
  p50 <- cached_params("GBR", "pertussis", default_R0[["pertussis"]], infection_immunity_years = 50)
  expect_equal(p50$natural_immunity_waning, 1 / (50 * 365))
  pinf <- cached_params("GBR", "pertussis", default_R0[["pertussis"]], infection_immunity_years = Inf)
  expect_equal(pinf$natural_immunity_waning, 0)
})

test_that("whole-cell pertussis uses its own primary-series and booster rows", {
  vp <- PREVAIL::vaccine_parameters[PREVAIL::vaccine_parameters$disease == "pertussis", ]
  wp <- PREVAIL:::select_pertussis_vaccine(vp, "whole_cell")
  ap <- PREVAIL:::select_pertussis_vaccine(vp, "acellular")
  expect_equal(unique(wp$vaccine[wp$dose == 3]), "DTwP")
  expect_equal(unique(ap$vaccine), "DTP")
  expect_equal(unique(wp$vaccine[wp$dose == 5]), "DTwP")
  sw <- PREVAIL:::vaccine_strata_parameters(wp, 9, vaccine_waning = TRUE, n_primary = 3)
  sa <- PREVAIL:::vaccine_strata_parameters(ap, 9, vaccine_waning = TRUE, n_primary = 3)
  # higher primary-series protection and slower waning after whole-cell vaccine, boosters included
  expect_equal(sw$protection[c(3, 5, 7)], rep(0.90, 3))
  expect_equal(sa$protection[c(3, 5, 7)], rep(0.85, 3))
  expect_true(all(sw$short_term_waning[c(3, 5, 7, 9)] < sa$short_term_waning[c(3, 5, 7, 9)]))

  expect_equal(PREVAIL:::pertussis_vaccine_type(toy_schedule(rep("DTWPHIBHEPB", 3), c("W6", "W10", "W14")), "XXX"),
               "whole_cell")
  expect_equal(PREVAIL:::pertussis_vaccine_type(toy_schedule(rep("DTAPHIBIPV", 3), c("M2", "M4", "M6")), "XXX"),
               "acellular")
})

test_that("the United Kingdom gets its pre-school and teenage boosters, and pertussis only the pre-school one", {
  d <- cached_params("GBR", "diphtheria", default_R0[["diphtheria"]])
  p <- cached_params("GBR", "pertussis", default_R0[["pertussis"]])
  expect_equal(d$n_vacc, 11)
  expect_equal(p$n_vacc, 9)
  expect_equal(p$input_data$pertussis_vaccine, "acellular")
  rc <- d$history$routine_coverage
  # boosters are given before their coverage data start in 2018, and a reported 0 is not taken at face value
  expect_gt(rc["2000", "dose4"], 0.5)
  expect_gt(rc["2023", "dose5"], 0.5)
  expect_true(all(rc[, "dose5"] <= rc[, "dose4"]))

  off <- cached_params("GBR", "diphtheria", default_R0[["diphtheria"]], dtp_boosters = FALSE)
  expect_equal(off$n_vacc, 7)
})

test_that("pertussis boosters start in their documented years", {
  b <- data.frame(age = c(0.917, 4, 9))
  expect_equal(PREVAIL:::booster_start_years(b, "NLD", "pertussis"), c(1953, 2001, 1980))
  expect_equal(PREVAIL:::booster_start_years(b, "NLD", "diphtheria"), rep(1980, 3))
  expect_equal(PREVAIL:::booster_start_years(b, "NLD", "pertussis", 1990), rep(1990, 3))
  expect_length(PREVAIL:::booster_start_years(NULL, "NLD", "pertussis"), 0)

  p <- cached_params("GBR", "pertussis", default_R0[["pertussis"]])
  rc <- p$history$routine_coverage
  # the preschool aP booster starts in 2001, not 1980
  expect_equal(unname(rc["2000", "dose4"]), 0)
  expect_gt(rc["2001", "dose4"], 0.5)
})
