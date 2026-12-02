test_that("immunity strata sum to the population in every age and year", {
  skip_if_slow()
  for (d in c("measles", "diphtheria")) {
    h <- run_immunity_history("GBR", d, R0 = c(measles = 15, diphtheria = 2.6)[[d]],
                              transmission_history = "reported_cases_only", reporting_fraction = 0.05,
                              year_end = 2001, burn_in_years = 0, aggregate_age = FALSE, snapshot_years = 1970:2001)
    s <- h$snapshots
    expect_equal(sort(unique(s$year)), 1970:2001)
    n_doses <- (h$dims$n_vacc - 1) / 2
    pop <- s$population > 0
    total <- s$susceptible_unvaccinated + s$susceptible_vaccinated + s$immune_vaccine + s$immune_infection
    expect_equal(total[pop], rep(1, sum(pop)), tolerance = 1e-10)
    by_dose <- rowSums(s[, paste0("immune_vaccine_dose", seq_len(n_doses)), drop = FALSE])
    expect_equal(by_dose, s$immune_vaccine, tolerance = 1e-10)
    strata <- rowSums(s[, c(paste0("vaccinated_short_dose", seq_len(n_doses)),
                            paste0("vaccinated_long_dose", seq_len(n_doses))), drop = FALSE])
    expect_equal(strata, s$vaccinated, tolerance = 1e-10)
    expect_true(all(s$maternal_protected <= s$susceptible + 1e-12))
    expect_true(any(s$maternal_protected > 0))
    # infections by age each year, and the seeding record
    expect_equal(dim(h$infections_by_age), c(nrow(h$infections), h$dims$n_age))
    expect_true(all(c("requested_infections", "placed_infections", "saturated") %in% names(h$infections)))
  }
})
