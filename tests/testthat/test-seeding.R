seed_inputs <- function() {
  C <- matrix(c(6, 2, 1, 2, 4, 1, 1, 1, 2), 3, 3)
  N <- c(1000, 2000, 3000)
  S <- cbind(c(500, 400, 300), c(400, 1500, 2600), 0)   # unvaccinated, vaccinated (protection 1), empty
  protection <- cbind(c(0, 0, 0), c(1, 1, 1), c(0.5, 0.5, 0.5))
  list(C = C, N = N, S = S, protection = protection)
}

test_that("placed infections equal those asked for unless the year is saturated", {
  x <- seed_inputs()
  res <- PREVAIL:::seed_by_hazard(x$S, x$protection, 0, x$C, x$N, requested = 300)
  expect_false(res$saturated)
  expect_equal(res$placed, 300)
  expect_equal(sum(res$infections), 300)
  expect_true(all(res$infections == round(res$infections)))
  # saturated: everyone effectively susceptible is infected, and the year is flagged
  sat <- PREVAIL:::seed_by_hazard(x$S, x$protection, 0, x$C, x$N, requested = 5000)
  expect_true(sat$saturated)
  expect_equal(sat$placed, sum(x$S * (1 - x$protection)))
  expect_lt(sat$placed, sat$requested)
})

test_that("nobody vaccine-protected or maternally protected is infected, even when saturated", {
  x <- seed_inputs()
  maternal <- c(1, 0, 0)
  for (req in c(100, 1e6)) {
    res <- PREVAIL:::seed_by_hazard(x$S, x$protection, maternal, x$C, x$N, requested = req)
    expect_equal(sum(res$infections[, 2]), 0)          # protection 1
    expect_equal(sum(res$infections[1, ]), 0)          # maternal protection 1
    s_eff <- x$S * (1 - x$protection) * (1 - maternal)
    expect_true(all(res$infections <= s_eff + 1))
  }
})

test_that("the hazard follows contacts with susceptibles", {
  # equal susceptibles everywhere: age groups with more contacts take a larger share of their susceptibles
  C <- matrix(c(6, 2, 1, 2, 4, 1, 1, 1, 2), 3, 3)
  S <- cbind(c(500, 500, 500))
  res <- PREVAIL:::seed_by_hazard(S, 0, 0, C, c(1000, 1000, 1000), requested = 200)
  attack <- res$infections[, 1] / 500
  expect_true(attack[1] > attack[2] && attack[2] > attack[3])
})

test_that("case-driven years record requested and placed infections, and seeded ages follow the model's own dynamics", {
  skip_if_slow()
  u5 <- function(h, yrs) {
    m <- h$infections_by_age[as.character(yrs), , drop = FALSE]
    sum(m[, 1:5]) / sum(m)
  }
  # reporting fractions just above saturation in 1995-2005, where seeded infections keep pace with susceptible births
  for (x in list(list("IND", 0.003), list("GBR", 0.05))) {
    h <- run_immunity_history(x[[1]], "measles", R0 = 15, transmission_history = "reported_cases_only",
                              reporting_fraction = x[[2]], year_end = 2006, seed = 1, aggregate_age = FALSE)
    inf <- h$infections
    seeded <- !is.na(inf$requested_infections) & inf$requested_infections > 0
    ok <- seeded & !inf$saturated
    expect_true(any(ok))
    # to rounding (whole people, never more than the whole susceptibles in a cell)
    expect_equal(inf$placed_infections[ok], inf$requested_infections[ok], tolerance = 1e-4)
    expect_true(all(inf$placed_infections[seeded & inf$saturated] < inf$requested_infections[seeded & inf$saturated]))
    expect_false(any(inf$saturated[inf$year %in% 1995:2005]))
    # share of infections under five in seeded 1995-2005 against the dynamic 1970s
    expect_lt(abs(u5(h, 1995:2005) - u5(h, 1970:1979)), 0.2)
  }
})
