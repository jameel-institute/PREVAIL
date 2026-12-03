# Coverage read back from the model state of full runs, cohort by cohort, against the targets the rates were built
# for: each dose's share of a cohort is (1 - f) times the coverage of the year it reaches the scheduled age s in its
# calendar year of age floor(s), plus f times the next year's, f = s - floor(s) (see cohort_routine_rates()).

with_dose <- function(h, year, age, d) {
  s <- h$snapshots[h$snapshots$year == year & h$snapshots$age_group == age + 1, ]
  n <- (h$dims$n_vacc - 1) / 2
  sum(unlist(s[, c(paste0("vaccinated_short_dose", d:n), paste0("vaccinated_long_dose", d:n))]))
}
target <- function(h, birth_year, d) {
  hist <- h$params$history
  years <- as.numeric(rownames(hist$routine_coverage))
  row <- function(y) min(max(y - years[1] + 1, 1), length(years))
  s <- hist$dose_ages[row(birth_year), d]
  f <- s - floor(s)
  cov <- hist$routine_coverage_true[, d]
  unname((1 - f) * cov[row(birth_year + floor(s))] + f * cov[row(birth_year + floor(s) + 1)])
}

test_that("the rates solved for a cohort reach every dose's target", {
  targets <- rbind(c(0.95, 0.93, 0.9, 0.85), c(0.6, 0.55, 0.5, 0.45))
  ages <- c(0.115, 0.19, 0.27, 1.5)
  r <- PREVAIL:::cohort_routine_rates(targets, ages)
  # follow the cohort day by day, births spread over the year
  n <- length(ages)
  final <- rep(0, n + 1)
  for (birth in seq(1, 365, by = 4)) {
    p <- c(1, rep(0, n))
    for (a in 0:(nrow(r) - 1)) {
      for (k in seq_len(if (a == 0) 366 - birth else 365)) {
        flow <- r[a + 1, ] * p[1:n]
        p[1:n] <- p[1:n] - flow
        p[2:(n + 1)] <- p[2:(n + 1)] + flow
      }
    }
    final <- final + p / length(seq(1, 365, by = 4))
  }
  f <- ages - floor(ages)
  expect_equal(rev(cumsum(rev(final)))[-1], (1 - f) * targets[1, ] + f * targets[2, ], tolerance = 0.005)
})

test_that("with constant coverage, every dose reaches its target in the model state", {
  skip_if_slow()
  no_campaigns <- data.frame(year = 2000, age = 1, dose = 1, coverage = 0)
  measles <- rbind(data.frame(year = 1950:2025, age = 0.75, dose = 1, coverage = 0.9),
                   data.frame(year = 1950:2025, age = 1.5, dose = 2, coverage = 0.8))
  h <- run_immunity_history("GBR", "measles", R0 = 0, circulation_threshold = 0, seed_floor = 0, year_end = 2021,
                            aggregate_age = FALSE, custom_routine_vaccination = measles,
                            custom_sia_vaccination = no_campaigns, snapshot_years = 2020)
  for (age in 2:5) {
    expect_equal(with_dose(h, 2020, age, 1), 0.9, tolerance = 0.01)
    expect_equal(with_dose(h, 2020, age, 2), 0.8, tolerance = 0.01)
  }
  dtp <- rbind(data.frame(year = 1950:2025, age = 6 / 52, dose = 1, coverage = 0.95),
               data.frame(year = 1950:2025, age = 10 / 52, dose = 2, coverage = 0.9),
               data.frame(year = 1950:2025, age = 14 / 52, dose = 3, coverage = 0.85))
  d <- run_immunity_history("GBR", "diphtheria", R0 = 0, circulation_threshold = 0, seed_floor = 0, year_end = 2021,
                            aggregate_age = FALSE, custom_routine_vaccination = dtp, dtp_boosters = FALSE,
                            dtp3_odds = 1, burn_in_years = 0, custom_sia_vaccination = no_campaigns,
                            snapshot_years = 2020)
  for (age in 2:5) {
    expect_equal(with_dose(d, 2020, age, 1), 0.95, tolerance = 0.01)
    expect_equal(with_dose(d, 2020, age, 3), 0.85, tolerance = 0.01)
  }
})

test_that("GBR DTP3 at age 2 and MCV2 at age 5 match their cohort targets", {
  skip_if_slow()
  d <- run_immunity_history("GBR", "diphtheria", R0 = 2.6, transmission_history = "reported_cases_only",
                            reporting_fraction = 0.1, year_end = 2021, burn_in_years = 0, aggregate_age = FALSE,
                            snapshot_years = 1995:2020, keep_params = TRUE)
  for (y in 1995:2020) {
    expect_equal(with_dose(d, y, 2, 3), target(d, y - 3, 3), tolerance = 0.01, label = paste("DTP3", y))
  }
  m <- run_immunity_history("GBR", "measles", R0 = 15, transmission_history = "reported_cases_only",
                            reporting_fraction = 0.05, year_end = 2021, aggregate_age = FALSE,
                            snapshot_years = 2005:2020, keep_params = TRUE)
  for (y in 2005:2020) {
    expect_equal(with_dose(m, y, 5, 2), target(m, y - 6, 2), tolerance = 0.01, label = paste("MCV2", y))
  }
})

test_that("DNK cohorts around MMR's start in 1987 get the coverage of the years they reach the dose age", {
  skip_if_slow()
  # routine doses only: the 1987 MMR offer to children born 1974-86 (a campaign) would vaccinate these cohorts too
  h <- run_immunity_history("DNK", "measles", R0 = 15, transmission_history = "reported_cases_only",
                            reporting_fraction = 0.05, year_end = 1993, aggregate_age = FALSE,
                            snapshot_years = 1992, keep_params = TRUE,
                            custom_sia_vaccination = data.frame(year = 2000, age = 1, dose = 1, coverage = 0))
  # cohorts 1984-87 are aged 7, 6, 5, 4 on 1 January 1992
  shares <- vapply(7:4, function(age) with_dose(h, 1992, age, 1), 1)
  targets <- vapply(1984:1987, function(b) target(h, b, 1), 1)
  expect_equal(shares, targets, tolerance = 0.01)
  expect_lt(shares[1], 0.01)                 # born 1984: past the dose age before 1987
  expect_lt(shares[2], 0.5 * shares[4])      # born 1985: only those reaching it in 1987
})

test_that("IND cohorts too old for the toddler booster when both boosters start still reach the school-booster target", {
  skip_if_slow()
  # IND: the toddler (1 y 8 m) and school (5 y 6 m) DTP boosters both start in 2002; cohorts born 1997-99 were past
  # the toddler age, so the school booster is their fourth dose
  h <- run_immunity_history("IND", "diphtheria", R0 = 2.6, transmission_history = "reported_cases_only",
                            reporting_fraction = 0.1, year_end = 2026, burn_in_years = 0, aggregate_age = FALSE,
                            snapshot_years = 2010, keep_params = TRUE)
  b <- h$params$history$boosters
  expect_equal(b$age[1:2], c(1.667, 5.5), tolerance = 0.01)
  for (cohort in 1997:1999) {
    age <- 2009 - cohort
    expect_lt(target(h, cohort, 4), 0.01)
    expect_gt(target(h, cohort, 5), 0.3)
    expect_lt(abs(with_dose(h, 2010, age, 4) - target(h, cohort, 5)), 0.01, label = paste("cohort", cohort))
    expect_lt(with_dose(h, 2010, age, 5), 0.01)
  }
})
