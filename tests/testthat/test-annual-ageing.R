test_that("everyone moves up one year of age, and the oldest group is open", {
  x <- array(1:12, dim = c(4, 3))
  y <- PREVAIL:::shift_cohort_array(x)
  expect_equal(y[1, ], c(0, 0, 0))
  expect_equal(y[2:3, ], x[1:2, ])
  expect_equal(y[4, ], x[3, ] + x[4, ])
  expect_equal(sum(y), sum(x))
})

test_that("the cohort a dose reaches is split by when it reaches the scheduled age", {
  # a rate that gives 90% on leaving a one-year group, and on leaving the year of birth with births spread evenly
  r <- PREVAIL:::annual_cohort_daily_rate(0.9)
  expect_equal(1 - (1 - r)^365, 0.9, tolerance = 1e-8)
  r0 <- PREVAIL:::annual_cohort_daily_rate(0.9, first_group = TRUE)
  q <- -365 * log(1 - r0)
  expect_equal(1 - (1 - exp(-q)) / q, 0.9, tolerance = 1e-8)
  # MCV1 at 9 months: a quarter of the cohort reaches it in its year of birth
  rates <- PREVAIL:::build_vaccination_rates(
    routine_coverage = matrix(0.8, 1, 2), dose_ages = matrix(c(0.75, 1.5), 1, 2), sia = NULL, years = 2000,
    n_vacc = 5, population = matrix(1, 1, 101), aggregate_age = FALSE, new_age_breaks = NULL, annual_ageing = TRUE)
  d1 <- rates[rates$dim2 == 1, ]
  expect_equal(d1$dim1, c(1, 2))
  expect_equal(d1$value[1], PREVAIL:::annual_cohort_daily_rate(0.8 * 0.25, first_group = TRUE))
  expect_equal(1 - (1 - 0.8 * 0.25) * (1 - d1$value[2])^365, 0.8, tolerance = 1e-8)
})

test_that("a birth cohort stays in one age group a year and the population follows WPP", {
  skip_if_slow()
  h <- run_immunity_history("GBR", "measles", R0 = 15, transmission_history = "reported_cases_only",
                            reporting_fraction = 1, year_end = 2012, seed = 1, aggregate_age = FALSE,
                            snapshot_years = 2010:2011)
  expect_true(h$assumptions$annual_ageing)
  s <- h$snapshots
  v <- function(y) s$vaccinated[s$year == y]
  # the vaccinated share of a cohort carries over a year unchanged where nothing vaccinates or infects it (ages 20-44,
  # across the step at MCV1's introduction); daily exponential ageing blurred it by up to half a point a year
  expect_lt(max(abs(v(2011)[22:46] - v(2010)[21:45])), 1e-3)
  # age group 1 at the end of a year holds that year's births only
  expect_lt(s$population[s$year == 2011][1], 1.05 * s$population[s$year == 2011][2])
  wpp <- as.data.frame(UN_WPP_population_total)
  w <- wpp[wpp$iso3 == "GBR" & wpp$year == 2010, grep("^x", names(wpp))]
  expect_equal(sum(s$population[s$year == 2011]), sum(w) * 1000, tolerance = 0.02)
})
