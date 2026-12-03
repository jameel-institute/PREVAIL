# Measles dose 2 reaching children who missed dose 1 (mcv2_reach, see mcv2_reach_split()).

test_that("MCV2 coverage stays c2 for any reach, and fewer have no dose as reach rises", {
  grid <- expand.grid(c1 = c(0.05, 0.3, 0.6, 0.9, 0.99), r = c(0.1, 0.5, 0.9, 1))
  grid$c2 <- grid$c1 * grid$r
  none <- NULL
  for (u in c(0, 0.25, 0.5, 0.75, 1)) {
    s <- PREVAIL:::mcv2_reach_split(grid$c1, grid$c2, u)
    expect_equal(s$two + s$catchup, grid$c2)
    expect_equal(s$any, grid$c1 + s$catchup)
    expect_equal(1 - s$any, (1 - grid$c1) * (1 - u * grid$c2))
    # P(dose 2 | dose 1) is a probability
    expect_true(all(s$two <= grid$c1 + 1e-12))
    none <- cbind(none, 1 - s$any)
  }
  expect_true(all(t(apply(none, 1, diff)) < 0))
})

test_that("reach 0 is the nested model and reach 1 makes the doses independent", {
  c1 <- c(0.5, 0.8, 0.95)
  c2 <- c(0.3, 0.7, 0.9)
  s0 <- PREVAIL:::mcv2_reach_split(c1, c2, 0)
  expect_equal(s0$catchup, c(0, 0, 0))
  expect_equal(s0$two, c2)
  s1 <- PREVAIL:::mcv2_reach_split(c1, c2, 1)
  expect_equal(s1$two, c1 * c2)
  expect_equal(s1$catchup, (1 - c1) * c2)
  expect_equal(1 - s1$any, (1 - c1) * (1 - c2))
})

test_that("edge cases: everyone has dose 1, nobody has dose 2, and dose 2 above dose 1", {
  s <- PREVAIL:::mcv2_reach_split(1, 0.8, 0.7)
  expect_equal(c(s$catchup, s$two, s$any), c(0, 0.8, 1))
  s <- PREVAIL:::mcv2_reach_split(0.8, 0, 0.7)
  expect_equal(c(s$catchup, s$two, s$any), c(0, 0, 0.8))
  # not given by the coverage pipeline (c2 <= c1), but the cap keeps MCV2 at c2: dose-1 holders all get dose 2 and
  # the rest goes to those without dose 1
  s <- PREVAIL:::mcv2_reach_split(0.5, 0.7, 0.2)
  expect_equal(c(s$two, s$catchup), c(0.5, 0.2))
  expect_error(PREVAIL:::mcv2_reach_split(0.5, 0.4, 1.5), "between 0 and 1")
})

test_that("the cohort rates reach the split targets, whatever the dose ages", {
  # follow the cohort day by day, births spread over the year; the catch-up column leaves the unvaccinated stratum
  follow <- function(r) {
    final <- rep(0, 3)
    births <- seq(1, 365, by = 4)
    for (birth in births) {
      p <- c(1, 0, 0)
      for (a in 0:(nrow(r) - 1)) {
        leave1 <- 1 - (1 - r[a + 1, 1]) * (1 - if (ncol(r) > 2) r[a + 1, 3] else 0)
        for (k in seq_len(if (a == 0) 366 - birth else 365)) {
          flow <- c(leave1, r[a + 1, 2]) * p[1:2]
          p[1:2] <- p[1:2] - flow
          p[2:3] <- p[2:3] + flow
        }
      }
      final <- final + p / length(births)
    }
    final
  }
  c1 <- 0.8
  c2 <- 0.7
  for (ages in list(c(1.25, 4), c(0.75, 1.5), c(1, 1.25))) {
    for (u in c(0.5, 1)) {
      s <- PREVAIL:::mcv2_reach_split(c1, c(c2, c2), u)
      r <- PREVAIL:::cohort_routine_rates(rbind(c(c1, s$two[1]), c(c1, s$two[2])), ages,
                                          catchup = s$catchup, catchup_age = ages[2])
      expect_equal(ncol(r), 3)
      p <- follow(r)
      expect_equal(p[1], (1 - c1) * (1 - u * c2), tolerance = 0.005)
      expect_equal(p[3], s$two[1], tolerance = 0.005)
    }
  }
  # MCV2 starting in the second of the two years: no catch-up in a year of age that dose 1 has already filled
  r <- PREVAIL:::cohort_routine_rates(rbind(c(0.9, 0), c(0.9, 0.5)), c(0.75, 1.5), catchup = c(0, 0.05),
                                      catchup_age = 1.5)
  expect_equal(1 - follow(r)[1], 0.9 + 0.5 * 0.05, tolerance = 0.005)
  # a zero catch-up is no catch-up
  targets <- rbind(c(0.8, 0.7), c(0.85, 0.75))
  expect_identical(PREVAIL:::cohort_routine_rates(targets, c(1, 3), catchup = c(0, 0), catchup_age = 3),
                   PREVAIL:::cohort_routine_rates(targets, c(1, 3)))
})

test_that("reach 0 leaves the rates as they were, and reach above 0 vaccinates the unvaccinated at the MCV2 age", {
  cov <- matrix(c(0.8, 0.85, 0.6, 0.7), 2, 2, dimnames = list(2000:2001, c("dose1", "dose2")))
  ages <- matrix(c(1, 1, 4, 4), 2, 2)
  build <- function(...) {
    PREVAIL:::build_vaccination_rates(routine_coverage = cov, dose_ages = ages, sia = NULL, years = 2000:2001,
                                      n_vacc = 5, population = matrix(1, 2, 101), ...)
  }
  for (annual in c(TRUE, FALSE)) {
    structure_args <- if (annual) list(aggregate_age = FALSE, new_age_breaks = NULL, annual_ageing = TRUE) else
      list(aggregate_age = TRUE, new_age_breaks = c(0, 1, 2, 5, 10, 100), annual_ageing = FALSE)
    r_default <- do.call(build, structure_args)
    expect_identical(do.call(build, c(structure_args, mcv2_reach = 0)), r_default)
    r_reach <- do.call(build, c(structure_args, mcv2_reach = 1))
    dose2_group <- if (annual) 5 else 3
    expect_false(any(r_default$dim2 == 1 & r_default$dim1 == dose2_group))
    expect_true(any(r_reach$dim2 == 1 & r_reach$dim1 == dose2_group))
  }
  expect_error(build(aggregate_age = FALSE, new_age_breaks = NULL, mcv2_reach = -0.1), "between 0 and 1")
})

test_that("campaigns see the catch-up as a routine dose from the MCV2 age", {
  sia <- data.frame(year = 2010, age = c(2, 6), coverage = 0.5)
  run <- function(u) {
    PREVAIL:::sia_stratum_coverage(sia, never_reached = 0.05, routine_first = c(`2000` = 0.8),
                                   first_dose_age = 1, routine_second = c(`2000` = 0.6), second_dose_age = 4,
                                   mcv2_reach = u)
  }
  s0 <- run(0)
  s1 <- run(1)
  # age 2 has not reached the MCV2 age, so nothing changes; at age 6 fewer have no dose, so the unvaccinated stratum
  # takes a smaller share of the doses
  expect_equal(s1[s1$age == 2, ], s0[s0$age == 2, ])
  expect_lt(s1$coverage_zero_dose[s1$age == 6], s0$coverage_zero_dose[s0$age == 6])
})

test_that("in a model run, MCV2 coverage stays c2 and its reach takes children out of the never-vaccinated", {
  skip_if_slow()
  c1 <- 0.85
  c2 <- 0.75
  routine <- rbind(
    data.frame(year = 1950:2025, age = 1, dose = 1, coverage = c1),
    data.frame(year = 1950:2025, age = 4, dose = 2, coverage = c2)
  )
  no_campaigns <- data.frame(year = 2000, age = 1, dose = 1, coverage = 0)
  run <- function(...) {
    run_immunity_history("GBR", "measles", R0 = 0, circulation_threshold = 0, seed_floor = 0, year_end = 2025,
                         aggregate_age = FALSE, custom_routine_vaccination = routine,
                         custom_sia_vaccination = no_campaigns, ...)
  }
  h_default <- run()
  h0 <- run(mcv2_reach = 0)
  expect_identical(h0$coverage, h_default$coverage)
  expect_identical(h0$state$compartments, h_default$state$compartments)
  expect_equal(h0$assumptions$mcv2_reach, 0)

  school_age <- function(h, d) h$coverage$achieved[h$coverage$age_group %in% 8:15 & h$coverage$dose == d]
  never <- 1 - school_age(h0, 1)
  for (u in c(0.5, 1)) {
    h <- run(mcv2_reach = u)
    any_dose <- school_age(h, 1)
    two <- school_age(h, 2)
    expect_equal(any_dose, rep(1 - (1 - c1) * (1 - u * c2), 8), tolerance = 0.01)
    # MCV2 recipients: both doses, or MCV2 alone (one dose, above the c1 who had MCV1)
    expect_equal(two + any_dose - c1, rep(c2, 8), tolerance = 0.01)
    expect_true(all(1 - any_dose < never))
    never <- 1 - any_dose
  }
  expect_error(run_immunity_history("GBR", "diphtheria", R0 = 3, year_end = 2025, mcv2_reach = 0.5),
               "measles only")
})
