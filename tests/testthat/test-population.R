wpp_jan <- function(iso, year) {
  w <- as.data.frame(UN_WPP_population_total)
  g <- function(y) unlist(w[w$iso3 == iso & w$year == min(y, 2030), paste0("x", 0:100)])
  (g(year - 1) + g(year)) / 2 * 1000
}

test_that("population by single age follows WPP every year, and the yearly correction is small", {
  skip_if_slow()
  isos <- c("IND", "NGA", "KEN", "IRL", "DEU", "NIU", "CHN")
  runs <- parallel::mclapply(isos, function(i) {
    run_immunity_history(i, "measles", R0 = 15, transmission_history = "reported_cases_only", reporting_fraction = 0.1,
                         aggregate_age = FALSE, year_end = 2031, snapshot_years = 1980:2030)
  }, mc.cores = if (.Platform$OS.type == "windows") 1 else min(length(isos), parallel::detectCores()))
  names(runs) <- isos
  for (i in isos) {
    s <- runs[[i]]$snapshots
    for (y in 1980:2030) {
      target <- wpp_jan(i, y)
      model <- s$population[s$year == y]
      expect_lt(abs(sum(model) / sum(target) - 1), 0.005, label = paste(i, y))
      big <- target > 100
      if (any(big)) expect_lt(max(abs(model[big] / target[big] - 1)), 0.005, label = paste(i, y, "by age"))
    }
    # before each rescale the model is within a couple of percent of WPP (tiny Niue within 10%)
    drift <- runs[[i]]$infections$population_drift
    expect_lt(max(abs(drift - 1), na.rm = TRUE), if (i == "NIU") 0.1 else 0.02, label = i)
  }
})

test_that("rescaling the population leaves immunity shares alone", {
  skip_if_slow()
  # IRL diphtheria: endemic until its first report (1980, zero cases from then to 2014), so no infection after 1980;
  # no vaccination and lifelong infection immunity, so each cohort's immune share stays fixed while it is rescaled
  none <- data.frame(year = 1950:2020, age = 0.25, dose = 1, coverage = 0)
  no_campaigns <- data.frame(year = 2000, age = 1, dose = 1, coverage = 0)
  h <- run_immunity_history("IRL", "diphtheria", R0 = 2.6, transmission_history = "reported_cases_only",
                            reporting_fraction = 0.1, year_end = 2011, aggregate_age = FALSE,
                            custom_routine_vaccination = none, custom_sia_vaccination = no_campaigns,
                            dtp_boosters = FALSE, infection_immunity_years = Inf, snapshot_years = c(1985, 2005))
  s <- h$snapshots
  expect_true(all(s$vaccinated == 0))
  later <- s[s$year == 2005, ]
  earlier <- s[s$year == 1985, ]
  # ages 10-60 in 1985 are ages 30-80 in 2005
  expect_lt(max(abs(later$immune_infection[31:81] - earlier$immune_infection[11:61])), 0.01)
  expect_gt(sd(earlier$immune_infection[11:61]), 0.01)
  expect_true(all(abs(h$infections$population_drift[h$infections$year >= 1981] - 1) < 0.02))
})
