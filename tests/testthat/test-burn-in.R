test_that("the burn-in length defaults to 100 years for diphtheria and pertussis and none for measles", {
  expect_equal(PREVAIL:::resolve_burn_in_years("default", "diphtheria"), 100)
  expect_equal(PREVAIL:::resolve_burn_in_years("default", "pertussis"), 100)
  expect_equal(PREVAIL:::resolve_burn_in_years("default", "measles"), 0)
  expect_equal(PREVAIL:::resolve_burn_in_years(30, "measles"), 30)
  expect_error(PREVAIL:::resolve_burn_in_years(-1, "measles"))
})

test_that("the burn-in starts 1950 with endemic immunity and keeps the 1950 population", {
  skip_if_slow()
  p <- cached_params("GBR", "diphtheria", 4)
  b <- PREVAIL:::endemic_burn_in(p, R0 = 4, years = 60)
  total <- function(x) apply(x$S0 + x$I0 + x$Rpop0, 1, sum)
  expect_equal(total(b), total(p), tolerance = 1e-6)
  # nobody is vaccinated, and immunity rises with age from young children to adults
  expect_equal(sum(b$S0[, -1, ] + b$I0[, -1, ] + b$Rpop0[, -1, ]), 0)
  immune <- apply(b$Rpop0, 1, sum) / total(b)
  expect_lt(immune[1], immune[9])
  expect_gt(immune[9], 0.8)
  expect_identical(PREVAIL:::endemic_burn_in(p, R0 = 4, years = 0), p)
})

test_that("run_immunity_history records the burn-in and it lowers adult susceptibility in 1951", {
  skip_if_slow()
  h0 <- cached_history("GBR", "pertussis", 12, burn_in_years = 0, snapshot_years = 1951)
  h <- cached_history("GBR", "pertussis", 12, snapshot_years = 1951)
  expect_equal(h$assumptions$burn_in_years, 100)
  expect_equal(h0$assumptions$burn_in_years, 0)
  # without a burn-in everyone is susceptible at the start, so 1951 is one large epidemic among all ages;
  # with it children are the least immune
  s <- h$snapshots
  expect_lt(s$immune_infection[1], s$immune_infection[9])
})
